// ccb_sniffer v3: escuta o bus do painel Climatronic (Audi A4 B7) e, a pedido, simula uma tecla pelo DO.
//
// Ligações (cada sinal por um divisor de resistências, ver RELATORIO.html):
//   DATA  (C3) -> GPIO 25      CLOCK (B3) -> GPIO 26      CE (B2) -> GPIO 27
//   DO    (C2) -> GPIO 32      STR   (B7) -> GPIO 33      GND (B8) -> GND
//   GPIO 13 -> 4,7 kΩ -> base do BC817 (coletor no DO, emissor no GND, 47 kΩ base-GND).
//   GPIO 13 em alto = transístor ligado = DO puxado a 0 V.
//
// Escuta: o núcleo 1 lê os 5 pinos num ciclo apertado e guarda cada mudança com o instante.
// Durante cada bloco de atividade as interrupções desse núcleo ficam desligadas (máx. 60 ms).
//
// Escrita (comando "k<KD>x<repetições>\n", ex. "k11x1"): com o bus parado e nenhuma tecla física,
// puxa o DO a 0 V (pedido de tecla). Quando o MCU lê as teclas (endereço 0x43), larga o DO no 1.º bit
// e no bit da tecla pedida, e puxa-o a 0 V em todos os outros. O que o MCU leu aparece na linha TECLAS.
//
// Série a 921600 baud. Comandos: 'r' RAW on/off, 's' contadores, "k11x1" tecla KD11 uma vez.

#include <Arduino.h>
#include "soc/gpio_reg.h"
#include "soc/soc.h"
#include "esp_cpu.h"
#include "freertos/FreeRTOS.h"
#include "freertos/queue.h"
#include <ESP32-TWAI-CAN.hpp>
#include <BLEDevice.h>
#include <BLEServer.h>
#include <BLE2902.h>
#include <Preferences.h>
#define DEC_PRINTF Serial.printf
// Leituras de tecla feitas pelo MCU do painel: um toque só conta com ~4 leituras seguidas da mesma tecla.
static volatile int curKD = 0, keyReads = 0;
// Cada leitura 0x43: conta as leituras da tecla que o ESP32 está a carregar e procura teclas carregadas à mão (todas
// as do quadro, não só a mais baixa: o ESP32 pode estar a carregar outra ao mesmo tempo).
static void verTeclasAMao(const uint8_t *d, int n, int idle);
#define DEC_KEYREAD(d, n, i) do { int kd_ = curKD; if (kd_ > 0 && kd_ < (n) && (d)[kd_] != (i)) keyReads = keyReads + 1; verTeclasAMao((d), (n), (i)); } while (0)
// Estado do clima decifrado no próprio ESP32 (temperaturas, ventilação, LEDs, ligado). Só a decoderTask lhe mexe;
// as outras tarefas leem os 8 bytes do 0x6E1 em estadoAtual (ver atualizarEstado).
#include "clima_estado.h"
static ClimaEstado clima;
#define DEC_VISOR(dd, bits, n) clima.visor((dd), (bits), (n), ms)
#define DEC_LEDS(bits12) clima.leds((bits12), ms)
#define DEC_KEYS(kd) clima.tecla((kd), ms)
#include "ccb_decode.h"
// Configuração ao destrancar: o ESP32 aplica-a sozinho quando o visor acorda (arranque.h).
#include "arranque.h"
static MaquinaArranque arranque;
static SemaphoreHandle_t arrMx;
static Preferences prefs;
// Rotações do motor na CAN de conforto: 0x353 (cópia do gateway), B1–B2 little-endian × 0,25 rpm
// (AUDI-A4-B6-DASHBOARD/docs/CARRO.md). Só servem para o arranque saber que o motor ligou.
static const uint32_t CAN_ID_MOTOR = 0x353;
static volatile int rpmCan = 0;
static volatile uint32_t rpmMs = 0;
static volatile bool rpmVisto = false;

static const int PIN_DATA = 25, PIN_CLK = 26, PIN_CE = 27, PIN_DO = 32, PIN_STR = 33;
static const int PIN_CAN_TX = 13, PIN_CAN_RX = 34;   // MCP2562: TXD (pino 1) e RXD (pino 4)

static const uint32_t CPU_HZ = 240000000UL;
static const uint32_t MS_CYC = CPU_HZ / 1000UL;
static const uint32_t IDLE_END_CYC = MS_CYC * 3UL;    // 3 ms sem mudanças = fim do bloco
static const uint32_t MAX_BURST_CYC = MS_CYC * 60UL;  // bloco nunca passa de 60 ms
static const int N = 4096;   // transições por bloco; o maior visto em 4806 blocos (2026-12-05/06) teve 743

// A escrita pelo DO (BC817 no GPIO13) foi abandonada: o GPIO13 é agora o CAN TX e nunca pode ir a 0 V fora do CAN.
#define WR_PULL()    do {} while (0)
#define WR_RELEASE() do {} while (0)

struct Burst {
  uint32_t t[N];
  uint8_t v[N];
  int n;
  uint32_t ms;
  uint32_t iters;
  bool full, cut;
  int8_t inj;     // 0 = escuta normal; 1 = o MCU leu; 2 = sem leitura (timeout); 3 = ocupado
  int8_t injKD;
};
static Burst bufs[2];
static QueueHandle_t qFull, qFree;
static volatile bool rawOn = true;
static volatile uint32_t lostBursts = 0;
static volatile int injKD = 0, injReps = 0;
static CcbDecoder dec;

static inline uint8_t IRAM_ATTR sample() {
  uint32_t a = REG_READ(GPIO_IN_REG);    // GPIO 0-31
  uint32_t b = REG_READ(GPIO_IN1_REG);   // GPIO 32-39
  return (uint8_t)(((a >> 25) & 0x7) | ((b & 0x3) << 3));  // DATA, CLK, CE, DO, STR
}

// Uma injeção de tecla. Corre com as interrupções desligadas e grava as transições em B.
static int IRAM_ATTR injectOnce(Burst &B, uint8_t idle, int target) {
  uint32_t t0 = esp_cpu_get_cycle_count();
  int n = 0;
  B.t[n] = t0; B.v[n] = idle; n++;
  uint8_t prev = idle, addr = 0;
  int addrCnt = 0, phase = 0, bit = -1, res = 2;
  uint32_t doneAt = 0;
  WR_PULL();                                   // pedido de tecla
  for (;;) {
    uint8_t s = sample();
    uint32_t t = esp_cpu_get_cycle_count();
    if (s != prev) {
      uint8_t ch = s ^ prev;
      if (ch & B_CLK) {
        if (s & B_CLK) {
          if (!(s & B_CE)) { addr = (uint8_t)((addr >> 1) | ((s & B_DATA) ? 0x80 : 0)); addrCnt++; }
        } else if (phase == 1) {               // flanco descendente: prepara o bit seguinte
          bit++;
          if (bit == target) WR_RELEASE(); else WR_PULL();
        }
      }
      if (ch & B_CE) {
        if (s & B_CE) {
          if (addrCnt >= 8 && addr == 0x43) { phase = 1; bit = 0; WR_RELEASE(); }   // 1.º bit = 1
          else phase = 2;                                                           // outra trama: mantém o pedido
          addrCnt = 0; addr = 0;
        } else {
          if (phase == 1) { WR_RELEASE(); res = 1; doneAt = t; }
          phase = 0; addrCnt = 0; addr = 0;
        }
      }
      B.t[n] = t; B.v[n] = s; prev = s;
      if (++n >= N) break;
    }
    if (doneAt && (uint32_t)(t - doneAt) > MS_CYC * 2) break;   // 2 ms depois da leitura
    if ((uint32_t)(t - t0) > MAX_BURST_CYC) break;              // o MCU não leu em 60 ms
  }
  WR_RELEASE();
  B.n = n;
  return res;
}

static void IRAM_ATTR samplerTask(void *) {
  for (;;) {
    int idx;
    if (uxQueueMessagesWaiting(qFree) == 0) lostBursts++;
    xQueueReceive(qFree, &idx, portMAX_DELAY);
    Burst &B = bufs[idx];
    B.inj = 0; B.injKD = 0; B.cut = false; B.full = false; B.iters = 0; B.n = 0;
    uint8_t idle = sample(), v = idle;
    uint32_t tWait = esp_cpu_get_cycle_count();
    bool injected = false;
    for (;;) {
      v = sample();
      if (v != idle) break;
      if (injReps > 0 && (uint32_t)(esp_cpu_get_cycle_count() - tWait) > MS_CYC * 5) {
        int kd = injKD;
        if (!(idle & B_DO) || (idle & (B_CE | B_CLK | B_STR))) {
          B.inj = 3; B.injKD = kd; injReps = 0;             // tecla física carregada ou bus ocupado
        } else {
          portDISABLE_INTERRUPTS();
          int r = injectOnce(B, idle, kd);
          portENABLE_INTERRUPTS();
          B.inj = r; B.injKD = kd;
          injReps = injReps - 1;
        }
        injected = true;
        break;
      }
    }
    if (!injected) {
      portDISABLE_INTERRUPTS();
      uint32_t t0 = esp_cpu_get_cycle_count();
      B.t[0] = t0; B.v[0] = idle;
      B.t[1] = t0; B.v[1] = v;
      int n = 2;
      uint8_t prev = v;
      uint32_t last = t0, iters = 0;
      bool cut = false;
      for (;;) {
        uint8_t s = sample();
        uint32_t t = esp_cpu_get_cycle_count();
        iters++;
        if (s != prev) {
          B.t[n] = t; B.v[n] = s; prev = s; last = t;
          if (++n >= N) break;
        } else if ((uint32_t)(t - last) > IDLE_END_CYC) break;
        if ((uint32_t)(t - t0) > MAX_BURST_CYC) { cut = true; break; }
      }
      uint32_t tEnd = esp_cpu_get_cycle_count();
      portENABLE_INTERRUPTS();
      B.n = n; B.full = (n >= N); B.cut = cut;
      B.iters = iters ? (uint32_t)((uint64_t)(tEnd - t0) * 1000000000ULL / CPU_HZ / iters) : 0;  // ns por amostra
    }
    if (B.n < 1) { B.t[0] = esp_cpu_get_cycle_count(); B.v[0] = idle; B.n = 1; }
    B.ms = millis();
    xQueueSend(qFull, &idx, portMAX_DELAY);
  }
}

static char line[512];

static void printRaw(const Burst &B) {
  int j = snprintf(line, sizeof line, "RAW %lu %d %08lx %02x", (unsigned long)B.ms, B.n, (unsigned long)B.t[0], B.v[0]);
  for (int i = 1; i < B.n; i++) {
    if (j > (int)sizeof line - 24) { Serial.write(line, j); j = 0; }
    j += snprintf(line + j, sizeof line - j, " %lx:%02x", (unsigned long)(B.t[i] - B.t[i - 1]), B.v[i]);
  }
  line[j++] = '\n';
  Serial.write(line, j);
}

// Botões pelos PC817, com os pinos da montagem final: grupo KS3..KS6 e coluna KI1..KI4.
static const int PIN_KS[7] = {-1, -1, -1, 16, 17, 18, 19};   // índice = KS
static const int PIN_KI[5] = {-1, 21, 22, 23, 4};            // índice = KI
// Toques pelos PC817. O ritmo é imposto aqui e não no PC: a série para o PC atrasa-se 300–400 ms quando o visor muda.
// Medido a 2026-12-06: o painel só conta um toque com ~4 leituras seguidas (>= ~100 ms carregado) e ignora um toque
// que chegue menos de ~150 ms depois de largar o anterior.
struct Press { int kd, ms; bool hold; uint32_t rel; uint32_t gen; };   // gen: arranque que o pediu (0 = app/CAN/série)
static volatile uint32_t arrGerViva = 0;   // geração do arranque a correr (0 = nenhum): os toques de outra deitam-se fora
static volatile int ultimoKdLargado = 0;
static volatile uint32_t largadoMs = 0;
static QueueHandle_t qPress;
static volatile uint32_t releaseSeq = 0;   // 'h0' soma 1: larga o "manter" que estava à espera desse largar
static volatile int gapMs = 200;           // pausa depois de largar (g<ms> muda)
static const int HOLD_MIN = 120;           // um "manter" largado cedo ainda conta como toque
static const int READS_OK = 4;             // toque normal: largar depois de o painel ler a tecla 4 vezes...
static const int TAP_MIN = 60, TAP_MAX = 400;   // ...mas nunca menos de 60 ms nem mais de 400 ms

static void pressTask(void *) {
  Press p;
  for (;;) {
    xQueueReceive(qPress, &p, portMAX_DELAY);
    if (p.gen && p.gen != arrGerViva) {          // toque de um arranque já cancelado ou acabado
      Serial.printf("# ARRANQUE toque KD%d deitado fora (arranque acabado)\n", p.kd);
      continue;
    }
    int ks = (p.kd - 1) / 5 + 1, ki = (p.kd - 1) % 5 + 1;
    keyReads = 0; curKD = p.kd;
    digitalWrite(PIN_KS[ks], HIGH); digitalWrite(PIN_KI[ki], HIGH);   // acende os dois LEDs: a tecla fica "carregada"
    int t = 0;
    int lim = p.ms > 0 ? p.ms : TAP_MAX;          // ms = 0: toque que dura até o painel ler a tecla READS_OK vezes
    for (; t < lim; t += 10) {
      if (p.hold && t >= HOLD_MIN && releaseSeq != p.rel) break;
      if (!p.hold && p.ms == 0 && t >= TAP_MIN && keyReads >= READS_OK) break;
      vTaskDelay(pdMS_TO_TICKS(10));
    }
    digitalWrite(PIN_KS[ks], LOW); digitalWrite(PIN_KI[ki], LOW);
    int reads = keyReads; curKD = 0;
    ultimoKdLargado = p.kd; largadoMs = millis();
    Serial.printf("# PC817 KD%d: largado ao fim de %d ms, %d leituras [%lu ms]\n", p.kd, t, reads, (unsigned long)millis());
    vTaskDelay(pdMS_TO_TICKS(gapMs));
  }
}

static bool teclasACaminho() { return curKD != 0 || (qPress && uxQueueMessagesWaiting(qPress) > 0); }

static void queuePress(int kd, int ms, bool hold, uint32_t gen = 0) {
  int ks = (kd - 1) / 5 + 1, ki = (kd - 1) % 5 + 1;
  if (kd < 1 || ks < 3 || ks > 6 || ki < 1 || ki > 4) { Serial.printf("# PC817 pedido invalido: KD%d\n", kd); return; }
  Press p = {kd, ms, hold, releaseSeq, gen};
  if (xQueueSend(qPress, &p, 0) != pdTRUE) { Serial.println("# PC817 fila cheia: toque ignorado"); return; }
  Serial.printf("# PC817 KD%d: %s %d ms (KS%d = GPIO%d, KI%d = GPIO%d) [%lu ms]\n", kd, hold ? "manter ate" : "a carregar",
                ms, ks, PIN_KS[ks], ki, PIN_KI[ki], (unsigned long)millis());
}

// Comando de tecla, igual no CAN (0x6E2) e no BLE: acao 0 = toque, 1 = manter (até largar ou 5 s), 2 = largar.
static void arranqueCancelar(const char *porque);

static void comandoTecla(int kd, int acao) {
  arranqueCancelar("comando da app ou do CAN");
  if (acao == 2) releaseSeq++;
  else if (acao == 0 || acao == 1) queuePress(kd, acao == 1 ? 5000 : 0, acao == 1);
}

// Os 8 bytes do 0x6E1 (B5, o contador, é posto por quem envia). Escritos só pela decoderTask.
static uint8_t estadoAtual[8] = {255, 255, 0, 0, 0, 0, 0, 0};
static SemaphoreHandle_t estadoMx;

static void atualizarEstado() {
  uint8_t e[8];
  clima.can6E1(e, teclasACaminho(), 0);
  xSemaphoreTake(arrMx, portMAX_DELAY);
  if (arranque.emCurso()) e[4] |= 0x20;            // B4 bit 5: arranque em curso (à espera ou a aplicar)
  xSemaphoreGive(arrMx);
  xSemaphoreTake(estadoMx, portMAX_DELAY);
  memcpy(estadoAtual, e, 8);
  xSemaphoreGive(estadoMx);
}

static void lerEstado(uint8_t e[8]) {
  xSemaphoreTake(estadoMx, portMAX_DELAY);
  memcpy(e, estadoAtual, 8);
  xSemaphoreGive(estadoMx);
}

static void mostrarEstado() {
  uint8_t e[8];
  lerEstado(e);
  Serial.printf("# ESTADO esq=%u dir=%u fan=%u leds=%03X ligado=%d repouso=%d F=%d teclas=%d | 0x6E1 %02X %02X %02X %02X %02X\n",
                clima.esq, clima.dir, clima.fan, clima.leds12, clima.ligado, clima.repouso, clima.fahr, teclasACaminho(),
                e[0], e[1], e[2], e[3], e[4]);
}

// ------------------------------------------------------------------ arranque: guardar, ler, cancelar
static BLECharacteristic *bleArranque = nullptr;

static void arranqueLog(const char *s) { Serial.printf("# ARRANQUE %s [%lu ms]\n", s, (unsigned long)millis()); }

static SemaphoreHandle_t guardarMx;         // uma gravação de cada vez (BLE e CAN correm em tarefas diferentes)

static void arranqueLer(uint8_t out[8]) {
  xSemaphoreTake(arrMx, portMAX_DELAY);
  memcpy(out, arranque.cfg.b, 8);
  xSemaphoreGive(arrMx);
}

// Normaliza, grava na memória e só depois passa a valer (RAM, BLE e CAN mostram sempre o que ficou gravado).
static void arranqueGuardar(const uint8_t b[8], const char *quem) {
  ConfigArranque c = ConfigArranque::normalizar(b);
  xSemaphoreTake(guardarMx, portMAX_DELAY);
  uint8_t atual[8];
  arranqueLer(atual);
  bool ok = true;
  if (memcmp(atual, c.b, 8)) ok = prefs.putBytes("arranque", c.b, 8) == 8;   // igual: nem toca na memória
  if (ok) {
    xSemaphoreTake(arrMx, portMAX_DELAY);
    arranque.configurar(c);
    arrGerViva = arranque.emCurso() ? arranque.geracao : 0;
    xSemaphoreGive(arrMx);
  }
  uint8_t fica[8];
  arranqueLer(fica);
  if (bleArranque) bleArranque->setValue(fica, 8);
  xSemaphoreGive(guardarMx);
  if (ok) Serial.printf("# ARRANQUE guardado (%s): %02X %02X %02X %02X %02X %02X %02X %02X\n", quem, fica[0], fica[1], fica[2],
                        fica[3], fica[4], fica[5], fica[6], fica[7]);
  else Serial.printf("# ARRANQUE ERRO a gravar (%s): fica o que estava\n", quem);
}

static void arranqueCancelar(const char *porque) {
  xSemaphoreTake(arrMx, portMAX_DELAY);
  arranque.cancelar(porque);
  arrGerViva = 0;
  xSemaphoreGive(arrMx);
}

// Uma tecla do quadro (KD 11–14, 16–19, 21–24, 26–29) que não é a que o ESP32 está a carregar, nem a que acabou de
// largar (uma leitura atrasada), lida 3 vezes seguidas: alguém carregou à mão.
static void verTeclasAMao(const uint8_t *d, int n, int idle) {
  static int seguidas = 0;
  int kd = curKD, larg = ultimoKdLargado;
  bool recente = millis() - largadoMs < 300;
  bool outra = false;
  for (int i = 11; i <= 29 && i < n && !outra; i++)
    if (i % 5 && d[i] != idle && i != kd && !(recente && i == larg)) outra = true;
  seguidas = outra ? seguidas + 1 : 0;
  if (seguidas == 3) arranqueCancelar("tecla carregada no painel");
}

static void arranqueMostrar() {
  uint8_t b[8];
  xSemaphoreTake(arrMx, portMAX_DELAY);
  memcpy(b, arranque.cfg.b, 8);
  bool emCurso = arranque.emCurso();
  xSemaphoreGive(arrMx);
  uint32_t idade = millis() - rpmMs;
  Serial.printf("# ARRANQUE %s: %02X %02X %02X %02X %02X %02X %02X %02X, %s, motor %s\n", b[0] == 1 ? "aplicar" : "nada", b[0], b[1],
                b[2], b[3], b[4], b[5], b[6], b[7], emCurso ? "em curso" : "parado",
                !rpmVisto || idade > 1000 ? "sem CAN" : rpmCan >= MaquinaArranque::RPM_LIGADO ? "a trabalhar" : "parado");
}

static char cmd[32];
static int cmdLen = 0;

// ------------------------------------------------------------------ CAN (MCP2562, rede de conforto a 100 kbit/s)
// Arranca só a ouvir (não envia nem dá ACK). 'cn' passa a normal (envia), 'cl' volta a só ouvir.
// 0x6E2 recebido = comando: B0 = KD da tecla, B1 = 0 toque, 1 manter (até largar ou 5 s), 2 largar.
// 'ct6E1,0102…' envia uma trama (só em modo normal). 'cs' mostra o estado.
// Em modo normal o firmware envia o estado do clima no 0x6E1: logo que muda (>= 200 ms depois do anterior) ou a cada 1 s.
static const uint32_t CAN_ID_CMD = 0x6E2, CAN_ID_ESTADO = 0x6E1;
static const uint32_t CAN_ID_ARRANQUE = 0x6E3, CAN_ID_ARRANQUE_RESP = 0x6E4;   // grava (DLC 8) ou pede (DLC 0)
static volatile bool canNormal = false, canUp = false;
static volatile bool canPause = false, canIdle = true, canTaskOn = false;   // mudar de modo só com a canTask parada
static volatile uint32_t canRx = 0, canTxOk = 0, canTxFail = 0, canCmd = 0;
static uint16_t canIds[96]; static uint32_t canIdCnt[96]; static int nCanIds = 0;
static SemaphoreHandle_t canMx;

static bool canStart(bool normal) {
  // A canTask não pode estar dentro do twai_receive quando o driver é desinstalado (Guru Meditation).
  canPause = true;
  for (int i = 0; canTaskOn && !canIdle && i < 50; i++) vTaskDelay(pdMS_TO_TICKS(10));
  twai_general_config_t g = TWAI_GENERAL_CONFIG_DEFAULT((gpio_num_t)PIN_CAN_TX, (gpio_num_t)PIN_CAN_RX,
                                                        normal ? TWAI_MODE_NORMAL : TWAI_MODE_LISTEN_ONLY);
  g.rx_queue_len = 64; g.tx_queue_len = 8;
  bool ok = ESP32Can.begin(TWAI_SPEED_100KBPS, PIN_CAN_TX, PIN_CAN_RX, 0xFFFF, 0xFFFF, nullptr, &g, nullptr);
  canNormal = normal && ok; canUp = ok;
  canPause = false;
  Serial.printf("# CAN %s a 100 kbit/s (TX=%d RX=%d): %s\n", normal ? "normal (envia)" : "so a ouvir", PIN_CAN_TX, PIN_CAN_RX, ok ? "ok" : "FALHOU");
  return ok;
}

static void canStatus() {
  twai_status_info_t st = {};
  twai_get_status_info(&st);
  const char *estado[] = {"parado", "a correr", "bus-off", "a recuperar"};
  Serial.printf("# CAN estado: %s, %s, rx=%lu tx_ok=%lu tx_falhou=%lu comandos=%lu, erros RX=%lu TX=%lu, perdidas=%lu, IDs=%d\n",
                canUp ? estado[st.state & 3] : "desligado", canNormal ? "normal" : "so a ouvir",
                (unsigned long)canRx, (unsigned long)canTxOk, (unsigned long)canTxFail, (unsigned long)canCmd,
                (unsigned long)st.rx_error_counter, (unsigned long)st.tx_error_counter, (unsigned long)st.rx_missed_count, nCanIds);
  xSemaphoreTake(canMx, portMAX_DELAY);
  String l = "# CAN IDs:";
  for (int i = 0; i < nCanIds; i++) { char b[24]; snprintf(b, sizeof b, " %03X:%lu", canIds[i], (unsigned long)canIdCnt[i]); l += b; }
  xSemaphoreGive(canMx);
  Serial.println(l);
}

static void canPublicaEstado() {
  static uint8_t ultimo[5]; static uint32_t ultimoMs = 0; static uint8_t contador = 0;
  if (!canNormal) return;
  uint8_t e[8];
  lerEstado(e);
  uint32_t dt = millis() - ultimoMs;
  if (!((memcmp(e, ultimo, 5) && dt >= 200) || dt >= 1000)) return;   // no máximo 5 tramas por segundo
  CanFrame f = {}; f.identifier = CAN_ID_ESTADO; f.extd = 0; f.data_length_code = 8;
  memcpy(f.data, e, 8);
  f.data[5] = ++contador;
  if (ESP32Can.writeFrame(f, 5)) canTxOk = canTxOk + 1; else canTxFail = canTxFail + 1;
  memcpy(ultimo, e, 5); ultimoMs = millis();
}

static void canTask(void *) {
  uint32_t lastSum = millis();
  canTaskOn = true;
  for (;;) {
    canIdle = false;                               // ocupada primeiro, depois vê se tem de parar (sem janela de corrida)
    if (!canUp || canPause) { canIdle = true; vTaskDelay(pdMS_TO_TICKS(10)); continue; }
    CanFrame f;
    bool got = ESP32Can.readFrame(f, 50);
    if (canPause) { canIdle = true; continue; }
    if (got) {
      canRx = canRx + 1;
      xSemaphoreTake(canMx, portMAX_DELAY);
      int i = 0;
      while (i < nCanIds && canIds[i] != f.identifier) i++;
      if (i == nCanIds && nCanIds < 96) { canIds[nCanIds] = f.identifier; canIdCnt[nCanIds] = 0; nCanIds++; }
      if (i < 96) canIdCnt[i]++;
      xSemaphoreGive(canMx);
      if (f.identifier == CAN_ID_CMD && f.data_length_code >= 1 && !f.rtr) {
        canCmd = canCmd + 1;
        int kd = f.data[0], act = f.data_length_code >= 2 ? f.data[1] : 0;
        Serial.printf("# CAN comando 6E2: KD%d acao %d\n", kd, act);
        comandoTecla(kd, act);
      }
      if (f.identifier == CAN_ID_MOTOR && f.data_length_code >= 3 && !f.rtr) {
        rpmCan = (f.data[1] | (f.data[2] << 8)) / 4;
        rpmMs = millis();
        rpmVisto = true;
      }
      if (f.identifier == CAN_ID_ARRANQUE && !f.rtr) {
        if (f.data_length_code == 8) arranqueGuardar(f.data, "CAN 6E3");
        if (canNormal) {                           // só a ouvir não se responde
          CanFrame r = {}; r.identifier = CAN_ID_ARRANQUE_RESP; r.extd = 0; r.data_length_code = 8;
          arranqueLer(r.data);
          if (ESP32Can.writeFrame(r, 5)) canTxOk = canTxOk + 1; else canTxFail = canTxFail + 1;
        }
      }
    }
    canPublicaEstado();
    canIdle = true;                                // o driver só pode ser reinstalado fora daqui (canStart)
    if (millis() - lastSum > 10000) {             // resumo a cada 10 s
      lastSum = millis();
      twai_status_info_t st = {};
      twai_get_status_info(&st);
      Serial.printf("# CAN 10s: rx=%lu IDs=%d erros RX=%lu TX=%lu %s\n", (unsigned long)canRx, nCanIds,
                    (unsigned long)st.rx_error_counter, (unsigned long)st.tx_error_counter, canNormal ? "normal" : "so a ouvir");
    }
  }
}

static void canSend(const char *arg) {          // "6E1,0102030405060708"
  if (!canNormal) { Serial.println("# CAN envio recusado: esta so a ouvir ('cn' para enviar)"); return; }
  unsigned id = 0; char hex[40] = {0};
  if (sscanf(arg, "%x,%32s", &id, hex) < 2 || id > 0x7FF) { Serial.printf("# CAN envio invalido: %s\n", arg); return; }
  CanFrame f = {}; f.identifier = id; f.extd = 0;
  int n = strlen(hex) / 2; if (n > 8) n = 8;
  for (int i = 0; i < n; i++) { unsigned b; sscanf(hex + 2 * i, "%2x", &b); f.data[i] = (uint8_t)b; }
  f.data_length_code = n;
  if (ESP32Can.writeFrame(f, 5)) canTxOk = canTxOk + 1; else canTxFail = canTxFail + 1;
}

static void handleCommand(const char *c) {
  if (c[0] == 'e' && c[1] == 0) { mostrarEstado(); return; }
  if (c[0] == 'a' && c[1] == 0) { arranqueMostrar(); return; }
  if (c[0] == 'k') { Serial.println("# INJ pelo DO removido (o GPIO13 e agora o CAN TX)"); return; }
  if (c[0] == 'c') {
    if (c[1] == 'n') canStart(true);
    else if (c[1] == 'l') canStart(false);
    else if (c[1] == 's') canStatus();
    else if (c[1] == 't') canSend(c + 2);
    return;
  }
  if (c[0] == 'h') {                       // h11[,ms]: manter KD11 até 'h0' (no máximo 5 s, ou ms até 60 s); h0: largar
    int kd = 0, ms = 5000;
    if (sscanf(c + 1, "%d,%d", &kd, &ms) < 1) return;
    if (kd == 0) { releaseSeq++; Serial.println("# PC817 a largar"); return; }
    queuePress(kd, constrain(ms, HOLD_MIN, 60000), true);
    return;
  }
  if (c[0] == 'p') {                       // p11: toque até o painel ler a tecla 4 vezes; p11,120: toque de 120 ms
    int kd = 0, ms = 0;
    if (sscanf(c + 1, "%d,%d", &kd, &ms) < 1) return;
    if (ms != 0 && (ms < 30 || ms > 1000)) { Serial.printf("# PC817 pedido invalido: %s\n", c); return; }
    queuePress(kd, ms, false);
    return;
  }
  if (c[0] == 'g') {                       // g200: pausa depois de cada toque (ms)
    int ms = 0;
    if (sscanf(c + 1, "%d", &ms) == 1 && ms >= 20 && ms <= 2000) { gapMs = ms; Serial.printf("# PC817 pausa %d ms\n", ms); }
    return;
  }
}

// ------------------------------------------------------------------ BLE: o mesmo que o CAN (docs/protocolo-ble.md)
// estado (ler e avisar) = os 8 bytes do 0x6E1; comando (escrever) = os bytes do 0x6E2, [KD, acao]. Aberto, sem PIN.
static const char *BLE_NOME = "Climatronic A4";
static const char *BLE_SERVICO = "ed530001-f1ff-4df1-8bca-b6c42a874431";
static const char *BLE_ESTADO = "ed530002-f1ff-4df1-8bca-b6c42a874431";
static const char *BLE_COMANDO = "ed530003-f1ff-4df1-8bca-b6c42a874431";
static const char *BLE_ARRANQUE = "ed530004-f1ff-4df1-8bca-b6c42a874431";
static BLECharacteristic *bleEstado = nullptr;
static volatile bool bleLigado = false;

class BleServidor : public BLEServerCallbacks {
  void onConnect(BLEServer *) override { bleLigado = true; Serial.println("# BLE ligado"); }
  void onDisconnect(BLEServer *srv) override {
    bleLigado = false;
    releaseSeq++;                                  // o telemóvel foi-se: larga um "manter" que esteja a decorrer
    Serial.println("# BLE desligado");
    srv->startAdvertising();
  }
};

class BleComando : public BLECharacteristicCallbacks {
  void onWrite(BLECharacteristic *c) override {
    String v = c->getValue();
    if (v.length() < 1) return;
    int kd = (uint8_t)v[0], acao = v.length() >= 2 ? (uint8_t)v[1] : 0;
    Serial.printf("# BLE comando: KD%d acao %d\n", kd, acao);
    comandoTecla(kd, acao);
  }
};

class BleArranque : public BLECharacteristicCallbacks {
  void onWrite(BLECharacteristic *c) override {
    String v = c->getValue();
    if (v.length() != 8) {
      Serial.printf("# BLE arranque: %u bytes ignorados (tem de ter 8)\n", (unsigned)v.length());
      uint8_t fica[8];
      arranqueLer(fica);
      c->setValue(fica, 8);                        // a biblioteca já pôs os bytes errados: repõe o gravado
      return;
    }
    arranqueGuardar((const uint8_t *)v.c_str(), "BLE");
  }
};

static void bleInicio() {
  BLEDevice::init(BLE_NOME);
  BLEServer *srv = BLEDevice::createServer();
  srv->setCallbacks(new BleServidor());
  BLEService *svc = srv->createService(BLE_SERVICO);
  bleEstado = svc->createCharacteristic(BLE_ESTADO, BLECharacteristic::PROPERTY_READ | BLECharacteristic::PROPERTY_NOTIFY);
  bleEstado->addDescriptor(new BLE2902());
  uint8_t e[8];
  lerEstado(e);
  bleEstado->setValue(e, 8);
  BLECharacteristic *cmd = svc->createCharacteristic(BLE_COMANDO, BLECharacteristic::PROPERTY_WRITE | BLECharacteristic::PROPERTY_WRITE_NR);
  cmd->setCallbacks(new BleComando());
  bleArranque = svc->createCharacteristic(BLE_ARRANQUE, BLECharacteristic::PROPERTY_READ | BLECharacteristic::PROPERTY_WRITE);
  uint8_t a[8];
  arranqueLer(a);
  bleArranque->setValue(a, 8);
  bleArranque->setCallbacks(new BleArranque());
  svc->start();
  BLEAdvertising *adv = BLEDevice::getAdvertising();
  adv->addServiceUUID(BLE_SERVICO);
  adv->setScanResponse(true);                      // o nome não cabe com o UUID de 128 bits: vai na resposta
  BLEDevice::startAdvertising();
  Serial.printf("# BLE a anunciar '%s', heap livre %lu bytes\n", BLE_NOME, (unsigned long)ESP.getFreeHeap());
  arranqueMostrar();
}

// Avisa o telemóvel quando B0–B4 mudam, no máximo a cada 50 ms. B5 conta os avisos.
static void bleAvisaEstado() {
  static uint8_t ultimo[5] = {0xFF, 0xFF, 0xFF, 0xFF, 0xFF}; static uint32_t ultimoMs = 0; static uint8_t contador = 0;
  if (!bleEstado) return;
  uint8_t e[8];
  lerEstado(e);
  if (!memcmp(e, ultimo, 5) || millis() - ultimoMs < 50) return;
  e[5] = ++contador;
  bleEstado->setValue(e, 8);
  if (bleLigado) bleEstado->notify();
  memcpy(ultimo, e, 5); ultimoMs = millis();
}

static void samplerTask(void *);

static void decoderTask(void *) {
  // A série é iniciada aqui (núcleo 0) para a interrupção da UART ficar fora do núcleo que amostra.
  Serial.setTxBufferSize(8192);
  Serial.setTxBufferSize(8192);            // a escuta não fica parada à espera da série
  Serial.begin(921600);
  vTaskDelay(pdMS_TO_TICKS(300));
  Serial.println();
  Serial.println("# ccb_sniffer v11 - escuta do painel, estado do clima, teclas pelos PC817, CAN (MCP2562) e arranque ao ligar o motor");
  Serial.println("# DATA=25 CLK=26 CE=27 DO=32 STR=33 CAN TX=13 RX=34 | 'r' RAW, 's' contadores, 'e' estado, 'a' arranque, 'p11' tecla KD11, 'h11' mantem, 'h0' larga, 'cs' CAN estado, 'cn' CAN envia, 'cl' CAN so ouve, 'ct6E1,..' envia trama");
  uint8_t s0 = sample();
  Serial.printf("# estado agora: DATA=%d CLK=%d CE=%d DO=%d STR=%d\n", s0 & 1, (s0 >> 1) & 1, (s0 >> 2) & 1, (s0 >> 3) & 1, (s0 >> 4) & 1);
  // O BLE e o CAN arrancam aqui (núcleo 0) e antes da amostragem: a samplerTask ocupa o núcleo 1 a 100 % e desliga as
  // interrupções desse núcleo até 60 ms; o Bluetooth está fixo no núcleo 0 (sdkconfig).
  bleInicio();
  canStart(false);                               // começa só a ouvir
  xTaskCreatePinnedToCore(canTask, "can", 4096, nullptr, 1, nullptr, 0);
  xTaskCreatePinnedToCore(samplerTask, "smp", 4096, nullptr, configMAX_PRIORITIES - 1, nullptr, 1);
  for (;;) {
    while (Serial.available()) {
      int c = Serial.read();
      if (cmdLen == 0 && c == 'r') { rawOn = !rawOn; Serial.printf("# RAW %s\n", rawOn ? "ligado" : "desligado"); continue; }
      if (cmdLen == 0 && c == 's') {
        Serial.printf("# visor=%ld teclas=%ld outros=%ld leds=%ld pedidos=%ld blocos_perdidos=%lu\n",
                      dec.frames42, dec.frames43, dec.framesOther, dec.hefWrites, dec.doReq, (unsigned long)lostBursts);
        continue;
      }
      if (c == '\n' || c == '\r') { if (cmdLen) { cmd[cmdLen] = 0; handleCommand(cmd); cmdLen = 0; } continue; }
      if (cmdLen < (int)sizeof cmd - 1) cmd[cmdLen++] = (char)c;
    }
    xSemaphoreTake(arrMx, portMAX_DELAY);
    uint32_t agora = millis();
    int rpm = rpmVisto && agora - rpmMs < 1000 ? rpmCan : -1;   // sem CAN recente: −1 (o arranque não dispara)
    int kdArr = arranque.passo(clima, agora, !teclasACaminho(), rpm);
    arrGerViva = arranque.emCurso() ? arranque.geracao : 0;
    if (kdArr) queuePress(kdArr, 0, false, arranque.geracao);
    xSemaphoreGive(arrMx);
    atualizarEstado();                       // também sem blocos: o bit "teclas a caminho" muda sem o bus mexer
    bleAvisaEstado();
    int idx;
    if (xQueueReceive(qFull, &idx, pdMS_TO_TICKS(200)) != pdTRUE) continue;
    Burst &B = bufs[idx];
    dec.beginBurst(B.ms);
    for (int i = 0; i < B.n; i++) dec.feed(B.t[i], B.v[i]);
    if (B.n > 1) dec.endBurst(B.n, B.t[B.n - 1] - B.t[0], B.full, B.cut, B.iters, lostBursts);
    if (B.inj == 1) Serial.printf("# INJ KD%d: o MCU leu as teclas (ver a linha TECLAS acima)\n", B.injKD);
    if (B.inj == 2) Serial.printf("# INJ KD%d: o MCU nao leu as teclas em 60 ms\n", B.injKD);
    if (B.inj == 3) Serial.printf("# INJ KD%d: cancelado (tecla fisica carregada ou bus ocupado)\n", B.injKD);
    if (rawOn) printRaw(B);
    xQueueSend(qFree, &idx, portMAX_DELAY);
  }
}

void setup() {
  // GPIO13 (CAN TX) fica como está até o driver CAN o configurar: o pull-up do TXD do MCP2562 mantém-no recessivo.
  pinMode(PIN_DATA, INPUT); pinMode(PIN_CLK, INPUT); pinMode(PIN_CE, INPUT);
  pinMode(PIN_DO, INPUT); pinMode(PIN_STR, INPUT);
  for (int i = 3; i <= 6; i++) { pinMode(PIN_KS[i], OUTPUT); digitalWrite(PIN_KS[i], LOW); }   // PC817 apagados
  for (int i = 1; i <= 4; i++) { pinMode(PIN_KI[i], OUTPUT); digitalWrite(PIN_KI[i], LOW); }
  qPress = xQueueCreate(16, sizeof(Press));
  qFull = xQueueCreate(2, sizeof(int));
  qFree = xQueueCreate(2, sizeof(int));
  for (int i = 0; i < 2; i++) xQueueSend(qFree, &i, 0);
  canMx = xSemaphoreCreateMutex();
  estadoMx = xSemaphoreCreateMutex();
  arrMx = xSemaphoreCreateMutex();
  guardarMx = xSemaphoreCreateMutex();
  arranque.log = arranqueLog;
  prefs.begin("clima", false);
  uint8_t a[8];
  if (prefs.getBytesLength("arranque") == 8 && prefs.getBytes("arranque", a, 8) == 8) {
    arranque.configurar(ConfigArranque::normalizar(a));
  }
  disableCore1WDT();
  xTaskCreatePinnedToCore(decoderTask, "dec", 8192, nullptr, 2, nullptr, 0);
  xTaskCreatePinnedToCore(pressTask, "prs", 3072, nullptr, 1, nullptr, 0);
}

void loop() { vTaskDelay(portMAX_DELAY); }
