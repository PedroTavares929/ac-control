// Teste em PC da sequência do fecho central (fecho.h): bytes, número de tramas, tempos e o pedido que substitui outro.
// Compilar (em work/esp32): g++ -std=c++17 -Wall -I ccb_sniffer -o <pasta temporária>/t test/test_fecho.cpp
#include <cstdio>
#include <cstring>
#include <cstdint>
#include <vector>
#include "fecho.h"

static int falhas = 0;
#define VER(cond, ...) do { if (!(cond)) { falhas++; printf("FALHOU %s:%d: ", __FILE__, __LINE__); printf(__VA_ARGS__); printf("\n"); } } while (0)

struct Trama { uint32_t ms; uint8_t d[4]; };

// Corre a sequência com um relógio que anda de passo em passo ms (como a tarefa, que acorda quando falta() manda).
static std::vector<Trama> correr(SequenciaFecho &s, uint32_t &ms, uint32_t passo, uint32_t ate) {
  std::vector<Trama> v;
  for (; s.ativa && ms < ate; ms += passo) {
    Trama t; t.ms = ms;
    while (s.proxima(ms, t.d)) v.push_back(t);
  }
  return v;
}

static void trancar_e_destrancar() {
  for (int tr = 1; tr >= 0; tr--) {
    SequenciaFecho s;
    VER(s.pedir(tr) == -1, "nenhum pedido antes");
    uint32_t ms = 5000;
    auto v = correr(s, ms, 1, 10000);
    VER(v.size() == 20 && !s.ativa, "20 tramas (%zu)", v.size());
    if (v.size() != 20) continue;
    const uint8_t ordem[4] = {0x00, (uint8_t)(tr ? 0x55 : 0xAA), (uint8_t)(tr ? 0x04 : 0x08), 0x00}, zeros[4] = {0};
    for (int i = 0; i < 20; i++) {
      VER(!memcmp(v[i].d, i < 15 ? ordem : zeros, 4), "%s trama %d: %02X %02X %02X %02X", tr ? "trancar" : "destrancar",
          i, v[i].d[0], v[i].d[1], v[i].d[2], v[i].d[3]);
      uint32_t esperado = i < 15 ? 35u * i : 490u + 40u * (i - 14);
      VER(v[i].ms - 5000 == esperado, "trama %d aos %u ms (devia %u)", i, v[i].ms - 5000, esperado);
    }
    VER(v[14].ms - v[0].ms == 490, "rajada de ~0,5 s (%u ms)", v[14].ms - v[0].ms);
    VER(v[19].ms - 5000 == 690, "acaba aos 690 ms");
  }
  VER(SequenciaFecho::ID == 0x291, "0x291");
}

static void tarefa_atrasada_nao_encosta_tramas() {
  SequenciaFecho s;
  s.pedir(true);
  uint32_t ms = 0;
  auto v = correr(s, ms, 50, 5000);                  // só acorda a cada 50 ms
  VER(v.size() == 20, "20 tramas na mesma (%zu)", v.size());
  for (size_t i = 1; i < v.size(); i++) VER(v[i].ms - v[i - 1].ms >= 35, "trama %zu a %u ms da anterior", i, v[i].ms - v[i - 1].ms);
}

static void pedido_novo_substitui() {
  SequenciaFecho s;
  s.pedir(true);
  uint32_t ms = 0;
  auto v = correr(s, ms, 1, 150);                    // 0, 35, 70, 105, 140 ms: 5 tramas de trancar
  VER(v.size() == 5, "5 tramas antes (%zu)", v.size());
  VER(s.pedir(false) == 5, "o pedido novo diz quantas o anterior enviou");
  auto w = correr(s, ms, 1, 10000);
  VER(w.size() == 20, "o destrancar vai inteiro (%zu)", w.size());
  VER(!w.empty() && w[0].d[1] == 0xAA && w[0].ms == 150, "começa logo com o destrancar (%02X aos %u)",
      w.empty() ? 0 : w[0].d[1], w.empty() ? 0 : w[0].ms);
  int trancar = 0;
  for (auto &t : w) trancar += t.d[1] == 0x55;
  VER(trancar == 0, "nada do trancar depois de substituído");
  VER(s.pedir(true) == -1, "acabado: não havia pedido a meio");
}

int main() {
  trancar_e_destrancar(); printf("trancar_e_destrancar\n");
  tarefa_atrasada_nao_encosta_tramas(); printf("tarefa_atrasada_nao_encosta_tramas\n");
  pedido_novo_substitui(); printf("pedido_novo_substitui\n");
  printf(falhas ? "FALHAS: %d\n" : "OK\n", falhas);
  return falhas ? 1 : 0;
}
