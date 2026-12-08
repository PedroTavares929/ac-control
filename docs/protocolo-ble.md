# Protocolo Bluetooth (BLE) do ESP32 do Climatronic

Para a app do telemóvel. O BLE leva **o mesmo que o CAN**: o estado são os 8 bytes da trama 0x6E1 e os comandos são os 2 bytes da 0x6E2. Não passam bits do bus nem detalhes de como o painel funciona por trás.

Firmware: `work/esp32/ccb_sniffer/` (v9). Teste a partir do PC: `work/esp32/ble_teste.py`.

## Ligação

- **Nome anunciado:** `Climatronic A4`. O UUID do serviço vai no anúncio e o nome na resposta ao scan: procurar pelo serviço.
- **Aberto:** sem PIN, sem emparelhamento e sem bonding. Basta ligar.
- **Um telemóvel de cada vez.** Quando o telemóvel se desliga, o ESP32 volta a anunciar sozinho.
- **Só há energia com o carro destrancado.** O ESP32 é alimentado pelos 5 V do painel, por isso, com o carro trancado, o dispositivo desaparece. Para a app, a ligação perdida é o estado "carro trancado".

| | UUID | Propriedades |
|---|---|---|
| Serviço | `ed530001-f1ff-4df1-8bca-b6c42a874431` | |
| Estado | `ed530002-f1ff-4df1-8bca-b6c42a874431` | ler, avisar (notify) |
| Comando | `ed530003-f1ff-4df1-8bca-b6c42a874431` | escrever, com ou sem resposta |
| Arranque | `ed530004-f1ff-4df1-8bca-b6c42a874431` | ler, escrever (8 bytes; firmware v10, motor na v11) |

Depois de ligar, lê o estado uma vez e ativa os avisos. O MTU por omissão chega, porque nada passa de 8 bytes.

## Estado: 8 bytes (igual ao 0x6E1)

| Byte | Conteúdo |
|---|---|
| B0 | temperatura do condutor (esquerda) |
| B1 | temperatura do passageiro (direita) |
| B2 | ventilação 1–12; **0 = Climatronic desligado** |
| B3 | modos ligados (LEDs dos botões): bit 0 AUTO, 1 desemb. trás, 2 ar aos pés, 3 ar à cara, 4 ar ao para-brisas, 5 desemb. frente, 6 recirc. automática, 7 ECON |
| B4 | bit 0 recirculação; bit 1 ligado; bit 2 visor em repouso (painel a dormir); bit 3 °F; bit 4 teclas a caminho; bit 5 arranque em curso (à espera ou a aplicar, v10) |
| B5 | contador: soma 1 a cada aviso |
| B6, B7 | 0, reservados para os bancos |

- **Temperatura** em meios graus da unidade do painel: 0 = LO, 254 = HI, 255 = sem leitura certa (por exemplo, enquanto o visor muda).
  - **°C** (B4 bit 3 = 0): valor = B / 2, de 16,0 a 28,0 em passos de 0,5. Índice na escala 0–26 da app = B − 31.
  - **°F** (bit 3 = 1): valor = B / 2, de 60 a 84 em passos de 1. Índice = B / 2 − 59.
  - LO = índice 0 e HI = índice 26, nas duas unidades.
- **Ligado:** quando não se sabe (logo a seguir a ligar, antes de haver uma pista), conta como ligado. O visor não mostra "desligado"; o ESP32 deduz o estado das teclas e dos LEDs.
- **Teclas a caminho** (B4 bit 4): há toques na fila do ESP32 ou uma tecla carregada. Volta a 0 quando a fila esvazia.
- **Quando avisa:** só quando B0–B4 mudam, no máximo a cada 50 ms. Quem quiser a resposta a um toque espera pelo aviso seguinte.

Exemplo: `2B FE 05 05 03 07 00 00` = condutor 21,5 °C, passageiro HI, ventilação 5, AUTO e ar aos pés, recirculação, ligado, aviso n.º 7.

## Comando: 2 bytes `[KD, ação]` (igual ao 0x6E2)

| Ação | O que faz |
|---|---|
| 0 | toque: o ESP32 mantém a tecla até o painel a ler 4 vezes (80–120 ms) e espera 200 ms antes da seguinte |
| 1 | manter: tecla carregada até chegar uma ação 2, no máximo 5 s |
| 2 | largar: larga o "manter" pedido antes (o KD é ignorado) |

| KD | Tecla | KD | Tecla |
|---|---|---|---|
| 11 | Recirculação | 21 | Temp. condutor + |
| 12 | ECON | 22 | Temp. condutor − |
| 13 | Recirc. automática | 23 | Ventilação − (no nível 1 desliga) |
| 14 | Desemb. frente | 24 | AUTO condutor |
| 16 | Ar ao para-brisas | 26 | Temp. passageiro + |
| 17 | Ar à cara | 27 | Temp. passageiro − |
| 18 | Ar aos pés | 28 | Ventilação + (liga) |
| 19 | Desemb. trás | 29 | AUTO passageiro |

- **Ritmo:** ~0,3 s por toque (medido no carro por BLE: 17 toques em 4,9 s). A fila tem 16 toques e os que chegam com ela cheia são ignorados. A app não precisa de esperar entre escritas.
- **Manter AUTO ~3 s** iguala os dois lados.
- **Ligação a cair:** se cair a meio de um "manter", o ESP32 larga a tecla logo.
- **Comandos inválidos:** uma ação fora de 0–2 ou um KD fora da tabela são ignorados.

## Arranque: configuração ao ligar o motor (firmware v11)

O ESP32 guarda 8 bytes na memória (não se perdem sem energia). Quando o **motor arranca** e as duas temperaturas se leem no visor, espera B7 segundos e carrega nas teclas até o painel ficar assim.

- **Motor ligado:** rotações acima de 400 rpm durante 2 s seguidos. As rotações vêm da CAN de conforto: 0x353, B1–B2 little-endian × 0,25 rpm (`AUDI-A4-B6-DASHBOARD/docs/CARRO.md`).
- **Volta a estar pronto:** com o motor abaixo de 100 rpm 3 s seguidos. É uma vez por arranque do motor.
- **Sem CAN** (nenhum 0x353 no último segundo): o arranque não dispara. Se a CAN se perder a meio, o que estiver a correr acaba na mesma. Nada no resto do ESP32 depende da CAN.
- **Firmware v10:** disparava com o visor a acordar. A v11 já não o faz, porque o painel pode ter 5 V só por destrancar.

| Byte | Conteúdo |
|---|---|
| B0 | 0 = não fazer nada; 1 = aplicar |
| B1 / B2 | temperatura do condutor / passageiro: índice 0–26 (0 = LO, 26 = HI); 255 = não mexer |
| B3 | ventilação 1–12 manual; 0 = AUTO; 255 = não mexer |
| B4 | LEDs a mexer, com os bits do B3 do estado (1 desemb. trás, 2 pés, 3 cara, 4 para-brisas, 5 desemb. frente, 6 recirc. automática, 7 ECON; o bit 0 não se usa) |
| B5 | valor desses LEDs (1 = aceso) |
| B6 | bit 0: mexer na recirculação; bit 1: valor |
| B7 | espera em segundos depois de o motor arrancar (5–60; 0 vale 10) |

- **Ordem:**
  1. ligar o Climatronic (AUTO se B3 = 0, senão Vent. +);
  2. AUTO;
  3. LEDs: primeiro os que acendem, depois os que apagam;
  4. sair do AUTO, se a ventilação for manual;
  5. temperaturas e ventilação, um toque de cada vez à espera do visor.
- **Ventilação:** nunca Vent. − no nível 1. Só carrega no Vent. − se, mesmo com todos os Vent. − ainda por aparecer no visor, o painel estiver no 2 ou acima.
- **Desiste:** com uma tecla carregada à mão, com um comando (BLE 0x0003 ou CAN 0x6E2), com o motor parado 3 s, com o visor a apagar, ou ao fim de 40 s a aplicar.
- **A série:** mostra `# ARRANQUE …` e, no comando `a`, se o motor está "a trabalhar", "parado" ou "sem CAN".
- **Ver:** a série mostra `# ARRANQUE …`; o comando `a` mostra a configuração.
- **CAN:**
  - **0x6E3:** com DLC 8, grava os mesmos 8 bytes; com DLC 0, é só um pedido.
  - **0x6E4:** o ESP32 responde a cada 0x6E3 com o que tem guardado, só com o CAN em modo normal (`cn`).

## Como encaixa no `PainelLink` da app

| `PainelLink` | BLE |
|---|---|
| `procurar()` | scan filtrado pelo UUID do serviço |
| `ligar(id)` / `desligar()` | ligar ao dispositivo, ler o estado e ativar os avisos |
| `estado` (stream) | avisos da característica de estado, convertidos para `EstadoPainel` (índice da temperatura pelas fórmulas acima) |
| `ligacao` (stream) | ligado / perdido pelo estado da ligação BLE (`perdida` = carro trancado) |
| `toque(kd)` | escrever `[kd, 0]`. Não há resposta "lido" por tecla: a perseguição confirma pelo valor no estado. Para saber que a fila acabou, espera-se pelo bit "teclas a caminho" a 0. |
| `manter(kd)` / `largar()` | `[kd, 1]` / `[0, 2]` |
| `banco(lado, nivel)` | ainda não existe (sem hardware); B6/B7 e uma ação nova ficam para essa altura |
| `lerArranque()` / `guardarArranque(a)` | ler / escrever a característica `ed530004` (8 bytes) |

## Fica para depois

- **Bancos aquecidos:** quando o MCP4261 e os relés estiverem montados.
- **CAN:** o envio do 0x6E1 continua a precisar de `cn` (série ou `POST /can`). O ESP32 arranca só a ouvir o CAN, para não enviar nada para a rede do carro sem ordem.
