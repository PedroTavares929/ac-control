// Configuração ao ligar o motor ("arranque"): o ESP32 guarda 8 bytes e, quando o motor arranca (rotações na CAN de
// conforto, 0x353), espera uns segundos e carrega nas teclas até o painel ficar assim. Sem dados da CAN não faz
// nada (e o resto do ESP32 continua igual): o arranque só precisa da CAN para saber que o motor ligou. Sem Arduino: corre no ESP32 e no teste em PC
// (work/esp32/test/test_arranque.cpp). Design: docs/superpowers/specs/2026-12-08-arranque-design.md.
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
  uint32_t esperaMs() const {
    int s = b[7] == 0 ? 10 : b[7];
    return (uint32_t)(s < 5 ? 5 : s > 60 ? 60 : s) * 1000u;
  }
};

struct MaquinaArranque {
  enum Fase : uint8_t { PARADA, A_ESPERAR, A_APLICAR };

  static constexpr uint32_t LIMITE_MS = 40000;     // a aplicar mais do que isto: desiste
  static constexpr uint32_t ESPERA_LED_MS = 1500;  // ligar, AUTO e LEDs (os LEDs são reescritos a cada ~1 s)
  static constexpr uint32_t ESPERA_PASSO_MS = 1200;   // temperatura e ventilação
  static constexpr uint32_t VENT_UM_MS = 1500;     // o Vent. − que leva ao 1 só 1,5 s depois do anterior
  static constexpr int TENTATIVAS = 2;             // por ligar, AUTO, cada LED e sair do AUTO
  static constexpr int RPM_LIGADO = 400;           // motor a trabalhar (ralenti ~750–800; o motor de arranque ~200–300)
  static constexpr int RPM_PARADO = 100;
  static constexpr uint32_t MOTOR_LIGADO_MS = 2000;   // rotações acima de RPM_LIGADO este tempo seguido
  static constexpr uint32_t MOTOR_PARADO_MS = 3000;   // parado este tempo: o próximo arranque volta a aplicar

  // Índice i: 1–7 = bit i do B4/B5; 8 = recirculação (B6). Posição do LED (1–12) e tecla.
  static constexpr uint8_t LED_POS[9] = {0, 5, 6, 7, 8, 9, 10, 11, 12};
  static constexpr uint8_t LED_KD[9] = {0, 19, 18, 17, 16, 14, 13, 12, 11};

  ConfigArranque cfg;
  Fase fase = PARADA;
  bool armavel = true;     // ESP32 acabado de ligar, ou motor parado há 3 s: o próximo arranque do motor dispara
  uint32_t acimaDesde = 0, abaixoDesde = 0;   // desde quando as rotações estão acima de RPM_LIGADO / abaixo de RPM_PARADO
  bool acima = false, abaixo = false;
  uint32_t t0 = 0;         // início da espera ou da aplicação
  int pendKd = 0;          // tecla carregada à espera de efeito
  uint32_t pendMs = 0, pendLim = 0;
  uint8_t snapEsq = 0, snapDir = 0, snapFan = 0; uint16_t snapLeds = 0; int8_t snapLigado = 0;
  uint32_t ultimoVentMenos = 0; bool houveVentMenos = false;
  // Vent. − carregados que o visor ainda não mostrou: o painel real pode estar esse número abaixo do visor.
  int ventPorConfirmar = 0; uint8_t ventVisto = 0;
  static constexpr uint32_t VENT_PERDIDO_MS = 3000;   // sem o visor mudar em 3 s, o toque não contou
  uint8_t tent[12] = {0};  // 0 ligar, 1 AUTO, 2–10 LEDs (índice + 1), 11 sair do AUTO
  int toques = 0;
  void (*log)(const char *) = nullptr;

  void configurar(const ConfigArranque &c) { cfg = c; }
  bool emCurso() const { return fase != PARADA; }

  void cancelar(const char *porque) {
    if (fase == PARADA) return;
    fase = PARADA;
    pendKd = 0;
    escrever("cancelado: %s", porque);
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
      cancelar("motor desligado");
      armavel = true;
    }
    if (c.repouso) {                              // carro trancado ou painel sem 5 V
      cancelar("visor apagado");
      return 0;
    }
    bool legivel = c.esq != ClimaEstado::SEM_LEITURA && c.dir != ClimaEstado::SEM_LEITURA;
    switch (fase) {
      case PARADA:
        // Só uma vez por arranque do motor (e com o visor legível, para se poder acertar o painel).
        if (armavel && motorLigado && legivel) {
          armavel = false;
          if (cfg.ativo()) {
            fase = A_ESPERAR; t0 = ms;
            escrever("motor ligado: aplica daqui a %lu s", (unsigned long)(cfg.esperaMs() / 1000));
          }
        }
        return 0;
      case A_ESPERAR:
        if (ms - t0 < cfg.esperaMs()) return 0;
        fase = A_APLICAR; t0 = ms; pendKd = 0; toques = 0; houveVentMenos = false;
        ventPorConfirmar = 0; ventVisto = c.fan;
        memset(tent, 0, sizeof tent);
        escrever("a aplicar");
        return 0;
      case A_APLICAR:
        break;
    }
    if (ms - t0 > LIMITE_MS) { cancelar("40 s sem o painel chegar lá"); return 0; }
    if (c.fan != ventVisto) {
      if (c.fan < ventVisto) ventPorConfirmar = ventPorConfirmar > ventVisto - c.fan ? ventPorConfirmar - (ventVisto - c.fan) : 0;
      ventVisto = c.fan;
    }
    if (ventPorConfirmar > 0 && ms - ultimoVentMenos > VENT_PERDIDO_MS) ventPorConfirmar = 0;
    if (!filaVazia || !legivel) return 0;
    if (pendKd) {
      bool mudou = c.esq != snapEsq || c.dir != snapDir || c.fan != snapFan || c.leds12 != snapLeds || c.ligado != snapLigado;
      if (!mudou && ms - pendMs < pendLim) return 0;
      pendKd = 0;
    }
    uint32_t lim = ESPERA_LED_MS;
    int kd = proxima(c, ms, lim);
    if (kd < 0) return 0;                         // a guardar o Vent. − que leva ao 1
    if (kd == 0) {
      fase = PARADA;
      escrever("feito: %d toques em %lu ms", toques, (unsigned long)(ms - t0));
      return 0;
    }
    pendKd = kd; pendMs = ms; pendLim = lim;
    snapEsq = c.esq; snapDir = c.dir; snapFan = c.fan; snapLeds = c.leds12; snapLigado = c.ligado;
    if (kd == 23) { ultimoVentMenos = ms; houveVentMenos = true; ventPorConfirmar++; }
    toques++;
    return kd;
  }

 private:
  // A próxima tecla pela ordem do design: ligar, AUTO, LEDs (primeiro acender, depois apagar), sair do AUTO,
  // temperaturas e ventilação. 0 = acabou; −1 = esperar.
  int proxima(const ClimaEstado &c, uint32_t ms, uint32_t &lim) {
    const uint8_t *b = cfg.b;
    auto L = [&c](int pos) { return (bool)((c.leds12 >> (pos - 1)) & 1); };
    bool autoOn = L(1) || L(4);
    bool querAuto = b[3] == 0;
    bool ventManual = b[3] >= 1 && b[3] <= 12;
    bool algo = b[1] != 255 || b[2] != 255 || b[3] != 255 || (b[4] & 0xFE) || (b[6] & 1);

    lim = ESPERA_LED_MS;
    if (c.ligado == 0 && algo && tent[0] < TENTATIVAS) { tent[0]++; return querAuto ? 24 : 28; }
    if (querAuto && !autoOn && tent[1] < TENTATIVAS) { tent[1]++; return 24; }
    for (int acender = 1; acender >= 0; acender--) {
      for (int i = 1; i <= 8; i++) {
        bool mexe = i < 8 ? (b[4] >> i) & 1 : b[6] & 1;
        bool quer = i < 8 ? (b[5] >> i) & 1 : (b[6] >> 1) & 1;
        if (!mexe || quer != (bool)acender || L(LED_POS[i]) == quer || tent[i + 1] >= TENTATIVAS) continue;
        tent[i + 1]++;
        return LED_KD[i];
      }
    }
    if (ventManual && autoOn && tent[11] < TENTATIVAS) { tent[11]++; return c.fan < 12 ? 28 : 23; }

    lim = ESPERA_PASSO_MS;
    uint8_t te = b[1] > 26 && b[1] != 255 ? 26 : b[1], td = b[2] > 26 && b[2] != 255 ? 26 : b[2];
    if (te != 255 && c.esq != te) return c.esq < te ? 21 : 22;
    if (td != 255 && c.dir != td) return c.dir < td ? 26 : 27;
    if (ventManual && c.fan != b[3] && c.fan >= 1) {
      if (c.fan < b[3]) return 28;
      if (c.fan <= 1) return 0;                    // nunca Vent. − no 1: desligava
      // Mesmo que todos os Vent. − por confirmar tenham contado, o painel tem de estar no 2 ou acima.
      if (c.fan - ventPorConfirmar < 2) return -1;
      if (c.fan == 2 && houveVentMenos && ms - ultimoVentMenos < VENT_UM_MS) return -1;
      return 23;
    }
    return 0;
  }

  void escrever(const char *fmt, ...) __attribute__((format(printf, 2, 3))) {
    if (!log) return;
    char s[96];
    va_list a;
    va_start(a, fmt);
    vsnprintf(s, sizeof s, fmt, a);
    va_end(a);
    log(s);
  }
};
