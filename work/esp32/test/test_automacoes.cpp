// Teste em PC das automações (automacoes.h), contra o painel de mentira e uma CAN de mentira.
// Compilar (em work/esp32): g++ -std=c++17 -Wall -I ccb_sniffer -o <pasta temporária>/t test/test_automacoes.cpp
#include <cstdio>
#include <cstdlib>
#include <cstring>
#include <cstdint>
#include <string>
#include <vector>
#include "automacoes.h"
#include "painel_mentira.h"

static int falhas = 0;
#define VER(cond, ...) do { if (!(cond)) { falhas++; printf("FALHOU %s:%d: ", __FILE__, __LINE__); printf(__VA_ARGS__); printf("\n"); } } while (0)

static std::vector<std::string> registo;
static bool mostrar = getenv("MOSTRAR") != nullptr;
static void guardarLog(const char *s) { registo.push_back(s); if (mostrar) printf("  # %s\n", s); }
static bool noRegisto(const char *t) {
  for (auto &l : registo) if (l.find(t) != std::string::npos) return true;
  return false;
}

// A CAN de conforto de mentira: as tramas a 10 Hz (o 0x3E3 a cada 800 ms), com os valores em unidades normais.
struct Carro {
  bool can = true;                    // false: nenhuma trama
  int rpm = 800;                      // −1: sem 0x353
  bool semAgua = false, sem3E3 = false;
  int ext = 10, inte = 20, agua = 80, vel = 0;   // °C, °C, °C, km/h
  uint8_t bancos = 0;
  bool porta[4] = {}; uint8_t vidro[4] = {};      // vidro: B2 em bruto (× 0,5 %)
  bool semPorta[4] = {};

  void tick(SinaisCarro &s, uint32_t ms) {
    if (!can || ms % 100) return;
    if (rpm >= 0) {
      uint8_t d[6] = {0, (uint8_t)(rpm * 4), (uint8_t)(rpm * 4 >> 8), (uint8_t)((agua + 48) * 4 / 3), 0x7E, 0};
      s.trama(0x353, d, semAgua ? 3 : 6, ms);
    }
    uint8_t e[8] = {0, (uint8_t)((ext + 50) * 2), 0, 0, 0, 0, 0, 0};
    s.trama(0x3E1, e, 8, ms);
    uint16_t v = (uint16_t)(vel * 100 << 1 | 1);
    uint8_t g[8] = {0, (uint8_t)v, (uint8_t)(v >> 8), 0, 0, 0, 0, 0};
    s.trama(0x351, g, 8, ms);
    if (!sem3E3 && ms % 800 == 0) {
      uint8_t i3[5] = {0x0A, 0x0D, (uint8_t)((inte + 50) * 2), bancos, 0};
      s.trama(0x3E3, i3, 5, ms);
    }
    for (int i = 0; i < 4; i++) {
      if (semPorta[i]) continue;
      uint8_t p[5] = {(uint8_t)(porta[i] | (i == 2 ? 4 : 0)), 0, vidro[i], (uint8_t)(vidro[i] ? 0 : 4), 0};
      s.trama(SinaisCarro::ID_PORTA[i], p, 5, ms);
    }
  }
};

static ConfigArranque cfgArr(uint8_t ativo, uint8_t esq, uint8_t vent = 255, uint8_t espera = 10) {
  uint8_t b[8] = {ativo, esq, 255, vent, 0, 0, 0, espera};
  return ConfigArranque::normalizar(b);
}

static ConfigAutomacoes cfgAuto(uint8_t bits, uint8_t aguaC = 60, uint8_t desembMin = 10, uint8_t portaS = 10) {
  ConfigAutomacoes c;
  c.b[0] = bits; c.b[1] = aguaC; c.b[3] = desembMin; c.b[4] = portaS;
  return ConfigAutomacoes::normalizar(c.b);
}

struct Banco {
  MaquinaArranque arr;
  GestorAutomacoes g{arr};
  Painel p;
  Carro car;
  SinaisCarro s;
  uint32_t ms = 1000;
  std::vector<uint32_t> geracoes;     // a geração de cada tecla pedida

  Banco() { arr.log = guardarLog; g.log = guardarLog; g.apl.log = guardarLog; registo.clear(); }

  std::vector<std::pair<uint32_t, int>> correr(uint32_t dur) {
    std::vector<std::pair<uint32_t, int>> teclas;
    for (uint32_t fim = ms + dur; ms < fim; ms += 20) {
      p.tick(ms);
      car.tick(s, ms);
      int kd = g.passo(p.c, ms, p.filaVazia(ms), s);
      if (kd) { p.fila.push_back(kd); teclas.push_back({ms, kd}); geracoes.push_back(g.geracaoViva()); }
    }
    return teclas;
  }

  int quantas(int kd) const {
    int n = 0;
    for (auto &h : p.historico) n += h.first == kd;
    return n;
  }

  // Cada par (tecla, ventilação real antes): nunca Vent. − com o painel no nível 1. E o painel nunca desliga.
  void verVent(const char *caso) const {
    for (auto &h : p.historico) VER(!(h.first == 23 && h.second <= 1), "%s: Vent. − carregado no nível 1", caso);
    VER(p.c.ligado == 1, "%s: o Climatronic desligou-se", caso);
  }
};

// ------------------------------------------------------------------ configuração e sinais

static void normalizar_config() {
  ConfigAutomacoes d;
  uint8_t omissao[8] = {0, 60, 55, 10, 10, 62, 78, 85};
  VER(!memcmp(d.b, omissao, 8), "valores por omissão do design");
  VER(ConfigAutomacoes::normalizar(d.b).igual(d), "os valores por omissão já são canónicos");
  uint8_t zeros[8] = {0};
  ConfigAutomacoes z = ConfigAutomacoes::normalizar(zeros);
  uint8_t ez[8] = {0, 20, 0, 1, 3, 0, 0, 0};
  VER(!memcmp(z.b, ez, 8), "zeros: %02X %02X %02X %02X %02X %02X %02X %02X", z.b[0], z.b[1], z.b[2], z.b[3], z.b[4],
      z.b[5], z.b[6], z.b[7]);
  uint8_t altos[8] = {0xFF, 200, 200, 99, 99, 90, 80, 255};
  ConfigAutomacoes a = ConfigAutomacoes::normalizar(altos);
  uint8_t ea[8] = {0x3F, 110, 100, 30, 60, 90, 90, 100};   // bit 5: o fecho pela app e pelo CAN
  VER(!memcmp(a.b, ea, 8), "altos: %02X %02X %02X %02X %02X %02X %02X %02X", a.b[0], a.b[1], a.b[2], a.b[3], a.b[4],
      a.b[5], a.b[6], a.b[7]);
}

static void sinais_e_carro() {
  SinaisCarro s;
  uint8_t m[6] = {0, 0x80, 0x0C, 172, 0x7E, 0};           // 0x0C80 / 4 = 800 rpm; 172 × 0,75 − 48 = 81 °C
  s.trama(0x353, m, 6, 1000);
  uint8_t e[8] = {0, 120, 0, 0, 0, 0, 0, 0};             // 10 °C
  s.trama(0x3E1, e, 8, 1000);
  uint8_t i3[5] = {0, 0, 140, 0x0B, 0};                  // 20 °C, bancos 3 e 1
  s.trama(0x3E3, i3, 5, 1000);
  uint16_t v = 5000 << 1 | 1;                            // 50 km/h (bits 9–23, × 0,01; o bit 8 sempre a 1)
  uint8_t g[8] = {0, (uint8_t)v, (uint8_t)(v >> 8), 0, 0, 0, 0, 0};
  s.trama(0x351, g, 8, 1000);
  uint8_t fechada[5] = {0x02, 0, 0, 0x04, 0}, tras[5] = {0x04, 0, 0, 0x04, 0};   // 0x4B9: bit 2 sempre a 1
  s.trama(0x381, fechada, 5, 1000);
  s.trama(0x3B5, fechada, 5, 1000);
  s.trama(0x4B9, tras, 5, 1000);
  s.trama(0x4BD, fechada, 5, 1000);
  VER(s.rpm(1500) == 800, "rpm %d", s.rpm(1500));
  VER(s.abertas(1500, false) == 0, "0x4B9 com o bit 2 não é porta aberta");
  VER(s.abertas(1500, true) == 0, "vidros fechados");
  uint8_t o[8];
  codificarCarro(o, s, 1500, true, 0x12, 7);
  uint8_t esp[8] = {120, 140, 121, 50, 0x0B, 0x19, 0x12, 7};   // 0x381 B0 = 02: condutor trancado (B5 bit 4)
  VER(!memcmp(o, esp, 8), "carro: %02X %02X %02X %02X %02X %02X %02X %02X", o[0], o[1], o[2], o[3], o[4], o[5], o[6], o[7]);
  uint8_t aberta[5] = {0x01, 0, 0, 0x04, 0}, vidro4[5] = {0, 0, 4, 0, 0}, vidro11[5] = {0, 0, 11, 0, 0};
  s.trama(0x3B5, aberta, 5, 1600);
  VER(s.abertas(1700, false) == 1, "porta do pendura aberta");
  s.trama(0x3B5, vidro4, 5, 1700);
  VER(s.abertas(1700, true) == 0 && s.abertas(1700, false) == 0, "vidro a 2 %% conta como fechado");
  s.trama(0x3B5, vidro11, 5, 1800);
  VER(s.abertas(1800, true) == 1, "vidro a 5,5 %% aberto");
  codificarCarro(o, s, 1800, false, 0, 8);
  VER(o[5] == 0x1C, "B5 vidro aberto, CAN e trancado (%02X)", o[5]);
  // Sem tramas: tudo 255, sem CAN, e as portas passam a "não se sabe".
  codificarCarro(o, s, 5000, false, 0, 9);
  uint8_t nada[8] = {255, 255, 255, 255, 255, 0, 0, 9};
  VER(!memcmp(o, nada, 8), "sem dados: %02X %02X %02X %02X %02X %02X", o[0], o[1], o[2], o[3], o[4], o[5]);
  VER(s.abertas(5000, false) == -1 && s.rpm(5000) == -1, "sem dados: não se sabe");
  // O 0x3E3 a 800 ms continua fresco 2,5 s depois.
  VER(s.temInt(3500) && !s.temInt(4100), "frescura do interior");
}

// ------------------------------------------------------------------ sem CAN, desligadas

static void sem_can_nao_faz_nada() {
  for (int caso = 0; caso < 2; caso++) {
    Banco b;
    b.arr.configurar(cfgArr(1, 20));
    b.g.frio = cfgArr(1, 3); b.g.quente = cfgArr(1, 24);
    b.g.cfg = cfgAuto(0x1F);
    if (caso == 0) b.car.can = false;                    // nenhuma trama
    else b.car.rpm = -1;                                 // CAN sem o 0x353 (motor desconhecido)
    b.car.agua = 20; b.car.ext = 0; b.car.inte = 45; b.car.porta[0] = true;
    b.p.c.leds12 = b.p.ledsReais = AUTO;
    auto t = b.correr(5 * 60000);
    VER(t.empty(), "caso %d: sem CAN não carrega em nada (%zu teclas)", caso, t.size());
    VER(b.g.aCorrer() == 0, "caso %d: nada a correr", caso);
  }
}

static void arranque_igual_sem_sinais_novos() {
  // Só o 0x353 na CAN (como na v11): o favorito pela temperatura não tem interior e usa o normal.
  Banco b;
  b.arr.configurar(cfgArr(1, 20));
  b.g.frio = cfgArr(1, 3);
  b.g.cfg = cfgAuto(ConfigAutomacoes::FAVORITO);
  b.car.sem3E3 = true;
  b.correr(40000);
  VER(b.p.c.esq == 20, "aplicou o normal (%d)", b.p.c.esq);
  VER(noRegisto("normal (sem temperatura interior)"), "registo diz porquê");
}

static void desligadas_nao_fazem_nada() {
  Banco b;
  b.g.cfg = cfgAuto(0);
  b.car.agua = 20; b.car.ext = 0; b.car.inte = 45;
  b.correr(30000);
  b.car.porta[1] = true;
  auto t = b.correr(5 * 60000);
  VER(b.p.historico.empty() && t.empty(), "todas desligadas: nada (%zu)", b.p.historico.size());
}

// ------------------------------------------------------------------ favorito pela temperatura

static void favorito_pela_temperatura() {
  struct { int inte; uint8_t esq; const char *nome; } casos[] = {{5, 3, "frio"}, {20, 15, "normal"}, {35, 24, "quente"}};
  for (auto &k : casos) {
    Banco b;
    b.arr.configurar(cfgArr(1, 15));
    b.g.frio = cfgArr(1, 3); b.g.quente = cfgArr(1, 24);
    b.g.cfg = cfgAuto(ConfigAutomacoes::FAVORITO);
    b.car.inte = k.inte;
    b.correr(40000);
    VER(b.p.c.esq == k.esq, "interior %d °C: favorito %s (esq. %d)", k.inte, k.nome, b.p.c.esq);
    std::string t = std::string("favorito ") + k.nome;
    VER(noRegisto(t.c_str()), "registo diz %s", t.c_str());
    VER(b.arr.cfg.b[1] == 15, "o normal guardado não muda (ed530004 lê-o)");
  }
}

static void favorito_nada_nao_faz_nada() {
  Banco b;
  b.arr.configurar(cfgArr(1, 15));
  b.g.frio = cfgArr(0, 3);                               // frio em "não fazer nada"
  b.g.cfg = cfgAuto(ConfigAutomacoes::FAVORITO);
  b.car.inte = 5;
  auto t = b.correr(60000);
  VER(t.empty() && b.p.c.esq == 10, "frio em nada: não carrega (%zu teclas)", t.size());
  VER(noRegisto("frio: não fazer nada"), "registo diz porquê");
}

// ------------------------------------------------------------------ arejar

static void arejar_e_depois_o_quente() {
  Banco b;
  b.arr.configurar(cfgArr(1, 15, 0));
  b.g.quente = cfgArr(1, 5, 0);                          // quente: 17 °C e AUTO
  b.g.cfg = cfgAuto(ConfigAutomacoes::AREJAR | ConfigAutomacoes::FAVORITO);
  b.car.inte = 40;
  b.p.ledsReais = b.p.c.leds12 = AUTO | P(11) | P(12);   // ECON e recirculação acesos
  b.correr(30000);
  VER(b.p.c.fan == 12 && !(b.p.c.leds12 & P(1)), "ventilação 12 manual (vent. %d, LEDs %03X)", b.p.c.fan, b.p.c.leds12);
  VER(!(b.p.c.leds12 & P(11)) && !(b.p.c.leds12 & P(12)), "compressor ligado e recirculação desligada (%03X)", b.p.c.leds12);
  VER(b.g.aCorrer() & GestorAutomacoes::B_AREJAR, "B6 bit 4: a arejar");
  VER(b.p.c.esq == 10, "o arranque ainda não começou");
  b.correr(55000);                                       // 87 s depois do motor
  VER(b.p.c.esq == 10, "nada do arranque antes dos 90 s");
  b.correr(40000);
  VER(!(b.g.aCorrer() & GestorAutomacoes::B_AREJAR), "acabou de arejar");
  VER(b.p.c.esq == 5 && (b.p.c.leds12 & P(1)), "depois, o favorito quente (esq. %d, LEDs %03X)", b.p.c.esq, b.p.c.leds12);
  VER(noRegisto("arejar acabou: 90 s") && noRegisto("favorito quente"), "registo");
}

static void arejar_acaba_com_velocidade() {
  for (bool vidroAberto : {false, true}) {
    Banco b;
    b.arr.configurar(cfgArr(1, 20));
    b.g.cfg = cfgAuto(ConfigAutomacoes::AREJAR);
    b.car.inte = 40;
    b.correr(20000);
    b.car.vel = 30;
    if (vidroAberto) b.car.vidro[3] = 120;
    b.correr(30000);                                     // 50 s depois do motor
    if (vidroAberto) VER(b.p.c.esq == 10 && (b.g.aCorrer() & GestorAutomacoes::B_AREJAR), "com um vidro aberto continua");
    else VER(b.p.c.esq == 20 && noRegisto("20 km/h"), "a 30 km/h com os vidros fechados segue para o arranque (%d)", b.p.c.esq);
  }
}

static void arejar_sem_interior_nao_comeca() {
  Banco b;
  b.g.cfg = cfgAuto(ConfigAutomacoes::AREJAR);
  b.car.inte = 40; b.car.sem3E3 = true;
  auto t = b.correr(60000);
  VER(t.empty() && !(b.g.aCorrer() & GestorAutomacoes::B_AREJAR), "sem interior não areja");
}

// ------------------------------------------------------------------ aquecimento à espera do motor

static void aquecimento_caminho_normal() {
  Banco b;
  b.g.cfg = cfgAuto(ConfigAutomacoes::AQUECIMENTO, 60);
  b.car.agua = 30; b.car.ext = 5;
  b.p.ledsReais = b.p.c.leds12 = AUTO | P(12);                 // com a recirculação ligada
  b.correr(30000);
  VER(b.p.c.fan == 2 && (b.p.c.leds12 & P(6)) && (b.p.c.leds12 & P(8)) && !(b.p.c.leds12 & (P(7) | AUTO)),
      "ventilação 2, pés e para-brisas (vent. %d, LEDs %03X)", b.p.c.fan, b.p.c.leds12);
  VER(!(b.p.c.leds12 & P(12)), "recirculação desligada (LEDs %03X)", b.p.c.leds12);
  VER(b.g.aCorrer() & GestorAutomacoes::B_AQUECIMENTO, "B6 bit 1");
  b.correr(60000);
  VER(!(b.p.c.leds12 & P(1)), "ainda sem AUTO com a água fria");
  b.car.agua = 61;
  b.correr(10000);
  VER(b.p.c.leds12 & P(1), "água a 61 °C: AUTO (%03X)", b.p.c.leds12);
  VER(!(b.g.aCorrer() & GestorAutomacoes::B_AQUECIMENTO), "acabou");
  b.verVent("aquecimento");
}

static void aquecimento_condicoes() {
  { Banco b; b.g.cfg = cfgAuto(ConfigAutomacoes::AQUECIMENTO, 60); b.car.agua = 30; b.car.ext = 15;
    auto t = b.correr(60000); VER(t.empty(), "exterior a 15 °C: não começa"); }
  { Banco b; b.g.cfg = cfgAuto(ConfigAutomacoes::AQUECIMENTO, 60); b.car.agua = 60; b.car.ext = 0;
    auto t = b.correr(60000); VER(t.empty(), "água já a 60 °C: não começa"); }
  { Banco b; b.g.cfg = cfgAuto(ConfigAutomacoes::AQUECIMENTO, 60); b.car.agua = 30; b.car.ext = 0; b.car.semAgua = true;
    auto t = b.correr(60000); VER(t.empty() && noRegisto("sem água"), "sem água na CAN: não começa"); }
}

static void aquecimento_desiste_aos_20_min() {
  Banco b;
  b.g.cfg = cfgAuto(ConfigAutomacoes::AQUECIMENTO, 60);
  b.car.agua = 30; b.car.ext = 5;
  b.correr(19 * 60000);
  VER(b.g.aCorrer() & GestorAutomacoes::B_AQUECIMENTO, "aos 19 min ainda espera");
  VER(!(b.p.c.leds12 & P(1)), "aos 19 min ainda sem AUTO");
  b.correr(2 * 60000);
  VER(!(b.g.aCorrer() & GestorAutomacoes::B_AQUECIMENTO) && noRegisto("desiste"), "aos 21 min desistiu");
  VER((b.p.c.leds12 & P(1)) && b.quantas(24) == 1, "ao desistir carrega no AUTO (%d, LEDs %03X)", b.quantas(24),
      b.p.c.leds12);
  b.car.agua = 80;
  b.correr(20000);
  VER(b.quantas(24) == 1, "e não carrega mais");
}

static void aquecimento_nao_desfaz_o_desembaciar() {
  // Favorito frio = "Desembaciar" da app (desembaciador da frente e de trás acesos): o aquecimento não lhe mexe.
  Banco b;
  uint8_t desembaciar[8] = {1, 255, 255, 255, (1 << 5) | (1 << 1) | (1 << 6), (1 << 5) | (1 << 1), 1, 10};
  b.g.frio = ConfigArranque::normalizar(desembaciar);
  b.g.cfg = cfgAuto(ConfigAutomacoes::FAVORITO | ConfigAutomacoes::AQUECIMENTO, 60);
  b.car.inte = 5; b.car.agua = 30; b.car.ext = 0;
  b.correr(60000);
  VER(b.p.c.leds12 & P(9), "desembaciador da frente continua aceso (%03X)", b.p.c.leds12);
  VER(b.p.c.fan == 12, "ventilação 12 (está %d)", b.p.c.fan);
  VER(b.quantas(18) == 0 && !(b.g.aCorrer() & GestorAutomacoes::B_AQUECIMENTO), "o aquecimento não começou");
  VER(noRegisto("desembaciador da frente ligado"), "registo diz porquê");
}

static void aquecimento_desligado_a_meio() {
  Banco b;
  b.g.cfg = cfgAuto(ConfigAutomacoes::AQUECIMENTO, 60);
  b.car.agua = 30; b.car.ext = 5;
  b.correr(30000);
  VER(b.g.aCorrer() & GestorAutomacoes::B_AQUECIMENTO, "a aquecer");
  b.g.cfg = cfgAuto(0, 60);                                    // desligado na app a meio
  b.correr(1000);
  VER(!(b.g.aCorrer() & GestorAutomacoes::B_AQUECIMENTO), "deixa de esperar");
  b.car.agua = 80;
  b.correr(20000);
  VER(!(b.p.c.leds12 & P(1)) && b.quantas(24) == 0, "não carrega no AUTO");
}

// ------------------------------------------------------------------ desembaciador automático

static void desembaciador_caminho_normal() {
  Banco b;
  b.g.cfg = cfgAuto(ConfigAutomacoes::DESEMBACIADOR, 60, 1);   // 1 min
  b.car.ext = 2;                                               // abaixo de 5 °C
  b.correr(20000);
  VER(b.p.c.leds12 & P(5), "desembaciador de trás ligado");
  VER(!(b.p.c.leds12 & P(9)), "o da frente fica como estava");
  VER(b.g.aCorrer() & GestorAutomacoes::B_DESEMBACIADOR, "B6 bit 2");
  b.correr(30000);
  VER(b.p.c.leds12 & P(5), "ainda ligado a meio");
  b.correr(40000);
  VER(!(b.p.c.leds12 & P(5)), "desligado ao fim de 1 min");
  VER(b.quantas(19) == 2 && !(b.g.aCorrer() & GestorAutomacoes::B_DESEMBACIADOR), "dois toques e acabou (%d)", b.quantas(19));
}

static void desembaciador_ja_ligado_nao_mexe() {
  Banco b;
  b.g.cfg = cfgAuto(ConfigAutomacoes::DESEMBACIADOR, 60, 1);
  b.car.ext = 2;
  b.p.ledsReais = b.p.c.leds12 = AUTO | P(5);
  b.correr(3 * 60000);
  VER(b.quantas(19) == 0 && (b.p.c.leds12 & P(5)), "já estava ligado: não mexe");
}

static void desembaciador_quente_la_fora_nada() {
  Banco b;
  b.g.cfg = cfgAuto(ConfigAutomacoes::DESEMBACIADOR, 60, 1);
  b.car.ext = 5;                                               // não está abaixo de 5 °C
  auto t = b.correr(60000);
  VER(t.empty(), "5 °C lá fora: nada");
}

// ------------------------------------------------------------------ pausar o compressor

static void compressor_porta_aberta() {
  Banco b;
  b.g.cfg = cfgAuto(ConfigAutomacoes::COMPRESSOR, 60, 10, 10);
  b.correr(10000);                                             // motor ligado, arranque (nada) já passou
  b.car.porta[0] = true;
  b.correr(9500);
  VER(b.quantas(12) == 0, "9,5 s aberta: ainda não");
  b.correr(2500);
  VER(b.quantas(12) == 1 && (b.p.c.leds12 & P(11)), "mais de 10 s: ECON aceso (%d toques)", b.quantas(12));
  VER(b.g.aCorrer() & GestorAutomacoes::B_COMPRESSOR, "B6 bit 3");
  b.car.porta[0] = false;
  b.correr(4500);
  VER(b.quantas(12) == 1, "fechada há 4,5 s: ainda não");
  b.correr(2500);
  VER(b.quantas(12) == 2 && !(b.p.c.leds12 & P(11)), "fechada há 5 s: ECON apagado outra vez");
  b.correr(2500);                                              // "apagado" só com os LEDs de 2,5 s depois do toque
  VER(!(b.g.aCorrer() & GestorAutomacoes::B_COMPRESSOR), "B6 bit 3 a 0");
}

static void compressor_vidro_aberto() {
  Banco b;
  b.g.cfg = cfgAuto(ConfigAutomacoes::COMPRESSOR, 60, 10, 3);
  b.correr(10000);
  b.car.vidro[2] = 200;
  b.correr(6000);
  VER(b.quantas(12) == 1, "vidro aberto 3 s: ECON (%d)", b.quantas(12));
}

static void compressor_so_desfaz_o_que_fez() {
  Banco b;
  b.g.cfg = cfgAuto(ConfigAutomacoes::COMPRESSOR, 60, 10, 3);
  b.p.ledsReais = b.p.c.leds12 = AUTO | P(11);                 // o condutor já tinha o ECON aceso
  b.correr(10000);
  b.car.porta[1] = true;
  b.correr(20000);
  b.car.porta[1] = false;
  b.correr(20000);
  VER(b.quantas(12) == 0 && (b.p.c.leds12 & P(11)), "ECON já aceso: não mexe");
}

static void compressor_porta_sem_dados() {
  Banco b;
  b.g.cfg = cfgAuto(ConfigAutomacoes::COMPRESSOR, 60, 10, 3);
  b.car.semPorta[3] = true;                                    // um módulo de porta calado: não se sabe
  b.correr(10000);
  b.car.porta[0] = true;
  b.correr(20000);
  VER(b.quantas(12) == 0, "sem saber das quatro portas: não pausa");
}

static void compressor_sem_rotacoes_nao_pausa() {
  Banco b;
  b.g.cfg = cfgAuto(ConfigAutomacoes::COMPRESSOR, 60, 10, 3);
  b.correr(10000);
  b.car.rpm = -1;                                              // as portas chegam, o 0x353 não: não se sabe do motor
  b.car.porta[0] = true;
  b.correr(20000);
  VER(b.quantas(12) == 0, "sem rotações não pausa (%d)", b.quantas(12));
}

static void compressor_nao_pausa_a_arejar() {
  Banco b;
  b.g.cfg = cfgAuto(ConfigAutomacoes::COMPRESSOR | ConfigAutomacoes::AREJAR, 60, 10, 3);
  b.car.inte = 40;
  b.car.vidro[0] = b.car.vidro[1] = 200;                        // abriu os vidros, como a app pede
  b.correr(60000);
  VER(b.quantas(12) == 0 && (b.g.aCorrer() & GestorAutomacoes::B_AREJAR), "a arejar não pausa o compressor");
}

// ------------------------------------------------------------------ compressor: o ECON aceso por nós tem dono até ser reposto

static bool econ(const Banco &b) { return b.p.ledsReais & P(11); }

// Motor ligado, compressor pausado por uma porta aberta (ECON aceso por nós).
static void pausar(Banco &b, int porta = 0, uint8_t portaS = 10) {
  b.g.cfg = cfgAuto(ConfigAutomacoes::COMPRESSOR, 60, 10, portaS);
  b.correr(10000);
  b.car.porta[porta] = true;
  b.correr((portaS + 5) * 1000u);
  VER(econ(b) && b.quantas(12) == 1 && (b.g.aCorrer() & GestorAutomacoes::B_COMPRESSOR), "pausado");
}

// C1: motor desligado com a pausa, e a porta ainda aberta: repõe já o ECON (o painel tem energia com a ignição).
static void c1_motor_desligado_repoe_o_econ() {
  Banco b;
  pausar(b, 1);
  b.car.rpm = 0;
  b.correr(10000);
  VER(!econ(b) && b.quantas(12) == 2, "motor parado: ECON apagado (%d toques)", b.quantas(12));
  VER(!(b.g.aCorrer() & GestorAutomacoes::B_COMPRESSOR), "já não é dono");
  b.car.porta[1] = false; b.car.rpm = 800;
  b.correr(5 * 60000);
  VER(!econ(b) && b.quantas(12) == 2, "viagem seguinte com o compressor ligado (%d)", b.quantas(12));
}

// C1: a marca em NVS. Acende com a pausa, apaga-se com o ECON reposto; e não se apaga se o toque não chegar ao painel.
static void c1_marca_da_pausa() {
  {
    Banco b;
    pausar(b);
    VER(b.g.marca, "pausado: marca ligada");
    b.car.porta[0] = false;
    b.correr(10000);
    VER(!econ(b) && !b.g.marca, "reposto: marca apagada");
  }
  {
    Banco b;
    pausar(b, 1);
    b.p.lerToques = false;                                     // ignição desligada: o painel já não lê as teclas
    b.car.rpm = 0;
    b.correr(60000);
    VER(econ(b) && b.g.marca, "o ECON continua aceso: a marca fica");
    VER(noRegisto("desiste até ao próximo arranque"), "registo diz que desiste");
  }
}

// C1: no arranque seguinte (o ESP32 voltou a ligar com a marca), repõe o ECON antes do arranque e só depois apaga a marca.
static void c1_marca_no_arranque_seguinte() {
  {
    Banco b;
    b.arr.configurar(cfgArr(1, 20, 255, 5));
    b.p.ledsReais = b.p.c.leds12 = AUTO | P(11);
    b.g.marcaGravada();
    b.car.rpm = 0;
    b.correr(20000);
    VER(b.quantas(12) == 0 && b.g.marca, "motor parado: ainda não mexe");
    b.car.rpm = 800;
    b.correr(40000);
    VER(!econ(b) && b.quantas(12) == 1 && !b.g.marca, "ECON reposto e marca apagada (%d)", b.quantas(12));
    VER(!b.p.historico.empty() && b.p.historico.front().first == 12, "o ECON é a primeira tecla (KD%d)",
        b.p.historico.empty() ? 0 : b.p.historico.front().first);
    VER(b.p.c.esq == 20, "e depois o arranque (esq. %d)", b.p.c.esq);
  }
  {
    Banco b;                                                   // o ECON já está apagado: não mexe e apaga a marca
    b.g.marcaGravada();
    b.correr(30000);
    VER(b.quantas(12) == 0 && !b.g.marca, "ECON apagado: nada a repor (%d)", b.quantas(12));
  }
}

// C1: com a ignição desligada o painel pode apagar os LEDs todos com o visor aceso: isso não é "ECON apagado". A marca
// fica e o ECON repõe-se no arranque seguinte, antes do arranque.
static void c1_leds_apagados_nao_apagam_a_marca() {
  Banco b;
  b.arr.configurar(cfgArr(1, 20, 255, 5));
  pausar(b, 1);
  b.car.rpm = 0; b.p.lerToques = false;
  b.correr(4000);                                              // motor parado: a reposição começa
  uint16_t antes = b.p.ledsReais;
  b.p.ledsReais = 0;                                           // ignição desligada: LEDs apagados, visor aceso
  b.correr(60000);
  VER(b.g.marca, "LEDs apagados: a marca fica");
  VER(!noRegisto("o ECON está apagado") && !noRegisto("ECON apagado, compressor ligado"), "não se dá o ECON por apagado");
  b.p.ledsReais = antes; b.p.lerToques = true; b.car.porta[1] = false;
  b.car.rpm = 800;
  size_t n = b.p.historico.size();
  b.correr(40000);
  VER(!econ(b) && !b.g.marca, "arranque seguinte: ECON reposto e marca apagada (LEDs %03X)", b.p.ledsReais);
  VER(b.p.historico.size() > n && b.p.historico[n].first == 12, "o ECON antes do arranque (KD%d)",
      b.p.historico.size() > n ? b.p.historico[n].first : 0);
  VER(b.p.c.esq == 20, "e depois o arranque (esq. %d)", b.p.c.esq);
}

// C2: as tramas de uma porta deixam de chegar com a pausa: ao fim de 5 s repõe (na dúvida, o compressor fica ligado).
static void c2_sem_dados_das_portas_repoe() {
  Banco b;
  pausar(b);
  b.car.semPorta[3] = true; b.car.porta[0] = false;
  b.correr(4000);
  VER(econ(b), "4 s sem a porta: ainda pausado");
  b.correr(6000);
  VER(!econ(b) && b.quantas(12) == 2, "5 s sem a porta: ECON apagado (%d)", b.quantas(12));
  VER(noRegisto("sem dados das portas"), "registo");
}

// C2: uma pausa nunca passa dos 15 min (e não volta a pausar neste arranque).
static void c2_pausa_no_maximo_15_min() {
  Banco b;
  pausar(b);
  b.correr(14 * 60000);
  VER(econ(b), "aos 14 min ainda pausado");
  b.correr(2 * 60000);
  VER(!econ(b) && b.quantas(12) == 2, "aos 16 min ECON apagado (%d)", b.quantas(12));
  b.correr(10 * 60000);
  VER(b.quantas(12) == 2, "com a porta ainda aberta não volta a pausar (%d)", b.quantas(12));
}

// C3: o toque da reposição perde-se: o ECON continua aceso, continua a ser dele e tenta outra vez.
static void c3_retoma_falhada_tenta_outra_vez() {
  Banco b;
  pausar(b);
  b.car.porta[0] = false; b.p.lerToques = false;
  b.correr(12000);
  b.p.lerToques = true;
  b.correr(60000);
  VER(!econ(b), "ECON apagado à segunda tentativa (%d toques)", b.quantas(12));
  VER(!(b.g.aCorrer() & GestorAutomacoes::B_COMPRESSOR), "acabou");
}

// C3: tecla à mão (não o ECON) com a pausa: a automação pára, mas antes repõe o ECON uma vez; uma segunda tecla não
// interrompe essa reposição.
static void c3_tecla_a_mao_repoe_uma_vez() {
  Banco b;
  pausar(b);
  b.g.cancelar("tecla carregada no painel");
  b.correr(1000);
  VER(!b.g.apl.emCurso(), "espera 1,5 s antes de repor (LEDs de agora)");
  for (int i = 0; i < 100 && !b.g.apl.emCurso(); i++) b.correr(20);
  b.g.cancelar("tecla carregada no painel", 17);              // outra tecla com a reposição a correr
  VER(b.g.apl.emCurso() && b.g.geracaoViva() != 0, "a reposição continua (e os seus toques valem)");
  b.car.porta[0] = false;
  b.correr(10000);
  VER(!econ(b) && b.quantas(12) == 2, "ECON reposto uma vez (%d)", b.quantas(12));
  b.car.porta[0] = true;
  b.correr(3 * 60000);
  VER(b.quantas(12) == 2 && noRegisto("repõe o ECON uma vez"), "e depois não mexe (%d)", b.quantas(12));
}

// C3: quem conduz carrega no próprio ECON: não se mexe mais nele.
static void c3_econ_a_mao_nao_mexe() {
  Banco b;
  pausar(b);
  b.g.cancelar("tecla carregada no painel", 12);
  b.car.porta[0] = false;
  b.correr(3 * 60000);
  VER(econ(b) && b.quantas(12) == 1 && !b.g.marca, "ECON de quem conduz: fica (%d)", b.quantas(12));
  VER(noRegisto("ECON carregado à mão"), "registo");
}

// C4: histerese nos vidros (aberto com B2 > 10, fechado com B2 ≤ 2, entre os dois fica como estava).
static void c4_vidros_com_histerese() {
  SinaisCarro s;
  uint32_t t = 1000;
  auto vidro = [&](uint8_t b2) {
    uint8_t d[5] = {0, 0, b2, 0, 0};
    t += 100;
    for (uint32_t id : SinaisCarro::ID_PORTA) s.trama(id, d, 5, t);
    return s.abertas(t, true);
  };
  VER(vidro(5) == 0, "B2 = 5 a partir de fechado: fechado");
  VER(vidro(10) == 0, "B2 = 10: ainda fechado");
  VER(vidro(11) == 1, "B2 = 11: aberto");
  VER(vidro(5) == 1, "B2 = 5 a partir de aberto: aberto");
  VER(vidro(3) == 1, "B2 = 3: ainda aberto");
  VER(vidro(2) == 0, "B2 = 2: fechado");
}

// C4: um vidro a abrir e fechar não liga e desliga o compressor sem fim: no máximo 3 pausas por arranque do motor.
static void c4_no_maximo_3_pausas() {
  Banco b;
  b.g.cfg = cfgAuto(ConfigAutomacoes::COMPRESSOR, 60, 10, 3);
  b.correr(10000);
  for (int i = 0; i < 40; i++) { b.car.vidro[2] = 20; b.correr(8000); b.car.vidro[2] = 0; b.correr(7000); }
  VER(b.quantas(12) == 6 && !econ(b), "10 min a oscilar: 3 pausas e 3 retomas (%d toques)", b.quantas(12));
  VER(noRegisto("não pausa mais"), "registo");
  b.car.rpm = 0; b.correr(5000); b.car.rpm = 800; b.correr(10000);   // arranque seguinte: volta a poder pausar
  b.car.vidro[2] = 20; b.correr(8000);
  VER(b.quantas(12) == 7, "no arranque seguinte pausa outra vez (%d)", b.quantas(12));
}

// C5: o aquecimento fica sem dados da água mais de 10 s a meio (ou sem CAN): AUTO.
static void c5_aquecimento_sem_agua_auto() {
  for (int semCan = 0; semCan < 2; semCan++) {
    Banco b;
    b.g.cfg = cfgAuto(ConfigAutomacoes::AQUECIMENTO, 60);
    b.car.agua = 30; b.car.ext = 5;
    b.correr(60000);
    VER(b.g.aCorrer() & GestorAutomacoes::B_AQUECIMENTO, "caso %d: a aquecer", semCan);
    if (semCan) b.car.can = false; else b.car.semAgua = true;
    b.correr(9000);
    VER(!(b.p.c.leds12 & P(1)), "caso %d: 9 s sem água, ainda à espera", semCan);
    b.correr(8000);
    VER((b.p.c.leds12 & P(1)) && b.quantas(24) == 1, "caso %d: sem água há 10 s, AUTO (LEDs %03X)", semCan, b.p.c.leds12);
    VER(!(b.g.aCorrer() & GestorAutomacoes::B_AQUECIMENTO), "caso %d: acabou", semCan);
  }
}

// C6: a guarda do Vent. − esquece um toque que o visor não mostrou ao fim de 10 s sem mudar.
static void c6_guarda_esquece_ao_fim_de_10_s() {
  GuardaVent g;
  ClimaEstado c;
  auto ver = [&](uint32_t ms) { c.visorMs = ms; g.ver(c, ms); };   // o visor chega em cada passo
  c.fan = 3;
  ver(1000);
  g.carregou(5000);
  ver(14900);
  VER(g.porConfirmar == 1, "9,9 s depois do Vent. −: ainda por confirmar");
  ver(15000);
  VER(g.porConfirmar == 0, "10 s sem o visor mudar: esquecido");
  g.carregou(20000);
  c.fan = 4; ver(28000);                                       // o visor subiu (outra tecla): conta como mudança
  g.carregou(28000);
  c.fan = 4; ver(37900);
  VER(g.porConfirmar == 1, "a contar desde o último Vent. − e a última mudança");
  ver(38000);
  VER(g.porConfirmar == 0, "e esquece 10 s depois");
}

// ------------------------------------------------------------------ segunda revisão (2026-12-08)

// Corre até a automação pedir o ECON (a pausa). Devolve true se pediu.
static bool ateEcon(Banco &b, uint32_t lim) {
  for (uint32_t fim = b.ms + lim; b.ms < fim; b.ms += 20) {
    b.p.tick(b.ms); b.car.tick(b.s, b.ms);
    int kd = b.g.passo(b.p.c, b.ms, b.p.filaVazia(b.ms), b.s);
    if (kd) { b.p.fila.push_back(kd); if (kd == 12) return true; }
  }
  return false;
}

// R2-C1: uma tecla à mão logo depois do toque da pausa, antes de os LEDs serem reescritos. O LED velho (apagado) não
// quer dizer "ECON apagado": a pausa interrompida fica com a marca e a reposição apaga o ECON que ela acendeu.
static void r2_c1_tecla_logo_depois_do_toque_da_pausa() {
  for (uint32_t fase : {0u, 200u, 500u, 800u}) {
    Banco b; b.p.faseLeds = fase;
    b.g.cfg = cfgAuto(ConfigAutomacoes::COMPRESSOR, 60, 10, 10);
    b.correr(10000);
    b.car.porta[1] = true;
    VER(ateEcon(b, 20000), "fase %u: pausa pedida", fase);
    for (uint32_t fim = b.ms + 300; b.ms < fim; b.ms += 20) { b.p.tick(b.ms); b.car.tick(b.s, b.ms); }
    b.g.cancelar("tecla carregada no painel", 21);
    VER(b.g.marca, "fase %u: pausa interrompida: marca por precaução", fase);
    b.car.porta[1] = false;
    b.correr(60000);
    VER(!econ(b) && !b.g.marca && b.quantas(12) == 2, "fase %u: ECON reposto (real %d, marca %d, %d toques)", fase, econ(b),
        b.g.marca, b.quantas(12));
  }
}

// R2-C1: com o motor desligado (rotações de agora abaixo de 400), mesmo nos 3 s em que o motor ainda conta como ligado,
// não se começa uma pausa.
static void r2_c1_motor_desligado_nao_pausa() {
  for (uint32_t fase : {0u, 200u, 500u, 800u}) {
    Banco b; b.p.faseLeds = fase;
    b.g.cfg = cfgAuto(ConfigAutomacoes::COMPRESSOR, 60, 10, 10);
    b.correr(10000);
    b.car.porta[1] = true;
    b.correr(7500);
    b.car.rpm = 0;
    VER(!ateEcon(b, 3500), "fase %u: motor a parar: não pausa", fase);
    b.correr(60000);
    VER(!econ(b) && !b.g.marca && b.quantas(12) == 0, "fase %u: ECON apagado e sem marca (%d toques)", fase, b.quantas(12));
  }
}

// R2-C1: ignição desligada com uma porta aberta: o painel apaga os LEDs todos (visor aceso). Não se pausa às cegas.
static void r2_c1_leds_apagados_nao_pausam() {
  for (uint32_t antes : {7100u, 8000u, 9500u}) {
    Banco b;
    b.g.cfg = cfgAuto(ConfigAutomacoes::COMPRESSOR, 60, 10, 10);
    b.correr(10000);
    b.car.porta[1] = true;
    b.correr(antes);
    b.car.rpm = 0; b.p.ledsApagados = true;
    b.correr(30000);
    VER(b.quantas(12) == 0 && !econ(b), "porta %u ms antes: nenhum ECON com os LEDs apagados (%d)", antes, b.quantas(12));
  }
}

// R2-C1: com o motor a trabalhar mas o ECON desconhecido (LEDs todos apagados com o Climatronic ligado), também não.
static void r2_c1_econ_desconhecido_nao_pausa() {
  Banco b;
  b.g.cfg = cfgAuto(ConfigAutomacoes::COMPRESSOR, 60, 10, 3);
  b.correr(10000);
  b.p.ledsApagados = true;
  b.car.porta[0] = true;
  b.correr(20000);
  VER(b.quantas(12) == 0 && !econ(b), "ECON desconhecido: não pausa (%d)", b.quantas(12));
  b.p.ledsApagados = false;
  b.correr(10000);
  VER(b.quantas(12) == 1 && econ(b) && b.g.marca, "LEDs de volta: pausa (%d)", b.quantas(12));
}

// R2-C1: o efeito do 1.º toque da reposição aparece atrasado, já depois de a máquina pedir o 2.º. O LED apagado que se
// vê é o do 1.º toque e o 2.º ainda vai acender o ECON: não se larga a marca com esse LED (só com os LEDs de 2,5 s
// depois do último toque). Nunca fica o ECON aceso sem dono nem marca.
static void r2_c1_reposicao_com_o_led_atrasado() {
  for (uint32_t fase = 0; fase < 1000; fase += 100) {
    Banco b; b.p.faseLeds = fase;
    pausar(b);
    b.car.porta[0] = false;
    VER(ateEcon(b, 10000), "fase %u: 1.º toque da reposição", fase);
    b.p.ledsCongelados = true;
    VER(ateEcon(b, 4000), "fase %u: 2.º toque (sem efeito à vista)", fase);
    b.p.ledsCongelados = false;
    b.p.c.leds12 = b.p.ledsReais;                              // o efeito do 1.º toque aparece agora
    for (int i = 0; i < 300; i++) {
      b.correr(200);
      VER(!econ(b) || b.g.marca || b.g.pausouEu, "fase %u: ECON aceso sem dono nem marca aos %u ms", fase, b.ms);
      if (econ(b) && !b.g.marca && !b.g.pausouEu) break;
    }
    VER(!econ(b) && !b.g.marca, "fase %u: no fim, ECON apagado (%d toques)", fase, b.quantas(12));
  }
}

// R2-C2: a reposição final do ECON (depois de uma tecla à mão) nunca liga o Climatronic que o condutor desligou; desiste
// e a marca fica para o arranque seguinte.
static void r2_c2_reposicao_nao_liga_o_climatronic() {
  for (uint32_t depois : {1000u, 1700u, 2200u, 3000u}) {
    Banco b;
    b.g.cfg = cfgAuto(ConfigAutomacoes::COMPRESSOR, 60, 10, 10);
    b.p.c.fan = 1; b.p.ventReal = 1;
    b.correr(10000);
    b.car.porta[1] = true; b.correr(14000); b.car.porta[1] = false; b.correr(1000);
    b.p.aplicar(21); b.g.cancelar("tecla carregada no painel", 21);
    b.correr(depois);
    size_t h0 = b.p.historico.size();
    b.p.aplicar(23); b.g.cancelar("tecla carregada no painel", 23);   // Vent. − no 1: desliga o Climatronic
    b.correr(20000);
    int ligar = 0;
    for (size_t i = h0 + 1; i < b.p.historico.size(); i++) {
      int kd = b.p.historico[i].first;
      ligar += kd == 28 || kd == 24 || kd == 29;
    }
    VER(ligar == 0 && b.p.c.ligado == 0, "%u ms: não liga o Climatronic (%d toques de ligar, ligado %d)", depois, ligar,
        b.p.c.ligado);
    VER(!econ(b) || b.g.marca, "%u ms: ECON aceso fica com a marca", depois);
  }
  {
    Banco b;                                                   // marca do arranque anterior, Climatronic desligado
    b.p.c.ligado = 0; b.p.ledsReais = AUTO | P(11);
    b.g.marcaGravada();
    b.correr(40000);
    VER(b.p.historico.empty() && b.p.c.ligado == 0 && b.g.marca, "arranque com o Climatronic desligado: não mexe (%zu)",
        b.p.historico.size());
    VER(noRegisto("Climatronic desligado, não o liga"), "desiste logo, a dizer porquê");
  }
}

// R2-S1: a guarda do Vent. − só esquece com o visor a chegar (blocos 0x42) e parado 10 s; os LEDs não contam.
static void r2_s1_guarda_com_o_visor_calado() {
  GuardaVent g;
  ClimaEstado c;
  auto visor = [&](uint8_t fan, uint32_t ms) { c.fan = fan; c.visorMs = ms; g.ver(c, ms); };
  visor(3, 1000);
  g.carregou(5000);
  visor(3, 5000);
  g.ver(c, 16000);                                             // só os LEDs: o visor é o de há 11 s
  g.ver(c, 30000);
  VER(g.porConfirmar == 1, "visor calado: não esquece (%d)", g.porConfirmar);
  visor(2, 31000);                                             // o visor volta e mostra o Vent. −
  VER(g.porConfirmar == 0, "o visor mostrou-o: confirmado");
  g.carregou(32000);
  visor(2, 33000);
  g.ver(c, 50000);
  VER(g.porConfirmar == 1, "outra vez calado: não esquece");
  visor(2, 50500);                                             // reescrito 10 s depois, parado: perdeu-se
  VER(g.porConfirmar == 0, "visor fresco e parado 10 s: esquece");
}

// R2-C6: a marca do ECON só se dá por gravada com sucesso na NVS; com erro, volta a tentar uns segundos depois.
static void r2_c6_marca_so_gravada_com_sucesso() {
  MarcaNvs m;
  VER(!m.porGravar(false, 1000), "igual ao que está gravado: nada");
  VER(m.porGravar(true, 1000), "marca nova: grava");
  m.resultado(true, false, 1000);
  VER(!m.gravada, "erro: fica o que estava");
  VER(!m.porGravar(true, 2000), "não martela a memória");
  VER(m.porGravar(true, 1000 + MarcaNvs::REPETIR_MS), "volta a tentar");
  m.resultado(true, true, 6000);
  VER(m.gravada && !m.porGravar(true, 7000), "gravada");
  VER(m.porGravar(false, 7000), "apagar: grava logo");
}

// Fecho: o bit 5 das automações (permitir trancar e destrancar) e o trancado do condutor (0x381 B0 bit 1, B5 bit 4).
static void fecho_bit_e_trancado() {
  VER(!ConfigAutomacoes().liga(ConfigAutomacoes::FECHO), "o fecho vem desligado por omissão");
  uint8_t b[8] = {0x20, 60, 55, 10, 10, 62, 78, 85};
  VER(ConfigAutomacoes::normalizar(b).liga(ConfigAutomacoes::FECHO), "bit 5 fica");
  SinaisCarro s;
  uint8_t o[8];
  uint8_t trancada[5] = {0x02, 0, 0, 0, 0}, aberta[5] = {0x00, 0, 0, 0, 0};
  s.trama(0x3B5, trancada, 5, 1000);                           // o pendura trancado não conta
  codificarCarro(o, s, 1100, false, 0, 0);
  VER(!(o[5] & 0x10), "sem o 0x381: 0 (%02X)", o[5]);
  s.trama(0x381, trancada, 5, 1200);
  codificarCarro(o, s, 1300, false, 0, 0);
  VER(o[5] == 0x18, "condutor trancado, com CAN (%02X)", o[5]);
  s.trama(0x381, aberta, 5, 1400);
  codificarCarro(o, s, 1500, false, 0, 0);
  VER(o[5] == 0x08, "destrancado (%02X)", o[5]);
  s.trama(0x381, trancada, 5, 1600);
  codificarCarro(o, s, 2700, false, 0, 0);
  VER(o[5] == 0x00, "0x381 velho: sem dados, 0 (%02X)", o[5]);
}

// ------------------------------------------------------------------ quem conduz manda

static void tecla_a_mao_para_tudo() {
  Banco b;
  b.g.cfg = cfgAuto(ConfigAutomacoes::AQUECIMENTO | ConfigAutomacoes::DESEMBACIADOR | ConfigAutomacoes::COMPRESSOR, 60, 1, 3);
  b.car.agua = 30; b.car.ext = 2;
  b.correr(40000);
  VER(b.g.aCorrer() & GestorAutomacoes::B_AQUECIMENTO, "a aquecer");
  size_t antes = b.p.historico.size();
  b.g.cancelar("tecla carregada no painel");
  VER(b.g.geracaoViva() == 0, "sem geração viva: os toques na fila deitam-se fora");
  b.car.agua = 70; b.car.porta[0] = true;
  auto t = b.correr(3 * 60000);
  VER(t.empty() && b.p.historico.size() == antes, "depois da tecla, nada (%zu teclas)", t.size());
  VER(b.g.aCorrer() == 0, "nada a correr");
  VER(noRegisto("tudo parado"), "registo");
  // Motor desligado 3 s e ligado outra vez: voltam a correr.
  b.car.porta[0] = false; b.car.agua = 30;
  b.p.ledsReais = b.p.c.leds12 = AUTO;
  b.car.rpm = 0;
  b.correr(4000);
  b.car.rpm = 800;
  b.correr(40000);
  VER(b.g.aCorrer() & GestorAutomacoes::B_AQUECIMENTO, "no arranque seguinte volta a aquecer");
}

static void tecla_a_mao_no_arranque_para_as_outras() {
  Banco b;
  b.arr.configurar(cfgArr(1, 20));
  b.g.cfg = cfgAuto(ConfigAutomacoes::AQUECIMENTO, 60);
  b.car.agua = 30; b.car.ext = 2;
  b.correr(13500);                                             // o arranque está a aplicar
  VER(b.arr.emCurso(), "arranque a aplicar");
  b.g.cancelar("comando da app ou do CAN");
  auto t = b.correr(60000);
  VER(t.empty() && b.g.aCorrer() == 0, "nem o arranque nem o aquecimento (%zu)", t.size());
}

// ------------------------------------------------------------------ ventilação: nunca Vent. − no nível 1

static void nunca_vent_menos_no_nivel_1() {
  for (uint32_t atraso : {0u, 1300u}) {
    char caso[64];
    // a) arranque para o 1 e logo a seguir o aquecimento (ventilação 2).
    {
      Banco b;
      b.arr.configurar(cfgArr(1, 255, 1));
      b.g.cfg = cfgAuto(ConfigAutomacoes::AQUECIMENTO, 60);
      b.car.agua = 30; b.car.ext = 0;
      b.p.ventReal = b.p.c.fan = 3; b.p.ledsReais = b.p.c.leds12 = P(7); b.p.atrasoVent = atraso;
      b.correr(90000);
      snprintf(caso, sizeof caso, "arranque 1 + aquecimento, atraso %u", atraso);
      b.verVent(caso);
      VER(b.p.c.fan == 2, "%s: ventilação 2 (está %d)", caso, b.p.c.fan);
    }
    // b) arejar (12) e depois o favorito quente com ventilação 1.
    {
      Banco b;
      b.g.quente = cfgArr(1, 255, 1);
      b.g.cfg = cfgAuto(ConfigAutomacoes::AREJAR | ConfigAutomacoes::FAVORITO);
      b.car.inte = 40;
      b.p.atrasoVent = atraso;
      b.correr(150000);
      snprintf(caso, sizeof caso, "arejar + quente no 1, atraso %u", atraso);
      b.verVent(caso);
      VER(b.p.c.fan == 1, "%s: ventilação 1 (está %d)", caso, b.p.c.fan);
    }
    // c) aquecimento a partir do 6: pára no 2, não passa para o 1.
    {
      Banco b;
      b.g.cfg = cfgAuto(ConfigAutomacoes::AQUECIMENTO, 60);
      b.car.agua = 30; b.car.ext = 0;
      b.p.ventReal = b.p.c.fan = 6; b.p.ledsReais = b.p.c.leds12 = P(7); b.p.atrasoVent = atraso;
      b.correr(60000);
      snprintf(caso, sizeof caso, "aquecimento do 6, atraso %u", atraso);
      b.verVent(caso);
      VER(b.p.ventReal == 2, "%s: fica no 2 (real %d)", caso, b.p.ventReal);
    }
  }
  // d) o arranque acaba com Vent. − ainda por mostrar (visor 4–6 s atrasado) e o aquecimento vem logo a seguir: a
  // guarda é a mesma, por isso o aquecimento não carrega no Vent. − com o painel já no 1.
  for (uint32_t atraso : {4000u, 6000u}) {
    char caso[64];
    Banco b;
    b.arr.configurar(cfgArr(1, 255, 1));
    b.g.cfg = cfgAuto(ConfigAutomacoes::AQUECIMENTO, 60);
    b.car.agua = 30; b.car.ext = 0;
    // Já com os pés e o para-brisas: o aquecimento vai direto à ventilação (outra tecla faria o painel de mentira mostrar logo a
    // ventilação real).
    b.p.ventReal = b.p.c.fan = 3; b.p.ledsReais = b.p.c.leds12 = P(6) | P(8); b.p.atrasoVent = atraso;
    b.correr(90000);
    snprintf(caso, sizeof caso, "arranque 1 + aquecimento, visor %u ms atrasado", atraso);
    b.verVent(caso);
  }
}

// ------------------------------------------------------------------ geração dos toques

static void geracao_por_alvo() {
  Banco b;
  b.arr.configurar(cfgArr(1, 20));
  b.g.cfg = cfgAuto(ConfigAutomacoes::DESEMBACIADOR, 60, 1);
  b.car.ext = 0;
  b.correr(60000);
  VER(b.p.c.esq == 20 && (b.p.c.leds12 & P(5)), "arranque e depois o desembaciador");
  bool zero = false;
  for (uint32_t g : b.geracoes) zero |= g == 0;
  VER(!zero && b.geracoes.size() >= 2, "cada tecla tem geração viva");
  VER(b.geracoes.front() != b.geracoes.back(), "o arranque e o desembaciador têm gerações diferentes");
  VER(b.g.geracaoViva() == 0, "parado: 0");
}

int main() {
  struct { const char *nome; void (*f)(); } testes[] = {
      {"normalizar_config", normalizar_config},
      {"sinais_e_carro", sinais_e_carro},
      {"sem_can_nao_faz_nada", sem_can_nao_faz_nada},
      {"arranque_igual_sem_sinais_novos", arranque_igual_sem_sinais_novos},
      {"desligadas_nao_fazem_nada", desligadas_nao_fazem_nada},
      {"favorito_pela_temperatura", favorito_pela_temperatura},
      {"favorito_nada_nao_faz_nada", favorito_nada_nao_faz_nada},
      {"arejar_e_depois_o_quente", arejar_e_depois_o_quente},
      {"arejar_acaba_com_velocidade", arejar_acaba_com_velocidade},
      {"arejar_sem_interior_nao_comeca", arejar_sem_interior_nao_comeca},
      {"aquecimento_caminho_normal", aquecimento_caminho_normal},
      {"aquecimento_condicoes", aquecimento_condicoes},
      {"aquecimento_desiste_aos_20_min", aquecimento_desiste_aos_20_min},
      {"aquecimento_nao_desfaz_o_desembaciar", aquecimento_nao_desfaz_o_desembaciar},
      {"aquecimento_desligado_a_meio", aquecimento_desligado_a_meio},
      {"desembaciador_caminho_normal", desembaciador_caminho_normal},
      {"desembaciador_ja_ligado_nao_mexe", desembaciador_ja_ligado_nao_mexe},
      {"desembaciador_quente_la_fora_nada", desembaciador_quente_la_fora_nada},
      {"compressor_porta_aberta", compressor_porta_aberta},
      {"compressor_vidro_aberto", compressor_vidro_aberto},
      {"compressor_so_desfaz_o_que_fez", compressor_so_desfaz_o_que_fez},
      {"compressor_porta_sem_dados", compressor_porta_sem_dados},
      {"compressor_sem_rotacoes_nao_pausa", compressor_sem_rotacoes_nao_pausa},
      {"compressor_nao_pausa_a_arejar", compressor_nao_pausa_a_arejar},
      {"c1_motor_desligado_repoe_o_econ", c1_motor_desligado_repoe_o_econ},
      {"c1_marca_da_pausa", c1_marca_da_pausa},
      {"c1_marca_no_arranque_seguinte", c1_marca_no_arranque_seguinte},
      {"c1_leds_apagados_nao_apagam_a_marca", c1_leds_apagados_nao_apagam_a_marca},
      {"c2_sem_dados_das_portas_repoe", c2_sem_dados_das_portas_repoe},
      {"c2_pausa_no_maximo_15_min", c2_pausa_no_maximo_15_min},
      {"c3_retoma_falhada_tenta_outra_vez", c3_retoma_falhada_tenta_outra_vez},
      {"c3_tecla_a_mao_repoe_uma_vez", c3_tecla_a_mao_repoe_uma_vez},
      {"c3_econ_a_mao_nao_mexe", c3_econ_a_mao_nao_mexe},
      {"c4_vidros_com_histerese", c4_vidros_com_histerese},
      {"c4_no_maximo_3_pausas", c4_no_maximo_3_pausas},
      {"c5_aquecimento_sem_agua_auto", c5_aquecimento_sem_agua_auto},
      {"c6_guarda_esquece_ao_fim_de_10_s", c6_guarda_esquece_ao_fim_de_10_s},
      {"tecla_a_mao_para_tudo", tecla_a_mao_para_tudo},
      {"tecla_a_mao_no_arranque_para_as_outras", tecla_a_mao_no_arranque_para_as_outras},
      {"nunca_vent_menos_no_nivel_1", nunca_vent_menos_no_nivel_1},
      {"geracao_por_alvo", geracao_por_alvo},
      {"r2_c1_tecla_logo_depois_do_toque_da_pausa", r2_c1_tecla_logo_depois_do_toque_da_pausa},
      {"r2_c1_motor_desligado_nao_pausa", r2_c1_motor_desligado_nao_pausa},
      {"r2_c1_leds_apagados_nao_pausam", r2_c1_leds_apagados_nao_pausam},
      {"r2_c1_econ_desconhecido_nao_pausa", r2_c1_econ_desconhecido_nao_pausa},
      {"r2_c1_reposicao_com_o_led_atrasado", r2_c1_reposicao_com_o_led_atrasado},
      {"r2_c2_reposicao_nao_liga_o_climatronic", r2_c2_reposicao_nao_liga_o_climatronic},
      {"r2_s1_guarda_com_o_visor_calado", r2_s1_guarda_com_o_visor_calado},
      {"r2_c6_marca_so_gravada_com_sucesso", r2_c6_marca_so_gravada_com_sucesso},
      {"fecho_bit_e_trancado", fecho_bit_e_trancado},
  };
  for (auto &t : testes) {
    t.f();
    printf("%s\n", t.nome);
  }
  printf(falhas ? "FALHAS: %d\n" : "OK\n", falhas);
  return falhas ? 1 : 0;
}
