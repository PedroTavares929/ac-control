// Comando de tecla [KD, ação], igual no BLE (ed530003) e no CAN (0x6E2): o que fazer com ele (docs/protocolo-ble.md).
// Sem Arduino: o .ino (comandoTecla) decide por aqui e o teste em PC (test/test_fecho.cpp) também.
#pragma once
#include <stdint.h>

enum class Comando : uint8_t {
  INVALIDO,          // KD fora da tabela, ação fora de 0–4, ou ação 3/4 com KD ≠ 0: ignorado, não cancela nada
  TOQUE, MANTER, LARGAR,
  TRANCAR, DESTRANCAR,
  FECHO_DESLIGADO,   // [0, 3] / [0, 4] com o bit 5 das automações a 0: recusado
};

// As 16 teclas do quadro: KD 11–14, 16–19, 21–24, 26–29.
inline bool kdDaTabela(int kd) { return kd >= 11 && kd <= 29 && kd % 5 != 0; }

// fechoPermitido: o bit 5 das automações (ConfigAutomacoes::FECHO), desligado por omissão.
inline Comando classificarComando(int kd, int acao, bool fechoPermitido) {
  switch (acao) {
    case 0: return kdDaTabela(kd) ? Comando::TOQUE : Comando::INVALIDO;
    case 1: return kdDaTabela(kd) ? Comando::MANTER : Comando::INVALIDO;
    case 2: return Comando::LARGAR;               // o KD é ignorado
    case 3: case 4:
      if (kd != 0) return Comando::INVALIDO;
      if (!fechoPermitido) return Comando::FECHO_DESLIGADO;
      return acao == 3 ? Comando::TRANCAR : Comando::DESTRANCAR;
  }
  return Comando::INVALIDO;
}

// Só os comandos de tecla param o arranque e as automações (quem conduz manda); o fecho e os inválidos não.
inline bool cancelaAutomacoes(Comando c) { return c == Comando::TOQUE || c == Comando::MANTER || c == Comando::LARGAR; }
