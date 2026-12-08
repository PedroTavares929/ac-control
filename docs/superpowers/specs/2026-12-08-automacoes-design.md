# Automações com a rede CAN: design

Data: 2026-12-08. Estado: aprovado pelo dono ("Siga, avança, bora").

## Intenção

O ESP32 já ouve a CAN de conforto, que está decifrada em `~/Desktop/AUDI-A4-B6-DASHBOARD/docs/CARRO.md`. Com isso pode tomar conta de algumas coisas sozinho, mesmo sem o telemóvel. Cada automação liga-se e desliga-se na app, e a configuração fica guardada no ESP32.

**Princípio:** sem CAN, as automações ficam paradas e nada mais muda. A app, os botões e o estado funcionam como hoje, e nada bloqueia à espera da CAN (pedido do dono).

## Escolhas do dono (2026-12-08)

**Fazer:**
1. Favorito conforme a temperatura interior, ao ligar o motor.
2. Aquecimento à espera do motor (ligar/desligar, guardado no ESP32).
3. Desembaciador automático (ligar/desligar, com o tempo configurável).
4. Arejar o carro quente.
5. Porta ou vidro aberto → desligar o compressor.
6. Bancos: mostrar na app o nível que vem na CAN (só ver).
7. Estatísticas, se forem úteis, sem encher o ESP32.

**Não fazer:** marcha-atrás, bancos conforme a temperatura, diário térmico, vigia do AC e do motor, perfil autoestrada, modo a conduzir, aviso ao sair.

## Sinais da CAN de conforto usados

Todos com confiança alta no `CARRO.md`, salvo onde se diz o contrário. Quem implementa confirma os bits no documento.

| Sinal | Trama | Codificação |
|---|---|---|
| Rotações | 0x353 B1–B2 | little-endian × 0,25 rpm (já na v11) |
| Água do motor | 0x353 B3 (= 0x288 B1) | ×0,75 − 48 °C (DBC VW PQ, Motor_2). **A confirmar** contra o ponteiro do painel |
| Temperatura exterior | 0x3E1 B1 | ×0,5 − 50 °C (medida pelo Climatronic). **Não usar o 0x351 B5**, que fica preso parado |
| Temperatura interior | 0x3E3 B2 | ×0,5 − 50 °C (a ~800 ms) |
| Bancos aquecidos | 0x3E3 B3 | bits 0–2 condutor, 3–5 passageiro |
| Velocidade | 0x351 B1–B2 | × 0,01 km/h |
| Portas | 0x381, 0x3B5, 0x4B9, 0x4BD, B0 | bit de porta aberta (confirmar qual) |
| Vidros | as mesmas tramas, B2/B3 | posição do vidro (confirmar a escala e o fechado) |

## Protocolo (BLE e CAN)

Ainda no mesmo serviço `ed530001-…`:

**`ed530005` "carro"** (ler e avisar, 8 bytes, enviado a cada mudança, no máximo 2 vezes por segundo, e a cada 5 s):

| Byte | Conteúdo |
|---|---|
| B0 | temperatura exterior, em bruto (×0,5 − 50 °C); 255 = sem dados |
| B1 | temperatura interior, em bruto (×0,5 − 50 °C); 255 = sem dados |
| B2 | água do motor em °C + 40; 255 = sem dados |
| B3 | velocidade em km/h (até 254); 255 = sem dados |
| B4 | bancos tal como no 0x3E3 B3 (bits 0–2 condutor, 3–5 passageiro); 255 = sem dados |
| B5 | bits: 0 motor a trabalhar, 1 alguma porta aberta, 2 algum vidro aberto, 3 há CAN (tramas no último segundo), 4 porta do condutor trancada (0x381 B0 bit 1; 0 sem dados) |
| B6 | automações a correr: 0 arranque, 1 aquecimento à espera do motor, 2 desembaciador automático, 3 compressor pausado por porta/vidro, 4 a arejar |
| B7 | contador |

**`ed530006` "automações"** (ler e escrever, 8 bytes, guardado em NVS e normalizado como o arranque):

| Byte | Conteúdo | Por omissão |
|---|---|---|
| B0 | ligadas, por bit: 0 aquecimento à espera do motor, 1 desembaciador automático, 2 pausar o compressor com porta/vidro aberto, 3 favorito pela temperatura, 4 arejar, 5 permitir trancar e destrancar pela app e pelo CAN (não é uma automação; ver abaixo) | 0 (todas desligadas) |
| B1 | aquecimento: água a partir da qual liberta, em °C | 60 |
| B2 | desembaciador: exterior abaixo disto, em °C + 50 | 55 (5 °C) |
| B3 | desembaciador: duração, em min (1–30) | 10 |
| B4 | porta/vidro: segundos aberta até pausar (3–60) | 10 |
| B5 | temperatura: interior abaixo disto usa o favorito "frio", em °C + 50 | 62 (12 °C) |
| B6 | temperatura: interior acima disto usa o favorito "quente", em °C + 50 | 78 (28 °C) |
| B7 | arejar: interior acima disto, em °C + 50 | 85 (35 °C) |

**Segunda revisão (2026-12-08), acordado com o dono:**
- **B0 bit 5 das automações:** "permitir trancar e destrancar pela app e pelo CAN", desligado por omissão. Com ele a 0, o ESP32 ignora `[0, 3]` / `[0, 4]` e escreve na série `# FECHO recusado: desligado nas definições`. A normalização passa de `& 0x1F` a `& 0x3F`.
- **B5 bit 4 do "carro":** porta do condutor trancada, do 0x381 B0 bit 1 ("Porta do condutor trancada", confirmado em `sinais-2026-11-06.json`). Sem dados do 0x381, 0; o bit 3 ("há CAN") diz se se pode confiar. A app confirma o trancar e o destrancar por aqui.

**`ed530007` "arranque frio"** e **`ed530008` "arranque quente"** (ler e escrever, 8 bytes cada): o mesmo formato do arranque (`ed530004`), que passa a ser o "normal".

**CAN:** 0x6E5 grava as automações (DLC 8) ou pede-as (DLC 0); o ESP32 responde em 0x6E6, só em modo normal, como o 0x6E3/0x6E4. Os favoritos frio e quente ficam só no BLE. O B5 e o B6 do "carro" não vão para a CAN.

## Comportamento no ESP32

Tudo corre num gestor único, sem Arduino (`automacoes.h`), testado no PC como o `arranque.h`. Regras comuns:
- **Ordem ao ligar o motor:** primeiro o arranque, depois as outras automações.
- **Quem conduz manda:** uma tecla carregada à mão, ou um comando da app ou da CAN, pára todas as automações até o motor ser desligado e ligado outra vez.
- **Ventilação:** nunca Vent. − no nível 1 (a mesma guarda do arranque). Um Vent. − por mostrar esquece-se com o motor parado 3 s ou com um visor (blocos 0x42) escrito 10 s depois do último Vent. − e ainda parado; os LEDs não contam (segunda revisão).
- **Sem dados:** sem dados recentes do sinal de que precisa (por exemplo, a água), a automação não começa. A meio, acaba o que estiver a fazer.

As automações:
1. **Favorito pela temperatura** (bit 3): no disparo do arranque, se houver temperatura interior, escolhe o favorito frio, o normal ou o quente pelos limites B5/B6. Se o escolhido estiver em "não fazer nada", não faz nada.
2. **Arejar** (bit 4): ao ligar o motor com o interior acima de B7, antes do arranque:
   - ventilação 12 manual, recirculação desligada e compressor ligado;
   - fica assim até 90 s, ou até a velocidade passar de 20 km/h com os vidros fechados;
   - depois segue para o arranque (normalmente o favorito quente);
   - a app mostra "Abre os vidros um minuto para sair o ar quente".
3. **Aquecimento à espera do motor** (bit 0): ao ligar o motor com a água abaixo de B1 e o exterior abaixo de 15 °C:
   - ventilação no 2 manual, ar aos pés e ao para-brisas (contra o embaciamento), recirculação desligada;
   - quando a água chega a B1, carrega no AUTO;
   - desiste ao fim de 20 min, e carrega no AUTO;
   - sem dados da água mais de 10 s a meio, carrega no AUTO.

   (Revisão de 2026-12-08: antes ficava a ventilação no 2 e o ar só aos pés ao desistir ou sem CAN.)
4. **Desembaciador automático** (bit 1): ao ligar o motor com o exterior abaixo de B2, liga o desembaciador de trás e, ao fim de B3 minutos, desliga-o (se ainda estiver ligado e tiver sido ele a ligá-lo). Não liga o da frente, que põe a ventilação no 12.
5. **Pausar o compressor** (bit 2): com o motor a trabalhar e o compressor ligado (ECON apagado), se uma porta ou um vidro estiver aberto mais de B4 s, carrega no ECON (no máximo 3 vezes por arranque do motor). Quando tudo estiver fechado há 5 s, volta a carregar, mas só se tiver sido ela a pausar. Se alguém carregar no ECON, deixa de mexer. Depois da revisão de 2026-12-08:
   - **vidros com histerese:** aberto com B2 > 10 (5 %), fechado com B2 ≤ 2; entre os dois, fica como estava;
   - **o ECON que ela acendeu é dela até o ver apagado:** também volta a carregar sem dados de uma porta há 5 s, ao fim de 15 min de pausa (e não pausa mais nesse arranque) e com o motor parado; se o toque falhar, tenta outra vez (até 3 vezes, 5 s entre elas);
   - **tecla à mão:** se não for o ECON, a automação pára, mas antes repõe o ECON uma vez;
   - **sem energia:** guarda em NVS que o ECON ficou aceso por ela e, no arranque do motor seguinte, se continuar aceso, repõe-no antes do resto.

   Segunda revisão (2026-12-08):
   - só pausa com as rotações de agora ≥ 400 rpm e o ECON conhecido (painel acordado, Climatronic ligado, LEDs acesos) e apagado;
   - uma pausa interrompida fica com a marca, por precaução;
   - "ECON apagado" só com os LEDs de depois do último toque no ECON;
   - a pausa e a reposição nunca carregam em "ligar": com o Climatronic desligado, a reposição desiste (a marca fica);
   - a marca só se dá por gravada na NVS com sucesso.

Série: `# AUTO …` com o que faz e porque pára; o comando `u` mostra a configuração e os sinais.

## App

- **Clima:** por cima da cabine, uma linha discreta com o exterior, o interior e a água, quando há dados. Nos bancos sem hardware, aparece o nível que vem na CAN, só para ver.
- **Automações:** um ecrã novo, no menu do clima, com cada automação num interruptor e os seus valores. Tem também a escolha dos favoritos frio e quente, ao lado do "Quando ligas o motor".
- **Avisos:** "Abre os vidros…" quando está a arejar, e "O carro está a … (automação)" quando há uma a correr.
- **Estatísticas: só no telemóvel, nunca no ESP32.**
  - **O que se grava:** por viagem (enquanto a app está ligada) a duração, o exterior e o interior no início e no fim, os minutos até a água chegar aos 60 °C e a percentagem de tempo com o compressor e com a recirculação.
  - **Limite:** guarda as últimas 300 viagens ou 12 meses, e apaga sozinha as mais antigas.
  - **Ecrã:** um ecrã simples com médias, por exemplo "a aquecer: 6 min com 0–5 °C lá fora".
- **Simulador:** passa a ter os sinais do carro (exterior, interior, água, portas e vidros), para se experimentar tudo.

## Trabalho e agentes

São três frentes, cada uma no seu agente e na sua worktree em `/mnt/backup`:
- **Firmware** (`automacoes.h`, as características BLE e as tramas CAN novas, testes no PC). Compila, mas não grava: a sessão principal revê e grava.
- **App** (Bluetooth do "carro" e das "automações", ecrã das automações, dados do carro no clima, estatísticas e simulador). Tem a sua própria worktree. Os textos novos ficam em pt, e o agente dos idiomas traduz-os quando juntar.
- **Revisão independente** no fim, antes de gravar.

O contrato entre as duas frentes é este documento. Qualquer mudança aos bytes passa pela sessão principal.

## Verificação

- **Firmware:** testes no PC de cada automação contra o painel de mentira, com sinais CAN de mentira. Incluem: sem CAN não faz nada; a tecla à mão pára tudo; nunca Vent. − no nível 1. Também `arduino-cli compile`.
- **App:** `flutter analyze` e `flutter test`, com a descodificação do "carro", a configuração das automações, as estatísticas com limite e o simulador.
- **No carro:**
  - confirmar a escala da água e os bits das portas e dos vidros, com o comando `u`;
  - experimentar cada automação, uma de cada vez.
