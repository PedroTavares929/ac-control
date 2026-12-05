# Medições em bruto do utilizador (conversa ChatGPT, turnos 24–92)

Transcrição fiel das medições feitas com o multímetro, **sem** as interpretações do ChatGPT.
Numeração dos contactos do flat = numeração do utilizador (1–18). **Ainda não está ancorada:**
não sabemos qual é o contacto 1 nem como as duas filas da ficha são contadas.

Unidades: o utilizador escreve `m` para megaohm (MΩ) segundo a interpretação do ChatGPT (nunca confirmado);
`k` = kΩ; números sem unidade são ambíguos. Medições anteriores ao turno 46 podem estar contaminadas
(o utilizador admitiu tocar em dois contactos da ficha ao mesmo tempo).

## 1. Entre chips (placa frontal, sem alimentação) — turnos 24–28

| Ligação | Continuidade | Resistência | Pontas invertidas |
|---|---|---|---|
| HEF pino 10 ↔ LC pino 59 | apita | 0.002 | — |
| HEF pino 20 ↔ LC pino 56 | apita | 0.003 | — |
| HEF pino 2 ↔ LC pino 64 | não | 1.111 (k) | 1116 (escrito "kΩ", quase de certeza Ω) |
| HEF pino 3 ↔ LC pino 63 | não | 1.109 (k) | 1109 |

## 2. Varrimentos chip → contacto do flat

### Turno 30 — a partir de HEF pino 2 (antes da validação; fiabilidade baixa)
2: 4.5M · 10: 16.5M · 11, 12: 4.6M · 16: **1.106k** · restantes (1,3–9,13–15,17,18): OL

### Turno 32
LC pino 64 → 16: **100 Ω** · HEF pino 3 → 16: OL · HEF pino 2 → 16: 1100 (k?)

### Turno 34 — a partir de LC pino 63
6: 10.56M · 7: **99.7 Ω** · 10: 16.5M · 13: 10M · 15: 10M · 17: 10M · restantes OL

### Turno 36
HEF pino 3 → 7: **1.009k**

### Turno 38 — a partir de LC pino 62 (CE?), LC pino 61 (DO?), HEF pino 1 (STR?)
| Flat | LC 62 | LC 61 | HEF 1 |
|---|---|---|---|
| 1 | OL | 1.8 (?) | OL |
| 2 | OL | 8M | OL |
| 3 | OL | 19M | **1.01k** |
| 4 | OL | 9.91k | OL |
| 5 | OL | OL | OL |
| 6 | 32.8k | OL | OL |
| 7 | OL | OL | OL |
| 8 | **100 Ω** | OL | OL |
| 9 | OL | OL | OL |
| 10 | 1.8M | 1.8M | 16M |
| 11 | 8.8M | 8.8M | OL |
| 12 | 9M | 9M | OL |
| 13 | por medir | **9.91k** | 10M |
| 14 | OL | OL | OL |
| 15 | OL | **33.9k** | 10M |
| 16 | OL | OL | OL |
| 17 | OL | **100 Ω** | 10 (?) |
| 18 | OL | OL | OL |

### Turno 40
HEF 1 → 17: OL · HEF 2 → 16: 1.01k · HEF 19 → HEF 20: OL · HEF 19 → HEF 10: 16.26M · HEF 1 → LC 61: 10.45M

### Turno 44 (antes da validação)
HEF 10 → 6: 3.30M · HEF 10 → 14: OL · HEF 10 → 3: 9.95k · 4 ↔ 13: OL · HEF 19 → 13: 9.5M · HEF 10 ↔ LC 59: 0.001

### Turno 48 — repetição com pontas isoladas (validado)
LC 64 → 16: 100 · HEF 2 → 16: 1.01 · LC 63 → 7: 99.7 · HEF 3 → 7: 1.009 · LC 62 → 8: 100 · LC 61 → 17: 100 · HEF 1 → 3: 1.01

### Turno 50 — varrimento validado a partir de HEF 10 (GND), HEF 20 (VDD), HEF 19 (OE)
| Flat | GND (HEF 10) | VDD (HEF 20) | OE (HEF 19) |
|---|---|---|---|
| 1 | OL | OL | OL |
| 2 | **0.01** | 8M | OL |
| 3 | 8M | OL | OL |
| 4 | 8M | 20M | **1.001k** |
| 5 | OL | OL | OL |
| 6 | 3.3M | 23M | 10M |
| 7 | 4.4M | 22M | OL |
| 8 | 3.22M | **10.02k** | 10 (?) |
| 9 | **46.6k** | 8M | OL |
| 10 | 5.84M | 1.7 (M?) | 15M |
| 11 | **9.95k** | 8M | OL |
| 12 | **9.965k** | 8M | OL |
| 13 | 3.20M | **0.1 Ω** | 10 (?) |
| 14 | OL | OL | OL |
| 15 | 3.23M | **22.1k** | 10M |
| 16 | 4.?M | OL | OL |
| 17 | 3.20M | **10.01k** | 10M |
| 18 | OL | OL | OL |

### Turno 52 — confirmação final
HEF 10 → 2: 0.001 · LC 59 → 2: 0.001 · HEF 20 → 13: 0.001 · LC 56 → 13: 0.001 · HEF 19 → 4: 1.001k · HEF 20 → 10: 1.7M

## 3. Circuitos analógicos (turnos 62–90)

- **G56 (sensor de temperatura interior):** cilindro (MELF) entre A e B = 12.97k; A → 13: 12.97k; B → 13: ~0; A → 2: OL; B → 2: 8M; A ↔ ponto dourado: 0.001; A vai a um terminal do G56; o outro terminal (S2) vai ao **flat 15**.
- **Flat 1:** vai a alguns LEDs (retroiluminação, segundo o utilizador).
- **Flat 5 / 14:** potenciómetros dos bancos aquecidos (direito / esquerdo), segundo o utilizador.
- **Flat 10:** entra num cilindro MELF (R1 = 1.496k) e num chip de 6 pinos (U1) junto à ventoinha V42. Nó comum: C1 (baixo), R1-B, R2 (baixo), U1-D1. R1-A → 2: 6M; R1-A → 13: 1.8 (?); C1 cima → 13: 1.8M; R2 cima → 2: 5M, → 13: 12M.
- **Ventoinha V42 (4 pinos):** pino 1 ↔ R2 cima, R3 cima, Q2-C; pino 2 ↔ R3 baixo, U1-E3, U1-E2, U1-D2; pino 3 ↔ Q1-C, C1 baixo; pino 4 ↔ U1-E2. V42-2 ↔ V42-4: 263 Ω; V42-3 → 10: 10.12k; V42-1 → 2: OL; V42-2 → 2: 5M; V42-1/2 → 13: 12.3M.
- **Flat 6, 9, 18:** o utilizador diz que "não ligam a nada" na placa frontal.

## 4. Tensões com o módulo alimentado na bancada (turno 92)

12 V injetados nas fichas do carro, sem ligação ao carro. LCDs apagados; luzes e ventoinha a funcionar.
O flat tinha sido ligado invertido numa ocasião anterior.

| Flat | V DC | | Flat | V DC |
|---|---|---|---|---|
| 1 | 12 V | | 10 | 1 V |
| 2 | 6.4 mV | | 11 | 0.5 V |
| 3 | 2 mV | | 12 | 3.2 mV |
| 4 | 2.85 V | | 13 | 5 V |
| 5 | 5 V | | 14 | 5 V |
| 6 | 1.95 V | | 15 | 0.7 mV |
| 7 | 0.38 V | | 16 | 26 mV |
| 8 | 0.39 V | | 17 | 0.41 V |
| 9 | 1.13 V | | 18 | 1.19 mV |
