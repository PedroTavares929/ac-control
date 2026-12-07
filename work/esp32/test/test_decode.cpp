// Teste em PC do descodificador: gera tráfego CCB/HEF sintético e verifica o que sai.
// Compilar: g++ -std=c++17 -I../ccb_sniffer test_decode.cpp -o /tmp/.../test_decode
#include <cassert>
#include <string>
#include <vector>
#include <cstdarg>

static std::string OUT;
static int capture_printf(const char *fmt, ...) {
  char buf[2048];
  va_list ap; va_start(ap, fmt);
  int n = vsnprintf(buf, sizeof buf, fmt, ap);
  va_end(ap);
  OUT += buf; fputs(buf, stdout);
  return n;
}
#define DEC_PRINTF capture_printf
// Ganchos que o firmware usa para o estado (clima_estado.h): aqui só guardam o que receberam.
static int visorBloco = -1, visorN = 0, visorBit2 = -1, teclaKd = -1;
static std::vector<int> ledsVistos;
#define DEC_VISOR(dd, bits, n) do { visorBloco = (dd); visorN = (n); visorBit2 = (bits)[2]; } while (0)
#define DEC_LEDS(bits12) ledsVistos.push_back(bits12)
#define DEC_KEYS(kd) teclaKd = (kd)
#include "ccb_decode.h"

struct Gen {
  uint32_t t = 1000; uint8_t v = 0;  // repouso: tudo em baixo menos o DO (pull-up)
  std::vector<std::pair<uint32_t, uint8_t>> s;
  uint32_t half = 480;               // meio período: 2 us a 240 MHz -> 250 kHz
  Gen() { v = B_DO; s.push_back({t, v}); }
  void set(uint8_t mask, bool on, uint32_t dt) { t += dt; v = on ? (v | mask) : (v & ~mask); s.push_back({t, v}); }
  void clockBit(int data, int doVal = -1) {
    set(B_DATA, data, 100);
    if (doVal >= 0) set(B_DO, doVal, 10);
    set(B_CLK, 1, half); set(B_CLK, 0, half);
  }
  void ccb(int addr, const std::vector<int> &data, const std::vector<int> &doResp = {}) {
    for (int i = 0; i < 8; i++) clockBit((addr >> i) & 1);                 // endereço LSB primeiro, CE em baixo
    set(B_CE, 1, 300);
    for (size_t i = 0; i < data.size(); i++) clockBit(data[i], doResp.empty() ? -1 : doResp[i]);
    set(B_CE, 0, 300);
    if (!(v & B_DO)) set(B_DO, 1, 50);
  }
  void hef(const std::vector<int> &bits) {
    for (int b : bits) clockBit(b);
    set(B_STR, 1, 300); set(B_STR, 0, 300);
  }
};

int main() {
  CcbDecoder d;
  Gen g;
  // 1) escrita no visor, bloco 0 (últimos 2 bits = 00)
  std::vector<int> f1(56, 0); f1[2] = 1; f1[10] = 1;
  g.ccb(0x42, f1);
  // 2) mesma escrita com 2 bits mudados (posições 11 e 20)
  std::vector<int> f2 = f1; f2[10] = 0; f2[19] = 1;
  g.ccb(0x42, f2);
  // 3) LEDs: 12 bits e STR
  g.hef({1,0,0,0, 0,0,0,0, 0,0,0,1});
  g.hef({1,0,0,0, 0,0,1,0, 0,0,0,1});
  // 4) pedido de tecla + leitura: tecla KD12 aparece a 0 V (resto a 1)
  g.set(B_DO, 0, 1000);
  std::vector<int> zeros(32, 0), resp(32, 1); resp[12] = 0;
  g.set(B_DO, 1, 200);
  g.ccb(0x43, zeros, resp);

  d.beginBurst(123);
  for (auto &p : g.s) d.feed(p.first, p.second);
  d.endBurst((int)g.s.size(), g.s.back().first - g.s.front().first, false);

  auto has = [](const char *x) { return OUT.find(x) != std::string::npos; };
  assert(has("VISOR 0x42 bloco 0 (56 bits)"));
  assert(has("bits mudados no bloco 0: 11,20"));
  assert(has("LEDS (HEF, 12 bits enviados): 100000000001"));
  assert(has("LEDs mudados (posicao 1-12): 7"));
  assert(has("DO desceu: pedido de tecla"));
  assert(has("TECLAS 0x43 (32 bits)"));
  assert(has("diferente: KD12  (tecla aparece a 0 V)"));
  assert(has("CLOCK min alto 2000 ns"));
  assert(d.frames42 == 2 && d.frames43 == 1 && d.hefWrites == 2);
  assert(visorBloco == 0 && visorN == 56 && visorBit2 == 1);
  assert(ledsVistos.size() == 2 && ledsVistos[0] == 0x801 && ledsVistos[1] == 0x841);   // bit i = posição i+1
  assert(teclaKd == 12);
  printf("\nTESTE OK\n");
  return 0;
}
