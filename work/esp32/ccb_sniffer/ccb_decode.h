// Descodificador do bus do painel Climatronic (LC75854 por CCB + HEF4894B).
// Não depende do Arduino: o mesmo código corre no ESP32 e no teste em PC.
//
// Amostras: um byte por transição com os 5 sinais (B_DATA, B_CLK, B_CE, B_DO, B_STR)
// e o instante em ciclos de CPU. O descodificador vê os flancos e reconstrói:
//  - tramas CCB: endereço (8 bits com CE em baixo, LSB primeiro) + dados (com CE em alto);
//    0x42 = escrita no visor, 0x43 = leitura de teclas (a resposta vem no DO);
//  - escritas no HEF4894B: bits no DATA a cada subida do CLOCK, fixados por um impulso no STR;
//  - pedidos de tecla: o DO desce com o CE em baixo.
#pragma once
#include <stdint.h>
#include <stdio.h>
#include <string.h>

#ifndef DEC_PRINTF
#define DEC_PRINTF printf
#endif
// Ganchos para quem quer o conteúdo das tramas (o firmware usa-os para o estado, ver clima_estado.h):
//   DEC_VISOR(bloco, bits, n): escrita 0x42 no visor; bits 0/1 pela ordem do bus.
//   DEC_LEDS(bits12): os 12 LEDs do HEF4894B; bit i = LED na posição i+1.
//   DEC_KEYS(kd): leitura 0x43 com a tecla kd carregada (a primeira diferente do repouso).
#ifndef DEC_VISOR
#define DEC_VISOR(dd, bits, n) do {} while (0)
#endif
#ifndef DEC_LEDS
#define DEC_LEDS(bits12) do {} while (0)
#endif
#ifndef DEC_KEYS
#define DEC_KEYS(kd) do {} while (0)
#endif

enum { B_DATA = 0x01, B_CLK = 0x02, B_CE = 0x04, B_DO = 0x08, B_STR = 0x10 };

struct CcbDecoder {
  static const int MAXB = 256;
  uint32_t cycPerUs = 240;

  uint8_t prev = 0;
  bool havePrev = false;

  uint8_t low[MAXB];  int nLow = 0;                  // bits com CE em baixo (endereço ou HEF)
  uint8_t di[MAXB], dout[MAXB]; int nData = 0;       // bits com CE em alto
  bool inData = false;
  uint8_t addrBits[8]; int nAddrClk = 0;
  uint32_t ms = 0;

  uint32_t hefSR = 0; int hefCount = 0;
  char last42[4][MAXB + 1]; bool have42[4] = {false, false, false, false};
  char lastHef[13]; bool haveHef = false;
  char lastKeys[MAXB + 1]; bool haveKeys = false;

  uint32_t tRise = 0, tFall = 0; bool seenRise = false, seenFall = false;
  uint32_t minHigh = 0xFFFFFFFF, minLow = 0xFFFFFFFF;
  long frames42 = 0, frames43 = 0, framesOther = 0, hefWrites = 0, doReq = 0;
  uint8_t changedMask = 0;

  void beginBurst(uint32_t nowMs) { ms = nowMs; minHigh = minLow = 0xFFFFFFFF; seenRise = seenFall = false; changedMask = 0; }

  void endBurst(int n, uint32_t durCyc, bool full, bool cut = false, uint32_t nsPerSample = 0, uint32_t lost = 0) {
    DEC_PRINTF("[%lu ms] BLOCO %d transicoes, %lu us, mudaram:%s%s%s%s%s, fim D%d C%d E%d O%d S%d", (unsigned long)ms, n,
               (unsigned long)(durCyc / cycPerUs),
               changedMask & B_DATA ? " DATA" : "", changedMask & B_CLK ? " CLOCK" : "", changedMask & B_CE ? " CE" : "",
               changedMask & B_DO ? " DO" : "", changedMask & B_STR ? " STR" : "",
               prev & B_DATA ? 1 : 0, prev & B_CLK ? 1 : 0, prev & B_CE ? 1 : 0, prev & B_DO ? 1 : 0, prev & B_STR ? 1 : 0);
    if (nsPerSample) DEC_PRINTF(", %lu ns/amostra", (unsigned long)nsPerSample);
    if (minHigh != 0xFFFFFFFF && minLow != 0xFFFFFFFF) {
      unsigned long hi = (unsigned long)minHigh * 1000UL / cycPerUs, lo = (unsigned long)minLow * 1000UL / cycPerUs;
      unsigned long khz = (hi + lo) ? 1000000UL / (hi + lo) : 0;
      DEC_PRINTF(", CLOCK min alto %lu ns / baixo %lu ns (~%lu kHz)", hi, lo, khz);
    }
    if (full) DEC_PRINTF(", BUFFER CHEIO");
    if (cut) DEC_PRINTF(", CORTADO aos 60 ms");
    if (lost) DEC_PRINTF(", %lu blocos perdidos ate agora", (unsigned long)lost);
    DEC_PRINTF("\n");
  }

  static void bitsStr(const uint8_t *b, int n, char *out) {
    for (int i = 0; i < n; i++) out[i] = b[i] ? '1' : '0';
    out[n] = 0;
  }
  static void bitsGrouped(const char *s, char *out) {  // "01010101 11001100 ..."
    int j = 0;
    for (int i = 0; s[i]; i++) { if (i && i % 8 == 0) out[j++] = ' '; out[j++] = s[i]; }
    out[j] = 0;
  }
  static void diffList(const char *a, const char *b, char *out, int outLen) {
    int j = 0; out[0] = 0;
    int n = (int)strlen(a), m = (int)strlen(b);
    int k = n < m ? n : m;
    for (int i = 0; i < k && j < outLen - 8; i++)
      if (a[i] != b[i]) j += snprintf(out + j, outLen - j, "%s%d", j ? "," : "", i + 1);
    if (n != m && j < outLen - 20) j += snprintf(out + j, outLen - j, "%s(comprimento %d->%d)", j ? " " : "", n, m);
    if (!j) snprintf(out, outLen, "nenhum");
  }

  void emitCcb() {
    int addr = 0, addrMsb = 0;
    for (int i = 0; i < 8; i++) { addr |= addrBits[i] << i; addrMsb |= addrBits[i] << (7 - i); }
    char s[MAXB + 1], g[MAXB + MAXB / 8 + 2], dl[200];
    if (addr == 0x42) {
      frames42++;
      bitsStr(di, nData, s);
      int dd = nData >= 2 ? (di[nData - 2] << 1) | di[nData - 1] : 0;
      bitsGrouped(s, g);
      DEC_PRINTF("[%lu ms] VISOR 0x42 bloco %d (%d bits): %s\n", (unsigned long)ms, dd, nData, g);
      if (have42[dd]) {
        diffList(last42[dd], s, dl, sizeof dl);
        if (strcmp(dl, "nenhum")) DEC_PRINTF("[%lu ms]   bits mudados no bloco %d: %s\n", (unsigned long)ms, dd, dl);
      }
      strcpy(last42[dd], s); have42[dd] = true;
      DEC_VISOR(dd, di, nData);
    } else if (addr == 0x43) {
      frames43++;
      bitsStr(dout, nData, s);
      int ones = 0;
      for (int i = 1; i < nData; i++) ones += dout[i];
      int rest = nData > 1 ? nData - 1 : 0;
      int idle = ones * 2 > rest ? 1 : 0;   // valor da maioria = tecla não carregada
      char keys[200]; int j = 0, kd = 0; keys[0] = 0;
      for (int i = 1; i < nData && j < 180; i++)
        if (dout[i] != idle) {
          j += snprintf(keys + j, sizeof keys - j, "%s%s%d", j ? "," : "", i <= 30 ? "KD" : "bit", i);
          if (!kd && i <= 30) kd = i;
        }
      if (kd) DEC_KEYS(kd);
      DEC_PRINTF("[%lu ms] TECLAS 0x43 (%d bits) DO: %s\n", (unsigned long)ms, nData, s);
      DEC_PRINTF("[%lu ms]   repouso=%d -> diferente: %s%s\n", (unsigned long)ms, idle, j ? keys : "nenhuma",
                 j ? (idle ? "  (tecla aparece a 0 V)" : "  (tecla aparece a 5 V)") : "");
      strcpy(lastKeys, s); haveKeys = true;
#ifdef DEC_KEYREAD
      DEC_KEYREAD(dout, nData, idle);    // o sketch conta as leituras da tecla que está a carregar
#endif
    } else {
      framesOther++;
      bitsStr(di, nData, s);
      bitsGrouped(s, g);
      DEC_PRINTF("[%lu ms] CCB endereco 0x%02X (MSB-primeiro 0x%02X), %d bits DI: %s\n", (unsigned long)ms, addr, addrMsb, nData, g);
    }
    if (nAddrClk != 8) DEC_PRINTF("[%lu ms]   aviso: %d bits antes do CE subir (esperava 8)\n", (unsigned long)ms, nAddrClk);
  }

  void emitHef() {
    hefWrites++;
    char s[13];
    for (int i = 0; i < 12; i++) s[i] = (hefSR >> (11 - i)) & 1 ? '1' : '0';   // do mais antigo ao mais recente
    s[12] = 0;
    DEC_PRINTF("[%lu ms] LEDS (HEF, %d bits enviados): %s\n", (unsigned long)ms, hefCount, s);
    if (haveHef) {
      char dl[100];
      diffList(lastHef, s, dl, sizeof dl);
      if (strcmp(dl, "nenhum")) DEC_PRINTF("[%lu ms]   LEDs mudados (posicao 1-12): %s\n", (unsigned long)ms, dl);
    }
    strcpy(lastHef, s); haveHef = true;
    uint16_t bits12 = 0;
    for (int i = 0; i < 12; i++) bits12 |= (uint16_t)(s[i] == '1') << i;
    DEC_LEDS(bits12);
  }

  void feed(uint32_t t, uint8_t v) {
    if (!havePrev) { prev = v; havePrev = true; return; }
    uint8_t ch = prev ^ v;
    if (!ch) return;
    changedMask |= ch;

    if (ch & B_CLK) {
      if (v & B_CLK) {                                   // subida do CLOCK: lê DATA e DO
        if (seenFall) { uint32_t d = t - tFall; if (d < minLow) minLow = d; }
        tRise = t; seenRise = true;
        uint8_t bd = (v & B_DATA) ? 1 : 0, bo = (v & B_DO) ? 1 : 0;
        if (v & B_CE) { if (nData < MAXB) { di[nData] = bd; dout[nData] = bo; nData++; } }
        else { if (nLow < MAXB) low[nLow++] = bd; else { memmove(low, low + 1, MAXB - 1); low[MAXB - 1] = bd; } }
        hefSR = (hefSR << 1) | bd; hefCount++;
      } else {
        if (seenRise) { uint32_t d = t - tRise; if (d < minHigh) minHigh = d; }
        tFall = t; seenFall = true;
      }
    }
    if (ch & B_CE) {
      if (v & B_CE) {                                    // CE sobe: os últimos 8 bits eram o endereço
        nAddrClk = nLow;
        for (int i = 0; i < 8; i++) addrBits[i] = (nLow >= 8) ? low[nLow - 8 + i] : 0;
        inData = true; nData = 0; nLow = 0;
      } else {                                           // CE desce: fim da trama
        if (inData) emitCcb();
        inData = false; nData = 0; nLow = 0; hefCount = 0;
      }
    }
    if ((ch & B_STR) && !(v & B_STR)) { emitHef(); hefCount = 0; nLow = 0; }   // o HEF fixa o valor quando o STR desce
    if ((ch & B_DO) && !(v & B_CE)) {
      if (!(v & B_DO)) { doReq++; DEC_PRINTF("[%lu ms] DO desceu: pedido de tecla\n", (unsigned long)ms); }
      else DEC_PRINTF("[%lu ms] DO subiu\n", (unsigned long)ms);
    }
    prev = v;
  }
};
