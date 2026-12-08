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
// Configuração ao ligar o motor (arranque.h) e automações com a CAN de conforto (automacoes.h).
#include "arranque.h"
#include "automacoes.h"
#include "fecho.h"
#include "comando.h"
#include "can_driver.h"
static MaquinaArranque arranque;
static GestorAutomacoes autom(arranque);   // corre o arranque e as automações; mexe-se só com o arrMx
static SemaphoreHandle_t arrMx;
static Preferences prefs;
// Sinais da CAN de conforto (rotações, água, temperaturas, velocidade, portas e vidros): escritos pela canTask e lidos
// por cópia, com o carroMx.
static SinaisCarro sinais;
static SemaphoreHandle_t carroMx;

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
struct Press { int kd, ms; bool hold; uint32_t rel; uint32_t gen; };   // gen: arranque/automação que o pediu (0 = app/CAN/série)
static volatile uint32_t arrGerViva = 0;   // geração do alvo automático a correr (0 = nenhum): os toques de outra deitam-se fora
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
      Serial.printf("# AUTO toque KD%d deitado fora (arranque ou automação acabado)\n", p.kd);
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
// [0, 3] tranca e [0, 4] destranca as portas (fecho central, 0x291), só com o bit 5 das automações ligado: não são
// teclas do painel, não cancelam nada. Um comando inválido (comando.h) é ignorado e também não cancela nada.
static void arranqueCancelar(const char *porque, int kd = 0);
static void pedirFecho(bool trancar);

static void comandoTecla(int kd, int acao) {
  xSemaphoreTake(arrMx, portMAX_DELAY);
  bool fecho = autom.cfg.liga(ConfigAutomacoes::FECHO);
  xSemaphoreGive(arrMx);
  Comando c = classificarComando(kd, acao, fecho);
  switch (c) {
    case Comando::INVALIDO:
      Serial.printf("# comando ignorado (invalido): KD%d acao %d\n", kd, acao);
      return;
    case Comando::FECHO_DESLIGADO:
      Serial.printf("# FECHO recusado: desligado nas definições (%s) [%lu ms]\n", acao == 3 ? "trancar" : "destrancar",
                    (unsigned long)millis());
      return;
    case Comando::TRANCAR: case Comando::DESTRANCAR:
      pedirFecho(c == Comando::TRANCAR);
      return;
    case Comando::TOQUE: case Comando::MANTER: case Comando::LARGAR:
      break;
  }
  arranqueCancelar("comando da app ou do CAN", c == Comando::LARGAR ? 0 : kd);
  if (c == Comando::LARGAR) releaseSeq++;
  else queuePress(kd, c == Comando::MANTER ? 5000 : 0, c == Comando::MANTER);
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

static void lerSinais(SinaisCarro &s) {
  xSemaphoreTake(carroMx, portMAX_DELAY);
  s = sinais;
  xSemaphoreGive(carroMx);
}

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
    arrGerViva = autom.geracaoViva();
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

// Pára o arranque e todas as automações até o motor ser desligado e ligado outra vez. kd = a tecla (12 = ECON), ou 0.
// A geração viva continua a ser a do gestor: a reposição do ECON depois de uma tecla à mão não pára.
static void arranqueCancelar(const char *porque, int kd) {
  xSemaphoreTake(arrMx, portMAX_DELAY);
  autom.cancelar(porque, kd);
  arrGerViva = autom.geracaoViva();
  xSemaphoreGive(arrMx);
}

// Uma tecla do quadro (KD 11–14, 16–19, 21–24, 26–29) que não é a que o ESP32 está a carregar, nem a que acabou de
// largar (uma leitura atrasada), lida 3 vezes seguidas: alguém carregou à mão.
static void verTeclasAMao(const uint8_t *d, int n, int idle) {
  static int seguidas = 0;
  int kd = curKD, larg = ultimoKdLargado;
  bool recente = millis() - largadoMs < 300;
  int outra = 0;                                  // a tecla carregada à mão (0 = nenhuma)
  for (int i = 11; i <= 29 && i < n && !outra; i++)
    if (i % 5 && d[i] != idle && i != kd && !(recente && i == larg)) outra = i;
  seguidas = outra ? seguidas + 1 : 0;
  if (seguidas == 3) arranqueCancelar("tecla carregada no painel", outra);
}

static void arranqueMostrar() {
  uint8_t b[8];
  xSemaphoreTake(arrMx, portMAX_DELAY);
  memcpy(b, arranque.cfg.b, 8);
  bool emCurso = arranque.emCurso();
  xSemaphoreGive(arrMx);
  SinaisCarro s;
  lerSinais(s);
  int rpm = s.rpm(millis());
  Serial.printf("# ARRANQUE %s: %02X %02X %02X %02X %02X %02X %02X %02X, %s, motor %s\n", b[0] == 1 ? "aplicar" : "nada", b[0], b[1],
                b[2], b[3], b[4], b[5], b[6], b[7], emCurso ? "em curso" : "parado",
                rpm < 0 ? "sem CAN" : rpm >= MaquinaArranque::RPM_LIGADO ? "a trabalhar" : "parado");
}

// ------------------------------------------------------------------ automações e favoritos frio/quente: guardar e ler
// Três blocos de 8 bytes na memória, gravados como o arranque (normalizar, gravar, só depois passar a valer).
enum { OITO_AUTOM, OITO_FRIO, OITO_QUENTE };
static const char *OITO_CHAVE[3] = {"automacoes", "arrFrio", "arrQuente"};
static const char *OITO_NOME[3] = {"automações", "favorito frio", "favorito quente"};
static BLECharacteristic *bleOito[3] = {nullptr, nullptr, nullptr};

static uint8_t *oitoBytes(int q) { return q == OITO_AUTOM ? autom.cfg.b : q == OITO_FRIO ? autom.frio.b : autom.quente.b; }

static void oitoLer(int q, uint8_t out[8]) {
  xSemaphoreTake(arrMx, portMAX_DELAY);
  memcpy(out, oitoBytes(q), 8);
  xSemaphoreGive(arrMx);
}

static void oitoGuardar(int q, const uint8_t in[8], const char *quem) {
  uint8_t c[8];
  if (q == OITO_AUTOM) memcpy(c, ConfigAutomacoes::normalizar(in).b, 8);
  else memcpy(c, ConfigArranque::normalizar(in).b, 8);
  xSemaphoreTake(guardarMx, portMAX_DELAY);
  uint8_t atual[8];
  oitoLer(q, atual);
  bool ok = true;
  if (memcmp(atual, c, 8)) ok = prefs.putBytes(OITO_CHAVE[q], c, 8) == 8;   // igual: nem toca na memória
  if (ok) {
    xSemaphoreTake(arrMx, portMAX_DELAY);
    memcpy(oitoBytes(q), c, 8);
    xSemaphoreGive(arrMx);
  }
  uint8_t fica[8];
  oitoLer(q, fica);
  if (bleOito[q]) bleOito[q]->setValue(fica, 8);
  xSemaphoreGive(guardarMx);
  if (ok) Serial.printf("# AUTO %s guardado (%s): %02X %02X %02X %02X %02X %02X %02X %02X\n", OITO_NOME[q], quem, fica[0], fica[1],
                        fica[2], fica[3], fica[4], fica[5], fica[6], fica[7]);
  else Serial.printf("# AUTO ERRO a gravar %s (%s): fica o que estava\n", OITO_NOME[q], quem);
}

static void autoLog(const char *s) { Serial.printf("# AUTO %s [%lu ms]\n", s, (unsigned long)millis()); }
static void autoAplLog(const char *s) { Serial.printf("# AUTO teclas: %s [%lu ms]\n", s, (unsigned long)millis()); }

// Uma temperatura em bruto (× 0,5 − 50 °C) ou "sem dados".
static const char *grausTxt(char *b, size_t n, bool ok, uint8_t raw) {
  if (ok) snprintf(b, n, "%.1f C", raw * 0.5f - 50); else snprintf(b, n, "sem dados");
  return b;
}

// Comando 'u': a configuração, o que está a correr e os sinais da CAN (com os bytes das portas, para confirmar).
static void automacoesMostrar() {
  uint8_t a[8], fr[8], qu[8];
  oitoLer(OITO_AUTOM, a); oitoLer(OITO_FRIO, fr); oitoLer(OITO_QUENTE, qu);
  xSemaphoreTake(arrMx, portMAX_DELAY);
  int fase = autom.fase; bool bloq = autom.bloqueado, motor = autom.motorLigado; uint8_t corre = autom.aCorrer();
  int pausas = autom.pausas; bool marca = autom.marca, retomar = autom.retomar;
  xSemaphoreGive(arrMx);
  Serial.printf("# AUTO config %02X %02X %02X %02X %02X %02X %02X %02X: aquecimento %s (agua %u C), desembaciador %s (< %d C, %u min), "
                "compressor %s (%u s), favorito %s (frio < %d C, quente > %d C), arejar %s (> %d C), fecho pela app %s\n",
                a[0], a[1], a[2], a[3], a[4], a[5], a[6], a[7], a[0] & 1 ? "sim" : "nao", a[1], a[0] & 2 ? "sim" : "nao", a[2] - 50,
                a[3], a[0] & 4 ? "sim" : "nao", a[4], a[0] & 8 ? "sim" : "nao", a[5] - 50, a[6] - 50, a[0] & 16 ? "sim" : "nao",
                a[7] - 50, a[0] & 32 ? "sim" : "nao");
  Serial.printf("# AUTO favoritos: frio %02X %02X %02X %02X %02X %02X %02X %02X, quente %02X %02X %02X %02X %02X %02X %02X %02X\n",
                fr[0], fr[1], fr[2], fr[3], fr[4], fr[5], fr[6], fr[7], qu[0], qu[1], qu[2], qu[3], qu[4], qu[5], qu[6], qu[7]);
  static const char *FASES[] = {"a espera do motor", "a arejar", "arranque", "depois do arranque"};
  Serial.printf("# AUTO estado: %s%s, motor %s, a correr %02X (0 arranque, 1 aquecimento, 2 desembaciador, 3 compressor, 4 arejar)\n",
                FASES[fase & 3], bloq ? ", PARADO por tecla/comando ate desligar o motor" : "", motor ? "a trabalhar" : "parado/sem CAN",
                corre);
  Serial.printf("# AUTO compressor: %d pausa(s) neste arranque, marca do ECON (NVS) %s%s\n", pausas, marca ? "sim" : "nao",
                retomar ? ", a repor o ECON" : "");
  SinaisCarro s;
  lerSinais(s);
  uint32_t t = millis();
  char e[24], i[24];
  Serial.printf("# AUTO sinais: CAN %s, rpm %d, exterior %s, interior %s, bancos %02X, velocidade %s, agua ",
                s.haCan(t) ? "sim" : "nao", s.rpm(t), grausTxt(e, sizeof e, s.temExt(t), s.ext),
                grausTxt(i, sizeof i, s.temInt(t), s.inte), s.bancos, s.temVel(t) ? String(s.vel / 100.0f, 1).c_str() : "sem dados");
  if (s.temAgua(t)) Serial.printf("%.1f C (B3=%u, x0,75-48: escala A CONFIRMAR no ponteiro)\n", s.agua * 0.75f - 48, s.agua);
  else Serial.println("sem dados");
  static const char *PORTAS[4] = {"condutor", "pendura", "tras esq.", "tras dir."};
  for (int k = 0; k < 4; k++) {
    if (!SinaisCarro::fresco(s.portaMs[k], t, SinaisCarro::FRESCO_MS)) {
      Serial.printf("# AUTO porta %03lX (%s): sem dados\n", (unsigned long)SinaisCarro::ID_PORTA[k], PORTAS[k]);
      continue;
    }
    Serial.printf("# AUTO porta %03lX (%s): B0=%02X B2=%u (%.1f %%) B3=%02X -> porta %s, %s, vidro %s (A CONFIRMAR: aberta = "
                  "B0 bit 0, trancada = B0 bit 1; vidro aberto com B2 > %u, fechado com B2 <= %u, entre os dois fica)\n",
                  (unsigned long)SinaisCarro::ID_PORTA[k], PORTAS[k], s.porta[k][0], s.porta[k][1], s.porta[k][1] * 0.5f,
                  s.porta[k][2], s.porta[k][0] & 1 ? "aberta" : "fechada", s.porta[k][0] & 2 ? "trancada" : "destrancada",
                  s.vidro[k] ? "aberto" : "fechado", SinaisCarro::VIDRO_ABRE, SinaisCarro::VIDRO_FECHA);
  }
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
static const uint32_t CAN_ID_AUTOM = 0x6E5, CAN_ID_AUTOM_RESP = 0x6E6;         // automações: o mesmo esquema
static volatile bool canNormal = false, canUp = false;
static volatile bool canPause = false, canIdle = true, canTaskOn = false;   // mudar de modo só com a canTask parada
static volatile bool canSoFecho = false;   // normal só para o fecho central: não publica o 0x6E1 nem responde
static volatile bool canQuerNormal = false;   // o modo pedido ('cn'/'cl'): é o que se repõe depois de um bus-off
static SemaphoreHandle_t canModoMx;        // uma mudança de modo de cada vez ('cn'/'cl', o fecho e a retoma)
static volatile uint32_t canRx = 0, canTxOk = 0, canTxFail = 0, canCmd = 0;
static volatile uint32_t canBusOff = 0, canReinstOk = 0, canReinstFalhou = 0;   // para o 'cs'
static RetomaCan canRetoma;                // só a canTask lhe mexe
static uint16_t canIds[96]; static uint32_t canIdCnt[96]; static int nCanIds = 0;
static SemaphoreHandle_t canMx;

// As funções twai_* para o can_driver.h (sem o begin()/end() da biblioteca, que ficam presos depois de um bus-off).
struct TwaiEsp32 {
  bool estado(uint8_t &e) const {
    twai_status_info_t st = {};
    if (twai_get_status_info(&st) != ESP_OK) return false;
    e = (uint8_t)st.state;
    return true;
  }
  bool parar() { return twai_stop() == ESP_OK; }
  bool desinstalar() { return twai_driver_uninstall() == ESP_OK; }
  bool instalar(bool normal) {
    twai_general_config_t g = TWAI_GENERAL_CONFIG_DEFAULT((gpio_num_t)PIN_CAN_TX, (gpio_num_t)PIN_CAN_RX,
                                                          normal ? TWAI_MODE_NORMAL : TWAI_MODE_LISTEN_ONLY);
    g.rx_queue_len = 64; g.tx_queue_len = 8;
    twai_timing_config_t t = TWAI_TIMING_CONFIG_100KBITS();
    twai_filter_config_t f = TWAI_FILTER_CONFIG_ACCEPT_ALL();
    return twai_driver_install(&g, &t, &f) == ESP_OK;
  }
  bool comecar() { return twai_start() == ESP_OK; }
  void esperar(uint32_t ms) { vTaskDelay(pdMS_TO_TICKS(ms)); }
};

// Sem o canModoMx (quem chama tem-no). Reinstala o driver a partir de qualquer estado (também de um bus-off).
static bool canMudarModo(bool normal) {
  // A canTask não pode estar dentro do twai_receive quando o driver é desinstalado (Guru Meditation).
  canPause = true;
  for (int i = 0; canTaskOn && !canIdle && i < 50; i++) vTaskDelay(pdMS_TO_TICKS(10));
  TwaiEsp32 d;
  int antes = CAN_SEM_DRIVER;
  bool ok = canReinstalar(d, normal, antes);
  canNormal = normal && ok; canUp = ok;
  if (antes == CAN_BUS_OFF) canBusOff = canBusOff + 1;
  if (ok) canReinstOk = canReinstOk + 1; else canReinstFalhou = canReinstFalhou + 1;
  canPause = false;
  static const char *ESTADO[] = {"parado", "a correr", "BUS-OFF", "a recuperar"};
  Serial.printf("# CAN %s a 100 kbit/s (TX=%d RX=%d): %s (antes: %s)%s\n", normal ? "normal (envia)" : "so a ouvir", PIN_CAN_TX,
                PIN_CAN_RX, ok ? "ok" : "FALHOU", antes == CAN_SEM_DRIVER ? "sem driver" : ESTADO[antes & 3],
                ok ? "" : ": tenta outra vez daqui a uns segundos");
  return ok;
}

static bool canStart(bool normal) {
  xSemaphoreTake(canModoMx, portMAX_DELAY);
  canQuerNormal = normal;
  bool ok = canMudarModo(normal);
  xSemaphoreGive(canModoMx);
  return ok;
}

// Na canTask, fora do twai_receive: sem driver, em bus-off ou parado, reinstala no modo pedido (nunca passa a normal
// sozinho), no máximo a cada RetomaCan::ESPERA_MS. Com o fecho a meio (canModoMx ocupado) fica para a próxima.
static void canVigiar() {
  uint8_t e = 0;
  int estado = canUp && TwaiEsp32().estado(e) ? e : CAN_SEM_DRIVER;
  uint32_t ms = millis();
  if (!canRetoma.precisa(estado, ms)) return;
  if (xSemaphoreTake(canModoMx, 0) != pdTRUE) return;
  canRetoma.tentou(ms);
  Serial.printf("# CAN %s: a reinstalar o driver\n", estado == CAN_BUS_OFF ? "BUS-OFF" : estado == CAN_SEM_DRIVER ? "sem driver" : "parado");
  canMudarModo(canQuerNormal);
  xSemaphoreGive(canModoMx);
}

static void canStatus() {
  twai_status_info_t st = {};
  twai_get_status_info(&st);
  const char *estado[] = {"parado", "a correr", "bus-off", "a recuperar"};
  Serial.printf("# CAN estado: %s, %s, rx=%lu tx_ok=%lu tx_falhou=%lu comandos=%lu, erros RX=%lu TX=%lu, perdidas=%lu, IDs=%d, "
                "bus-off=%lu, reinstalado=%lu (falhou %lu)\n",
                canUp ? estado[st.state & 3] : "desligado", canNormal ? "normal" : "so a ouvir",
                (unsigned long)canRx, (unsigned long)canTxOk, (unsigned long)canTxFail, (unsigned long)canCmd,
                (unsigned long)st.rx_error_counter, (unsigned long)st.tx_error_counter, (unsigned long)st.rx_missed_count, nCanIds,
                (unsigned long)canBusOff, (unsigned long)canReinstOk, (unsigned long)canReinstFalhou);
  xSemaphoreTake(canMx, portMAX_DELAY);
  String l = "# CAN IDs:";
  for (int i = 0; i < nCanIds; i++) { char b[24]; snprintf(b, sizeof b, " %03X:%lu", canIds[i], (unsigned long)canIdCnt[i]); l += b; }
  xSemaphoreGive(canMx);
  Serial.println(l);
}

static void canPublicaEstado() {
  static uint8_t ultimo[5]; static uint32_t ultimoMs = 0; static uint8_t contador = 0;
  if (!canNormal || canSoFecho) return;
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
  uint32_t lastSum = millis(), lastVer = 0;
  canTaskOn = true;
  for (;;) {
    if (millis() - lastVer >= 500) {               // bus-off ou sem driver: reinstala (canIdle já está a true aqui)
      lastVer = millis();
      canVigiar();
    }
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
      if (!f.rtr) {                                // sinais do carro (automacoes.h), só leitura
        xSemaphoreTake(carroMx, portMAX_DELAY);
        sinais.trama(f.identifier, f.data, f.data_length_code, millis());
        xSemaphoreGive(carroMx);
      }
      if (f.identifier == CAN_ID_ARRANQUE && !f.rtr) {
        if (f.data_length_code == 8) arranqueGuardar(f.data, "CAN 6E3");
        if (canNormal && !canSoFecho) {            // só a ouvir não se responde
          CanFrame r = {}; r.identifier = CAN_ID_ARRANQUE_RESP; r.extd = 0; r.data_length_code = 8;
          arranqueLer(r.data);
          if (ESP32Can.writeFrame(r, 5)) canTxOk = canTxOk + 1; else canTxFail = canTxFail + 1;
        }
      }
      if (f.identifier == CAN_ID_AUTOM && !f.rtr) {
        if (f.data_length_code == 8) oitoGuardar(OITO_AUTOM, f.data, "CAN 6E5");
        if (canNormal && !canSoFecho) {            // só a ouvir não se responde
          CanFrame r = {}; r.identifier = CAN_ID_AUTOM_RESP; r.extd = 0; r.data_length_code = 8;
          oitoLer(OITO_AUTOM, r.data);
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

// ------------------------------------------------------------------ fecho central (0x291): trancar e destrancar
// Pedido pelo comando [0, 3] / [0, 4] (BLE ed530003 ou CAN 0x6E2). Um de cada vez: o mais recente substitui o que
// estiver a meio. O CAN passa a normal só durante a rajada e volta ao modo em que estava.
static QueueHandle_t qFecho;                     // um lugar: o pedido mais recente (xQueueOverwrite)

static void pedirFecho(bool trancar) {
  uint8_t v = trancar;
  xQueueOverwrite(qFecho, &v);
  Serial.printf("# FECHO pedido: %s [%lu ms]\n", trancar ? "trancar" : "destrancar", (unsigned long)millis());
}

static void fechoTask(void *) {
  SequenciaFecho seq;
  for (;;) {
    uint8_t pedido;
    xQueueReceive(qFecho, &pedido, portMAX_DELAY);
    xSemaphoreTake(canModoMx, portMAX_DELAY);
    bool eraNormal = canNormal;
    if (!eraNormal) {
      canSoFecho = true;
      if (!canMudarModo(true)) {
        Serial.printf("# FECHO %s: ERRO, o CAN nao passou a normal: 0 tramas enviadas\n", pedido ? "trancar" : "destrancar");
        canMudarModo(false);
        canSoFecho = false;
        xSemaphoreGive(canModoMx);
        continue;
      }
    }
    twai_status_info_t st0 = {};
    twai_get_status_info(&st0);
    seq.pedir(pedido);
    int ok = 0, recusadas = 0;
    while (seq.ativa) {
      uint8_t novo;
      if (xQueueReceive(qFecho, &novo, pdMS_TO_TICKS(seq.falta(millis()))) == pdTRUE) {
        int antes = seq.pedir(novo);
        Serial.printf("# FECHO %s: substituido por %s ao fim de %d tramas\n", pedido ? "trancar" : "destrancar",
                      novo ? "trancar" : "destrancar", antes);
        pedido = novo; ok = recusadas = 0;
        continue;
      }
      uint8_t d[4];
      if (!seq.proxima(millis(), d)) continue;
      CanFrame f = {}; f.identifier = SequenciaFecho::ID; f.extd = 0; f.data_length_code = 4;
      memcpy(f.data, d, 4);
      if (ESP32Can.writeFrame(f, 5)) { ok++; canTxOk = canTxOk + 1; } else { recusadas++; canTxFail = canTxFail + 1; }
    }
    // writeFrame só põe na fila: espera que saia tudo antes de mudar de modo (no máximo 200 ms).
    twai_status_info_t st = {};
    for (int i = 0; i < 20 && twai_get_status_info(&st) == ESP_OK && st.msgs_to_tx > 0; i++) vTaskDelay(pdMS_TO_TICKS(10));
    twai_get_status_info(&st);
    unsigned long falhadas = st.tx_failed_count - st0.tx_failed_count;
    if (!eraNormal) { canMudarModo(false); canSoFecho = false; }
    xSemaphoreGive(canModoMx);
    Serial.printf("# FECHO %s: %d tramas enviadas", pedido ? "trancar" : "destrancar", ok);
    if (recusadas || falhadas || st.msgs_to_tx)
      Serial.printf(" (ERROS: %d recusadas, %lu falhadas no bus, %lu por sair)", recusadas, falhadas, (unsigned long)st.msgs_to_tx);
    Serial.printf(" [%lu ms]\n", (unsigned long)millis());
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
  if (c[0] == 'u' && c[1] == 0) { automacoesMostrar(); return; }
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
    arranqueCancelar("comando da serie", kd);   // como os comandos da app e do CAN
    if (kd == 0) { releaseSeq++; Serial.println("# PC817 a largar"); return; }
    queuePress(kd, constrain(ms, HOLD_MIN, 60000), true);
    return;
  }
  if (c[0] == 'p') {                       // p11: toque até o painel ler a tecla 4 vezes; p11,120: toque de 120 ms
    int kd = 0, ms = 0;
    if (sscanf(c + 1, "%d,%d", &kd, &ms) < 1) return;
    if (ms != 0 && (ms < 30 || ms > 1000)) { Serial.printf("# PC817 pedido invalido: %s\n", c); return; }
    arranqueCancelar("comando da serie", kd);   // como os comandos da app e do CAN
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
static const char *BLE_CARRO = "ed530005-f1ff-4df1-8bca-b6c42a874431";
static const char *BLE_OITO[3] = {"ed530006-f1ff-4df1-8bca-b6c42a874431",    // automações
                                  "ed530007-f1ff-4df1-8bca-b6c42a874431",    // favorito frio
                                  "ed530008-f1ff-4df1-8bca-b6c42a874431"};   // favorito quente
static BLECharacteristic *bleEstado = nullptr, *bleCarro = nullptr;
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

// Automações (ed530006) e favoritos frio/quente (ed530007/8): 8 bytes, como o arranque.
class BleOito : public BLECharacteristicCallbacks {
 public:
  explicit BleOito(int q) : qual(q) {}
  void onWrite(BLECharacteristic *c) override {
    String v = c->getValue();
    if (v.length() != 8) {
      Serial.printf("# BLE %s: %u bytes ignorados (tem de ter 8)\n", OITO_NOME[qual], (unsigned)v.length());
      uint8_t fica[8];
      oitoLer(qual, fica);
      c->setValue(fica, 8);                        // repõe o gravado
      return;
    }
    oitoGuardar(qual, (const uint8_t *)v.c_str(), "BLE");
  }

 private:
  int qual;
};

static void bleInicio() {
  BLEDevice::init(BLE_NOME);
  BLEServer *srv = BLEDevice::createServer();
  srv->setCallbacks(new BleServidor());
  // 30 handles: o serviço, 7 características (2 com aviso e o seu descritor). Os 15 por omissão já não chegavam.
  BLEService *svc = srv->createService(BLEUUID(BLE_SERVICO), 30);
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
  bleCarro = svc->createCharacteristic(BLE_CARRO, BLECharacteristic::PROPERTY_READ | BLECharacteristic::PROPERTY_NOTIFY);
  bleCarro->addDescriptor(new BLE2902());
  uint8_t sem[8] = {255, 255, 255, 255, 255, 0, 0, 0};
  bleCarro->setValue(sem, 8);
  for (int q = 0; q < 3; q++) {
    bleOito[q] = svc->createCharacteristic(BLE_OITO[q], BLECharacteristic::PROPERTY_READ | BLECharacteristic::PROPERTY_WRITE);
    uint8_t b[8];
    oitoLer(q, b);
    bleOito[q]->setValue(b, 8);
    bleOito[q]->setCallbacks(new BleOito(q));
  }
  svc->start();
  BLEAdvertising *adv = BLEDevice::getAdvertising();
  adv->addServiceUUID(BLE_SERVICO);
  adv->setScanResponse(true);                      // o nome não cabe com o UUID de 128 bits: vai na resposta
  BLEDevice::startAdvertising();
  Serial.printf("# BLE a anunciar '%s', heap livre %lu bytes\n", BLE_NOME, (unsigned long)ESP.getFreeHeap());
  arranqueMostrar();
  automacoesMostrar();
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

// "Carro" (ed530005): avisa a cada mudança de B0–B6, no máximo 2 vezes por segundo, e a cada 5 s. B7 conta os avisos.
static void bleAvisaCarro() {
  static uint8_t ultimo[7]; static uint32_t ultimoMs = 0; static uint8_t contador = 0; static bool primeiro = true;
  if (!bleCarro) return;
  SinaisCarro s;
  lerSinais(s);
  xSemaphoreTake(arrMx, portMAX_DELAY);
  bool motor = autom.motorLigado; uint8_t corre = autom.aCorrer();
  xSemaphoreGive(arrMx);
  uint8_t c[8];
  codificarCarro(c, s, millis(), motor, corre, 0);
  uint32_t dt = millis() - ultimoMs;
  if (!primeiro && !((memcmp(c, ultimo, 7) && dt >= 500) || dt >= 5000)) return;
  primeiro = false;
  c[7] = ++contador;
  bleCarro->setValue(c, 8);
  if (bleLigado) bleCarro->notify();
  memcpy(ultimo, c, 7); ultimoMs = millis();
}

static void samplerTask(void *);
static MarcaNvs marcaNvs;                  // a marca "ECON aceso pela pausa do compressor" tal como está na memória

static void decoderTask(void *) {
  // A série é iniciada aqui (núcleo 0) para a interrupção da UART ficar fora do núcleo que amostra.
  Serial.setTxBufferSize(8192);
  Serial.setTxBufferSize(8192);            // a escuta não fica parada à espera da série
  Serial.begin(921600);
  vTaskDelay(pdMS_TO_TICKS(300));
  Serial.println();
  Serial.println("# ccb_sniffer v12 - escuta do painel, estado do clima, teclas pelos PC817, CAN (MCP2562), arranque ao ligar o motor e automacoes");
  Serial.println("# DATA=25 CLK=26 CE=27 DO=32 STR=33 CAN TX=13 RX=34 | 'r' RAW, 's' contadores, 'e' estado, 'a' arranque, 'u' automacoes e sinais, 'p11' tecla KD11, 'h11' mantem, 'h0' larga, 'cs' CAN estado, 'cn' CAN envia, 'cl' CAN so ouve, 'ct6E1,..' envia trama");
  uint8_t s0 = sample();
  Serial.printf("# estado agora: DATA=%d CLK=%d CE=%d DO=%d STR=%d\n", s0 & 1, (s0 >> 1) & 1, (s0 >> 2) & 1, (s0 >> 3) & 1, (s0 >> 4) & 1);
  // O BLE e o CAN arrancam aqui (núcleo 0) e antes da amostragem: a samplerTask ocupa o núcleo 1 a 100 % e desliga as
  // interrupções desse núcleo até 60 ms; o Bluetooth está fixo no núcleo 0 (sdkconfig).
  if (marcaNvs.gravada) Serial.println("# AUTO marca do ECON na memoria: repoe-o no proximo arranque do motor, antes do resto");
  bleInicio();
  canStart(false);                               // começa só a ouvir
  xTaskCreatePinnedToCore(canTask, "can", 4096, nullptr, 1, nullptr, 0);
  xTaskCreatePinnedToCore(fechoTask, "fecho", 4096, nullptr, 2, nullptr, 0);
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
    SinaisCarro s;
    lerSinais(s);                            // antes do millis(): nenhum sinal fica "do futuro"
    xSemaphoreTake(arrMx, portMAX_DELAY);
    uint32_t agora = millis();
    // Sem CAN recente, nada dispara nem começa (o arranque e as automações); o que está a meio acaba.
    int kdArr = autom.passo(clima, agora, !teclasACaminho(), s);
    arrGerViva = autom.geracaoViva();
    if (kdArr) queuePress(kdArr, 0, false, arrGerViva);
    bool marca = autom.marca;
    xSemaphoreGive(arrMx);
    if (marcaNvs.porGravar(marca, agora)) {  // fora do arrMx (o guardarMx vem sempre antes dele)
      xSemaphoreTake(guardarMx, portMAX_DELAY);
      bool ok = prefs.putBool("pausaEcon", marca) == 1;
      xSemaphoreGive(guardarMx);
      marcaNvs.resultado(marca, ok, millis());   // com erro, fica o que estava e volta a tentar daqui a 5 s
      Serial.printf("# AUTO marca do ECON %s%s\n", marca ? "gravada" : "apagada", ok ? "" : ": ERRO a gravar, tenta outra vez daqui a 5 s");
    }
    atualizarEstado();                       // também sem blocos: o bit "teclas a caminho" muda sem o bus mexer
    bleAvisaEstado();
    bleAvisaCarro();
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
  carroMx = xSemaphoreCreateMutex();
  canModoMx = xSemaphoreCreateMutex();
  qFecho = xQueueCreate(1, sizeof(uint8_t));
  arranque.log = arranqueLog;
  autom.log = autoLog;
  autom.apl.log = autoAplLog;
  prefs.begin("clima", false);
  uint8_t a[8];
  if (prefs.getBytesLength("arranque") == 8 && prefs.getBytes("arranque", a, 8) == 8) {
    arranque.configurar(ConfigArranque::normalizar(a));
  }
  for (int q = 0; q < 3; q++) {                    // automações e favoritos frio/quente (sem nada gravado: por omissão)
    if (prefs.getBytesLength(OITO_CHAVE[q]) != 8 || prefs.getBytes(OITO_CHAVE[q], a, 8) != 8) continue;
    if (q == OITO_AUTOM) memcpy(oitoBytes(q), ConfigAutomacoes::normalizar(a).b, 8);
    else memcpy(oitoBytes(q), ConfigArranque::normalizar(a).b, 8);
  }
  // O ECON ficou aceso pela pausa do compressor e não se viu apagado: repõe-se no próximo arranque do motor.
  marcaNvs.gravada = prefs.isKey("pausaEcon") && prefs.getBool("pausaEcon", false);
  if (marcaNvs.gravada) autom.marcaGravada();
  disableCore1WDT();
  xTaskCreatePinnedToCore(decoderTask, "dec", 8192, nullptr, 2, nullptr, 0);
  xTaskCreatePinnedToCore(pressTask, "prs", 3072, nullptr, 1, nullptr, 0);
}

void loop() { vTaskDelay(portMAX_DELAY); }
