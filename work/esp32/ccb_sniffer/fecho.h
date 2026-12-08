// Fecho central pela CAN de conforto (0x291, DLC 4): a sequência de tramas, sem Arduino (teste: test/test_fecho.cpp).
// Ordens testadas no carro (AUDI-A4-B6-DASHBOARD: data/ids/README.md e docs/CARRO.md): 00 55 04 00 tranca e ARMA o
// alarme; 00 AA 08 00 destranca e NÃO desarma o alarme (abrir uma porta dispara-o).
// Envio: uma rajada de ~0,5 s, uma trama a cada 35 ms, e depois 5 tramas 00 00 00 00 a 40 ms, como o módulo de conforto
// fecha cada ordem. O .ino (fechoTask) passa o CAN a normal, envia e volta ao modo em que estava.
#pragma once
#include <stdint.h>
#include <string.h>

struct SequenciaFecho {
  static constexpr uint32_t ID = 0x291;
  static constexpr int RAJADA = 15, ZEROS = 5, TOTAL = RAJADA + ZEROS;   // 15 tramas: 0 a 490 ms (~0,5 s)
  static constexpr uint32_t RAJADA_MS = 35, ZEROS_MS = 40;

  bool ativa = false, trancar = false;
  int enviadas = 0;
  uint32_t tUltima = 0;

  // Um pedido de cada vez: um pedido novo substitui o que estiver a meio e começa do princípio. Devolve quantas tramas
  // o anterior já tinha enviado, ou −1 se não havia nenhum.
  int pedir(bool tr) {
    int antes = ativa ? enviadas : -1;
    ativa = true; trancar = tr; enviadas = 0;
    return antes;
  }

  // Intervalo antes da trama i (contado da trama anterior; se o envio se atrasar, as seguintes não se encostam).
  static uint32_t intervalo(int i) { return i == 0 ? 0 : i < RAJADA ? RAJADA_MS : ZEROS_MS; }

  // Quanto falta para a próxima trama, em ms (0 = já).
  uint32_t falta(uint32_t ms) const {
    if (!ativa || enviadas == 0) return 0;
    uint32_t d = ms - tUltima, i = intervalo(enviadas);
    return d >= i ? 0 : i - d;
  }

  // Se for altura, põe em d os 4 bytes da próxima trama e devolve true.
  bool proxima(uint32_t ms, uint8_t d[4]) {
    if (!ativa || falta(ms)) return false;
    static const uint8_t TRANCAR[4] = {0x00, 0x55, 0x04, 0x00}, DESTRANCAR[4] = {0x00, 0xAA, 0x08, 0x00};
    if (enviadas < RAJADA) memcpy(d, trancar ? TRANCAR : DESTRANCAR, 4);
    else memset(d, 0, 4);
    tUltima = ms;
    if (++enviadas == TOTAL) ativa = false;
    return true;
  }
};
