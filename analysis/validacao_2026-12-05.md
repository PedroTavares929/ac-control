# Validação na placa frontal — 2026-12-05 (medido pelo utilizador, em resistência, sem alimentação)

| Ponta preta | Ponta vermelha | Esperado | Medido | OK |
|---|---|---|---|---|
| HEF pino 10 | B8 | ~0 Ω | 0,001 Ω | ✅ |
| HEF pino 20 | C6 | ~0 Ω | 0,0001 Ω | ✅ |
| HEF pino 2 | C3 (DATA) | ~1 kΩ | 1,019 kΩ | ✅ |
| HEF pino 3 | B3 (CLOCK) | ~1 kΩ | 1,009 kΩ | ✅ |
| HEF pino 1 | B7 (STR) | ~1 kΩ | 1,015 kΩ | ✅ |
| HEF pino 19 | B6 (OE) | ~1 kΩ | 1,013 kΩ | ✅ |
| C6 | C2 (DO) | ~10 kΩ | 10,01 kΩ | ✅ pull-up do DO |
| C6 | B2 (CE) | OL (hipótese) | 10,01 kΩ | ⚠️ → o CE também tem pull-up de 10 kΩ na placa frontal |
| B8 | C6 | ≫ 0 | 11,38 MΩ | ✅ sem curto |

Conclusão: mapa do flat confirmado neste módulo. Os pads C (fila de cima) e B (fila de baixo) ficam em lados opostos
da ficha, por isso o 10 kΩ no CE não é uma ponte acidental entre pads.
Ainda por responder: número da placa frontal (A2C53100693?) e se este é o módulo onde vai o ESP32.

## Tensões no carro (módulo montado), referência = fio GND (B8)

| Fio | Sinal | ACC on | ACC off |
|---|---|---|---|
| vermelho dir. C6 | 5 V | 5 V | 5 V |
| amarelo dir. C2 | DO | 5 V | 5 V |
| verde dir. C3 | DATA | 8,2 mV | 4,63 V |
| verde esq. B3 | CLOCK | −0,8…−0,9 mV | 0,22 mV |
| vermelho esq. B2 | CE | −1,1 mV | 0,48 V |
| azul B7 | STR | −1 mV | — |
| amarelo esq. B6 | OE | 195,2 mV | 0,2 mV |
| branco esq. B5 | banco D | 0,769 V | 0,77 V |
| branco dir. C5 | banco E | 0,526 V | 0,52 V |

Carro trancado: tudo ~0 V, incluindo o 5 V (C6) — a centralina desliga o painel quando o carro dorme.

Conclusões: módulo saudável (DO alto). C2 = DO confirmado. Bus parado em repouso (provável: o MCU só escreve quando algo muda). Ao acordar, o LC75854 arranca do zero → o MCU tem de enviar o estado completo; o ESP32 deve estar a escutar nesse momento (alimentar pelo 12 V permanente, acordar com o 5 V do painel).

## Bancos aquecidos (no carro, ACC ligado), referência = GND

| Posição | Banco esquerdo (condutor) C5 | Banco direito B5 |
|---|---|---|
| 0 | 0,543 V | 0,470 V |
| 1 | 1,244 V | 1,119 V |
| 2 | 1,914 V | 1,90 V |
| 3 | 2,57 V | 2,55 V |
| 4 | 3,20 V | 3,20 V |
| 5 | 3,87 V | 3,84 V |
| 6 | 4,57 V | 4,53 V |

Comando de 7 posições, degraus de ~0,67 V; posição ≈ (V − 0,5)/0,67.

## Luzes ligadas (brilho no máximo, AC desligado, bancos a 0)
C5 0,5 V · C2 DO 5 V · C3 DATA 6,1 mV · C6 5 V · B2 CE −3 mV · B6 OE 0,34 V (era 0,195 V com luzes desligadas) · B3 CLOCK −3 mV · B5 0,467 V · B7 STR −3,1 mV

## OE (B6) no carro
Roda de iluminação: máx 0,349 V, mín 0,175 V; luzes desligadas 0,175 V. Não muda com AC, recirculação, ECON, AUTO, ↑, face, ↓.
Conclusão: OE = brilho (PWM) dos LEDs de estado; não é preciso para o ESP32.

## DO (C2) com botões
Sem tocar 5,0 V; qualquer botão mantido carregado 3,70–3,80 V (recirculação, AUTO, ECON, desembaciadores, temp −/+, ↑/face/↓); ao largar volta a 5 V.
Conclusão: leitura de teclas do LC75854 funciona; C2 = DO confirmado.

## Atividade do bus no carro (multímetro, média)
| Fio | Repouso | A carregar botões |
|---|---|---|
| CLOCK (B3) | 0,8 mV | ~100 mV (ECON, ↓); ~170 mV (temp −/+) |
| CE (B2) | 0,1 mV | 135 mV (↓); 0,2–0,3 V (temp −/+) |
| DATA (C3) | 8–10 mV | 22 mV (↓); ~80 mV (temp +) |
| STR (B7) | 0 mV | ~1 mV (impulso demasiado curto para o multímetro) |

Conclusão: bus calado em repouso; fala quando há teclas/mudanças. Próximo: analisador lógico (CH0 DATA, CH1 CLOCK, CH2 CE, CH3 DO, CH4 STR, CH5 5 V C6).

## Outras medições do utilizador (registo, 5 de dezembro)

- **LC75854, resistência de cada pino ao pad do flat** (numeração assumida a partir da marca errada, por isso os números dos pinos não são fiáveis):
  64 → C3: 1,6 MΩ · 63 → B3: 71 kΩ · 62 → B2: 71,8 kΩ · 61 → C2: 67 kΩ · 59 → B8: 130 kΩ · 56 → C6: 23 kΩ · 55: sem pista ligada.
- **Díodo Vishay SD 78A** (placa principal, entrada da alimentação): 6,28 kΩ num sentido e OL no outro (modo Ω); 0,522 V num sentido e OL no outro (modo díodo) → díodo bom.
- **Chip "M60"** da placa principal: marcação 42712G / BH734 → Infineon TLE4271-2G.
- **Pistas seguidas na placa frontal:** B1 e B4 sem ligação, B5 = banco direito, C5 = banco esquerdo, C7 = LEDs dos visores, C8 = LEDs dos bancos (~10 kΩ ao GND).
- **Módulo avariado (só registo):** DO a 0,41 V e B4 com 1,95 V vindos da placa principal.
