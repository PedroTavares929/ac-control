// Teste em PC do estado decifrado no firmware (clima_estado.h).
// Compilar (em work/esp32): g++ -std=c++17 -Wall -I ccb_sniffer -o <pasta temporária>/t test/test_estado.cpp
#include <cstdio>
#include <cstring>
#include <cstdint>
#include <string>
#include "clima_estado.h"
#include "visor_casos.h"

static int falhas = 0;
#define VER(cond, ...) do { if (!(cond)) { falhas++; printf("FALHOU %s:%d: ", __FILE__, __LINE__); printf(__VA_ARGS__); printf("\n"); } } while (0)

static void darVisor(ClimaEstado &c, const char *const blocos[4], uint32_t ms) {
  for (int b = 0; b < 4; b++) {
    uint8_t bits[256]; int n = (int)strlen(blocos[b]);
    for (int i = 0; i < n; i++) bits[i] = blocos[b][i] == '1';
    c.visor(b, bits, n, ms);
  }
}

static uint16_t ledsDe(const char *s) {   // "100100000000" -> bit i = posição i+1
  uint16_t v = 0;
  for (int i = 0; i < 12 && s[i]; i++) if (s[i] == '1') v |= 1u << i;
  return v;
}

static void casos_registos() {
  for (int k = 0; k < N_CASOS; k++) {
    const CasoVisor &cv = CASOS[k];
    ClimaEstado c;
    darVisor(c, cv.blocos, 1000);
    if (cv.esq >= 0) VER(c.esq == cv.esq, "registo %d (%s): esq %d, esperado %d", k, cv.nota, c.esq, cv.esq);
    if (cv.dir >= 0) VER(c.dir == cv.dir, "registo %d (%s): dir %d, esperado %d", k, cv.nota, c.dir, cv.dir);
    VER(c.fan == cv.fan, "registo %d (%s): ventilação %d, esperado %d", k, cv.nota, c.fan, cv.fan);
    VER(!c.repouso, "registo %d (%s): não está em repouso", k, cv.nota);
    // °F: a nota é "esq/dir" com os valores escritos à mão; LO e HI não dizem a unidade
    const char *barra = strchr(cv.nota, '/');
    if (cv.esq > 0 && cv.esq < 26 && barra)
      VER(c.fahr == (barra[-1] == 'F'), "registo %d (%s): °F = %d", k, cv.nota, c.fahr);
  }
  printf("casos_registos: %d registos\n", N_CASOS);
}

// Muda um bit D (1–164) nas cadeias dos blocos: D1–D44 no bloco 0, depois 40 por bloco.
static void porBitD(std::string b[4], int d, char v) {
  if (d <= 44) b[0][d - 1] = v;
  else b[(d - 45) / 40 + 1][(d - 45) % 40] = v;
}

// LO e HI em °F: o painel acende o indicador °F (D81 esq., D9 dir.) em vez do °C (D115, D43). Os registos de LO e HI
// são todos em °C, por isso estes casos trocam os indicadores e esperam o mesmo índice.
static void fahr_lo_hi() {
  int n = 0;
  for (int k = 0; k < N_CASOS; k++) {
    const CasoVisor &cv = CASOS[k];
    if (strcmp(cv.nota, "LO/LO") && strcmp(cv.nota, "HI/LO")) continue;
    std::string b[4] = {cv.blocos[0], cv.blocos[1], cv.blocos[2], cv.blocos[3]};
    porBitD(b, 81, '1'); porBitD(b, 115, '0'); porBitD(b, 9, '1'); porBitD(b, 43, '0');
    const char *pb[4] = {b[0].c_str(), b[1].c_str(), b[2].c_str(), b[3].c_str()};
    ClimaEstado c;
    darVisor(c, pb, 1000);
    VER(c.fahr, "%s em °F: indicador °F", cv.nota);
    VER(c.esq == cv.esq && c.dir == cv.dir, "%s em °F: esq %d dir %d, esperado %d %d", cv.nota, c.esq, c.dir, cv.esq, cv.dir);
    n++;
  }
  VER(n == 3, "casos LO/HI encontrados: %d", n);
  printf("fahr_lo_hi: %d casos\n", n);
}

static void repouso() {
  ClimaEstado c;
  darVisor(c, CASOS[5].blocos, 1000);
  VER(c.esq != 255, "antes do repouso há leitura");
  static const char *zeros[4] = {
    "00000000000000000000000000000000000000000000000000000000", "00000000000000000000000000000000000000000000000000000001",
    "00000000000000000000000000000000000000000000000000000010", "00000000000000000000000000000000000000000000000000000011"};
  darVisor(c, zeros, 2000);
  VER(c.repouso, "visor apagado = repouso");
  VER(c.esq == 255 && c.dir == 255, "visor apagado: sem leitura certa (esq %d dir %d)", c.esq, c.dir);
  VER(c.fan == 0, "visor apagado: ventilação 0 (%d)", c.fan);
  printf("repouso\n");
}

static void ligado() {
  ClimaEstado c;
  VER(c.ligado == -1, "arranca desconhecido");
  c.fan = 1;
  c.leds(ledsDe("100100000000"), 0);
  VER(c.ligado == 1, "LEDs acesos sem Vent. − antes = ligado");
  VER(c.tecla(23, 100) == 0 && c.tecla(23, 120) == 0, "1.ª e 2.ª leitura não contam");
  VER(c.tecla(23, 140) == 23, "3.ª leitura seguida conta");
  VER(c.tecla(23, 160) == 0, "a 4.ª leitura não volta a contar");
  VER(c.ligado == 1, "Vent. − no nível 1 com LEDs acesos: espera pelos LEDs");
  c.leds(0, 1500);
  VER(c.ligado == 0, "LEDs apagados até 3 s depois = desligado");
  c.leds(ledsDe("000001000000"), 2000);
  VER(c.ligado == 0, "LEDs ainda a chegar menos de 3 s depois não religam");
  c.tecla(28, 3000); c.tecla(28, 3020);
  VER(c.ligado == 0, "Vent. + com 2 leituras não conta");
  VER(c.tecla(28, 3040) == 28 && c.ligado == 1, "Vent. + liga");

  ClimaEstado d;
  d.fan = 1;
  d.tecla(23, 0); d.tecla(23, 20); d.tecla(23, 40);
  VER(d.ligado == 0, "Vent. − no nível 1 com os LEDs já apagados = desligado logo");

  ClimaEstado e;
  e.tecla(24, 0); e.tecla(24, 20); VER(e.tecla(24, 200) == 0, "leitura mais de 100 ms depois recomeça a contagem");
  VER(e.tecla(24, 220) == 0 && e.tecla(24, 240) == 24 && e.ligado == 1, "AUTO esq. liga");
  e.tecla(29, 1000); e.tecla(21, 1020); VER(e.tecla(29, 1040) == 0, "outra tecla pelo meio recomeça a contagem");

  ClimaEstado f;
  f.fan = 4; f.leds(ledsDe("100100000000"), 0);
  f.tecla(23, 100); f.tecla(23, 120); f.tecla(23, 140);
  f.leds(0, 500);
  VER(f.ligado == 1, "Vent. − acima do nível 1 não desliga");
  printf("ligado\n");
}

static void can_bytes() {
  ClimaEstado c;
  c.esq = 12; c.dir = 26; c.fan = 5; c.leds12 = ledsDe("100001000001"); c.ligado = 1;
  uint8_t b[8];
  c.can6E1(b, false, 9);
  const uint8_t esperado[8] = {43, 254, 5, 0x05, 0x03, 9, 0, 0};
  VER(!memcmp(b, esperado, 8), "0x6E1: %02X %02X %02X %02X %02X %02X %02X %02X", b[0], b[1], b[2], b[3], b[4], b[5], b[6], b[7]);
  c.ligado = 0;
  c.can6E1(b, true, 10);
  VER(b[2] == 0 && b[4] == (0x01 | 0x10), "desligado: B2 = 0 e B4 sem o bit 1 (B2 %d B4 %02X)", b[2], b[4]);
  c.esq = 0; c.dir = 255; c.ligado = -1;
  c.can6E1(b, false, 11);
  VER(b[0] == 0 && b[1] == 255 && b[2] == 5 && (b[4] & 0x02), "LO = 0, sem leitura = 255, desconhecido conta como ligado");
  printf("can_bytes\n");
}

static void can_fahr() {
  ClimaEstado c;
  c.esq = 11; c.dir = 1; c.fahr = true;   // 70 °F e 60 °F
  uint8_t b[8];
  c.can6E1(b, false, 0);
  VER(b[0] == 140 && b[1] == 120 && (b[4] & 0x08), "°F: B0 %d B1 %d B4 %02X", b[0], b[1], b[4]);
  printf("can_fahr\n");
}

int main() {
  casos_registos();
  fahr_lo_hi();
  repouso();
  ligado();
  can_bytes();
  can_fahr();
  if (falhas) { printf("%d FALHAS\n", falhas); return 1; }
  printf("OK\n");
  return 0;
}
