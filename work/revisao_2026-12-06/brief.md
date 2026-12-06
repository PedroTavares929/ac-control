# Revisão independente da montagem final (ESP32 ↔ painel Climatronic)

## O que se pede
Rever a montagem final desenhada e dizer se está tudo bem ou se há algo errado. Não alteres ficheiros: só lês e escreves o relatório.

Para cada problema: gravidade (**ERRO** = não funciona ou danifica; **RISCO** = pode falhar em certas condições; **MELHORIA**), o que está mal, a prova (ficheiro + página do datasheet ou medição) e a correção concreta. No fim, um veredicto geral numa frase. Se algo não puder ser verificado com o que existe, diz que é incerto em vez de adivinhar. Responde em português de Portugal.

## Onde está o desenho
- `README.md`, secção **1. Montagem final** (tabela de todos os pinos do ESP32, peças, como funcionam os bancos, cuidados) e secção **2** (pontos dos botões 46–53, PC817).
- Imagens: `docs/img/final_geral.png` (ESP32, CD4050, alimentação, 8 PC817), `docs/img/final_bancos.png` (2 × LBA110L + MCP4261), `docs/img/final_pinagem.png` (pinagem vista de cima), `analysis/crops/checklist/pontos_botoes.jpg` (pontos onde soldar).
- Código que gera os desenhos: `work/html_gen/build.py`, funções `svg_final_main`, `svg_final_seats`, `svg_pinouts`.
- Datasheets: `datasheets/` (MCP4261_Microchip.pdf, LBA110L_IXYS.pdf, CD4050B_TI.pdf, PC817_Sharp.pdf, 1N5817-1N5819_Diotec.pdf, ESP32_Espressif.pdf, ESP32-WROOM-32E_Espressif.pdf, LC75854_Sanyo.pdf, HEF4894B_Nexperia.pdf). Notas com páginas: `analysis/datasheet_facts.md`.
- Medições e descodificação: `analysis/validacao_2026-12-05.md`, `analysis/flat_raw_measurements.md`, `analysis/dicionario.md`.

## Factos medidos (não estão em discussão)
- Painel Audi A4 B7 Climatronic (J255). Placa frontal com LC75854 (visor + matriz de teclas, bus CCB) e HEF4894BT (LEDs). Flat de 18 contactos para a placa principal (MCU MC9S12DG256 a 5 V).
- Flat: B8 = GND, C6 = 5 V do painel (presente com o carro acordado, ~0 V com o carro trancado), C3 = DATA, B3 = CLOCK, B2 = CE, C2 = DO, B7 = STR, B9 = 12 V, B5/C5 = cursor dos comandos dos bancos direito/esquerdo.
- DATA, CLOCK, CE, DO têm 100 Ω em série até ao LC75854; DATA/CLOCK/STR têm 1 kΩ até ao HEF. DO e CE têm pull-up de ~10 kΩ para o 5 V na placa frontal. Relógio CCB ~75 kHz. Na leitura de teclas, as teclas soltas saem a 0 (DO puxado a 0 V) e a carregada a 1.
- Matriz: KS3–KS6 = pinos 46–49 do LC75854, KI1–KI4 = pinos 50–53. Cada pista tem uma resistência de 12 kΩ (`123`) em série entre o pino do LC75854 e os botões. Os pontos onde se solda (pads 46–53) ficam depois dessa resistência, do lado dos botões. KI tem pull-down interno de 50–250 kΩ; VIH do KI = 0,6 VDD; KS em repouso todos em alto.
- Comando de cada banco: potenciómetro de 10 kΩ, 7 posições, cursor de 0,47 a 4,57 V (degraus de ~0,67 V); o cursor vai pelo flat (B5/C5) para a placa principal (impedância de entrada desconhecida). O plano é cortar a pista do cursor: ponto A = lado do potenciómetro, ponto B = lado que segue para o flat.
- ESP32 DevKit de 30 pinos (WROOM-32, CP2102), alimentado no pino VIN a partir do C6 através de um 1N5819; regulador de 3,3 V na placa do DevKit.

## Resumo do desenho (confere-o contra as imagens e o código)
- Leitura: CD4050BE com VCC = 3V3 do ESP32, entradas a 5 V: DATA 3→2 (D25), CLOCK 5→4 (D26), CE 7→6 (D27), DO 9→10 (D32), STR 11→12 (D33); pino 14 (entrada livre) a GND; 100 nF entre 1 e 8.
- Botões: 8 PC817, LED = GPIO → 470 Ω → pino 1, pino 2 a GND. L3–L6 (GPIO 16, 17, 18, 19): pino 4 → ponto 46–49, pino 3 → ponto comum. C1–C4 (GPIO 21, 22, 23, 4): pino 4 → ponto comum, pino 3 → ponto 50–53. Carregar = acender um L e um C durante ~150 ms.
- Bancos: MCP4261-103E/P a 5 V (C6): CS ← D5, SCK ← D14, SDI ← D15, SDO livre, SHDN → 5 V, WP → GND, 100 nF entre 14 e 4; pot 0 (8 P0A = 5 V, 9 P0W, 10 P0B = GND) para o banco esquerdo, pot 1 (7 P1A = 5 V, 6 P1W, 5 P1B = GND) para o direito. Um LBA110L por banco: LED do NF (1–2) e LED do NA (3–4), cada um com 220 Ω, ambos do mesmo GPIO (D13 esquerdo, D2 direito). Contacto NF 8–7: 8 = ponto A, 7 = ponto B. Contacto NA 6–5: 6 = ponto B, 5 = cursor do MCP4261. Leitura do comando: ponto A → 47,5 kΩ → D34/D35 → 47,5 kΩ → GND.
- Comportamento pretendido: ESP32 desligado ou parado → NF fechado (o comando físico manda), NA aberto. Comando pela app → o ESP32 põe o cursor do MCP4261 na tensão atual do comando, só depois acende os LEDs (NF abre, NA fecha), e depois muda para o nível pedido.
