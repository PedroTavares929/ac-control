# Dicionário do painel (descodificado a 2026-12-05, gravação `analysis/captures/sessao_20261205_203346.log`)

## Bus
- Relógio CCB ~75 kHz (alto ~5,9 µs, baixo ~7,3 µs) → cada bit ~13 µs.
- Visor (0x42): os 4 blocos são reescritos a cada ~5 s e quando algo muda. LEDs (HEF): a cada ~1 s.
- Endereço CCB enviado LSB primeiro (0x42 / 0x43 confirmados).
- Bloco 0, controlo (bits 45–54): K0K1 = 01 (KS1/KS2 usados como segmentos, KD1–KD10 sempre 0), SC = 0 com o visor ligado,
  SC = 1 com o painel em repouso (visor apagado, todos os segmentos a 0).

## Teclas (leitura 0x43, resposta no DO)
Na leitura, as teclas **não carregadas saem a 0 (DO puxado a 0 V pelo LC75854)** e a tecla carregada sai a **1 (5 V)**.
O 1.º bit é sempre 1. KD = 5 × (KS − 1) + KI.

| Botão | KD | KS | KI |
|---|---|---|---|
| Recirculação | 11 | KS3 | KI1 |
| ECON | 12 | KS3 | KI2 |
| Recirculação automática | 13 | KS3 | KI3 |
| Desembaciador frente | 14 | KS3 | KI4 |
| Ar ↑ (para-brisas) | 16 | KS4 | KI1 |
| Ar → (face) | 17 | KS4 | KI2 |
| Ar ↓ (pés) | 18 | KS4 | KI3 |
| Desembaciador trás | 19 | KS4 | KI4 |
| Temp. esq. + | 21 | KS5 | KI1 |
| Temp. esq. − | 22 | KS5 | KI2 |
| Ventilação − | 23 | KS5 | KI3 |
| AUTO esq. | 24 | KS5 | KI4 |
| Temp. dir. + | 26 | KS6 | KI1 |
| Temp. dir. − | 27 | KS6 | KI2 |
| Ventilação + | 28 | KS6 | KI3 |
| AUTO dir. | 29 | KS6 | KI4 |

O pedido de tecla repete-se a cada ~20 ms enquanto o botão está carregado (o MCU lê sempre a mesma tecla).

Confirmado a 2026-12-06 (`analysis/captures/sessao_20261206_163526.log`): os 16 carregados pelos PC817 (150 ms) foram lidos no bus, e cada botão com LED acendeu o LED da tabela abaixo (o KD13 acendeu a posição 10, Recirc. automática).

## LEDs de estado (HEF4894B, posição 1–12 pela ordem de chegada dos bits)
Confirmado pelo utilizador no carro a 2026-12-05 (e coerente com a gravação).

| Posição | LED |
|---|---|
| 1 e 4 | AUTO (acendem os dois com AUTO esq.) |
| 5 | Desembaciador trás |
| 6 | Ar ↓ (pés) |
| 7 | Ar → (face) |
| 8 | Ar ↑ (para-brisas) |
| 9 | Desembaciador frente |
| 10 | Recirculação automática |
| 11 | ECON |
| 12 | Recirculação |
| 2, 3 | sem uso |

## Visor (escrita 0x42)
Numeração: bits D1–D164 do LC75854 (bloco 0 = D1–D44, bloco 1 = D45–D84, bloco 2 = D85–D124, bloco 3 = D125–D164).
O pino de segmento Sn usa D(4n−3)…D(4n) (COM1–COM4).

- **Temperatura esquerda:** pinos S19–S36 (D73–D144). Valores: LO, 16,0 … 28,0 (passos de 0,5), HI.
  Os algarismos não são 7 segmentos simples; a leitura faz-se por tabela de padrões (65 bits): `analysis/visor_tabela.json`.
  Testado com 27/27 registos.
- **Temperatura direita:** o mesmo desenho, 18 pinos antes: S1–S18 (D1–D72) = esquerda − 72 bits.
  Confirmado nos 6 valores registados (LO, 16,0–18,0); os restantes vêm da tabela esquerda.
- **Ventilação:** 12 barras. A 1.ª (D157) está sempre acesa com a ventilação ligada; as outras acendem por esta ordem
  a cada toque no +: D158, D159, D160, D156, D155, D154, D153, D149, D150, D151, D152. Nível = barras acesas (1–12).
  D148 também fica sempre aceso (provavelmente o ícone da ventoinha).
- **Fahrenheit** (2026-12-06): LO, 60 … 84 °F (passos de 1), HI, com os mesmos algarismos nas mesmas posições.
  LO e HI são iguais nas duas unidades. Indicador da unidade: esquerda D81 = °F e D115 = °C; direita D9 = °F e D43 = °C.
  Registos em `analysis/captures/visor_registos.jsonl`; a tabela lê 163/163 registos (°C e °F, os dois lados).
- Por descodificar: ícones (setas de distribuição do ar, AUTO no visor, etc.).
