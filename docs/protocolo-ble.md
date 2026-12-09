# Protocolo Bluetooth (BLE) do ESP32 do Climatronic

Para a app do telemóvel. O BLE leva **o mesmo que o CAN**: o estado são os 8 bytes da trama 0x6E1 e os comandos são os 2 bytes da 0x6E2. Não passam bits do bus nem detalhes de como o painel funciona por trás.

Firmware: `work/esp32/ccb_sniffer/` (v12). Teste a partir do PC: `work/esp32/ble_teste.py`.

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
| Arranque | `ed530004-f1ff-4df1-8bca-b6c42a874431` | ler, escrever (8 bytes; firmware v10, motor na v11). É o favorito "normal" |
| Carro | `ed530005-f1ff-4df1-8bca-b6c42a874431` | ler, avisar (8 bytes; v12) |
| Automações | `ed530006-f1ff-4df1-8bca-b6c42a874431` | ler, escrever (8 bytes; v12) |
| Arranque frio | `ed530007-f1ff-4df1-8bca-b6c42a874431` | ler, escrever (8 bytes, formato do arranque; v12) |
| Arranque quente | `ed530008-f1ff-4df1-8bca-b6c42a874431` | ler, escrever (8 bytes, formato do arranque; v12) |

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
| 3 | com KD = 0: **trancar** as portas (fecho central, firmware v12; só com o bit 5 das automações ligado) |
| 4 | com KD = 0: **destrancar** as portas (fecho central, firmware v12; só com o bit 5 das automações ligado) |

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
- **Comandos inválidos:** uma ação fora de 0–4, um KD fora da tabela (nas ações 0 e 1), ou as ações 3 e 4 com um KD que não seja 0, são ignorados: não carregam em nada e não param o arranque nem as automações (série: `# comando ignorado (invalido): …`). Na ação 2 o KD não conta.

### Fecho central: `[0, 3]` trancar, `[0, 4]` destrancar (firmware v12)

O mesmo pelo CAN 0x6E2 (`00 03` e `00 04`). O ESP32 manda a ordem do módulo de conforto às portas, na trama **0x291** (DLC 4): `00 55 04 00` tranca e `00 AA 08 00` destranca (testadas no carro).

- **Desligado por omissão:** só funciona com o **bit 5 do B0 das automações** (`ed530006`, CAN 0x6E5) a 1, "permitir trancar e destrancar pela app e pelo CAN". Com ele a 0, o ESP32 ignora o pedido e escreve na série `# FECHO recusado: desligado nas definições`. A escrita BLE do comando resulta na mesma, por isso a app confirma pelo estado (`ed530005` B5 bit 4) e não pela escrita.
- **Confirmar:** o B5 bit 4 do "carro" diz se a porta do condutor está trancada (0x381 B0 bit 1), quando o bit 3 ("há CAN") está a 1. Depois de trancar, a ligação pode cair antes do aviso (o ESP32 fica sem energia).
- **Na app, um 0 não prova nada:** a v12 antiga (dbf44cf) não tem o bit 4 e manda sempre 0, e devolve as automações sem o bit 5. Por isso a app só mostra o estado das portas, e só dá destrancar por confirmado, depois de nessa ligação ler o bit 5 a 1 de volta das automações ou ver o bit 4 a 1. Com a v12 antiga, o bit 5 que volta a 0 conta como gravado (o resto grava bem) e o interruptor vale só nessa ligação.

- **Alarme:** trancar assim **arma o alarme**. Destrancar assim **não o desarma**: abrir uma porta depois dispara-o. Para entrar com o alarme armado, usa a chave ou o comando.
- **Só com o ESP32 ligado,** ou seja, com o carro aberto (o ESP32 vive dos 5 V do painel). Depois de trancar, o ESP32 pode ficar sem energia e a app perde a ligação: **não contes com a app para voltar a destrancar.**
- **Envio:** uma rajada de ~0,5 s (15 tramas, uma a cada 35 ms), seguida de 5 tramas `00 00 00 00` a 40 ms, como o módulo de conforto faz. O CAN, que arranca só a ouvir, passa a normal durante a rajada e volta depois ao modo em que estava. Nesse bocado não envia o 0x6E1 nem responde ao 0x6E3/0x6E5.
- **Um pedido de cada vez:** se chegar outro durante a rajada, o novo substitui o anterior e começa do princípio.
- **Não é uma tecla do painel:** não cancela o arranque nem as automações.
- **Série:** `# FECHO trancar: 20 tramas enviadas` (e os erros, se os houver).
- **Bus-off:** se a rede recusar as tramas e o controlador CAN do ESP32 entrar em bus-off, o ESP32 desinstala o driver e volta a instalá-lo no modo em que estava (sem reiniciar). Se falhar, tenta outra vez a cada 3 s. Série: `# CAN BUS-OFF: a reinstalar o driver` e `# CAN … (antes: BUS-OFF)`; o `cs` mostra os bus-offs e as reinstalações.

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

## Automações com a CAN de conforto (firmware v12)

Design: `docs/superpowers/specs/2026-12-08-automacoes-design.md`. Código: `work/esp32/ccb_sniffer/automacoes.h`.

### Carro: `ed530005` (ler e avisar)

Avisa quando B0–B6 mudam, no máximo 2 vezes por segundo, e a cada 5 s mesmo sem mudanças.

| Byte | Conteúdo |
|---|---|
| B0 | temperatura exterior em bruto (× 0,5 − 50 °C, 0x3E1 B1); 255 = sem dados |
| B1 | temperatura interior em bruto (× 0,5 − 50 °C, 0x3E3 B2); 255 = sem dados |
| B2 | água do motor em °C + 40 (0x353 B3 × 0,75 − 48, **escala a confirmar**); 255 = sem dados |
| B3 | velocidade em km/h, até 254 (0x351 bits 9–23 × 0,01); 255 = sem dados |
| B4 | bancos aquecidos, como no 0x3E3 B3 (bits 0–2 condutor, 3–5 passageiro); 255 = sem dados |
| B5 | bits: 0 motor a trabalhar, 1 alguma porta aberta, 2 algum vidro aberto, 3 há CAN (tramas no último segundo), 4 porta do condutor trancada |
| B6 | a correr: 0 arranque, 1 aquecimento à espera do motor, 2 desembaciador automático, 3 compressor pausado por porta/vidro, 4 a arejar |
| B7 | contador: soma 1 a cada aviso |

- **Sem dados:** sem trama há 1 s (o 0x3E3, que vem a ~800 ms, há 3 s).
- **Portas:** B0 bit 0 do 0x381 (condutor), 0x3B5 (pendura), 0x4B9 (trás esquerda) e 0x4BD (trás direita).
- **Trancado** (B5 bit 4, firmware v12): B0 bit 1 do 0x381, "Porta do condutor trancada" (`AUDI-A4-B6-DASHBOARD/viewer/src/panels/signals/sinais-2026-11-06.json`, confirmado). Sem trama do 0x381 há 1 s, fica a 0: só vale com o bit 3 ("há CAN") a 1. As outras portas não contam (a de trás esquerda pode ficar trancada depois de destrancar pela app, `CARRO.md`).
- **Vidros:** o B2 dessas tramas é a abertura × 0,5 %. Com histerese: aberto com B2 acima de 10 (5 %), fechado com B2 de 2 ou menos (1 %); entre os dois fica como estava. **A confirmar no carro**, com o comando `u` (mostra o B2 em bruto).

### Automações: `ed530006` (ler e escrever)

Guardadas na memória, normalizadas e gravadas como o arranque: o que se lê é sempre o que ficou gravado.

| Byte | Conteúdo | Por omissão | Normalização |
|---|---|---|---|
| B0 | ligadas, por bit: 0 aquecimento à espera do motor, 1 desembaciador automático, 2 pausar o compressor com porta/vidro aberto, 3 favorito pela temperatura, 4 arejar, 5 permitir trancar e destrancar pela app e pelo CAN (ver "Fecho central") | 0 | bits 6–7 a 0 |
| B1 | aquecimento: água a partir da qual liberta, em °C | 60 | 20–110 |
| B2 | desembaciador: exterior abaixo disto, em °C + 50 | 55 (5 °C) | 0–100 |
| B3 | desembaciador: duração em minutos | 10 | 1–30 |
| B4 | porta/vidro: segundos aberta até pausar | 10 | 3–60 |
| B5 | interior abaixo disto usa o favorito "frio", em °C + 50 | 62 (12 °C) | 0–100 |
| B6 | interior acima disto usa o favorito "quente", em °C + 50 | 78 (28 °C) | B5–100 |
| B7 | arejar: interior acima disto, em °C + 50 | 85 (35 °C) | 0–100 |

- **Frio e quente:** `ed530007` e `ed530008` têm o formato do arranque (`ed530004`, que passa a ser o "normal"). Sem nada gravado: B0 = 0 (não fazer nada).
- **Escrita com outro tamanho:** ignorada, e a característica volta ao valor gravado.

### O que o ESP32 faz

- **Ordem ao ligar o motor:** primeiro arejar (se for o caso), depois o arranque, depois as outras.
- **Quem conduz manda:** uma tecla à mão, ou um comando de tecla (BLE 0x0003, CAN 0x6E2 ou os comandos série `p` e `h`), pára o arranque e todas as automações até o motor estar parado 3 s e voltar a ligar. O trancar, o destrancar e os comandos inválidos não contam.
- **Sem CAN:** nada começa. O que está a meio acaba (por exemplo, o desembaciador desliga-se no fim do tempo).
- **Ventilação:** a mesma guarda do arranque, partilhada: nunca Vent. − no nível 1. Um Vent. − que o visor ainda não mostrou esquece-se com o motor parado 3 s, ou quando chega um visor (os blocos 0x42) escrito 10 s ou mais depois do último Vent. − e da última mudança, ainda com a mesma ventilação (não passa para a viagem seguinte). Os LEDs não contam: com o visor calado, não esquece.

1. **Favorito pela temperatura** (bit 3): no disparo do arranque, com o interior < B5 usa o frio, com o interior > B6 usa o quente, senão o normal. Sem temperatura interior, usa o normal. Se o escolhido estiver em "não fazer nada", não faz nada.
2. **Arejar** (bit 4): ao ligar o motor, com o interior > B7, põe a ventilação no 12 manual, a recirculação desligada e o ECON apagado. O arranque fica à espera até passarem 90 s, ou até a velocidade passar de 20 km/h com os quatro vidros fechados.
3. **Desembaciador** (bit 1): depois do arranque, com o exterior < B2, liga o desembaciador de trás e desliga-o ao fim de B3 minutos. Só o desliga se tiver sido ele a ligá-lo e se ainda estiver ligado. Com ele já ligado, ou o Climatronic desligado, não mexe.
4. **Aquecimento** (bit 0): depois do arranque, com a água < B1 e o exterior < 15 °C, põe a ventilação no 2 manual, o ar aos pés e ao para-brisas (contra o embaciamento) e a recirculação desligada. Quando a água chega a B1, carrega no AUTO. Também carrega no AUTO se desistir (20 min) ou se ficar sem dados da água mais de 10 s a meio. Não começa com o desembaciador da frente aceso (não desfaz um favorito "Desembaciar") nem com o Climatronic desligado. Com o bit desligado a meio, deixa de esperar e não carrega no AUTO.
5. **Pausar o compressor** (bit 2): depois do arranque, com o Climatronic ligado e o ECON apagado, se uma porta ou um vidro estiver aberto mais de B4 s, carrega no ECON. No máximo 3 pausas por arranque do motor. Para pausar precisa das tramas das quatro portas. O ECON que acendeu é dela até o ver apagado, e volta a carregar nele (só se continuar aceso):
   - com tudo fechado há 5 s;
   - sem dados de uma das portas há 5 s (na dúvida, o compressor fica ligado);
   - ao fim de 15 min de pausa (e não pausa mais nesse arranque);
   - com o motor parado 3 s (o painel ainda tem energia com a ignição);
   - se o toque falhar, tenta outra vez, no máximo 3 vezes, com 5 s entre elas.

   Quem conduz manda: se carregar no ECON, a automação deixa-o como está. Se carregar noutra tecla, a automação pára, mas antes repõe o ECON uma vez. Se o ESP32 perder a energia com o ECON aceso por ela, guarda isso na memória e repõe-no no arranque do motor seguinte, antes do arranque e das outras automações.

   Segunda revisão (2026-12-08):
   - só pausa com as rotações **de agora** acima de 400 rpm (não nos 3 s em que o motor ainda conta como ligado) e com o ECON **conhecido** e apagado: painel acordado, Climatronic ligado e algum LED aceso (com a ignição desligada o painel apaga os LEDs todos);
   - uma pausa interrompida (tecla à mão, motor parado) fica com a marca, por precaução: o LED decide depois se é preciso repor;
   - "ECON apagado" só vale com os LEDs de depois do último toque no ECON (2,5 s depois dele): um LED velho não larga a marca;
   - a pausa e a reposição **nunca ligam o Climatronic**: se quem conduz o desligou, a reposição desiste e a marca fica para o arranque seguinte;
   - a marca só se dá por gravada na memória com sucesso; com erro, o ESP32 tenta outra vez 5 s depois.

### CAN

- **0x6E5:** com DLC 8, grava as automações (os 8 bytes do `ed530006`); com DLC 0, é só um pedido.
- **0x6E6:** o ESP32 responde a cada 0x6E5 com o que tem guardado, só com o CAN em modo normal (`cn`).
- Os favoritos frio e quente ficam só no BLE. O B5 e o B6 do "carro" não vão para a CAN.

### Série

- **`u`:** mostra a configuração, os favoritos, a fase e o que está a correr, as pausas do compressor e a marca do ECON, os sinais, e os bytes em bruto de cada porta (B0, B2 e B3). Mostra também o que se lê deles (o vidro com a histerese), marcado "A CONFIRMAR".
- **`# AUTO …`:** o que cada automação faz e porque pára. `# AUTO teclas: …` são os toques da máquina das automações.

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
| trancar / destrancar (v12) | `[0, 3]` / `[0, 4]` na característica de comando (ver "Fecho central") |

## Fica para depois

- **Bancos aquecidos:** quando o MCP4261 e os relés estiverem montados.
- **CAN:** o envio do 0x6E1 continua a precisar de `cn` (série ou `POST /can`). O ESP32 arranca só a ouvir o CAN, para não enviar nada para a rede do carro sem ordem. A única exceção é o fecho central (`[0, 3]` / `[0, 4]`), que passa a normal só durante a rajada.
