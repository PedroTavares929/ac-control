# Configuração ao ligar o motor ("arranque"): design

Data: 2026-12-08. Estado: aprovado ("Siga"); disparo mudado para o motor a pedido do dono no mesmo dia.

## Intenção

O painel do Climatronic arranca do zero sempre que o carro é destrancado. O dono quer escolher na app o que acontece nesse momento: **nada**, ou **aplicar um favorito** do telemóvel. O próprio ESP32 aplica-o ao fim de uns segundos (~10 s), mesmo sem o telemóvel por perto e com a app fechada.

O ESP32 guarda só os valores (temperaturas, ventilação, botões), não o favorito com o nome. O mesmo se pode fazer pela rede CAN (pedido do dono, 2026-12-08).

Não objetivos: os bancos (o hardware ainda não está montado), horários, pré-climatização (com o carro trancado o ESP32 não tem energia).

## Abordagens

| | O quê | Porquê |
|---|---|---|
| A | Só no telemóvel: a app aplica o favorito quando liga ao ESP32. Já existia ("Ao ligar ao carro"). | Só funciona com a app aberta e o telemóvel perto. Afastada. |
| **B (escolhida pelo dono, 2026-12-08)** | O favorito é guardado no ESP32, que o aplica sozinho quando o painel acorda. | Funciona sempre que o carro é destrancado. |

Com a B, o "Ao ligar ao carro" do telemóvel sai, para o favorito não ser aplicado duas vezes ao mesmo tempo.

## Protocolo: característica nova "arranque"

`ed530004-f1ff-4df1-8bca-b6c42a874431`, ler e escrever, 8 bytes. Fica guardada na memória do ESP32 (NVS) e não se perde sem energia.

| Byte | Conteúdo |
|---|---|
| B0 | 0 = não fazer nada; 1 = aplicar |
| B1 | temperatura do condutor: índice 0–26 (0 = LO, 26 = HI); 255 = não mexer |
| B2 | temperatura do passageiro: igual |
| B3 | ventilação: 1–12 manual; 0 = AUTO; 255 = não mexer |
| B4 | LEDs a mexer (mesmos bits do B3 do estado: 1 desemb. trás, 2 pés, 3 cara, 4 para-brisas, 5 desemb. frente, 6 recirc. automática, 7 ECON; o bit 0 não se usa) |
| B5 | valor desses LEDs (1 = aceso) |
| B6 | bit 0: mexer na recirculação; bit 1: valor |
| B7 | espera em segundos depois de o visor acordar (5–60; 0 vale 10) |

No estado (`ed530002`), o B4 bit 5 passa a querer dizer "a aplicar o arranque".

## CAN

Os mesmos 8 bytes, como o BLE leva os mesmos bytes que o CAN:
- **0x6E3** (recebido): DLC 8 grava a configuração; DLC 0 é só um pedido para a ler.
- **0x6E4** (enviado): a configuração guardada, em resposta a cada 0x6E3. Só sai com o CAN em modo normal (`cn`); só a ouvir, o ESP32 grava mas não responde.
- O bit "a aplicar o arranque" vai também no 0x6E1, que é o mesmo estado.

## ESP32

- **Quando (alterado a 2026-12-08, firmware v11):** quando o **motor arranca**, e não ao destrancar. O dono não tem a certeza de que o painel só recebe os 5 V com a ignição, e só quer que alguma coisa aconteça quando o carro liga mesmo.
  - **Motor ligado:** mais de 400 rpm durante 2 s, lidos na CAN de conforto (0x353, B1–B2 × 0,25). É preciso também o visor legível.
  - **Pronto para o próximo arranque:** com o motor abaixo de 100 rpm durante 3 s.
  - **Sem CAN, não faz nada:** a CAN nunca bloqueia o resto do ESP32 (pedido do dono).
- **Espera:** B7 segundos depois de o motor arrancar.
- **Desiste se:** alguém carregar numa tecla do painel, chegar um comando da app, o motor parar 3 s, ou passarem 40 s. Se a CAN desaparecer a meio, acaba na mesma.
- **Ordem** (a mesma da app):
  1. ligar o Climatronic, se estiver desligado e houver alguma coisa a mudar (AUTO se a ventilação for AUTO, senão Vent. +);
  2. AUTO;
  3. LEDs: primeiro os que acendem, depois os que apagam, um de cada vez, à espera do LED (até 1,5 s cada);
  4. sair do AUTO, se a ventilação for manual;
  5. temperaturas e ventilação: um toque de cada vez, à espera de o visor mudar (até 1,2 s);
  6. nunca Vent. − no nível 1.
- Escreve no registo série `# ARRANQUE …` (o que fez e porque parou).

## App

- **Favoritos:** a secção "Ao ligar ao carro" passa a "Quando ligas o motor". Tem "Não fazer nada" e a lista de favoritos, e por baixo a espera (5, 10, 20 ou 30 s; 10 por omissão).
- **Escolher envia logo para o ESP32.** Ao ligar, a app lê o que está guardado e mostra qual é. Se não corresponder a nenhum favorito, mostra "outra configuração".
- **Sem ligação ao carro:** a escolha fica a aguardar e é enviada na próxima ligação.
- Enquanto o ESP32 aplica, o ecrã do clima mostra "O carro está a aplicar «nome»".
- Os bancos de um favorito são ignorados no arranque, e a app avisa.
- O simulador tem "Ligar/Desligar o motor" e faz o mesmo, para se experimentar sem o carro.

## Verificação

- **Testes no PC do firmware:** codificação da configuração e a máquina de estados do arranque (com um painel de mentira).
- **Testes Flutter:** codificar e descodificar os 8 bytes, o simulador ao ligar o motor, a escolha guardada e enviada.
- **No carro:** ligar o motor com "Dia de calor" escolhido e ver o painel chegar lá sozinho; destrancar sem ligar o motor não deve fazer nada.
