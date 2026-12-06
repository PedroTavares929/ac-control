# Revisão independente da montagem final: Claude Opus

Data: 2026-12-06. Revisão feita só em leitura. Não abri as outras revisões (`revisao_gpt-astra-*`, logs do codex, `analysis/review_codex_*`).

## O que foi verificado

- **Desenhos:** `docs/img/final_geral.png`, `final_bancos.png`, `final_pinagem.png`, `analysis/crops/checklist/pontos_botoes.jpg`. Também, de passagem, `pc817_matriz.png`, `pc817_ligacao.png` e `os_teus_fios.jpg`.
- **Texto:** `README.md`, secções 1 e 2 (com passagem pelas 3 a 6).
- **Código:** `work/html_gen/build.py` (`svg_final_main`, `svg_final_seats`, `svg_pinouts`, `LEFT30`/`RIGHT30`, `PINOF`, `BANDS`).
- **Datasheets:** lidos com `pdftotext -layout`. As figuras foram vistas como imagem com `pdftoppm`:
  - PC817, p.7
  - MCP4261, p.1
  - LC75854, p.5
  - Diotec, p.2

**Coerência pino a pino: sem discrepâncias.** Conferi cada ligação nos três desenhos, na tabela "Todos os pinos do ESP32", na tabela PC817 da secção 2 e no código:
- ESP32: D25/26/27/32/33, 16/17/18/19/21/22/23/4, D5/D14/D15, D13/D2, D34/D35, VIN/GND/3V3 e os pinos livres.
- CD4050: 3→2, 5→4, 7→6, 9→10, 11→12, 14 a GND, 1/8.
- MCP4261: 1–14.
- LBA110L: 1–8.
- PC817: 1–4.
- Pontos 46–53.

**A ordem dos pinos do DevKit de 30 pinos no desenho está correta.**
- Esquerda: EN, VP, VN, 34, 35, 32, 33, 25, 26, 27, 14, 12, 13, GND, VIN.
- Direita: 23, 22, TX0, RX0, 21, 19, 18, 5, 17, 16, 4, 2, 15, GND, 3V3.

**Os códigos de cores das resistências estão corretos** (`BANDS`): 220 Ω = vermelho-vermelho-preto-preto-castanho; 470 Ω = amarelo-violeta-preto-preto-castanho; 47,5 kΩ = amarelo-violeta-verde-vermelho-castanho.

**Os PNG são cerca de 3 minutos mais antigos que o `build.py`, mas o conteúdo bate com o código atual.**

**Pinagens confirmadas nos datasheets:**
- **CD4050B** (CD4050B_TI.pdf p.3–4): 1 VCC; entradas 3/5/7/9/11/14 → saídas 2/4/6/10/12/15; 8 VSS; 13 e 16 NC.
- **PC817** (PC817_Sharp.pdf p.2): 1 ânodo, 2 cátodo, 3 emissor, 4 coletor.
- **MCP4261 PDIP-14** (MCP4261_Microchip.pdf p.1 e p.27, Tabela 3-1):
  - 1 CS, 2 SCK, 3 SDI, 4 VSS
  - 5 P1B, 6 P1W, 7 P1A
  - 8 P0A, 9 P0W, 10 P0B
  - 11 /WP, 12 /SHDN, 13 SDO, 14 VDD
  - /WP e /SHDN são ativos em baixo (barra no desenho da p.1). Por isso WP a GND protege a EEPROM e SHDN a 5 V deixa o chip a funcionar. A proteção não bloqueia a escrita no wiper volátil (p.30).
- **LBA110L** (LBA110L_IXYS.pdf p.1):
  - 1/2 = controlo do NF; 3/4 = controlo do NA.
  - 8/7 = polo NF; 6/5 = polo NA.
- **LC75854** (LC75854_Sanyo.pdf p.5): 46–48 = KS3–KS5 (topo), 49 = KS6, 50–53 = KI1–KI4 (lado esquerdo). Bate com o método de contagem da secção 2.

**Orientação dos PC817: correta.** A corrente vai do KS (alto) → 12 kΩ → L (C→E) → ponto comum → C (C→E) → 12 kΩ → KI (pull-down).
- Num L o coletor fica no KS e o emissor no comum. Num C o coletor fica no comum e o emissor no KI. Os dois conduzem no sentido direto.
- **Tensão inversa num PC817 apagado:** um L apagado cujo KS esteja em baixo enquanto o comum está alto vê no máximo ~4,8 V E→C. O BVECO mínimo é 6 V (PC817 p.4), por isso não há condução.
- **O tr/tf de 18 µs (PC817 p.4) não interessa aqui.** Os dois PC817 ficam acesos de forma estática durante ~150 ms. O LC75854 varre cada KS durante ~64 T ≈ 1,3 ms (valor derivado: varrimento de 384 T para 6 KS, LC p.12) e precisa de ≥ 800 T ≈ 13–20 ms (LC p.12), muito abaixo dos 150 ms.

---

## ERRO

Nenhum. Não encontrei nada que impeça o funcionamento ou que danifique peças, tal como está desenhado.

---

## RISCO

### R1. Margem do nível no KI ao carregar pelo PC817 (pull-down de 50 kΩ no pior caso)

**O que está mal.** O caminho de um "botão" pelos optos tem 24 kΩ em série (12 kΩ + 12 kΩ), mais 2 × VCE(sat), antes do pull-down do KI. O KI só lê alto acima de VIH2 = 0,6 VDD = 3,0 V.

**Prova.**
- **Dados:**
  - LC75854 p.2: VIH2 = 0,6 VDD.
  - LC75854 p.3: RPD = 50/100/250 kΩ; VOH1 do KS = VDD − 1,2 (mín.) a −500 µA.
  - PC817 p.4: VCE(sat) ≤ 0,2 V.
  - PC817 p.7, Fig.10/12: ~0,06–0,1 V típico. As curvas são a IF = 20 mA/IC = 1 mA e IC ≥ 0,5 mA; para IF ≈ 4,5 mA e IC ≈ 60 µA é uma extrapolação.
  - KS em alto em repouso (facto medido do brief). Os ~5 V do README §2, passo 4, são o valor esperado, não uma medição registada.
- **Fórmula:** V(KI) ≈ (V_KS − 2·VCE) · RPD / (RPD + 24 kΩ). A corrente é ~60 µA, por isso a queda no KS é pequena.

  | Caso | V(KI) | Margem sobre 3,0 V |
  |---|---|---|
  | Botão real, RPD = 50 kΩ | 5,0 × 50/74 = 3,38 V | |
  | PC817, RPD = 50 kΩ, VCE = 0,1–0,2 V | 3,11–3,24 V | só 0,1–0,25 V |
  | PC817, RPD = 100 kΩ | ≈ 3,7 V | |
  | PC817, RPD = 250 kΩ | ≈ 4,2 V | |

- **Pior caso:** com o KS a 4,6–4,8 V (VOH1 abaixo de VDD a carga baixa, valor que o datasheet não dá) e RPD = 50 kΩ, a tensão desce abaixo de 3,0 V.
- O botão real funciona com o mesmo chip, por isso o mais provável é que funcione. Mas os optos tiram 0,1–0,3 V à margem, e o RPD de cada pino KI é desconhecido.

**Correção.**
1. **Antes de soldar os 8 PC817, testar a margem no carro.** Juntar o ponto 46 a cada um dos 50, 51, 52, 53 **através de uma resistência de 6,8 kΩ** em vez de um curto. 6,8 kΩ a ~60 µA ≈ 0,4 V, mais do que a queda dos dois optos. Se as 4 colunas registarem a tecla (LED muda ou DO desce), os PC817 funcionam com margem.
2. **Se alguma coluna falhar, ligar os coletores dos L3–L6 ao lado do LC75854 da resistência de 12 kΩ do KS.** Usar o terminal da resistência `123` do lado do chip, não o pino do QFP. O lado KI fica onde está.
   - O caminho fica com 12 kΩ + RPD: V(KI) ≈ 4,6 × 50/62 = 3,7 V.
   - Os KS são "unbalanced CMOS" e não se estragam em curto (LC p.6); IOUT3 máx. = 1 mA (LC p.2).
   - No pior cenário (L aceso + botão físico de outro grupo), a corrente fica limitada por pelo menos 12 kΩ: < 0,45 mA.
3. **Corrigir a frase do README §2 "o PC817 funciona igual a um botão".** Funciona como um botão com ~0,1–0,3 V a mais de queda.

### R2. Orçamento de corrente do 5 V do painel (C6) e risco de reset da centralina

**O que está mal.** O ESP32 passa a tirar do C6 o seu consumo (BLE, CPU), mais ~30 mA de LEDs. Não se sabe que regulador alimenta o C6 nem que folga tem.

**Prova.**
- **Consumo do ESP32:**
  - ESP32_Espressif.pdf p.52, Tabela 5-4: até 240 mA a transmitir em 802.11b.
  - ESP32_Espressif.pdf p.19: fonte recomendada ≥ 500 mA.
  - Só com BLE o pico é menor, mas não está medido neste projeto.
- **Regulador do C6:** `analysis/chips.md` linha 40: "não está verificado qual dos dois reguladores alimenta o VDD do flat". Os candidatos são o L7805AB e o TLE4271-2G.
- **Se for o TLE4271-2** (o 5 V do MCU), o reset do MCU dispara com VQ < VRT = 4,5–4,8 V (TLE4271-2_Infineon.pdf p.8). Uma descida do C6 provocada pelos picos do ESP32 através do flat pode reiniciar a centralina.
- **Cadeia de alimentação do DevKit:**
  - O 1N5819 deixa cair ~0,3–0,4 V a 0,1–0,3 A (Diotec p.2, curva típica). O VIN fica em ~4,6 V.
  - O LDO do DevKit não é conhecido, e o projeto não tem o datasheet dele. Num AMS1117 típico a queda anda por ~1 V (valor genérico, sem fonte no projeto). Fica pouca folga para os 3,3 V. **Incerto**, porque o regulador do DevKit não está identificado.

**Correção.**
1. **Medir antes de fechar o painel.** Com osciloscópio (ou o mínimo do multímetro) no C6, durante o arranque do ESP32 e com BLE a anunciar ou ligado, o C6 tem de ficar sempre ≥ 4,8 V.
2. **No firmware, usar só BLE** (Wi-Fi desligado).
3. **Pôr 22–47 µF + 100 nF no VIN, depois do díodo.** O díodo impede que este condensador pese no C6 fora do arranque.
4. **Se o C6 descer, alimentar o ESP32 pelos 12 V permanentes com um conversor buck.** Os 12 V vêm do pino D12 da ficha exterior do J255, borne 30 (README §4), que não é o D12 do ESP32. O B9 do flat não está confirmado como permanente. O C6 passa a ser só uma entrada de "painel acordado", por divisor para o VP·36.
   - **Decisão de desenho para o dono:** consumo com o carro trancado vs. carga no 5 V do painel.

### R3. CD4050 com entradas de 5 V e VCC de 3,3 V: o datasheet contradiz-se

**O que está mal.** A leitura depende de as entradas do CD4050 aceitarem tensões acima do VCC.

**Prova.**
- **A contradição:**
  - CD4050B_TI.pdf p.1: "VIH can exceed the VCC supply voltage when these devices are used for logic-level conversions".
  - CD4050B_TI.pdf p.17 (aplicação, fora da especificação): "Inputs are not overvoltage tolerant … input clamp diodes to VCC".
- O que se sabe da família diz que a p.1 está certa (só há proteção para VSS), mas o PDF do projeto não o garante.
- Se houvesse díodo para o VCC, as linhas do bus estão ligadas no flat diretamente às saídas push-pull do MCU. A corrente iria para o 3V3 do ESP32 sem limite, sobretudo no arranque, quando o 3V3 ainda não subiu.
- **Fora isto, o CD4050 serve.**
  - VCC mínimo 3 V (p.6).
  - tPLH/tPHL máx. 140/110 ns a 5 V (p.11). A 3,3 V não há dados; mesmo 2–3 vezes mais continua muito abaixo do meio bit de ~6,7 µs (75 kHz).
  - Nenhuma saída vai a pinos de arranque do ESP32: 25, 26, 27, 32 e 33 não são strapping (ESP p.22, via `datasheet_facts.md`).

**Correção.**
1. **Pôr uma resistência de 10 kΩ em série em cada uma das 5 entradas** (pinos 3, 5, 7, 9, 11), do lado do flat.
   - Com CIN ≤ 7,5 pF (p.11), τ ≈ 75 ns: sem efeito a 75 kHz.
   - Se houver díodos para o VCC, a corrente fica limitada a < 0,2 mA.
   - Também protege o bus contra um erro de ligação.
   - Atualizar a tabela de peças: mais 5 × 10 kΩ.
2. **Teste de bancada:** ESP32 sem alimentação (sem USB, sem VIN) e painel ligado. O teste passa se o pino 1 do CD4050 ficar a ~0 V e o C2 (DO, com pull-up de 10 kΩ) continuar a 5,0 V. Um díodo para o VCC puxava o DO para baixo de forma visível.

### R4. Pinos D5/D14/D15 puxados para 5 V pelo MCP4261 enquanto o ESP32 arranca

**O que pode falhar.** A condição que pode correr mal é o caso só-USB (ponto 2 da correção). Fora disso é sobretudo uma imprecisão do README. O README §1 diz que as entradas do MCP4261 têm puxadores de ~16 kΩ para 5 V e que a corrente é ~0,1 mA, mas só trata o caso em que o ESP32 está a puxar a 3,3 V.
- No reset e no arranque estes GPIO estão em alta impedância. O puxador leva-os a ~3,3 V + díodo ≈ 3,8 V, acima do VIH máx. = VDD + 0,3 V (ESP32 p.52).
- O valor de 16 kΩ só está especificado para o CS (MCP4261 p.9: RCS = 16 kΩ, 170 µA a VCS = 3 V). No SCK e no SDI o puxador "smart" não tem valor dado (p.27, nota 2).

**Prova.** MCP4261 p.1 ("Internal weak pull-up on all digital inputs"), p.9 e p.27; ESP32 p.52.

**Correção.**
1. **Na prática é corrente de injeção de ~0,1 mA por pino durante o arranque.** Aceitável, mas o README deve dizê-lo: "durante o arranque os pinos ficam a ~3,8 V por ~0,1 mA; o 16 kΩ é o valor do CS".
2. **Caso só-USB** (bancada, painel desligado): o ESP32 põe 3,3 V no CS/SCK/SDI de um MCP4261 com VDD = 0. As entradas são "HV tolerant" (p.27), por isso não deve haver alimentação de volta para o C6. **Incerto**, porque o datasheet não descreve a proteção com VDD = 0. Na bancada, manter os pinos SPI em baixo ou o MCP4261 fora da placa.
3. **Boot do ESP32:** o GPIO5 e o GPIO15 são strapping com pull-up (ESP p.22). O puxador do MCP4261 mantém-nos altos, que é o valor por omissão. Está bem, e o D12 continua livre.

### R5. Corrente dos LEDs dos LBA110L e passagem NF/NA

**O que está mal.**

*a) Corrente.* Cada GPIO (D13, D2) alimenta 2 LEDs com 220 Ω cada.
- **Típico:** 2 × (3,3 − 1,36)/220 ≈ 17,6 mA.
- **Pior caso por LED:** (2,64 − 1,5)/220 = 5,2 mA. Mesmo à justa acima dos 5 mA garantidos para comutar (LBA110L p.2: IF ≤ 5 mA, VF ≤ 1,5 V).
- **Esse VOH ≥ 2,64 V só está garantido com a força de saída no máximo** (ESP32 p.52: até ~40 mA por pino no domínio VDD3P3_RTC, a descer para ~29 mA com vários pinos a fornecer corrente). O GPIO13 (RTC_GPIO14) e o GPIO2 (RTC_GPIO12) são desse domínio (ESP32 p.14–15). Com a força por omissão (nível 2, ~20 mA), o pior caso pode ficar abaixo dos 5 mA.
- **GPIO2:** em muitos DevKit tem também o LED azul da placa (incerto nesta placa).

*b) Passagem.* O NF e o NA comutam do mesmo GPIO, por isso a ordem depende dos tempos internos (LBA110L p.2: ton/toff ≤ 3 ms).
- **Valores típicos.** São as escalas dos histogramas da p.3 (Form-A) e da p.5 (Form-B), sem garantia:
  - Ao acender: o NF abre em ~0,25–0,75 ms e o NA fecha em ~0,15–0,65 ms. As gamas sobrepõem-se, por isso tanto pode haver sobreposição como folga.
  - Ao apagar: o NA abre em ~0,03–0,23 ms e o NF fecha em ~0,10–0,30 ms. É provável uma folga de ~0,1–0,3 ms com o ponto B a flutuar.
  - Garantido: só ≤ 3 ms em cada sentido (p.2).
- **A sobreposição não faz mal:** os dois cursores estão à mesma tensão por desenho. Mesmo com erro total (4,1 V sobre ≥ ~2 kΩ), a corrente fica ≤ 2 mA, abaixo do IW máx. de 2,5 mA (MCP4261 p.5).
- **As folgas (sobretudo ao apagar) são as únicas janelas** em que a centralina vê o cursor solto. **Incerto** se a entrada dela filtra isso; a impedância de entrada é desconhecida.

**Correção.**
1. **No firmware:** `gpio_set_drive_capability(GPIO_NUM_13 / GPIO_NUM_2, GPIO_DRIVE_CAP_3)`.
2. **Em alternativa, ou além disso, baixar para 180 Ω.** Pior caso ≈ 6,3 mA por LED; típico ~21 mA por GPIO, dentro dos ~29–40 mA com força máxima.
3. **Opcional:** um condensador de 47–100 nF do ponto B à massa, que segura a tensão durante a folga. Com a fonte do potenciómetro de alguns kΩ, τ < 0,5 ms. Medir primeiro, com osciloscópio, se a centralina reage.

---

## MELHORIA

### M1. As etiquetas "com o mesmo nome" não têm o mesmo nome

O README §1 (linha 25) e a nota no fundo de `final_geral.png` dizem que as etiquetas coloridas continuam na figura dos bancos "na etiqueta com o mesmo nome". Os textos são diferentes (`build.py` linhas 760–761 e 798–799 contra 815, 853 e 862):

| `final_geral.png` | `final_bancos.png` |
|---|---|
| "lê comando esq." | "D34 · lê o comando" |
| "lê comando dir." | "D35 · lê o comando" |
| "relé banco esq." | "D13" |
| "relé banco dir." | "D2" |
| "SCK do MCP4261" | "D14 · SCK" |
| "CS" | "D5 · CS" |
| "SDI do MCP4261" | "D15 · SDI" |

**Correção:** usar exatamente o mesmo texto nas duas figuras ("D34 · lê comando esq.", "D13 · relé banco esq.", "D5 · CS do MCP4261", etc.), ou mudar a nota para "a etiqueta com o mesmo GPIO".

### M2. Foto do §4 contradiz a montagem final

`analysis/crops/checklist/os_teus_fios.jpg` (usada no README §4, "Fios soldados na ficha") diz "C6 · 5 V: NÃO ao ESP32". Na montagem final o C6 vai ao VIN pelo 1N5819.

**Correção:** regenerar a imagem com "C6 · 5 V → 1N5819 → VIN e MCP4261", ou pôr uma nota de que a imagem é da montagem de teste.

### M3. Texto do CD4050 incompleto

A nota em `final_geral.png` (`build.py` linha 745) diz "Pinos 13 e 16 ficam livres". Falta o 15 (saída L, livre), que aparece em `final_pinagem.png`.

**Correção:** "Pinos 13, 15 e 16 ficam livres."

### M4. Sem leitura do MCP4261: o firmware tem de repor tudo

O SDO fica desligado, e está certo. No PDIP-14 é uma saída push-pull sem puxador (MCP4261 p.27, Tabela 3-1: tipo O, puxador "No"; p.9: VOH ≥ 0,7 VDD a −2,5 mA). Dá mesmo 5 V, como diz o README. A nota 3 (open-drain) só se aplica ao SDI/SDO multiplexado dos chips de 8 pinos. Mas sem o SDO o ESP32 nunca confirma o estado do MCP4261.

**Correção:** antes de cada passagem para o MCP4261, o firmware escreve:
- TCON = 0x1FF (todos os terminais ligados, p.33–34);
- os dois wipers voláteis.

Assim cobre qualquer corrupção no arranque (p.29: "TCON register may become corrupted") ou atividade nas linhas SPI durante o boot do ESP32 (não caracterizada, **incerto**). Juntar um watchdog que apague os LEDs dos LBA110L se o firmware parar.

### M5. Filtro nas entradas do ADC

D34 e D35 veem uma fonte de ~23,75 kΩ (47,5 kΩ ∥ 47,5 kΩ) mais a do potenciómetro. É alta para o condensador de amostragem do ADC.

**Correção:**
- 100 nF de cada pino (D34, D35) a GND, junto ao ESP32. τ ≈ 2,4 ms, irrelevante para detetar o comando.
- No firmware, média de várias leituras com a atenuação de 11/12 dB. A tensão máxima é 4,57/2 = 2,29 V.

### M6. Número do divisor

A frase "muda a tensão … em menos de 0,07 V" está à justa. Com uma fonte de ~2,5–3 kΩ a meio do potenciómetro (10 kΩ com resistências nas pontas), a variação é 2,55 × 2,5/97,5 ≈ 0,065 V, até ~0,08 V. Não tem importância perante degraus de 0,67 V.

**Correção:** escrever "cerca de 0,07 V (≈ 10 % de um degrau)".

### M7. Duração de 150 ms

A duração serve para o LC75854 (≥ 800 T ≈ 13–20 ms, LC p.12). Gera cerca de 7 pedidos de leitura (README §2: repete a cada ~20 ms). **Incerto** se o MCU trata isto como um toque ou como repetição nas teclas Temp ± e Vent ±.

**Correção:** com o sniffer, contar quantas leituras 0x43 dá um toque curto real e copiar essa duração.

### M8. `pontos_botoes.jpg` sem pormenor do ponto 50

Há pormenores dos pontos 51–53 e 46–49. O 50 (KI1), que fica sozinho perto do LC75854, só aparece na vista geral.

**Correção:** acrescentar um terceiro recorte ampliado do ponto 50.

### M9. Arranque do ESP32 e primeira imagem do visor

O ESP32 arranca com o C6 e pode perder a primeira escrita completa do visor quando o carro acorda. O README §3 ("O visor é reescrito a cada ~5 s; os LEDs a cada ~1 s") mostra que o estado se recupera em ≤ 5 s. Não é problema, mas convém escrevê-lo na secção 1 para justificar a alimentação pelo C6. `analysis/validacao_2026-12-05.md` ainda recomenda "alimentar pelo 12 V permanente".

---

## Veredicto

O desenho é coerente e eletricamente correto, sem nenhum ERRO, mas antes da montagem definitiva é preciso confirmar no carro a margem do KI com 6,8 kΩ em série (R1) e que o C6 não desce abaixo dos 4,8 V com o ESP32 ligado (R2).
