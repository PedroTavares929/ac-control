// Automações com a rede CAN de conforto: o ESP32 lê sinais do carro (temperaturas, água, velocidade, portas e vidros)
// e carrega sozinho nas teclas do painel. Sem CAN não começa nada e o resto do ESP32 continua igual.
// Sem Arduino: corre no ESP32 e no teste em PC (work/esp32/test/test_automacoes.cpp).
// Design (o contrato dos bytes): docs/superpowers/specs/2026-12-08-automacoes-design.md.
// Sinais: AUDI-A4-B6-DASHBOARD/docs/CARRO.md e viewer/src/panels/signals/sinais-2026-11-06.json.
#pragma once
#include "arranque.h"

// ------------------------------------------------------------------ sinais da CAN de conforto (só leitura)
// Guarda os bytes em bruto e a hora de cada trama: sem trama recente, o sinal fica "sem dados".
struct SinaisCarro {
  static constexpr uint32_t FRESCO_MS = 1000;       // tramas a 10 Hz
  static constexpr uint32_t FRESCO_3E3_MS = 3000;   // o 0x3E3 vem a ~800 ms
  // Vidro (B2 = abertura × 0,5 %), com histerese: aberto acima de VIDRO_ABRE (5 %), fechado com VIDRO_FECHA ou menos
  // (1 %); entre os dois fica como estava (um vidro a oscilar não liga e desliga o compressor). A CONFIRMAR no carro:
  // o JSON dos sinais dá B2 × 0,5 % e "fechado" no B3 bit 2; o CARRO.md (linha 182) fala de B3 bits 3 e 7.
  static constexpr uint8_t VIDRO_ABRE = 10, VIDRO_FECHA = 2;
  static constexpr uint32_t ID_PORTA[4] = {0x381, 0x3B5, 0x4B9, 0x4BD};   // condutor, pendura, trás esq., trás dir.

  uint16_t rpm4 = 0; uint32_t rpmMs = 0;            // 0x353 B1–B2 little-endian, × 0,25 rpm
  uint8_t agua = 0; uint32_t aguaMs = 0;            // 0x353 B3: × 0,75 − 48 °C (DBC VW PQ; A CONFIRMAR no ponteiro)
  uint8_t ext = 0; uint32_t extMs = 0;              // 0x3E1 B1: × 0,5 − 50 °C (medida pelo Climatronic)
  uint8_t inte = 0, bancos = 0; uint32_t intMs = 0; // 0x3E3 B2: × 0,5 − 50 °C; B3: bancos (bits 0–2 cond., 3–5 pendura)
  uint16_t vel = 0; uint32_t velMs = 0;             // 0x351 bits 9–23: × 0,01 km/h (B1 bit 0 está sempre a 1)
  uint8_t porta[4][3] = {}; uint32_t portaMs[4] = {};   // B0 (bit 0 = aberta), B2 (vidro), B3 (estado do vidro)
  bool vidro[4] = {};                               // vidro aberto, com a histerese (começa fechado)
  uint32_t qualquerMs = 0;                          // qualquer trama: há CAN?

  void trama(uint32_t id, const uint8_t *d, int n, uint32_t ms) {
    ms = ms ? ms : 1;                               // 0 = nunca
    qualquerMs = ms;
    if (id == 0x353 && n >= 3) {
      rpm4 = d[1] | d[2] << 8; rpmMs = ms;
      if (n >= 4) { agua = d[3]; aguaMs = ms; }
    } else if (id == 0x3E1 && n >= 2) {
      if (d[1] != 255) { ext = d[1]; extMs = ms; }
    } else if (id == 0x3E3 && n >= 4) {
      if (d[2] != 255) { inte = d[2]; intMs = ms; }
      bancos = d[3] & 0x3F;
    } else if (id == 0x351 && n >= 3) {
      vel = (uint16_t)((d[1] | d[2] << 8) >> 1); velMs = ms;
    } else {
      for (int i = 0; i < 4; i++)
        if (id == ID_PORTA[i] && n >= 4) {
          porta[i][0] = d[0]; porta[i][1] = d[2]; porta[i][2] = d[3]; portaMs[i] = ms;
          if (d[2] > VIDRO_ABRE) vidro[i] = true;
          else if (d[2] <= VIDRO_FECHA) vidro[i] = false;
        }
    }
  }

  static bool fresco(uint32_t t, uint32_t ms, uint32_t lim) { return t != 0 && ms - t < lim; }
  bool haCan(uint32_t ms) const { return fresco(qualquerMs, ms, 1000); }
  int rpm(uint32_t ms) const { return fresco(rpmMs, ms, FRESCO_MS) ? rpm4 / 4 : -1; }   // −1 = sem dados
  bool temAgua(uint32_t ms) const { return fresco(aguaMs, ms, FRESCO_MS); }
  bool temExt(uint32_t ms) const { return fresco(extMs, ms, FRESCO_MS); }
  bool temInt(uint32_t ms) const { return fresco(intMs, ms, FRESCO_3E3_MS); }
  bool temVel(uint32_t ms) const { return fresco(velMs, ms, FRESCO_MS); }
  // Comparações com limites em °C inteiros, nas unidades em bruto (sem vírgulas).
  bool aguaAbaixo(int c) const { return 3 * agua < 4 * (c + 48); }           // × 0,75 − 48 < c
  static bool tempAbaixo(uint8_t raw, int c) { return raw < 2 * (c + 50); }   // × 0,5 − 50 < c
  static bool tempAcima(uint8_t raw, int c) { return raw > 2 * (c + 50); }

  // Porta do condutor trancada: 0x381 B0 bit 1 (sinais-2026-11-06.json, "Porta do condutor trancada", confirmado).
  // Sem trama recente do 0x381: false (o bit "há CAN" do "carro" diz se se pode confiar).
  bool trancado(uint32_t ms) const { return fresco(portaMs[0], ms, FRESCO_MS) && (porta[0][0] & 2); }

  // Portas (vidros = false) ou vidros (true): 1 alguma aberta, 0 todas fechadas, −1 não se sabe (falta uma trama).
  // Para mostrar, chega uma aberta; para agir, é preciso saber das quatro.
  int abertas(uint32_t ms, bool vidros, bool paraMostrar = false) const {
    bool falta = false, alguma = false;
    for (int i = 0; i < 4; i++) {
      if (!fresco(portaMs[i], ms, FRESCO_MS)) falta = true;
      else alguma |= vidros ? vidro[i] : porta[i][0] & 1;   // porta: só o bit 0 (o 0x4B9 tem o bit 2 sempre a 1)
    }
    return paraMostrar ? alguma : falta ? -1 : alguma;
  }
};

// ------------------------------------------------------------------ configuração (BLE ed530006, CAN 0x6E5/0x6E6)
//   B0 ligadas, por bit: 0 aquecimento à espera do motor, 1 desembaciador automático, 2 pausar o compressor com
//      porta/vidro aberto, 3 favorito pela temperatura, 4 arejar, 5 permitir trancar e destrancar pela app e pelo CAN
//      (o .ino recusa [0, 3] / [0, 4] com ele a 0; não é uma automação, o gestor não lhe mexe)
//   B1 aquecimento: água a partir da qual liberta, °C          B2 desembaciador: exterior abaixo disto, °C + 50
//   B3 desembaciador: duração em min (1–30)                     B4 porta/vidro: segundos aberta até pausar (3–60)
//   B5 interior abaixo disto: favorito "frio", °C + 50          B6 interior acima disto: favorito "quente", °C + 50
//   B7 arejar: interior acima disto, °C + 50
struct ConfigAutomacoes {
  enum : uint8_t { AQUECIMENTO = 1, DESEMBACIADOR = 2, COMPRESSOR = 4, FAVORITO = 8, AREJAR = 16, FECHO = 32 };
  uint8_t b[8] = {0, 60, 55, 10, 10, 62, 78, 85};

  bool liga(uint8_t bit) const { return b[0] & bit; }

  // A forma canónica: o que se guarda, se responde e se usa. O design só dá os limites do B3 e do B4; os outros são
  // os desta casa (água 20–110 °C; temperaturas −50 a +50 °C) e o "quente" nunca fica abaixo do "frio".
  static ConfigAutomacoes normalizar(const uint8_t in[8]) {
    auto lim = [](int v, int a, int z) { return (uint8_t)(v < a ? a : v > z ? z : v); };
    ConfigAutomacoes c;
    c.b[0] = in[0] & 0x3F;
    c.b[1] = lim(in[1], 20, 110);
    c.b[2] = lim(in[2], 0, 100);
    c.b[3] = lim(in[3], 1, 30);
    c.b[4] = lim(in[4], 3, 60);
    c.b[5] = lim(in[5], 0, 100);
    c.b[6] = lim(in[6], c.b[5], 100);
    c.b[7] = lim(in[7], 0, 100);
    return c;
  }

  bool igual(const ConfigAutomacoes &o) const { return !memcmp(b, o.b, 8); }
};

// ------------------------------------------------------------------ o gestor
// Ordem ao ligar o motor: arejar (se for o caso), depois o arranque (com o favorito escolhido pela temperatura), depois
// o desembaciador, o aquecimento e o pausar do compressor. As teclas saem uma por passo(): o arranque pela sua máquina,
// as automações por outra MaquinaArranque (só aplica alvos), com a mesma guarda do Vent. −. Uma tecla à mão ou um
// comando da app/CAN pára tudo até o motor ser desligado e ligado outra vez.
//
// O ECON aceso pela pausa do compressor tem dono ("pausouEu") até ser reposto, e a reposição corre em qualquer fase:
// com tudo fechado, sem dados das portas, ao fim de 15 min, com o motor parado, ou uma vez depois de uma tecla à mão.
// A "marca" diz que o ECON ficou aceso por nós e ainda não se viu apagado: o .ino grava-a em NVS e, no arranque do
// motor seguinte (mesmo depois de o ESP32 perder a energia), repõe-se o ECON antes de tudo o resto.
// Segunda revisão (2026-12-08):
//   - só se pausa com as rotações de agora acima de RPM_LIGADO e o ECON conhecido (painel acordado, Climatronic ligado,
//     LEDs acesos) e apagado;
//   - uma pausa interrompida (tecla à mão, motor parado) fica com a marca, por precaução;
//   - "ECON apagado" só vale com os LEDs de depois do último toque no ECON (ESPERA_LED_MS desde esse toque);
//   - a pausa e a reposição nunca carregam em "ligar": com o Climatronic desligado, a reposição desiste (a marca fica).
struct GestorAutomacoes {
  static constexpr uint32_t AREJAR_MS = 90000;            // arejar no máximo 90 s
  static constexpr uint16_t AREJAR_VEL = 2000;            // ...ou até passar de 20 km/h (× 0,01) com os vidros fechados
  static constexpr uint32_t AQUECIMENTO_MS = 20 * 60000;  // desiste da água ao fim de 20 min (e carrega no AUTO)
  static constexpr uint32_t SEM_AGUA_MS = 10000;          // sem dados da água isto a meio: AUTO
  static constexpr int AQUECIMENTO_EXT = 15;              // só com o exterior abaixo de 15 °C
  static constexpr uint32_t FECHADO_MS = 5000;            // tudo fechado há 5 s: volta a ligar o compressor
  static constexpr uint32_t SEM_PORTAS_MS = 5000;         // sem dados de uma porta 5 s: volta a ligar
  static constexpr uint32_t PAUSA_MAX_MS = 15 * 60000;    // uma pausa nunca dura mais do que isto
  static constexpr int PAUSAS_MAX = 3;                    // pausas por arranque do motor
  static constexpr int RETOMA_TENTATIVAS = 3;             // alvos para apagar o ECON (cada um com 2 toques no máximo)
  static constexpr uint32_t RETOMA_ESPERA_MS = 5000;      // entre tentativas
  static constexpr uint32_t REPOR_ESPERA_MS = 1500;       // depois de uma tecla à mão (os LEDs só mudam a cada ~1 s)
  static constexpr uint32_t ACORDADO_MS = 1500;           // painel a falar há isto: os LEDs já são de agora
  static constexpr int LED_DESEMB = 5, LED_FRENTE = 9, LED_ECON = 11;   // posições dos LEDs (1–12)
  static constexpr int KD_ECON = 12;

  // Bits do B6 do "carro" (ed530005): o que está a correr.
  enum : uint8_t { B_ARRANQUE = 1, B_AQUECIMENTO = 2, B_DESEMBACIADOR = 4, B_COMPRESSOR = 8, B_AREJAR = 16 };

  enum Fase : uint8_t { ESPERA_MOTOR, AREJAR, ARRANQUE, DEPOIS };
  enum Tarefa : uint8_t { NENHUMA, T_AREJAR, T_DESEMB_LIGA, T_DESEMB_DESLIGA, T_AQUECER, T_AQUECER_AUTO, T_PAUSA, T_RETOMA };

  MaquinaArranque &arr;
  MaquinaArranque apl;                  // aplica os alvos das automações
  ConfigAutomacoes cfg;
  ConfigArranque frio, quente;          // favoritos "frio" e "quente" (ed530007/8); o normal é o arr.cfg
  void (*log)(const char *) = nullptr;

  Fase fase = ESPERA_MOTOR;
  bool bloqueado = false;               // tecla à mão ou comando: nada até o motor parar 3 s
  bool motorLigado = false;
  bool acima = false, abaixo = false; uint32_t acimaDesde = 0, abaixoDesde = 0;
  bool ligadoAntes = false;
  uint32_t tArejar = 0;
  Tarefa tarefa = NENHUMA;
  uint8_t desemb = 0; uint32_t tDesemb = 0;      // 0 nada, 1 por ligar, 2 ligado por nós (desde tDesemb)
  uint8_t aquec = 0; uint32_t tAquec = 0;        // 0 nada, 1 por aplicar, 2 à espera da água, 3 a carregar no AUTO
  bool aberto = false, fechado = false, semPortas = false; uint32_t abertoDesde = 0, fechadoDesde = 0, semPortasDesde = 0;
  // Compressor: a pausa e a reposição do ECON.
  bool pausouEu = false, pausaDesistiu = false; uint8_t pausas = 0; uint32_t tPausa = 0;
  bool retomar = false, retomaFinal = false; uint8_t tentRetoma = 0; uint32_t tRetoma = 0, esperaRetoma = 0;
  bool marca = false;                   // ECON aceso por nós e ainda não visto apagado (o .ino grava-a em NVS)
  bool marcaArranque = false;           // no próximo arranque do motor, com a marca: repor o ECON antes do resto
  bool acordado = false; uint32_t acordadoDesde = 0, agora = 0;
  bool houveToqueEcon = false; uint32_t toqueEconMs = 0;   // o último toque no ECON (nosso ou à mão)
  uint32_t geracao = 1; uint8_t vivaQuem = 0; uint32_t vivaGer = 0;

  explicit GestorAutomacoes(MaquinaArranque &a) : arr(a) {
    apl.soAplicar = true;
    apl.guardaPartilhada = &arr.guardaPropria;   // um só contador de Vent. − por mostrar
  }

  // Ao ligar o ESP32 com a marca gravada: o ECON ficou aceso por nós na última viagem.
  void marcaGravada() { marca = true; marcaArranque = true; }

  // Bits do B6 do "carro".
  uint8_t aCorrer() const {
    return (arr.emCurso() ? B_ARRANQUE : 0) | (aquec ? B_AQUECIMENTO : 0) | (desemb ? B_DESEMBACIADOR : 0) |
           (pausouEu ? B_COMPRESSOR : 0) | (fase == AREJAR ? B_AREJAR : 0);
  }

  // A geração dos toques que estão a valer (0 = nenhum): muda sempre que muda a máquina ou o alvo, por isso um toque
  // que ficou na fila de um alvo acabado ou cancelado deita-se fora.
  uint32_t geracaoViva() {
    uint8_t quem = arr.emCurso() ? 1 : apl.emCurso() ? 2 : 0;
    uint32_t g = quem == 1 ? arr.geracao : quem == 2 ? apl.geracao : 0;
    if (quem != vivaQuem || g != vivaGer) { geracao++; vivaQuem = quem; vivaGer = g; }
    return quem ? geracao : 0;
  }

  // Uma tecla à mão ou um comando da app/CAN (kd = a tecla, 0 = outra coisa): pára o arranque e todas as automações
  // até o motor parar 3 s. Com o compressor pausado por nós: se foi o ECON, quem conduz tomou conta dele; senão,
  // repõe-se o ECON uma vez antes de largar (foi a automação que o acendeu), e essa reposição já não pára.
  void cancelar(const char *porque, int kd = 0) {
    bool manter = tarefa == T_RETOMA && retomaFinal && kd != KD_ECON;
    arr.cancelar(porque);
    if (!manter) apl.cancelar(porque);
    if (!bloqueado && (fase != ESPERA_MOTOR || aCorrer())) escrever("tudo parado até desligar o motor: %s", porque);
    bloqueado = true;
    if (!manter) {
      if (tarefa == T_PAUSA) pausaInterrompida();
      tarefa = NENHUMA;
    }
    limpar();
    if (kd == KD_ECON) tocouEcon(agora);
    if (kd == KD_ECON && (pausouEu || marca)) {
      if (pausouEu) escrever("compressor: ECON carregado à mão, deixa de mexer");
      marca = false;
      largar();
    } else if (pausouEu && !retomaFinal) {
      pedirRetoma("tecla à mão com o compressor pausado: repõe o ECON uma vez", agora, REPOR_ESPERA_MS, true);
    }
  }

  // Chamada a cada passo do ESP32 (sempre que o estado muda e a cada ~200 ms). Devolve a tecla a carregar, ou 0.
  int passo(const ClimaEstado &c, uint32_t ms, bool filaVazia, const SinaisCarro &s) {
    agora = ms;
    int rpm = s.rpm(ms);
    // O motor, com as mesmas regras do arranque (as duas máquinas veem as mesmas rotações).
    if (rpm >= MaquinaArranque::RPM_LIGADO) { if (!acima) { acima = true; acimaDesde = ms; } } else acima = false;
    if (rpm >= 0 && rpm < MaquinaArranque::RPM_PARADO) { if (!abaixo) { abaixo = true; abaixoDesde = ms; } } else abaixo = false;
    bool ligado = acima && ms - acimaDesde >= MaquinaArranque::MOTOR_LIGADO_MS;
    bool parado = abaixo && ms - abaixoDesde >= MaquinaArranque::MOTOR_PARADO_MS;
    bool arrancou = ligado && !ligadoAntes;
    ligadoAntes = ligado;
    if (ligado) motorLigado = true;
    if (parado || rpm < 0) motorLigado = false;
    // Painel acordado: visor completo, aceso e a falar. Só assim os LEDs (o ECON) dizem a verdade.
    bool vivo = !c.repouso && c.blocosVistos == 0x0F && c.ultimoMs != 0 &&
                ms - c.ultimoMs < MaquinaArranque::PAINEL_CALADO_MS;
    if (vivo) { if (!acordado) { acordado = true; acordadoDesde = ms; } } else acordado = false;
    if (parado) {
      if (fase != ESPERA_MOTOR || bloqueado || desemb || aquec) escrever("motor desligado: pronto para o próximo arranque");
      fase = ESPERA_MOTOR; bloqueado = false;
      // O que as automações estavam a aplicar acaba aqui, menos a reposição do ECON.
      if (apl.emCurso() && tarefa != T_RETOMA) {
        if (tarefa == T_PAUSA) pausaInterrompida();
        apl.cancelar("motor desligado");
      }
      if (tarefa != T_RETOMA) tarefa = NENHUMA;
      limpar();
      pausas = 0;
      // O painel ainda tem energia com a ignição: repõe-se já o ECON (a marca cobre o resto).
      if (pausouEu && !retomar) pedirRetoma("motor desligado com o compressor pausado, volta a ligar", ms, 0, false);
    }
    if (arrancou && marcaArranque) {
      marcaArranque = false;
      if (marca && !pausouEu) {
        pausouEu = true;
        pedirRetoma("o ECON ficou aceso por nós no último arranque: repõe antes do resto", ms, 0, false);
      }
    }

    if (!bloqueado && !retomar) avancar(c, ms, s, ligado);
    // O arranque só dispara depois de decidir o arejar e de repor o ECON, e nunca com a outra máquina a carregar.
    arr.segurar = bloqueado || retomar || fase == ESPERA_MOTOR || fase == AREJAR || apl.emCurso();
    arr.escolha = favorito(ms, s);
    bool armavel = arr.armavel;
    int kd = arr.passo(c, ms, filaVazia, rpm);
    if (armavel && !arr.armavel && !bloqueado && cfg.liga(ConfigAutomacoes::FAVORITO)) {
      const ConfigArranque *f = arr.escolha;
      escrever("arranque com o favorito %s%s%s", f == &frio ? "frio" : f == &quente ? "quente" : "normal",
               s.temInt(ms) ? "" : " (sem temperatura interior)", (f ? *f : arr.cfg).ativo() ? "" : ": não fazer nada");
    }
    int kd2 = apl.passo(c, ms, filaVazia, rpm);
    if (!kd) kd = kd2;
    if (kd == KD_ECON) tocouEcon(ms);
    if (tarefa != NENHUMA && !apl.emCurso()) concluir(c, ms);
    vigiarEcon(c, ms);
    if (!bloqueado && fase == DEPOIS) depois(c, ms, s, rpm);
    return kd;
  }

 private:
  static bool led(const ClimaEstado &c, int pos) { return (c.leds12 >> (pos - 1)) & 1; }

  // O que se sabe do ECON: só com o painel acordado há ACORDADO_MS, o Climatronic ligado e algum LED aceso (com a
  // ignição desligada o painel pode apagar os LEDs todos com o visor aceso: isso não quer dizer "ECON apagado").
  bool econConhecido(const ClimaEstado &c, uint32_t ms) const {
    return acordado && ms - acordadoDesde >= ACORDADO_MS && c.ligado != 0 && c.leds12 != 0;
  }

  // Os LEDs já são de depois do último toque no ECON (são reescritos a cada ~1 s; o toque sai da fila logo a seguir).
  bool ledsDepoisDoToque(uint32_t ms) const { return !houveToqueEcon || ms - toqueEconMs >= MaquinaArranque::ESPERA_LED_MS; }

  // O ECON visto apagado de verdade: conhecido, com o LED apagado e LEDs de depois do último toque nele.
  bool econApagado(const ClimaEstado &c, uint32_t ms) const {
    return econConhecido(c, ms) && !led(c, LED_ECON) && ledsDepoisDoToque(ms);
  }

  void tocouEcon(uint32_t ms) { houveToqueEcon = true; toqueEconMs = ms; }

  // A pausa foi interrompida a meio (tecla à mão ou motor parado): o ECON pode ter acendido. Fica dono dele e com a
  // marca, por precaução; o LED (de depois do toque) decide se é preciso repor.
  void pausaInterrompida() {
    if (!pausouEu) tPausa = agora;
    pausouEu = true; marca = true;
  }

  void limpar() {
    desemb = 0; aquec = 0; pausaDesistiu = false;
    aberto = fechado = semPortas = false;
  }

  void pedirRetoma(const char *porque, uint32_t ms, uint32_t espera, bool final) {
    escrever("compressor: %s", porque);
    retomar = true; retomaFinal = final; tentRetoma = 0; tRetoma = ms; esperaRetoma = espera;
  }

  // Deixa de ser dono do ECON. Se a marca ficou (não se viu o ECON apagado), repõe-se no próximo arranque do motor.
  void largar() {
    pausouEu = false; retomar = false; retomaFinal = false;
    marcaArranque = marca;
  }

  // A cada passo, em qualquer fase: o ECON visto apagado larga a marca; com uma reposição pedida, carrega no ECON.
  void vigiarEcon(const ClimaEstado &c, uint32_t ms) {
    if (tarefa != NENHUMA || apl.emCurso() || arr.emCurso()) return;
    if (econConhecido(c, ms) && !led(c, LED_ECON)) {
      if (!ledsDepoisDoToque(ms)) return;         // o LED ainda pode ser de antes do toque: espera
      if (pausouEu) { escrever("compressor: o ECON está apagado, deixa de mexer"); }
      marca = false;
      if (pausouEu) largar();
      return;
    }
    if (!retomar) return;
    if (!acordado || ms - acordadoDesde < ACORDADO_MS) return;   // painel apagado ou calado: espera
    if (c.ligado == 0) {                          // quem conduz desligou o Climatronic: não se liga para repor
      escrever("compressor: Climatronic desligado, não o liga: repõe o ECON no próximo arranque");
      largar();                                   // a marca fica
      return;
    }
    if (c.leds12 == 0) {                          // não se vê o ECON: não se espera para sempre (segura o arranque)
      if (ms - tRetoma >= RETOMA_ESPERA_MS) {
        escrever("compressor: LEDs apagados, repõe o ECON no próximo arranque");
        largar();                                 // a marca fica
      }
      return;
    }
    if (ms - tRetoma < esperaRetoma || !ledsDepoisDoToque(ms)) return;
    int max = retomaFinal ? 1 : RETOMA_TENTATIVAS;
    if (tentRetoma >= max) {
      escrever("compressor: o ECON continua aceso ao fim de %d tentativa(s), desiste até ao próximo arranque", max);
      largar();
      return;
    }
    tentRetoma++;
    escrever("compressor: carrega no ECON para voltar a ligar (tentativa %d de %d)", tentRetoma, max);
    comecar(T_RETOMA, RETOMA, ms);
  }

  const ConfigArranque *favorito(uint32_t ms, const SinaisCarro &s) const {
    if (!cfg.liga(ConfigAutomacoes::FAVORITO) || !s.temInt(ms)) return nullptr;   // sem interior: o normal
    if (SinaisCarro::tempAbaixo(s.inte, cfg.b[5] - 50)) return &frio;
    if (SinaisCarro::tempAcima(s.inte, cfg.b[6] - 50)) return &quente;
    return nullptr;
  }

  static constexpr uint8_t RETOMA[8] = {1, 255, 255, 255, 0x80, 0x00, 0, 10};

  // A pausa e a reposição do ECON nunca ligam o Climatronic (semLigar): com ele desligado, a máquina acaba.
  void comecar(Tarefa t, const uint8_t b[8], uint32_t ms) {
    tarefa = t;
    apl.aplicarJa(ConfigArranque::normalizar(b), ms, t == T_PAUSA || t == T_RETOMA);
  }

  void avancar(const ClimaEstado &c, uint32_t ms, const SinaisCarro &s, bool ligado) {
    switch (fase) {
      case ESPERA_MOTOR:
        if (!ligado) return;
        if (cfg.liga(ConfigAutomacoes::AREJAR) && s.temInt(ms) && SinaisCarro::tempAcima(s.inte, cfg.b[7] - 50)) {
          // Ventilação 12 manual, recirculação desligada, compressor ligado (ECON apagado).
          static const uint8_t AREJAR_ALVO[8] = {1, 255, 255, 12, 0x80, 0x00, 0x01, 10};
          fase = AREJAR; tArejar = ms;
          escrever("a arejar: interior %d °C (abre os vidros um minuto)", s.inte / 2 - 50);
          comecar(T_AREJAR, AREJAR_ALVO, ms);
        } else {
          fase = ARRANQUE;
        }
        return;
      case AREJAR:
        if (ms - tArejar >= AREJAR_MS) { escrever("arejar acabou: 90 s"); fase = ARRANQUE; }
        else if (s.temVel(ms) && s.vel > AREJAR_VEL && s.abertas(ms, true) == 0) {
          escrever("arejar acabou: mais de 20 km/h com os vidros fechados");
          fase = ARRANQUE;
        }
        return;
      case ARRANQUE:
        if (arr.armavel || arr.emCurso()) return;
        fase = DEPOIS;
        decidir(c, ms, s);
        return;
      case DEPOIS:
        return;
    }
  }

  // Depois do arranque: o desembaciador e o aquecimento decidem uma vez, com os sinais deste momento.
  void decidir(const ClimaEstado &c, uint32_t ms, const SinaisCarro &s) {
    if (cfg.liga(ConfigAutomacoes::DESEMBACIADOR)) {
      if (!s.temExt(ms)) escrever("desembaciador: sem temperatura exterior, não começa");
      else if (!SinaisCarro::tempAbaixo(s.ext, cfg.b[2] - 50)) {}
      else if (c.ligado == 0) escrever("desembaciador: Climatronic desligado, não começa");
      else if (led(c, LED_DESEMB)) escrever("desembaciador: já estava ligado, não mexe");
      else desemb = 1;
    }
    if (cfg.liga(ConfigAutomacoes::AQUECIMENTO)) {
      if (!s.temAgua(ms) || !s.temExt(ms)) escrever("aquecimento: sem água ou exterior na CAN, não começa");
      else if (!s.aguaAbaixo(cfg.b[1]) || !SinaisCarro::tempAbaixo(s.ext, AQUECIMENTO_EXT)) {}
      else if (c.ligado == 0) escrever("aquecimento: Climatronic desligado, não começa");
      // Os pés apagavam o desembaciador da frente (e a ventilação 12) que o favorito acabou de ligar.
      else if (led(c, LED_FRENTE)) escrever("aquecimento: desembaciador da frente ligado, não começa");
      else { aquec = 1; tAquec = ms; }
    }
  }

  void depois(const ClimaEstado &c, uint32_t ms, const SinaisCarro &s, int rpm) {
    // Portas e vidros (para o compressor): os tempos contam sempre, mesmo com a outra máquina ocupada.
    int p = s.abertas(ms, false), v = s.abertas(ms, true);
    int a = p < 0 || v < 0 ? -1 : p || v;
    if (a == 1) { if (!aberto) { aberto = true; abertoDesde = ms; } } else aberto = false;
    if (a == 0) { if (!fechado) { fechado = true; fechadoDesde = ms; } } else fechado = false;
    if (a < 0) { if (!semPortas) { semPortas = true; semPortasDesde = ms; } } else semPortas = false;
    if (apl.emCurso() || arr.emCurso()) return;

    static const uint8_t DESEMB_LIGA[8] = {1, 255, 255, 255, 1 << 1, 1 << 1, 0, 10};
    static const uint8_t DESEMB_DESLIGA[8] = {1, 255, 255, 255, 1 << 1, 0, 0, 10};
    // Ventilação 2 manual, pés e para-brisas (contra o embaciamento), cara apagada, recirculação desligada.
    static const uint8_t AQUECER[8] = {1, 255, 255, 2, (1 << 2) | (1 << 3) | (1 << 4), (1 << 2) | (1 << 4), 1, 10};
    static const uint8_t AUTO[8] = {1, 255, 255, 0, 0, 0, 0, 10};
    static const uint8_t PAUSA[8] = {1, 255, 255, 255, 0x80, 0x80, 0, 10};

    if ((aquec == 1 || aquec == 2) && !cfg.liga(ConfigAutomacoes::AQUECIMENTO)) {
      escrever("aquecimento: desligado na configuração, deixa de esperar");   // sem carregar no AUTO
      aquec = 0;
    }
    if (desemb == 1) {
      escrever("desembaciador de trás: liga (exterior %d °C) por %u min", s.ext / 2 - 50, cfg.b[3]);
      comecar(T_DESEMB_LIGA, DESEMB_LIGA, ms);
      return;
    }
    if (aquec == 1) {
      escrever("aquecimento: ventilação 2, pés e para-brisas até a água chegar a %u °C (está a %d °C)", cfg.b[1],
               s.agua * 3 / 4 - 48);
      comecar(T_AQUECER, AQUECER, ms);
      return;
    }
    if (aquec == 2) {
      // Chegou à água, desistiu ou ficou sem dados da água: AUTO (não fica na ventilação 2 com o ar só em baixo).
      bool fim = true;
      if (ms - tAquec >= AQUECIMENTO_MS) escrever("aquecimento: 20 min sem a água chegar a %u °C, desiste: AUTO", cfg.b[1]);
      else if (!SinaisCarro::fresco(s.aguaMs, ms, SEM_AGUA_MS)) escrever("aquecimento: sem dados da água há 10 s: AUTO");
      else if (s.temAgua(ms) && !s.aguaAbaixo(cfg.b[1])) escrever("aquecimento: água a %d °C, AUTO", s.agua * 3 / 4 - 48);
      else fim = false;
      if (fim) {
        aquec = 3;
        comecar(T_AQUECER_AUTO, AUTO, ms);
        return;
      }
    }
    if (desemb == 2 && ms - tDesemb >= (uint32_t)cfg.b[3] * 60000u) {
      if (led(c, LED_DESEMB)) {
        escrever("desembaciador de trás: %u min, desliga", cfg.b[3]);
        comecar(T_DESEMB_DESLIGA, DESEMB_DESLIGA, ms);
        return;
      }
      escrever("desembaciador de trás: já estava desligado");
      desemb = 0;
    }

    // Compressor: com o motor a trabalhar agora (não só nos 3 s até contar como parado) e o ECON visto apagado (painel
    // acordado, Climatronic ligado, LEDs acesos e de depois do último toque no ECON), porta ou vidro aberto mais de
    // B4 s → ECON (no máximo PAUSAS_MAX vezes por arranque do motor). A reposição (vigiarEcon) é pedida com tudo
    // fechado há 5 s, sem dados das portas há 5 s (na dúvida, o compressor fica ligado) ou ao fim de 15 min (e não
    // pausa mais neste arranque).
    if (pausouEu) {
      if (retomar) return;
      if (fechado && ms - fechadoDesde >= FECHADO_MS) pedirRetoma("tudo fechado há 5 s, volta a ligar", ms, 0, false);
      else if (semPortas && ms - semPortasDesde >= SEM_PORTAS_MS)
        pedirRetoma("sem dados das portas há 5 s, volta a ligar", ms, 0, false);
      else if (ms - tPausa >= PAUSA_MAX_MS) {
        pausaDesistiu = true;
        pedirRetoma("15 min em pausa, volta a ligar e não pausa mais neste arranque", ms, 0, false);
      }
      return;
    }
    if (cfg.liga(ConfigAutomacoes::COMPRESSOR) && motorLigado && rpm >= MaquinaArranque::RPM_LIGADO && !pausaDesistiu &&
        econApagado(c, ms) && aberto && ms - abertoDesde > (uint32_t)cfg.b[4] * 1000u) {
      if (pausas >= PAUSAS_MAX) {
        pausaDesistiu = true;
        escrever("compressor: já pausou %d vezes neste arranque, não pausa mais", PAUSAS_MAX);
        return;
      }
      pausas++;
      escrever("compressor: %s aberta há mais de %u s, pausa (ECON)", s.abertas(ms, false) == 1 ? "porta" : "vidro",
               cfg.b[4]);
      comecar(T_PAUSA, PAUSA, ms);
    }
  }

  // A máquina das automações acabou o alvo (feito, falhou ou parou): vê o que ficou no painel.
  void concluir(const ClimaEstado &c, uint32_t ms) {
    Tarefa t = tarefa;
    tarefa = NENHUMA;
    switch (t) {
      case NENHUMA: case T_AREJAR: break;
      case T_DESEMB_LIGA:
        if (led(c, LED_DESEMB)) { desemb = 2; tDesemb = ms; }
        else { desemb = 0; escrever("desembaciador de trás: não acendeu, desiste"); }
        break;
      case T_DESEMB_DESLIGA: desemb = 0; break;
      case T_AQUECER: aquec = 2; break;
      case T_AQUECER_AUTO: aquec = 0; break;
      case T_PAUSA:
        if (econConhecido(c, ms) && led(c, LED_ECON)) { pausouEu = true; marca = true; tPausa = ms; }
        else if (econApagado(c, ms)) {
          pausaDesistiu = true;
          escrever("compressor: o ECON não acendeu, desiste até ao próximo arranque");
        } else {                                  // não se vê o ECON (Climatronic desligado, LEDs apagados)
          pausaInterrompida();
          pausaDesistiu = true;
          escrever("compressor: não se vê o ECON depois da pausa: fica com a marca, por precaução");
        }
        break;
      case T_RETOMA:
        if (c.ligado == 0) {
          escrever("compressor: Climatronic desligado, não o liga: repõe o ECON no próximo arranque");
          largar();                               // a marca fica
        } else if (econConhecido(c, ms) && !led(c, LED_ECON) && (apl.toques > 0 || ledsDepoisDoToque(ms))) {
          // Só se começa com o LED aceso e de depois do último toque: apagado depois de carregar é o efeito do toque.
          escrever("compressor: ECON apagado, compressor ligado");
          marca = false;
          largar();
        } else if (econConhecido(c, ms) && !led(c, LED_ECON)) {
          tRetoma = ms; esperaRetoma = RETOMA_ESPERA_MS;   // LED de antes do toque: vigiarEcon confirma daqui a pouco
        } else {
          escrever("compressor: o ECON continua aceso");   // vigiarEcon tenta outra vez daqui a RETOMA_ESPERA_MS
          tRetoma = ms; esperaRetoma = RETOMA_ESPERA_MS;
        }
        break;
    }
  }

  void escrever(const char *fmt, ...) __attribute__((format(printf, 2, 3))) {
    if (!log) return;
    char s[112];
    va_list a;
    va_start(a, fmt);
    vsnprintf(s, sizeof s, fmt, a);
    va_end(a);
    log(s);
  }
};

// A marca do ECON tal como está na memória (NVS). Só muda depois de gravada com sucesso; com erro, o .ino volta a
// tentar ao fim de REPETIR_MS (não martela a memória a cada passo).
struct MarcaNvs {
  static constexpr uint32_t REPETIR_MS = 5000;
  bool gravada = false;
  bool falhou = false; uint32_t falhouMs = 0;

  bool porGravar(bool marca, uint32_t ms) const { return marca != gravada && (!falhou || ms - falhouMs >= REPETIR_MS); }
  void resultado(bool marca, bool ok, uint32_t ms) {
    if (ok) { gravada = marca; falhou = false; }
    else { falhou = true; falhouMs = ms; }
  }
};

// Os 8 bytes do "carro" (BLE ed530005). B7, o contador, é posto por quem envia.
//   B0 exterior em bruto (× 0,5 − 50 °C)   B1 interior em bruto   B2 água em °C + 40   B3 velocidade em km/h (até 254)
//   B4 bancos (0x3E3 B3)   B5 bits: 0 motor a trabalhar, 1 porta aberta, 2 vidro aberto, 3 há CAN, 4 porta do
//   condutor trancada (0x381 B0 bit 1; 0 sem dados)
//   B6 automações a correr (GestorAutomacoes::aCorrer)   255 = sem dados
inline void codificarCarro(uint8_t out[8], const SinaisCarro &s, uint32_t ms, bool motorLigado, uint8_t aCorrer,
                           uint8_t contador) {
  out[0] = s.temExt(ms) ? s.ext : 255;
  out[1] = s.temInt(ms) ? s.inte : 255;
  int agua = s.agua * 3 / 4 - 48 + 40;
  out[2] = !s.temAgua(ms) ? 255 : agua < 0 ? 0 : agua > 254 ? 254 : (uint8_t)agua;
  out[3] = !s.temVel(ms) ? 255 : s.vel / 100 > 254 ? 254 : (uint8_t)(s.vel / 100);
  out[4] = s.temInt(ms) ? s.bancos : 255;
  out[5] = (motorLigado ? 1 : 0) | (s.abertas(ms, false, true) == 1) << 1 | (s.abertas(ms, true, true) == 1) << 2 |
           s.haCan(ms) << 3 | s.trancado(ms) << 4;
  out[6] = aCorrer;
  out[7] = contador;
}
