# Inventário de chips — Audi A4 B7 Climatronic (J255)

Fontes: 4 agentes de visão sobre as 50 fotos + 3 fotos extra (relatórios `photos_*.md`, recortes em `crops/`),
verificação manual de alguns recortes. Estado: **confirmado** (marcação lida sem ambiguidade),
**provável** (parcialmente legível), **por confirmar** (o utilizador tem a placa na mão).

## Placas
| Placa | Identificadores |
|---|---|
| Principal (traseira) | PCB `A2C53062913 D` (Continental/VDO), fabricante PCB `KALEX3`, etiqueta `531892750` |
| Frontal (botões/LCD) | PCB `A2C53100693 0?`, etiqueta `532 161820`, fabricante PCB `KCE` |

## Placa frontal
| Chip | Marcação | Encapsulamento | Função | Estado | Datasheet |
|---|---|---|---|---|---|
| Sanyo **LC75854** (E ou W) | lido pelo utilizador na placa: `LC75854-7RX3` (foto: `LC75?54` com reflexos) | QFP-64 | Driver LCD 1/4 duty + matriz de teclas, bus CCB | confirmado (E e W têm a mesma pinagem, datasheet p.5–6) | ✅ `LC75854_Sanyo.pdf` |
| NXP **HEF4894BT** | `HEF4894BT` / `L7D2E6 05` / `UnG07322` | SO-20 | Shift register 12 bits, saídas open-drain para LEDs | confirmado | ✅ `HEF4894B_Nexperia.pdf` |
| Rede de resistências `102` | 4 × 1 kΩ | array | Série nas entradas do HEF (pinos 1–3, e provavelmente o 19) | confirmado | — |
| Rede `101` | 4 × 100 Ω | array | Provável série nas linhas do LC75854 (DI/CL/CE/DO) | provável | — |
| Resistências `122`/`112` (8×1.2k, 2×1.1k) | — | 1206 | Limitação de corrente dos LEDs nas saídas do HEF | provável | — |
| 6 pinos junto à ventoinha (U1) | `1C5?` (pouco legível, fotos F1/F2/F5) | SOT-23-6 | Circuito da ventoinha V42 (irrelevante para o ESP32) | por identificar | — |
| SOT-23 junto à ficha | `W25?` | SOT-23 | Talvez NXP PDTC123JT (NPN com resistências) | **por confirmar** | — |
| SOT-23 junto à ventoinha | `6B` + código de data (foto F3) | SOT-23 | **BC817-25** (NPN) | confirmado (código 6B) | ✅ `BC817_Nexperia.pdf` |
| SOT-23 junto à ventoinha | `A4W` (foto F4) | SOT-23 | **BAV70** (díodo duplo, cátodo comum) | provável (código A4) | ✅ `BAV70_Nexperia.pdf` |
| MELF junto à ficha | castanho, amarelo?/laranja?, preto, vermelho, castanho | MiniMELF | 14.0 kΩ ou **13.0 kΩ** (se a 2.ª banda for laranja) — o cilindro do circuito G56 mediu 12.97 kΩ, pode ser esta peça | por confirmar | — |
| MELF (lado dos botões, 3×) | vermelho-castanho-preto-vermelho-azul-castanho | MELF | 162 Ω? | provável | — |
| Ficha do flat | Micro-MaTch, 2 × 9 = **18 contactos**, sem marca de pino 1 | — | Ligação às placas | confirmado (contagem) | — |

## Placa principal
| Chip | Marcação | Qtd | Função | Estado | Datasheet |
|---|---|---|---|---|---|
| Freescale **MC9S12DG256CPV** | `MC9S12DG256` / `CPV` / `0L01Y` / `…C0734` | 1 | Microcontrolador HCS12, LQFP-112 | confirmado ("CFV" numa foto é leitura errada: PV = LQFP-112) | ✅ `MC9S12DG256_NXP.pdf` |
| Infineon **TLE4208G** | `TLE 4208 G` / `NP738074.04` / `0724` | 3 | Ponte H para motores das comportas | confirmado | ✅ `TLE4208G_Infineon.pdf` |
| NXP **TJA1054T** | `TJA1054T` / `N7H7K906` / `Hn607381` | 1 | Transceiver CAN de baixa velocidade (conforto) | confirmado (recorte p32 verificado; a leitura "TJA1041T" de outro agente era de uma foto desfocada) | ✅ `TJA1054_NXP.pdf` |
| ST **L9637D** | `L9637D` / `9738` | 1 | Transceiver K-line (diagnóstico) | confirmado | ✅ `L9637_ST.pdf` |
| ON **MC74HC4851A** | `HC4851A` / `PAC734` | 1–3 | Multiplexer analógico de 8 canais | confirmado (1), provável (3) | ✅ `MC74HC4851A_onsemi.pdf` |
| ON **LM2901D** | `LM2901D` | 1 | Comparador quádruplo | confirmado por um agente; o outro não conseguiu distinguir de LM2902 | ✅ `LM2901_TI.pdf` |
| ON **LM2902D** | `LM2902D` / `PAC735` | 1 | Amplificador operacional quádruplo | confirmado | ✅ `LM2902_TI.pdf` |
| Infineon **BSP452** | `S 0737` / `BSP452` | 1 | Interruptor high-side (SOT-223) | confirmado | ✅ `BSP452_Infineon.pdf` |
| ST **L7805AB** (D2PAK) | `L7805AB2T` / `GK1L5 VU` / `CHN 737` (foto G04) | 1 | Regulador de 5 V (não está verificado qual dos dois reguladores alimenta o VDD do flat) | confirmado | ✅ `L78_ST.pdf` |
| ST **LM2903** | `2903` / ST `E7Z39` (fotos G10/G11) | 1 | Comparador duplo | confirmado | ✅ `LM2903_ST.pdf` |
| Infineon **BTS6?1L1** (TO-263-7, marca do molde `T31`) | `BTS6?1L1` / `AD732` (fotos G01/G02) | 1 | Interruptor high-side duplo; muito provavelmente **BTS611L1** | provável | ✅ `BTS611L1_Infineon.pdf` |
| Infineon **TLE4271-2G** (TO-263-7, marca do molde `M60`) | `42712G` / `BH734`, lido pelo utilizador na placa | 1 | Regulador de 5 V (550 mA) com reset e watchdog, provavelmente a alimentação do MCU | confirmado | ✅ `TLE4271-2_Infineon.pdf` |
| Díodo Vishay (SMC) junto ao BSP452 | `SD` / `78A` (foto G16) | 1 | Díodo de proteção/retificador da alimentação; código "SD" aparece nas tabelas de retificadores Vishay | provável | — |
| Díodo Vishay (SMB) | `S4` / `79A` (fotos #29, G09) | 1 | Díodo de proteção (TVS ou retificador), tipo exato não confirmado | por confirmar | — |
| BAS21 | `JS?` | 3–4 | Díodo de comutação (SOT-23) | provável | ✅ `BAS21_Diodes.pdf` |
| Ressoador cerâmico | `400.A` (foto G08) | 1 | Relógio do MCU, provavelmente **4,00 MHz** | provável | — |
| Ficha do flat (placa principal) | 2 × 9 = 18 pinos, **ponto de tinta vermelha numa ponta** | — | — | confirmado | — |

## Cruzamento com o painel (screenshot de referência)
- 16 botões no painel ↔ 16 teclas tácteis na placa frontal ✔
- 10 janelas de LED de estado no painel (AUTO esq., recirculação, ECON, OFF, ↑, ventilação face, ↓, AUTO dir., desembaciador frente, desembaciador trás) ↔ **10 resistências de limitação (8×`122` + 2×`112`) nas saídas do HEF4894BT** (12 saídas, 10 usadas) ✔ — confirma que o HEF controla os LEDs de estado.
- Botões sem LED: ventilação −/+, temperatura esq. −/+, temperatura dir. −/+.
- Este módulo é a versão **sem bancos aquecidos**.
- Ainda por mapear: que KS/KI (matriz do LC75854) corresponde a cada botão, e que saída QP do HEF corresponde a cada LED.

## Pontos de atenção físicos (fotos)
- **Placa principal: depósito granular castanho (~2 mm) no terminal do díodo Vishay `SD 78A`, ao lado do BSP452** (#20, #26, #27, G01, G06, G15, G16). Está no circuito de entrada da alimentação. Parece corrosão / migração eletroquímica. Díodo medido pelo utilizador em 2026-12-05: 6,28 kΩ num sentido e OL no outro (modo Ω); em modo díodo 0,522 V num sentido e OL no outro → díodo de silício bom. Como havia 12 V e 5 V no flat, provavelmente **não** é a causa da avaria. Falta limpar e confirmar a soldadura (~0 Ω terminal→pista; OL depósito→cobre vizinho).
- Placa principal: resíduo esbranquiçado/azul-esverdeado no canto superior esquerdo (#31, #34) — limpar com IPA e ver.
- Placa principal: fibras entre dois dos teus fios soldados (grupo 4) — limpar e medir continuidade.
- Placa frontal: risco na máscara junto a um LED (#05–#07, #13, #14) — pistas parecem contínuas.
