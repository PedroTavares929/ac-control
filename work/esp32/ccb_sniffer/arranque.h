// Configuração ao ligar o motor ("arranque"): o ESP32 guarda 8 bytes e, quando o motor arranca (rotações na CAN de
// conforto, 0x353), espera uns segundos e carrega nas teclas até o painel ficar assim. Sem dados da CAN não faz
// nada (e o resto do ESP32 continua igual): o arranque só precisa da CAN para saber que o motor ligou.
// Sem Arduino: corre no ESP32 e no teste em PC (work/esp32/test/test_arranque.cpp).
// Design: docs/superpowers/specs/2026-12-08-arranque-design.md.
//
// Bytes (iguais no BLE ed530004 e no CAN 0x6E3/0x6E4):
//   B0 0 = não fazer nada, 1 = aplicar
//   B1 / B2 temperatura esq. / dir.: índice 0–26 (0 = LO, 26 = HI), 255 = não mexer
//   B3 ventilação 1–12; 0 = AUTO; 255 = não mexer
//   B4 LEDs a mexer, com os bits do B3 do estado (1 desemb. trás, 2 pés, 3 cara, 4 para-brisas, 5 desemb. frente,
//      6 recirc. automática, 7 ECON; o bit 0 não se usa); B5 o valor desses LEDs
//   B6 bit 0 mexer na recirculação, bit 1 o valor
//   B7 espera em segundos depois de o motor arrancar (5–60; 0 vale 10)
#pragma once
#include <stdarg.h>
#include <stdint.h>
#include <stdio.h>
#include <string.h>
#include "clima_estado.h"

struct ConfigArranque {
  uint8_t b[8] = {0, 255, 255, 255, 0, 0, 0, 10};

  bool ativo() const { return b[0] == 1; }
  uint32_t esperaMs() const { return (uint32_t)b[7] * 1000u; }   // já normalizado: 5–60

  // A forma canónica: o que se guarda, se responde e se aplica. Valores fora do intervalo = não mexer.
  static ConfigArranque normalizar(const uint8_t in[8]) {
    ConfigArranque c;
    c.b[0] = in[0] == 1 ? 1 : 0;
    c.b[1] = in[1] <= 26 ? in[1] : 255;
    c.b[2] = in[2] <= 26 ? in[2] : 255;
    c.b[3] = in[3] <= 12 ? in[3] : 255;
    c.b[4] = in[4] & 0xFE;
    c.b[5] = in[5] & c.b[4];
    c.b[6] = (in[6] & 1) ? (in[6] & 3) : 0;
    int s = in[7] == 0 ? 10 : in[7];
    c.b[7] = (uint8_t)(s < 5 ? 5 : s > 60 ? 60 : s);
    return c;
  }

  bool igual(const ConfigArranque &o) const { return !memcmp(b, o.b, 8); }
};

// Ventilação: Vent. − carregados que o visor ainda não mostrou. O painel real pode estar esse número abaixo do visor,
// por isso só se carrega no Vent. − se, mesmo assim, ficar no 2 ou acima. É partilhada pelo arranque e pelas automações
// (automacoes.h): um Vent. − por mostrar passa de uma conta para a outra no mesmo arranque do motor. Esquece-se com o
// motor parado 3 s (esquecer(), na MaquinaArranque) ou quando chega um visor (blocos 0x42, c.visorMs) escrito 10 s ou
// mais depois do último Vent. − e da última mudança, ainda com a mesma ventilação: um toque perdido não passa para a
// viagem seguinte. Os LEDs não contam: com o visor calado e os LEDs a falar, não se sabe o que o painel mostra.
struct GuardaVent {
  static constexpr uint32_t ESQUECER_MS = 10000;
  int porConfirmar = 0; uint8_t visto = 0;
  uint32_t ultimoMenos = 0; bool houveMenos = false;
  uint32_t mudouMs = 0;                           // a última vez que o visor mudou de ventilação

  // A cada passo, com o painel a falar: conta os Vent. − que o visor já mostrou.
  void ver(const ClimaEstado &c, uint32_t ms) {
    if (c.fan == visto) {
      // Diferenças com sinal: um visor mais antigo do que o Vent. − ou a mudança dá negativo e não esquece.
      if (porConfirmar > 0 && c.visorMs != 0 && (int32_t)(c.visorMs - mudouMs) >= (int32_t)ESQUECER_MS &&
          (int32_t)(c.visorMs - ultimoMenos) >= (int32_t)ESQUECER_MS)
        porConfirmar = 0;
      return;
    }
    if (c.fan < visto) {
      int d = visto - c.fan;
      porConfirmar = porConfirmar > d ? porConfirmar - d : 0;
    } else {
      porConfirmar = 0;                           // subiu: já não há Vent. − por mostrar
    }
    visto = c.fan; mudouMs = ms;
  }

  void carregou(uint32_t ms) { ultimoMenos = ms; houveMenos = true; porConfirmar++; }
  void esquecer() { porConfirmar = 0; }
};

struct MaquinaArranque {
  enum Fase : uint8_t { PARADA, A_ESPERAR, A_APLICAR };

  static constexpr uint32_t LIMITE_MS = 40000;     // a aplicar mais do que isto: desiste
  static constexpr uint32_t ESPERA_LED_MS = 2500;  // ligar, AUTO e LEDs (os LEDs são reescritos a cada ~1 s)
  static constexpr uint32_t ESPERA_PASSO_MS = 1200;   // temperatura e ventilação
  static constexpr uint32_t VENT_UM_MS = 1500;     // o Vent. − que leva ao 1 só 1,5 s depois do anterior
  static constexpr uint32_t VENT_SEM_RESPOSTA_MS = 3000;   // Vent. − sem o visor mudar: desiste da ventilação
  static constexpr uint32_t PAINEL_CALADO_MS = 3000;  // sem visor nem LEDs este tempo: não se mexe em nada
  static constexpr uint32_t VISOR_ESPERA_MS = 60000;  // motor ligado e visor ilegível este tempo: desiste
  static constexpr int TENTATIVAS = 2;             // por ligar, AUTO, cada LED e sair do AUTO
  static constexpr int RPM_LIGADO = 400;           // motor a trabalhar (ralenti ~750–800; o motor de arranque ~200–300)
  static constexpr int RPM_PARADO = 100;
  static constexpr uint32_t MOTOR_LIGADO_MS = 2000;   // rotações acima de RPM_LIGADO este tempo seguido
  static constexpr uint32_t MOTOR_PARADO_MS = 3000;   // parado este tempo: o próximo arranque volta a aplicar

  // Índice i: 1–7 = bit i do B4/B5; 8 = recirculação (B6). Posição do LED (1–12) e tecla.
  static constexpr uint8_t LED_POS[9] = {0, 5, 6, 7, 8, 9, 10, 11, 12};
  static constexpr uint8_t LED_KD[9] = {0, 19, 18, 17, 16, 14, 13, 12, 11};

  ConfigArranque cfg;      // a guardada
  ConfigArranque run;      // a deste arranque (cópia feita ao disparar)
  Fase fase = PARADA;
  uint32_t geracao = 1;    // muda a cada arranque e a cada fim: os toques de um arranque acabado deitam-se fora
  bool armavel = true;     // ESP32 acabado de ligar, ou motor parado há 3 s: o próximo arranque do motor dispara
  uint32_t acimaDesde = 0, abaixoDesde = 0;   // desde quando as rotações estão acima de RPM_LIGADO / abaixo de RPM_PARADO
  bool acima = false, abaixo = false;
  uint32_t ilegivelDesde = 0; bool ilegivel = false;
  uint32_t t0 = 0;         // início da espera ou da aplicação

  // Tecla carregada à espera do seu efeito (cada tipo de tecla espera pelo que ela muda).
  enum Espera : uint8_t { E_ESQ, E_DIR, E_VENT, E_LIGAR, E_AUTO_ON, E_AUTO_OFF, E_LED };
  Espera pendEspera = E_LED; uint8_t pendLedPos = 0;
  int pendKd = 0;
  uint32_t pendMs = 0, pendLim = 0;
  uint8_t snapEsq = 0, snapDir = 0, snapFan = 0; uint16_t snapLeds = 0; int8_t snapLigado = 0;

  // Ventilação (ver GuardaVent): sem resposta do visor, desiste-se da ventilação nesta aplicação.
  GuardaVent guardaPropria;
  GuardaVent *guardaPartilhada = nullptr;   // as automações apontam-na para a guarda do arranque
  GuardaVent &guarda() { return guardaPartilhada ? *guardaPartilhada : guardaPropria; }
  const GuardaVent &guarda() const { return guardaPartilhada ? *guardaPartilhada : guardaPropria; }
  bool ventDesistiu = false;

  // Ganchos das automações (automacoes.h); por omissão o arranque funciona como na v11.
  bool segurar = false;                 // não disparar ainda (a arejar, ou outra máquina a carregar)
  const ConfigArranque *escolha = nullptr;   // o favorito a usar no disparo (frio/quente); nullptr = cfg
  bool soAplicar = false;               // nunca dispara com o motor: só aplica o que lhe mandam (aplicarJa)
  bool semLigar = false;                // este alvo nunca liga o Climatronic: desligado, acaba (aplicarJa)

  uint8_t tent[12] = {0};  // 0 ligar, 1 AUTO, 2–10 LEDs (índice + 1), 11 sair do AUTO
  int toques = 0;
  void (*log)(const char *) = nullptr;

  // Uma configuração nova cancela um arranque a correr (não se muda de alvo a meio).
  void configurar(const ConfigArranque &c) {
    if (fase != PARADA && !c.igual(cfg)) parar("configuração mudou");
    cfg = c;
  }

  bool emCurso() const { return fase != PARADA; }

  // Uma tecla à mão ou um comando da app/CAN: acaba o arranque a correr e gasta o deste arranque do motor
  // (quem conduz tomou conta do painel).
  void cancelar(const char *porque) {
    armavel = false;
    parar(porque, "cancelado");
  }

  // Chamada sempre que o estado muda (e a cada ~200 ms). rpm = rotações do motor lidas na CAN, ou −1 sem dados
  // recentes. Devolve a tecla a carregar, ou 0.
  int passo(const ClimaEstado &c, uint32_t ms, bool filaVazia, int rpm) {
    // Motor: ligado com as rotações acima de RPM_LIGADO 2 s seguidos; parado abaixo de RPM_PARADO 3 s seguidos.
    // Sem CAN (rpm < 0) não se sabe: nada arma nem dispara, e o que estiver a correr continua.
    if (rpm >= RPM_LIGADO) { if (!acima) { acima = true; acimaDesde = ms; } } else acima = false;
    if (rpm >= 0 && rpm < RPM_PARADO) { if (!abaixo) { abaixo = true; abaixoDesde = ms; } } else abaixo = false;
    bool motorLigado = acima && ms - acimaDesde >= MOTOR_LIGADO_MS;
    bool motorParado = abaixo && ms - abaixoDesde >= MOTOR_PARADO_MS;
    if (motorParado) {
      // As automações (soAplicar) não param com o motor: o gestor decide (o ECON tem de ser reposto com o motor parado).
      if (!soAplicar) parar("motor desligado");
      armavel = true;
      guarda().esquecer();                        // antes do visor: o painel pode já estar apagado
    }
    bool fresco = c.ultimoMs != 0 && ms - c.ultimoMs < PAINEL_CALADO_MS;
    if (c.repouso || !fresco) {                   // carro trancado, painel sem 5 V ou sem dados há 3 s
      parar(c.repouso ? "visor apagado" : "painel sem dados");
      return 0;
    }
    guarda().ver(c, ms);
    bool legivel = c.esq != ClimaEstado::SEM_LEITURA && c.dir != ClimaEstado::SEM_LEITURA;
    switch (fase) {
      case PARADA:
        if (soAplicar || segurar || !armavel || !motorLigado) { ilegivel = false; return 0; }
        if (!legivel) {                           // espera pelo visor, mas não para sempre
          if (!ilegivel) { ilegivel = true; ilegivelDesde = ms; }
          if (ms - ilegivelDesde >= VISOR_ESPERA_MS) {
            armavel = false;
            escrever("o visor não se lê: fica para o próximo arranque");
          }
          return 0;
        }
        ilegivel = false;
        armavel = false;                          // uma vez por arranque do motor
        if ((escolha ? *escolha : cfg).ativo()) {
          run = escolha ? *escolha : cfg;
          fase = A_ESPERAR; t0 = ms; geracao++;
          escrever("motor ligado: aplica daqui a %lu s", (unsigned long)(run.esperaMs() / 1000));
        }
        return 0;
      case A_ESPERAR:
        if (ms - t0 < run.esperaMs()) return 0;
        comecar(ms);
        return 0;
      case A_APLICAR:
        break;
    }
    if (ms - t0 > LIMITE_MS) { parar("40 s sem o painel chegar lá"); return 0; }
    if (guarda().porConfirmar > 0 && !ventDesistiu && ms - guarda().ultimoMenos > VENT_SEM_RESPOSTA_MS) {
      ventDesistiu = true;                        // não se sabe se contou: não se arrisca mais nenhum Vent. −
      escrever("ventilação sem resposta no visor: deixa de mexer na ventilação");
    }
    if (!filaVazia || !legivel) return 0;
    if (pendKd) {
      if (!efeitoVisto(c) && ms - pendMs < pendLim) return 0;
      pendKd = 0;
    }
    uint32_t lim = ESPERA_PASSO_MS;
    int kd = proxima(c, ms, lim);
    if (kd < 0) return 0;                         // a guardar o Vent. − que leva ao 1
    if (kd == 0) {
      acabar(c, ms);
      return 0;
    }
    pendKd = kd; pendMs = ms; pendLim = lim;
    snapEsq = c.esq; snapDir = c.dir; snapFan = c.fan; snapLeds = c.leds12; snapLigado = c.ligado;
    if (kd == 23) guarda().carregou(ms);
    toques++;
    return kd;
  }

  // Automações: aplica já este alvo (sem esperar pelo motor). Cancela o que estiver a correr. semLigar: com o
  // Climatronic desligado não carrega em "ligar" e acaba (quem o desligou foi quem conduz).
  void aplicarJa(const ConfigArranque &alvo, uint32_t ms, bool semLigar_ = false) {
    parar("outro alvo");
    run = alvo;
    semLigar = semLigar_;
    geracao++;
    comecar(ms);
  }

 private:
  void comecar(uint32_t ms) {
    fase = A_APLICAR; t0 = ms; pendKd = 0; toques = 0;
    ventDesistiu = false;
    memset(tent, 0, sizeof tent);
    escrever("a aplicar");
  }

  void parar(const char *porque, const char *como = "parado") {
    if (fase == PARADA) return;
    fase = PARADA;
    pendKd = 0;
    geracao++;
    escrever("%s: %s", como, porque);
  }

  static bool led(const ClimaEstado &c, int pos) { return (c.leds12 >> (pos - 1)) & 1; }

  // O efeito que cada tecla deve causar: só esse liberta a espera (outra mudança não conta). Os LEDs só são
  // reescritos a cada ~1 s, por isso sair do AUTO espera pelo LED do AUTO e não pela ventilação.
  bool efeitoVisto(const ClimaEstado &c) const {
    bool autoOn = led(c, 1) || led(c, 4);
    switch (pendEspera) {
      case E_ESQ: return c.esq != snapEsq;
      case E_DIR: return c.dir != snapDir;
      case E_VENT: return c.fan != snapFan || c.ligado != snapLigado;
      case E_LIGAR: return c.ligado != snapLigado;
      case E_AUTO_ON: return autoOn;
      case E_AUTO_OFF: return !autoOn;
      case E_LED: return ((c.leds12 ^ snapLeds) >> (pendLedPos - 1)) & 1;
    }
    return true;
  }

  int espera(int kd, Espera e, uint32_t lim, uint32_t &limOut, uint8_t ledPos = 0) {
    pendEspera = e; pendLedPos = ledPos; limOut = lim;
    return kd;
  }

  bool podeVentMenos(const ClimaEstado &c, uint32_t ms) const {
    if (ventDesistiu || c.fan <= 1) return false;
    if (c.fan - guarda().porConfirmar < 2) return false;    // mesmo que todos tenham contado, tem de ficar no 2 ou acima
    if (c.fan == 2 && guarda().houveMenos && ms - guarda().ultimoMenos < VENT_UM_MS) return false;
    return true;
  }

  // A próxima tecla pela ordem do design: ligar, AUTO, LEDs (primeiro acender, depois apagar), sair do AUTO,
  // temperaturas e ventilação. 0 = acabou; −1 = esperar.
  int proxima(const ClimaEstado &c, uint32_t ms, uint32_t &lim) {
    const uint8_t *b = run.b;
    bool autoOn = led(c, 1) || led(c, 4);
    bool querAuto = b[3] == 0;
    bool ventManual = b[3] >= 1 && b[3] <= 12;
    bool algo = b[1] != 255 || b[2] != 255 || b[3] != 255 || b[4] || (b[6] & 1);

    if (c.ligado == 0 && semLigar) return 0;      // desligado por quem conduz: não se liga, acaba aqui
    if (c.ligado == 0 && algo && tent[0] < TENTATIVAS) {
      tent[0]++;
      return espera(querAuto ? 24 : 28, E_LIGAR, ESPERA_LED_MS, lim);
    }
    if (querAuto && !autoOn && tent[1] < TENTATIVAS) { tent[1]++; return espera(24, E_AUTO_ON, ESPERA_LED_MS, lim); }
    for (int acender = 1; acender >= 0; acender--) {
      for (int i = 1; i <= 8; i++) {
        bool mexe = i < 8 ? (b[4] >> i) & 1 : b[6] & 1;
        bool quer = i < 8 ? (b[5] >> i) & 1 : (b[6] >> 1) & 1;
        if (!mexe || quer != (bool)acender || led(c, LED_POS[i]) == quer || tent[i + 1] >= TENTATIVAS) continue;
        tent[i + 1]++;
        return espera(LED_KD[i], E_LED, ESPERA_LED_MS, lim, LED_POS[i]);
      }
    }
    if (ventManual && autoOn && tent[11] < TENTATIVAS) {   // sair do AUTO com um passo de ventilação
      if (c.fan < 12) { tent[11]++; return espera(28, E_AUTO_OFF, ESPERA_LED_MS, lim); }
      if (podeVentMenos(c, ms)) { tent[11]++; return espera(23, E_AUTO_OFF, ESPERA_LED_MS, lim); }
    }

    if (b[1] != 255 && c.esq != b[1]) return espera(c.esq < b[1] ? 21 : 22, E_ESQ, ESPERA_PASSO_MS, lim);
    if (b[2] != 255 && c.dir != b[2]) return espera(c.dir < b[2] ? 26 : 27, E_DIR, ESPERA_PASSO_MS, lim);
    if (ventManual && !ventDesistiu && !autoOn && c.fan != b[3] && c.fan >= 1) {
      if (c.fan < b[3]) return espera(28, E_VENT, ESPERA_PASSO_MS, lim);
      // Os Vent. − por mostrar já chegam ao alvo: acabou (sem passar do alvo). Senão carrega, se a guarda deixar.
      if (c.fan - guarda().porConfirmar <= b[3]) return 0;
      if (podeVentMenos(c, ms)) return espera(23, E_VENT, ESPERA_PASSO_MS, lim);
      return -1;
    }
    return 0;
  }

  // Fim: diz o que ficou por acertar (tentativas gastas, ventilação abandonada…).
  void acabar(const ClimaEstado &c, uint32_t ms) {
    const uint8_t *b = run.b;
    char falta[64]; int n = 0; falta[0] = 0;
    auto junta = [&](const char *s) { n += snprintf(falta + n, sizeof falta - n, "%s%s", n ? "," : "", s); };
    bool autoOn = led(c, 1) || led(c, 4);
    if (b[1] != 255 && c.esq != b[1]) junta("esq");
    if (b[2] != 255 && c.dir != b[2]) junta("dir");
    if (b[3] == 0 && !autoOn) junta("AUTO");
    if (b[3] >= 1 && b[3] <= 12 && (autoOn || c.fan != b[3])) junta("vent");
    for (int i = 1; i <= 8; i++) {
      bool mexe = i < 8 ? (b[4] >> i) & 1 : b[6] & 1;
      bool quer = i < 8 ? (b[5] >> i) & 1 : (b[6] >> 1) & 1;
      if (mexe && led(c, LED_POS[i]) != quer) { char t[8]; snprintf(t, sizeof t, "KD%d", LED_KD[i]); junta(t); }
    }
    fase = PARADA;
    geracao++;
    if (n) escrever("acabou com falhas (%s): %d toques em %lu ms", falta, toques, (unsigned long)(ms - t0));
    else escrever("feito: %d toques em %lu ms", toques, (unsigned long)(ms - t0));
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
