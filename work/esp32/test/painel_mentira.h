// Painel de mentira para os testes em PC (test_arranque.cpp e test_automacoes.cpp), com as regras do simulador da app.
#pragma once
#include <cstdint>
#include <utility>
#include <vector>
#include "clima_estado.h"

static constexpr uint16_t P(int pos) { return 1u << (pos - 1); }
static const uint16_t AUTO = P(1) | P(4), DIST = P(6) | P(7) | P(8);

// Painel de mentira com as regras do simulador da app. Cada toque leva 100 ms carregado e 200 ms de pausa (como o
// firmware v9); os LEDs só aparecem no ciclo de 1 s; a ventilação pode aparecer atrasada no visor.
struct Painel {
  ClimaEstado c;
  bool lerToques = true;
  int rpm = 800;                                  // rotações na CAN; −1 = sem CAN
  bool calado = false;                            // o painel deixou de mandar visor e LEDs
  bool visorCalado = false;                       // só o visor (0x42) deixou de chegar; os LEDs continuam
  bool ledsApagados = false;                      // ignição desligada: o painel escreve os LEDs todos apagados
  bool ledsCongelados = false;                    // os LEDs não são reescritos (um efeito que aparece atrasado)
  uint32_t faseLeds = 0;                          // em que altura do segundo os LEDs são reescritos
  uint32_t atrasoVent = 0;
  uint16_t ledsReais = 0;
  int ventReal = 0; uint32_t ventMudaEm = 0;
  std::vector<int> fila; uint32_t ocupadoAte = 0, largaEm = 0; int aCarregar = 0;
  std::vector<std::pair<int, int>> historico;   // (KD, ventilação real antes)

  Painel() { c.blocosVistos = 0x0F; c.esq = 10; c.dir = 11; c.fan = 4; ventReal = 4; c.ligado = 1; ledsReais = AUTO; c.leds12 = AUTO; }

  bool filaVazia(uint32_t ms) const { return fila.empty() && aCarregar == 0 && ms >= largaEm; }

  void aplicar(int kd) {
    historico.push_back({kd, ventReal});
    uint16_t &L = ledsReais;
    auto tira = [&](uint16_t m) { L &= ~m; };
    if (c.ligado == 0 && kd != 24 && kd != 29 && kd != 28 && kd != 14 && kd != 21 && kd != 22 && kd != 26 && kd != 27) return;
    switch (kd) {
      case 21: if (c.esq < 26) c.esq++; break;
      case 22: if (c.esq > 0) c.esq--; break;
      case 26: if (c.dir < 26) c.dir++; break;
      case 27: if (c.dir > 0) c.dir--; break;
      case 28: if (c.ligado == 0) c.ligado = 1; else { if (ventReal < 12) ventReal++; tira(AUTO); } break;
      case 23: if (ventReal <= 1) c.ligado = 0; else { ventReal--; tira(AUTO); } break;
      case 24: case 29: c.ligado = 1; tira(DIST | P(9)); L |= AUTO; break;
      case 16: case 17: case 18: {
        uint16_t m = kd == 16 ? P(8) : kd == 17 ? P(7) : P(6);
        if (L & (AUTO | P(9))) { tira(DIST | AUTO | P(9)); L |= m; }
        else if (L & m) { if (__builtin_popcount(L & DIST) > 1) tira(m); }
        else L |= m;
        break;
      }
      case 14: if (L & P(9)) { tira(P(9)); L |= AUTO; } else { tira(DIST | AUTO); L |= P(9); ventReal = 12; } break;
      case 19: L ^= P(5); break;
      case 12: L ^= P(11); break;
      case 11: L ^= P(12); tira(AUTO); if (L & P(12)) tira(P(10)); break;
      case 13: L ^= P(10); if (L & P(10)) tira(P(12)); break;
    }
    ventMudaEm = 0;
  }

  void tick(uint32_t ms) {
    if (aCarregar && ms >= ocupadoAte) {          // larga a tecla
      if (lerToques) {
        int antes = ventReal;
        aplicar(aCarregar);
        if (ventReal != antes) ventMudaEm = ms + atrasoVent;
      }
      aCarregar = 0; largaEm = ms + 200;
    }
    if (!aCarregar && !fila.empty() && ms >= largaEm) { aCarregar = fila.front(); fila.erase(fila.begin()); ocupadoAte = ms + 100; }
    if (ms >= ventMudaEm && !visorCalado) c.fan = c.ligado == 0 ? c.fan : ventReal;
    if (calado) return;
    c.ultimoMs = ms;
    if (!visorCalado) c.visorMs = ms;             // visor calado: os LEDs continuam a chegar, o visor não
    if (!ledsCongelados && (ms + faseLeds) % 1000 == 0) c.leds12 = c.ligado == 0 || ledsApagados ? 0 : ledsReais;   // LEDs reescritos a cada 1 s
  }
};
