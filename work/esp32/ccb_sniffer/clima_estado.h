// Estado do Climatronic decifrado do bus do painel: temperaturas, ventilação, LEDs, unidade, repouso e ligado.
// Não depende do Arduino: o mesmo código corre no ESP32 e no teste em PC (work/esp32/test/test_estado.cpp).
// As regras são as do painel_live.py (decode_values, handle e on_key_press).
#pragma once
#include <stdint.h>
#include <string.h>
#include "visor_tabela.h"

struct ClimaEstado {
  // Ventilação: 12 barras, pela ordem em que acendem a cada toque no +. Nível = número de barras acesas.
  static constexpr uint8_t FAN_BITS[12] = {157, 158, 159, 160, 156, 155, 154, 153, 149, 150, 151, 152};
  static constexpr uint8_t SEM_LEITURA = 255;

  uint8_t esq = SEM_LEITURA, dir = SEM_LEITURA;   // índice 0–26 (0 = LO, 26 = HI)
  uint8_t fan = 0;                                // barras acesas 0–12
  uint16_t leds12 = 0;                            // bit i = LED na posição i+1
  int8_t ligado = -1;                             // -1 desconhecido, 0 desligado, 1 ligado
  bool repouso = false, fahr = false;

  uint8_t D[165] = {0};                           // bits do visor D1–D164 (D[0] não se usa)
  uint8_t blocosVistos = 0;                       // bit b = bloco b já chegou
  int teclaKd = 0, teclaN = 0; uint32_t teclaMs = 0;
  uint32_t ultimoMs = 0;                          // último visor ou LEDs recebidos (0 = nunca): o painel está a falar?
  uint32_t visorMs = 0;                           // último bloco do visor (0x42) recebido (0 = nunca); os LEDs não contam
  bool desligarPendente = false; uint32_t desligarMs = 0;

  // Um bloco da escrita 0x42 no visor: bits 0/1 pela ordem do bus. Bloco 0 = D1–D44; bloco b = D(44+40(b−1)+1)…
  void visor(int bloco, const uint8_t *bits, int n, uint32_t ms) {
    if (bloco < 0 || bloco > 3) return;
    ultimoMs = visorMs = ms ? ms : 1;
    int nb = bloco == 0 ? 44 : 40, base = bloco == 0 ? 0 : 44 + 40 * (bloco - 1);
    if (n < nb) return;
    for (int i = 0; i < nb; i++) D[base + i + 1] = bits[i] ? 1 : 0;
    blocosVistos |= 1 << bloco;
    if (blocosVistos == 0x0F) decifrar();
  }

  // Os 12 LEDs escritos no HEF4894B.
  void leds(uint16_t bits12, uint32_t ms) {
    ultimoMs = ms ? ms : 1;
    leds12 = bits12 & 0x0FFF;
    bool recente = desligarPendente && ms - desligarMs < 3000;
    if (!leds12 && recente) ligado = 0;
    else if (leds12 && !recente) ligado = 1;      // logo a seguir ao Vent. − ainda podem chegar os LEDs de antes
  }

  // Uma leitura 0x43 com a tecla kd carregada. O painel só conta a tecla à 3.ª leitura seguida (com menos de
  // 100 ms entre leituras): devolve kd nessa leitura, senão 0.
  int tecla(int kd, uint32_t ms) {
    if (kd != teclaKd || ms - teclaMs > 100) { teclaKd = kd; teclaN = 0; }
    teclaMs = ms;
    if (++teclaN != 3) return 0;
    // O visor não mostra se o Climatronic está desligado. Vent. − no nível 1 desliga, e aí os LEDs apagam todos
    // (o visor fica igual). Vent. +, AUTO esq. e AUTO dir. ligam.
    if (kd == 23 && fan == 1) {
      if (leds12) { desligarPendente = true; desligarMs = ms; }   // confirma quando os LEDs apagarem
      else ligado = 0;
    } else if (kd == 24 || kd == 28 || kd == 29) {
      desligarPendente = false; ligado = 1;
    }
    return kd;
  }

  // Os 8 bytes do 0x6E1, que são também o estado no BLE (docs/protocolo-ble.md).
  void can6E1(uint8_t out[8], bool aCaminho, uint8_t contador) const {
    auto L = [this](int pos) { return (leds12 >> (pos - 1)) & 1; };
    out[0] = meiosGraus(esq);
    out[1] = meiosGraus(dir);
    out[2] = ligado == 0 ? 0 : fan;
    out[3] = (L(1) | L(4)) | L(5) << 1 | L(6) << 2 | L(7) << 3 | L(8) << 4 | L(9) << 5 | L(10) << 6 | L(11) << 7;
    out[4] = L(12) | (ligado != 0) << 1 | repouso << 2 | fahr << 3 | aCaminho << 4;
    out[5] = contador;
    out[6] = out[7] = 0;
  }

  // Temperatura em meios graus da unidade do painel: 0 = LO, 254 = HI, 255 = sem leitura.
  uint8_t meiosGraus(uint8_t i) const {
    if (i == SEM_LEITURA || i == 0) return i;
    if (i >= 26) return 254;
    return fahr ? 2 * (59 + i) : 31 + i;           // 1 = 16,0 °C (32) ou 60 °F (120)
  }

 private:
  // A temperatura é o valor da tabela com a assinatura igual (distância 0); senão, sem leitura.
  uint8_t temperatura(int desvio) const {
    for (int v = 0; v < VT_NVAL; v++) {
      bool igual = true;
      for (int i = 0; i < VT_NBITS && igual; i++)
        igual = D[VT_BITS[i] - desvio] == ((VT_SIG[v][i / 8] >> (i % 8)) & 1);
      if (igual) return VT_IDX[v];
    }
    return SEM_LEITURA;
  }

  void decifrar() {
    bool aceso = false;
    for (int d = 1; d <= 164; d++) aceso |= D[d];
    repouso = !aceso;                               // visor apagado: carro trancado ou painel sem 5 V
    // Unidade: esquerdo D81 = °F, D115 = °C; direito D9 = °F, D43 = °C (acesos também com LO e HI).
    if (D[81] || D[9]) fahr = true;
    else if (D[115] || D[43]) fahr = false;
    esq = temperatura(0);
    dir = temperatura(72);                          // o visor direito usa o mesmo desenho, 72 bits antes
    fan = 0;
    for (uint8_t b : FAN_BITS) fan += D[b];
  }
};
