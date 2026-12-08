# App Flutter do Climatronic (versão simulada): design

Data: 2026-12-07. Estado: proposta, por aprovar.

## Intenção

Comandar o Climatronic do A4 a partir do telemóvel (Pixel 11 Pro XL, Android), por Bluetooth (BLE) ao ESP32. **Nesta fase a app é toda simulada:** procura, "liga-se" e comanda um painel falso que se porta como o verdadeiro. O objetivo agora é fechar o design e todas as funcionalidades enquanto o firmware do ESP32 avança por outro lado. Mais tarde troca-se só a parte da ligação pela verdadeira.

O dono pediu:
- **Design novo:** não copiar a página web (`painel_live.py`), de que não gostou. Liberdade criativa.
- **A mesma funcionalidade por trás:** tudo o que o painel e a página fazem.
- **Realista:** os tempos de espera também ("a parte do weight", lida como *wait*). Cada toque leva o tempo que leva no painel verdadeiro, o valor pedido aparece logo e o painel chega lá a seguir.
- **Funcionalidades novas úteis**, como o máximo de calor/frio que já acrescentou na página, sem complicar.

## Objetivos

1. Instalar no Pixel e usar como se o carro estivesse ali.
2. Todas as funções do painel, mais as novas (abaixo).
3. Estados realistas: a procurar, a ligar, ligado, carro trancado/sem ligação, pedido a caminho, pedido falhado.
4. Separação limpa entre a ligação (simulada agora, BLE depois) e o resto da app.

**Não objetivos agora:** iPhone, widgets no ecrã principal. (O BLE verdadeiro entrou depois, com o protocolo em `docs/protocolo-ble.md`: ver `lib/painel/ble.dart` e `lib/painel/misto.dart`.)

**Anti-objetivos (falha mesmo que "funcione"):**
- Parecer a página web com outra cor (grelha dos 16 botões à volta de um visor).
- Funções que o hardware não consegue fazer: tudo tem de se reduzir às 16 teclas e ao nível dos bancos.
- Mostrar valores inventados como se fossem do carro (temperatura interior/exterior).

## Restrições do hardware (vêm do projeto)

- **O ESP32 só tem energia com o carro destrancado:** é alimentado pelos 5 V do painel (C6), que são cortados com o carro trancado. Não há pré-climatização nem horários. A app tem de ter um estado "Carro trancado".
- **Escrita = 16 teclas** (KD 11–14, 16–19, 21–24, 26–29) por PC817 + **bancos 0–6** por MCP4261. O comando físico do banco ganha quando é mexido.
- **Leitura:** as duas temperaturas (LO, 16,0–28,0 °C em passos de 0,5, HI; ou 60–84 °F), a ventilação 1–12 e 12 LEDs (AUTO, desemb. trás, pés, face, para-brisas, desemb. frente, recirc. auto, ECON, recirculação). O visor não mostra "desligado": deduz-se (ventilação − no nível 1 desliga; ventilação + e AUTO ligam). A unidade (°C/°F) muda-se no painel, não na app.
- **Tempos medidos:** ~0,26 s por toque (o ESP32 mantém a tecla até o painel a ler 4 vezes, 80–120 ms, e espera 160 ms). Os LEDs só são reescritos a cada ~1 s. AUTO mantido ~3 s iguala os dois lados.
- **Temperatura interior/exterior:** não passa no flat. Fica fora.

## Abordagem escolhida

**A. Tudo simulado dentro da app** (escolhida pelo dono a 2026-12-07).

| | O quê | Porque não / porque sim |
|---|---|---|
| **A (escolhida)** | Procura, ligação e painel simulados. A ligação fica atrás de uma interface para trocar depois por BLE (`flutter_blue_plus`). | Mais rápida de pôr no telemóvel, sem permissões nem pacotes de BLE. Os ecrãs não mudam com a troca. |
| B | Procura BLE verdadeira (permissões, dispositivos à volta) + controlo falso. | Mais trabalho agora, e essa parte teria de ser refeita quando o ESP32 tiver BLE. |
| C | App a falar com o `painel_live.py` por Wi-Fi. | Comandaria já o painel verdadeiro, mas no carro não há PC. |

## Arquitetura

```
 Ecrãs (UI)
    │  lê o estado, pede ações
 Controlador (ChangeNotifier)
    │  alvos e perseguição, atalhos, favoritos, temporizadores, registo
 PainelLink  ◄── interface: a única parte que muda com o BLE
    ├─ PainelSimulado (agora)
    └─ PainelBle (depois)
```

- **PainelLink:** `procurar()` → lista de dispositivos; `ligar(id)` / `desligar()`; `toque(kd)`; `manter(kd)` / `largar()`; `banco(lado, nivel)`; um `Stream<EstadoPainel>` e um `Stream<EventoLigacao>`. É o que o firmware já fala (`p<KD>`, `h<KD>`, `h0`) mais o banco. Cada toque devolve "lido" ou "não lido", como o "largado" do firmware.
- **EstadoPainel (imutável):** temperatura esq./dir. (índice 0–26 = LO…HI, mais a unidade), ventilação 1–12, ligado/desligado, 12 LEDs, visor em repouso, e por banco o nível 0–6 e quem manda (`comando` ou `app`). O nível é o que a centralina vê: a leitura do comando quando manda o comando, o nível pedido quando manda a app. Mexer no comando passa o banco para `comando`, e o mesmo acontece quando a ligação cai (o ESP32 fica sem energia e o relé larga).
- **PainelSimulado:** um painel falso que segue as regras do painel. Tem relógio injetável para os testes. Respeita os tempos: fila de toques a ~0,29 s cada (firmware v9: 200 ms de pausa), LEDs atualizados no ciclo de ~1 s, procura ~1,5 s, ligação ~1 s. Tem uma pequena probabilidade de toque não lido (desligável), para se ver a perseguição a recuperar.
- **Controlador:** a lógica da página web, passada para Dart:
  - **Alvos:** temperatura e ventilação mudam logo no ecrã, com o valor pedido marcado como "a caminho". O controlador carrega no painel até ele mostrar o mesmo: no máximo 4 toques por campo em cada volta (como o `LOTE` do `painel_live.py`), espera que acabem e recalcula; cliques rápidos somam-se.
  - **Desistir:** ao fim de 2 voltas ou 5 s sem avançar, larga o alvo e volta ao valor do painel, com aviso.
  - **Outra mão:** se o valor mudar por outra mão (botão físico, AUTO), ganha o painel.
  - **Ventilação:** nunca carrega em ventilação − no nível 1 ao perseguir.
  - **LEDs:** os botões com LED mudam logo no ecrã e passam a mostrar o LED do painel quando ele mudar (2 s no máximo).
- **Guardar:** favoritos, último dispositivo e preferências em `shared_preferences` (o único pacote novo). Gestão de estado com `ChangeNotifier` simples, sem pacotes de estado.

### Comportamento assumido no simulador (a confirmar no carro)

O projeto não regista isto. O simulador assume o comportamento habitual do Climatronic e o dono corrige o que estiver errado:
- AUTO (qualquer dos dois) acende os LEDs 1 e 4, apaga os da distribuição e põe a ventilação em automático. Distribuição, ventilação ± e recirculação manual apagam o AUTO.
- Os botões da distribuição (para-brisas, face, pés) ligam e desligam cada um, e podem combinar-se.
- Desemb. frente: ar ao para-brisas, ventilação no máximo, AUTO apagado; carregar outra vez volta ao que estava.
- Desemb. trás: liga/desliga, independente do resto (o carro desliga-o sozinho ao fim de uns minutos: o simulador usa 10 min).
- ECON: só o LED (compressor desligado); recirculação e recirc. automática: cada uma o seu LED, e uma apaga a outra.
- AUTO mantido 3 s: o outro lado fica igual ao lado do AUTO carregado.
- No modo AUTO a ventilação muda sozinha devagar (±1 de vez em quando), para se ver o "ganha o painel" a funcionar.

## Funcionalidades

### Iguais ao painel
- Temperatura do condutor e do passageiro (LO, 16,0–28,0, HI; em °F se o painel estiver em °F).
- Ventilação 1–12, desligar (ventilação − no 1) e ligar (ventilação + ou AUTO).
- AUTO.
- Distribuição do ar: para-brisas, face, pés.
- Recirculação, recirculação automática, ECON, desembaciador da frente e de trás.
- Bancos aquecidos 0–6, cada lado.
- Máximo de calor e máximo de frio (já existiam na página).

### Novas
1. **Igualar os lados:** um toque põe o passageiro igual ao condutor. A app usa toques na temperatura do passageiro (um alvo, como os outros), não o AUTO mantido: o AUTO mudaria a ventilação e a distribuição de quem está em manual. *(Decisão de design, pode ser revista.)*
2. **Favoritos:** cada favorito tem um nome e só os campos escolhidos: temperaturas, ventilação ou AUTO, distribuição, recirculação, ECON, desembaciadores e bancos. "Guardar o atual" marca todos os campos, e no editor desmarca-se o que se quer deixar como está. Aplicar só mexe nos campos marcados. As temperaturas guardam-se como posição na escala (0–26), por isso um favorito de 23 °C aparece como 74 °F se o painel estiver em °F. *(Decisões de design.)* Vem com três exemplos editáveis:
   - **Desembaciar:** desemb. frente e trás, recirculação desligada.
   - **Manhã fria:** 23 °C dos dois lados, AUTO, bancos no 4, desemb. trás.
   - **Dia de calor:** 18 °C dos dois lados, ventilação 8, recirculação, bancos desligados.
   Ao aplicar, mostra o progresso ("a acertar 6 toques, ~2 s") e o que falhou.
3. **Ao ligar ao carro:** opção para aplicar um favorito sozinho quando a app liga (o painel arranca do zero cada vez que o carro acorda).
4. **Temporizador dos bancos:** um temporizador por banco, que o desliga (nível 0) ao fim de 5/10/15/20 min, com o tempo que falta à vista. Mexer no comando físico ou perder a ligação cancela-o, porque nesse momento é o comando que manda. Só corre com a app ligada; mais tarde pode passar para o ESP32. *(Decisão de design: só desligar, sem baixar por degraus.)*
5. **Ligação a sério:** liga sozinha ao último dispositivo quando a app abre; mostra "Carro trancado" quando a ligação cai e volta a ligar sozinha quando ele reaparece.
6. **Registo:** lista do que a app pediu e do que o painel fez ("Condutor 21,0 → 22,5: 3 toques, 0,8 s"; "Ventilação mudada no painel: 5 → 6"). Útil quando chegar o ESP32 verdadeiro.
7. **Simulador (só nesta versão):** um painel escondido (toque longo no estado da ligação) para fingir eventos:
   - alguém carrega num botão físico ou mexe no comando de um banco;
   - o carro tranca/destranca;
   - toques não lidos;
   - °C/°F.

Ficam de fora: pré-climatização e horários (ESP32 sem energia com o carro trancado), temperatura interior/exterior (não está no flat), widgets e atalhos no ícone (depois, se fizer falta).

## Design visual

**Conceito: a cabine vista de cima.** O ecrã principal é o carro por dentro, visto de cima: o lado do condutor à esquerda e o do passageiro à direita. Cada metade é um campo de cor que vai do gelo (LO) ao morno (~22) e à brasa (HI). Num relance vê-se se o carro está a aquecer ou a arrefecer e se os lados estão diferentes. É a única coisa ousada; o resto é calmo e arrumado.

```
┌─────────────────────────────────┐
│ ● Climatronic A4   ligado  ▂▄▆  │  estado da ligação (toque longo = simulador)
│ ┌──────────────┬──────────────┐ │
│ │░░░ gelo ░░░░░│▒▒▒ morno ▒▒▒▒│ │  cada metade com a cor da sua temperatura;
│ │   Condutor   │  Passageiro  │ │  arrastar para cima/baixo muda; − / + por baixo
│ │    21,5      │    22,0      │ │  valor a caminho: contorno + ponto a pulsar
│ │   −     +    │   −     +    │ │
│ │  ◢◢◢◣◣◣ 3    │  ◣◣◣◣◣◣ 0    │ │  banco: 6 riscos que acendem em brasa
│ └──────── ⇄ igualar ──────────┘ │
│                                 │
│ Ventilação ▁▂▃▄▅▆▇░░░░░  7   AUTO│  arrastar na barra; AUTO ao lado
│                                 │
│  Para onde vai o ar             │
│   ⤒ para-brisas  → face  ↓ pés  │  figura sentada com 3 setas tocáveis
│                                 │
│  Recirc.  Recirc. auto  ECON    │  interruptores com o LED do painel
│  Desemb. frente   Desemb. trás  │
│                                 │
│  Favoritos                      │
│  [Desembaciar] [Manhã fria] [+] │  carregar = aplicar; toque longo = editar
│  [Calor máx.] [Frio máx.]       │
│                       ⏻ Desligar│
└─────────────────────────────────┘
  Separadores em baixo: Clima · Favoritos · Registo
```

**Ecrã de ligação:** fundo da cor neutra, uma silhueta do carro e "Procurar o carro". A procura mostra o dispositivo com a força do sinal; tocar liga. Com um dispositivo já conhecido, liga sozinho e salta este ecrã.

**Paleta:**

| Nome | Hex | Uso |
|---|---|---|
| Cabine | `#18202B` | fundo |
| Consola | `#222C3A` | zonas de controlos |
| Gelo | `#5AB8FF` | frio, LO |
| Morno | `#E9E4DA` | ~22 °C, meio da escala |
| Brasa | `#FF7A3D` | quente, HI, bancos |
| Tinta / Névoa | `#F2F4F7` / `#8C99AB` | texto principal / secundário |

A cor de cada metade interpola Gelo → Morno → Brasa pela posição na escala (0 = LO … 26 = HI). O fundo é escuro porque a app usa-se no carro, também à noite. A cor tem significado (temperatura): não é um acento decorativo.

**Tipo:** uma só família, Archivo (variável, OFL, embutida nos assets: não depende da internet no carro). As temperaturas vão em Archivo larga e pesada, porque o número é o protagonista; as etiquetas em Archivo estreita, com peso normal. Etiquetas em minúsculas normais, nunca em maiúsculas.

**Movimento:** só em resposta ao toque. A cor da metade desliza para a nova temperatura, o ponto pulsa enquanto o valor vai a caminho e há vibração curta a cada toque. Nada se mexe sozinho, exceto o que o painel muda. Respeita a opção de reduzir animações do Android.

**Texto:** pt-PT, verbos simples. Os erros dizem o que aconteceu: "O painel não chegou a 24,0. Ficou em 23,0." Nada de pedir desculpa.

**Toque:** alvos grandes (≥ 48 dp), usável com uma mão; nada de essencial só por gesto (o arrastar tem sempre − / + ao lado).

## Projeto e verificação

- **Pasta:** `app/` no repositório, criada com `flutter create --platforms=android`. Nome "Climatronic", id `pt.accontrol.climatronic`.
- **Pacotes:** `shared_preferences`. Archivo em `assets/fonts/`.
- **Testes** (`flutter test`), com relógio falso:
  - regras do simulador (limites LO/HI, desligar no nível 1, AUTO, igualar);
  - perseguição de alvos (soma de cliques, desistir, outra mão ganha, nunca − no nível 1);
  - favoritos (o que é aplicado e o que falha).
- **Verificação:** `flutter analyze` sem avisos. A app é instalada e corrida no Pixel (`flutter run`), com capturas de ecrã por `adb exec-out screencap -p` para rever o design.
- **Commits:** só quando o dono pedir.

## Fica ao critério de quem constrói

- Divisão em ficheiros, nomes internos, animações exatas.
- Desenho da silhueta e das setas da distribuição (CustomPainter ou SVG simples).
- Números exatos do simulador que não estejam acima (por exemplo, a força do sinal).
