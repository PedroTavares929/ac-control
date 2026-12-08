// Teste em PC da sequência do fecho central (fecho.h): bytes, número de tramas, tempos e o pedido que substitui outro.
// Também os comandos [KD, ação] (comando.h) e a reinstalação do driver CAN depois de um bus-off (can_driver.h).
// Compilar (em work/esp32): g++ -std=c++17 -Wall -I ccb_sniffer -o <pasta temporária>/t test/test_fecho.cpp
#include <cstdio>
#include <cstring>
#include <cstdint>
#include <string>
#include <vector>
#include "can_driver.h"
#include "comando.h"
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

// ------------------------------------------------------------------ comandos [KD, ação] (comando.h)

// C5: um comando inválido é ignorado (não cancela o arranque nem as automações); o fecho só com o bit 5 das automações.
static void comandos_invalidos_e_fecho() {
  static const int TABELA[16] = {11, 12, 13, 14, 16, 17, 18, 19, 21, 22, 23, 24, 26, 27, 28, 29};
  int validos = 0;
  for (int kd = 0; kd < 256; kd++) {
    bool naTabela = false;
    for (int t : TABELA) naTabela |= kd == t;
    Comando c0 = classificarComando(kd, 0, true), c1 = classificarComando(kd, 1, true);
    VER(c0 == (naTabela ? Comando::TOQUE : Comando::INVALIDO), "KD%d toque: %d", kd, (int)c0);
    VER(c1 == (naTabela ? Comando::MANTER : Comando::INVALIDO), "KD%d manter: %d", kd, (int)c1);
    validos += naTabela;
    VER(classificarComando(kd, 2, true) == Comando::LARGAR, "largar ignora o KD (KD%d)", kd);
    if (kd) {
      VER(classificarComando(kd, 3, true) == Comando::INVALIDO && classificarComando(kd, 4, true) == Comando::INVALIDO,
          "trancar/destrancar com KD%d: inválido", kd);
    }
  }
  VER(validos == 16, "16 teclas na tabela (%d)", validos);
  for (int a = 5; a < 256; a++) VER(classificarComando(12, a, true) == Comando::INVALIDO, "ação %d: inválida", a);
  VER(classificarComando(0, 3, true) == Comando::TRANCAR, "[0, 3] trancar");
  VER(classificarComando(0, 4, true) == Comando::DESTRANCAR, "[0, 4] destrancar");
  VER(classificarComando(0, 3, false) == Comando::FECHO_DESLIGADO, "[0, 3] com o fecho desligado: recusado");
  VER(classificarComando(0, 4, false) == Comando::FECHO_DESLIGADO, "[0, 4] com o fecho desligado: recusado");
  VER(classificarComando(5, 3, false) == Comando::INVALIDO, "inválido continua inválido");
  // Só os comandos de tecla param o arranque e as automações.
  for (Comando c : {Comando::INVALIDO, Comando::TRANCAR, Comando::DESTRANCAR, Comando::FECHO_DESLIGADO})
    VER(!cancelaAutomacoes(c), "comando %d não cancela", (int)c);
  for (Comando c : {Comando::TOQUE, Comando::MANTER, Comando::LARGAR}) VER(cancelaAutomacoes(c), "comando %d cancela", (int)c);
}

// ------------------------------------------------------------------ driver CAN (can_driver.h)

// O driver TWAI de mentira, com as regras do ESP-IDF (driver/twai.h): parar só a correr; desinstalar parado ou em
// bus-off; começar só parado; instalar só sem driver.
struct TwaiFalso {
  bool instalado = false, normal = false;
  uint8_t e = CAN_PARADO;
  int falhaInstalar = 0, falhaComecar = 0, recuperar = 0;
  std::string ops;
  bool estado(uint8_t &x) const { if (!instalado) return false; x = e; return true; }
  bool parar() { ops += "p"; if (!instalado || e != CAN_A_CORRER) return false; e = CAN_PARADO; return true; }
  bool desinstalar() {
    ops += "d";
    if (!instalado || (e != CAN_PARADO && e != CAN_BUS_OFF)) return false;
    instalado = false;
    return true;
  }
  bool instalar(bool n) {
    ops += "i";
    if (instalado || falhaInstalar-- > 0) return false;
    instalado = true; e = CAN_PARADO; normal = n;
    return true;
  }
  bool comecar() {
    ops += "c";
    if (!instalado || e != CAN_PARADO || falhaComecar-- > 0) return false;
    e = CAN_A_CORRER;
    return true;
  }
  void esperar(uint32_t) { ops += "."; if (e == CAN_A_RECUPERAR && --recuperar <= 0) e = CAN_PARADO; }
  bool aCorrer(bool n) const { return instalado && e == CAN_A_CORRER && normal == n; }
};

// C3: depois de um bus-off (por exemplo a meio do fecho), o CAN volta a ficar a correr no modo pedido.
static void can_volta_depois_de_bus_off() {
  TwaiFalso d;
  int antes = 0;
  VER(canReinstalar(d, false, antes) && d.aCorrer(false) && antes == CAN_SEM_DRIVER, "arranque: só a ouvir");
  VER(canReinstalar(d, true, antes) && d.aCorrer(true) && antes == CAN_A_CORRER, "passa a normal");
  d.e = CAN_BUS_OFF;                                        // o fecho falhou no bus
  VER(canReinstalar(d, false, antes) && d.aCorrer(false) && antes == CAN_BUS_OFF, "bus-off: volta a só ouvir (%s)",
      d.ops.c_str());
  VER(canReinstalar(d, true, antes) && d.aCorrer(true), "e a seguir continua a mudar de modo");
  d.e = CAN_A_RECUPERAR; d.recuperar = 3;                   // alguém começou a recuperação: espera que pare
  VER(canReinstalar(d, false, antes) && d.aCorrer(false) && antes == CAN_A_RECUPERAR, "a recuperar: espera e volta");
}

// C3: se instalar ou começar falhar, fica sem driver (um estado conhecido) e a tentativa seguinte resulta.
static void can_falha_e_tenta_outra_vez() {
  TwaiFalso d;
  int antes = 0;
  canReinstalar(d, false, antes);
  d.e = CAN_BUS_OFF; d.falhaInstalar = 1;
  VER(!canReinstalar(d, true, antes) && !d.instalado, "instalar falhou: sem driver");
  VER(canReinstalar(d, true, antes) && d.aCorrer(true) && antes == CAN_SEM_DRIVER, "segunda tentativa: normal");
  d.falhaComecar = 1;
  VER(!canReinstalar(d, false, antes) && !d.instalado, "começar falhou: desinstala (%s)", d.ops.c_str());
  VER(canReinstalar(d, false, antes) && d.aCorrer(false), "segunda tentativa: só a ouvir");
  RetomaCan r;
  VER(!r.precisa(CAN_A_CORRER, 1000), "a correr: nada a fazer");
  VER(r.precisa(CAN_SEM_DRIVER, 1000) && r.precisa(CAN_BUS_OFF, 1000) && r.precisa(CAN_PARADO, 1000), "sem driver, "
      "bus-off ou parado: reinstala");
  r.tentou(1000);
  VER(!r.precisa(CAN_BUS_OFF, 1000 + RetomaCan::ESPERA_MS - 1), "não tenta antes de uns segundos");
  VER(r.precisa(CAN_BUS_OFF, 1000 + RetomaCan::ESPERA_MS), "tenta outra vez");
}

int main() {
  trancar_e_destrancar(); printf("trancar_e_destrancar\n");
  tarefa_atrasada_nao_encosta_tramas(); printf("tarefa_atrasada_nao_encosta_tramas\n");
  pedido_novo_substitui(); printf("pedido_novo_substitui\n");
  comandos_invalidos_e_fecho(); printf("comandos_invalidos_e_fecho\n");
  can_volta_depois_de_bus_off(); printf("can_volta_depois_de_bus_off\n");
  can_falha_e_tenta_outra_vez(); printf("can_falha_e_tenta_outra_vez\n");
  printf(falhas ? "FALHAS: %d\n" : "OK\n", falhas);
  return falhas ? 1 : 0;
}
