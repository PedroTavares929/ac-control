# Audi A4 Climatronic (J255) → ESP32 over Bluetooth

An ESP32 wired inside the climate control panel reads the display and presses the buttons. An Android app controls it over Bluetooth.

Screenshots taken on a Pixel, with the simulated car.

| | | |
|:---:|:---:|:---:|
| ![Climate screen: driver at 23.5 °C in warm tones, passenger at 18.0 °C in cool tones, driver's seat on 3 with a timer, fan 4 of 12 and recirculation on](docs/img/app/clima.png) | ![A value on its way: the screen already shows 22.0 °C faded, with "panel at 24.5" underneath](docs/img/app/a_caminho.png) | ![Favourites with the Apply button](docs/img/app/favoritos.png) |
| Climate: each side takes the colour of its temperature | A value on its way: the screen shows the request, the panel follows | Favourites |
| ![When you start the engine: do nothing or a favourite, and the delay in seconds](docs/img/app/ao_ligar_motor.png) | ![Favourite editor: name and the groups to save](docs/img/app/editor.png) | ![Driver's seat sheet: levels 0 to 6 and switch off by itself](docs/img/app/banco.png) |
| What the car does when the engine starts | Favourite editor | Heated seat (simulated mode only, for now) |
| ![Log: what the app asked for and what changed on the panel, with the time](docs/img/app/registo.png) | ![Connect screen with the simulated car and the panel's ESP32](docs/img/app/ligar.png) | ![Simulator: lock the car, start the engine, missed presses and buttons by hand](docs/img/app/simulador.png) |
| Log | Connect: the simulated car and the real ESP32 | Simulator (simulated mode) |

## What it does
- **Temperature and fan:** − / + or drag. The screen shows the requested value at once, and the ESP32 presses the panel until its display gets there.
- **Every button with a light:** air distribution, recirculation, automatic recirculation, ECON and the defrosters, showing the panel's own LEDs.
- **AUTO:** a tap is a tap; holding it ~3 s makes both sides equal, as in the car.
- **Shortcuts:** maximum heat, maximum cooling, match the passenger to the driver, switch the Climatronic on and off.
- **Favourites:** they save only the groups you tick (temperatures, fan, air and lights, seats) and apply with one tap.
- **When you start the engine:** the ESP32 applies a favourite by itself, a few seconds after the engine starts, even without the phone. It knows the engine started from the engine speed on the CAN bus; without CAN it does nothing. Touching a button cancels it.
- **Log:** what the app asked for and what changed on the panel, to tune the ESP32.
- **Simulated mode:** a fake panel that behaves like the real one, to try the app without the car.
- **Languages:** the app is in English, Portuguese and Russian. It follows the phone's language (any other gives English), or you pick one with the gear (connect and climate screens) or in the ⋮ menu → Language.
- **Heated seats:** the hardware design is ready (section 1), but the ESP32 does not drive them yet. In the app they only work in simulated mode.

## Contents
- [Install](#install)
- [How it works](#how-it-works)
- Hardware documentation (in Portuguese):
  1. [Montagem final](#1-montagem-final)
  2. [Botões: como estão ligados e onde soldar](#2-botões-como-estão-ligados-e-onde-soldar)
  3. [LEDs de estado e visor](#3-leds-de-estado-e-visor)
  4. [Flat e protocolo](#4-flat-e-protocolo)
  5. [Medições](#5-medições)
  6. [Montagem de teste e opções estudadas](#6-montagem-de-teste-e-opções-estudadas)
  7. [Chips](#7-chips)
  8. [Fotos](#8-fotos)
  9. [Ficheiros e datasheets](#9-ficheiros-e-datasheets)
  10. [Controlo](#10-controlo)
  11. [CAN (rede de conforto)](#11-can-rede-de-conforto)
  12. [Bluetooth (BLE)](#12-bluetooth-ble)

## Install
**App (Android):** with Flutter installed and the phone connected over USB, with USB debugging on:

```sh
cd app
flutter build apk --release
adb install -r build/app/outputs/flutter-apk/app-release.apk
```

The first time, the app asks for the "Nearby devices" permission (for Bluetooth). Without the car, pick "Climatronic A4 (simulated)".

**ESP32 firmware:** with `arduino-cli` and the `esp32:esp32` core, and the ESP32 connected over USB (it shows up as `/dev/ttyUSB*`):

```sh
bash work/esp32/gravar_esp32.sh
```

"When you start the engine" needs firmware v11 and the connection to the CAN bus (section 11).

## How it works
```
Climatronic panel  ←ribbon→  ESP32  ←BLE→  phone app
                               ↕
                        comfort CAN bus
```

- **Reading:** 5 resistor dividers bring the bus signals between the panel's two boards to the ESP32. The ESP32 decodes the display (LC75854) and the LEDs (HEF4894BT) and builds the state in 8 bytes.
- **Pressing buttons:** 8 PC817 optocouplers close the button matrix, like a finger. The ESP32 holds a key until the panel has read it 4 times (~0.29 s per press).
- **Talking to the phone:** over BLE, with the same bytes it uses on CAN (0x6E1 for the state, 0x6E2 for the keys). The protocol is in [`docs/protocolo-ble.md`](docs/protocolo-ble.md) (in Portuguese).
- **The app** (Flutter, folder [`app/`](app/)) shows what the panel shows and chases the requested values, press by press. The design is in [`docs/superpowers/specs/2026-12-07-app-flutter-design.md`](docs/superpowers/specs/2026-12-07-app-flutter-design.md).

![ESP32 with 5 resistor dividers for reading, powered from C6 through a diode, and 8 PC817s on points 46 to 53](docs/img/final_geral.png)

The screenshots were taken on the phone with [`work/app_capturas/pixel.py`](work/app_capturas/pixel.py) (it taps the app by element name over `adb`).

---

# Documentação do hardware

Engenharia inversa do painel do ar condicionado para o ler e comandar a partir do telemóvel, com um ESP32 ligado ao flat entre as duas placas do módulo. Esta parte junta tudo o que foi medido, descodificado e desenhado, incluindo a montagem de teste e as opções que ficaram pelo caminho. A versão interativa, com tabelas para preencher, é o `RELATORIO.html`: abre-o no browser depois de clonares o repositório.

---

## 1. Montagem final

5 divisores de resistências (os mesmos da montagem de teste) leem o painel, 8 PC817 carregam nos botões e 2 LBA110L com um MCP4261 comandam os bancos aquecidos. O ESP32 é alimentado pelos 5 V do painel (C6) através de um díodo.

### Ligação geral: leitura, alimentação e botões
![ESP32 com 5 divisores de resistências na leitura, alimentado pelo C6 com díodo, e 8 PC817 nos pontos 46 a 53](docs/img/final_geral.png)

As etiquetas coloridas continuam no desenho dos bancos, na etiqueta com o mesmo nome. O símbolo de terra é o GND do painel (B8).

### Bancos aquecidos
![Dois LBA110L e um MCP4261: o comando físico manda quando o ESP32 não está a mandar](docs/img/final_bancos.png)

**Como funcionam**
- **ESP32 parado ou desligado:** os LEDs do LBA110L ficam apagados. O contacto NF fica fechado e o comando físico manda; o NA fica aberto e o MCP4261 fica de fora. É o comportamento de fábrica.
- **Pedido pela app:** o ESP32 põe o MCP4261 na tensão que o comando tem nesse momento e só depois acende os LEDs (o NF abre e o NA fecha), para a centralina não ver saltos. Depois passa para o nível pedido.
- **Mexes no comando:** o ESP32 vê a mudança no VP·36 ou no VN·39, apaga os LEDs e o comando volta a mandar.
- Cada banco tem o seu relé e o seu canal no MCP4261, por isso funcionam cada um por si.
- O divisor de 47,5 kΩ + 47,5 kΩ fica sempre ligado ao comando e muda a tensão que a centralina vê em menos de 0,07 V. Cada degrau do comando tem 0,67 V.
- Antes de cortar, confirma com o apito: o ponto A apita para o pino central do potenciómetro e o B para o pad C5 (ou B5). Depois do corte, A e B não podem apitar entre si.

### Pinagem dos chips (vistos de cima)
![Pinagem do MCP4261, LBA110L e PC817](docs/img/final_pinagem.png)

### Todos os pinos do ESP32

| ESP32 | Liga a |
|---|---|
| VIN | 5 V do painel (C6), através do díodo 1N5819 |
| GND | GND do painel (B8) |
| D25 | DATA (C3) por 1 kΩ, com 2 kΩ ao GND |
| D26 | CLOCK (B3) por 1 kΩ, com 2 kΩ ao GND |
| D27 | CE (B2) por 22 kΩ, com 47 kΩ ao GND |
| D32 | DO (C2) por 22 kΩ, com 47 kΩ ao GND |
| D33 | STR (B7) por 1 kΩ, com 2 kΩ ao GND |
| RX2 (16) | 470 Ω → PC817 L3 → ponto 46 (KS3) |
| TX2 (17) | 470 Ω → PC817 L4 → ponto 47 (KS4) |
| D18 | 470 Ω → PC817 L5 → ponto 48 (KS5) |
| D19 | 470 Ω → PC817 L6 → ponto 49 (KS6) |
| D21 | 470 Ω → PC817 C1 → ponto 50 (KI1) |
| D22 | 470 Ω → PC817 C2 → ponto 51 (KI2) |
| D23 | 470 Ω → PC817 C3 → ponto 52 (KI3) |
| D4 | 470 Ω → PC817 C4 → ponto 53 (KI4) |
| D13 | CAN TX → MCP2562 pino 1 (TXD) |
| D34 | CAN RX ← MCP2562 pino 4 (RXD) |
| 3V3 | MCP2562 pino 5 (VIO) |
| D5 | MCP4261 pino 1 (CS) |
| D14 | MCP4261 pino 2 (SCK) |
| D15 | MCP4261 pino 3 (SDI) |
| D12 | LBA110L esquerdo, pinos 1 e 3 (220 Ω em cada) |
| D2 | LBA110L direito, pinos 1 e 3 (220 Ω em cada) |
| VP·36 | divisor 47,5 kΩ / 47,5 kΩ do comando esquerdo (ponto A) |
| VN·39 | divisor 47,5 kΩ / 47,5 kΩ do comando direito (ponto A) |
| livres | D35 (só entrada), TX0 e RX0 (são do USB) |

Os pinos da leitura e dos 8 PC817 são os da montagem de teste e os que o firmware v7 já usa: não é preciso mudar nada. O CAN (D13 e D34) e os bancos ainda não estão no firmware. O D12 e o D2 são pinos de arranque: têm de estar em baixo quando o ESP32 liga (e o D2 também para gravar). Os LEDs dos relés, ligados ao GND, garantem isso, por isso não ponhas lá o CAN TX nem o CS do MCP4261, que puxam para cima.

### Peças

| Peça | Qtd | Para quê |
|---|---|---|
| MCP4261-103E/P (DIP-14) | 1 | os 2 potenciómetros digitais dos bancos |
| LBA110L (DIP-8, 1 NA + 1 NF) | 2 | escolher entre o comando físico e o ESP32, um por banco |
| 1N5819 | 1 | impedir que o USB alimente o painel |
| Condensador 100 nF (FG18X7R1H104KNT06) | 2 | um junto ao MCP4261, outro junto ao MCP2562 |
| MCP2562-E/P (DIP-8) | 1 | transceptor CAN no D21/D22 (por encomendar) |
| Resistência 220 Ω (MF0207FTE52-220R) | 4 | uma por LED dos LBA110L |
| Resistência 470 Ω (MF0207FTE52-470R) | 8 | uma por PC817 |
| Resistência 47,5 kΩ (MF0207FTE52-47K5) | 4 | divisores dos comandos (a de 47 kΩ estava esgotada; duas iguais dividem da mesma maneira) |
| PC817 | 8 | carregar nos botões (já tens) |
| Resistências 1 kΩ, 2 kΩ, 22 kΩ e 47 kΩ | 3 + 3 + 2 + 2 | divisores de leitura, 5 V → 3,3 V (já tens, do kit) |

### Cuidados
- Nunca ligues um fio do painel diretamente a um GPIO: o ESP32 aguenta no máximo 3,6 V e o painel trabalha a 5 V. Cada fio de leitura passa pelo seu divisor.
- O díodo impede que o USB alimente o painel quando ligas o ESP32 ao computador. Sem o díodo, desliga o fio do C6 antes de ligar o USB.
- As resistências dos LBA110L são de 220 Ω porque ele precisa de até 5 mA no LED para comutar. Com 470 Ω fica abaixo do que o datasheet garante.
- MCP2562: VDD aos 5 V e VIO aos 3,3 V do ESP32, para o RXD dar 3,3 V; STBY ao GND (sempre ativo). No bus do carro não se põe a resistência de 120 Ω: o bus já está terminado.
- O pino 13 (SDO) do MCP4261 fica desligado, porque dá 5 V. O WP vai a GND (protege a memória interna) e o SHDN a 5 V.
- As entradas CS, SCK e SDI do MCP4261 têm puxadores internos fracos para 5 V (~16 kΩ). A corrente para o ESP32 fica em ~0,1 mA, o que não faz mal.
- O D13 comanda o relé do banco esquerdo e não pode ter mais nada ligado (o BC817 da montagem de teste sai).

---

## 2. Botões: como estão ligados e onde soldar

### Como estão ligados por trás
Cada botão tem **dois lados**, cada um com duas pernas (uma "dupla"). Um lado vai ao **fio do grupo** do botão, o outro ao **fio da coluna**. Carregar no botão junta os dois fios.

![Um botão por dentro: uma dupla vai ao fio do grupo e a outra ao fio da coluna](docs/img/botao_dentro.png)

Os 16 botões usam só **8 fios**: 4 de grupo e 4 de coluna. Cada botão está no cruzamento de um grupo com uma coluna. Os desenhos seguintes mostram que botões estão ligados entre si, com os botões onde estão no módulo (não o caminho real das pistas).

![Os 4 fios dos grupos (KS), com os botões nas posições reais](docs/img/fios_grupos.png)

![Os 4 fios das colunas (KI), com os botões nas posições reais](docs/img/fios_colunas.png)

**O que isto quer dizer quando medes com o apito**
- As duas pernas da mesma dupla apitam sempre.
- A dupla do grupo apita com a de outro botão do mesmo grupo (Recirculação e ECON estão no fio KS3).
- A dupla da coluna apita com a de outro botão da mesma coluna (Recirculação e Ar ↑ estão no fio KI1).
- Entre o grupo e a coluna do mesmo botão só apita enquanto carregas nele.
- O LC75854 põe 5 V num grupo de cada vez e vê em que coluna esse sinal aparece. O PC817 faz o mesmo que o dedo: junta um fio de grupo a um fio de coluna.

### Onde soldar os 8 fios
![Lado dos chips com os pads certos dos botões, cada um com o seu número e o PC817 a que liga](analysis/crops/checklist/pontos_botoes.jpg)

Pontos com a orientação certa do LC75854 (pino 1 no ponto). Com o módulo ligado, cada um dá ~5 V (46–49) ou ~0 V (50–53) contra o fio preto.

| Ponto | Fio | Liga a | Botões nesse fio |
|---|---|---|---|
| 46 | KS3 · grupo azul | PC817 L3 | Recirc., ECON, Recirc. auto, Desemb. frente |
| 47 | KS4 · grupo verde | PC817 L4 | Ar ↑, Ar →, Ar ↓, Desemb. trás |
| 48 | KS5 · grupo laranja | PC817 L5 | AUTO esq., T. esq. ±, Vent. − |
| 49 | KS6 · grupo roxo | PC817 L6 | AUTO dir., T. dir. ±, Vent. + |
| 50 | KI1 · coluna 1 | PC817 C1 | Recirc., Ar ↑, T. esq. +, T. dir. + |
| 51 | KI2 · coluna 2 | PC817 C2 | ECON, Ar →, T. esq. −, T. dir. − |
| 52 | KI3 · coluna 3 | PC817 C3 | Recirc. auto, Ar ↓, Vent. −, Vent. + |
| 53 | KI4 · coluna 4 | PC817 C4 | Desemb. frente e trás, AUTO esq. e dir. |

### Como se encontram: pelo LC75854 (lado dos chips)
![LC75854 com os pinos 46 a 53 dos botões e os pinos de confirmação 56, 59 e 61 a 64](analysis/crops/checklist/lc75854_botoes.jpg)

O pino 1 fica no canto do **ponto**, como na [`lc75854_pinos.jpg`](analysis/crops/checklist/lc75854_pinos.jpg).
1. **Confirmar a orientação** (módulo desligado, Ω): ponta vermelha no fio verde do C3 (DATA), preta no pino 64 (o mais perto do ponto): ~100 Ω. O 59 apita com o fio preto (B8) e o 56 com o fio vermelho do C6.
2. **Contar os pinos** a partir do 64, pela mesma fila, até ao 49 no canto de baixo. O 48, o 47 e o 46 são os primeiros do outro lado desse canto.
3. **Seguir a pista** de cada pino até um ponto onde dê para soldar, depois da resistência de 12 kΩ.
4. **Teste final, com o módulo ligado:** os pontos 46–49 dão ~5 V e os 50–53 ~0 V (contra o fio preto). Juntar por um instante o ponto 46 ao 50 é o mesmo que carregar na Recirculação: o LED dela muda.

### Outra forma: pelos botões
![Os 4 botões a medir (1 a 4) e os botões de referência](analysis/crops/checklist/pinout_botoes.jpg)

Os 4 botões a amarelo dão os 8 fios de uma vez, porque cada um está num grupo e numa coluna diferentes: 1 = Recirculação (KS3 · KI1), 2 = Ar → (KS4 · KI2), 3 = Ventilação − (KS5 · KI3), 4 = AUTO dir. (KS6 · KI4).

<img src="docs/img/botao_pernas.png" width="320" alt="Nome de cada perna do botão: 1 e 2 em cima, 3 e 4 em baixo">

1. **Duplas:** sem carregar, as pernas apitam aos pares (por exemplo 1+2 e 3+4). As abas a meio dos lados são só de fixação.
2. **Grupo:** a dupla que apita com uma perna do botão de referência do mesmo grupo é o KS.
3. **Coluna:** a outra dupla apita com o botão de referência da mesma coluna: é o KI.

| Botão | Dá | Referência do grupo | Referência da coluna |
|---|---|---|---|
| 1 · Recirculação | KS3 + KI1 | ECON | Ar ↑ |
| 2 · Ar → (face) | KS4 + KI2 | Ar ↑ | ECON |
| 3 · Ventilação − | KS5 + KI3 | Temp. esq. + | Ventilação + |
| 4 · AUTO dir. | KS6 + KI4 | Temp. dir. + | AUTO esq. |

### A matriz e o código de cada botão
![Os 16 botões pintados pelo grupo (KS) e marcados com a coluna (KI)](analysis/crops/checklist/matriz_botoes.jpg)

![Esquema da matriz de teclas do LC75854](docs/img/matriz.png)

O LC75854 tem 6 linhas KS e 5 colunas KI, mas este painel só usa KS3–KS6 e KI1–KI4 (KS1 e KS2 servem de segmentos do visor). Código lido no bus: KD = 5 × (KS − 1) + KI.

| Botão | KD | Grupo | Coluna |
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

Na leitura (endereço 0x43) as teclas soltas saem a 0 e a carregada a 1; o pedido repete-se a cada ~20 ms enquanto o botão está carregado.

### Carregar nos botões com 8 PC817
![4 PC817 escolhem o grupo e 4 escolhem a coluna](docs/img/pc817_matriz.png)

![Como se liga cada PC817 (exemplo: Temp. esq. +)](docs/img/pc817_ligacao.png)

![Por dentro de um PC817: o LED do lado do ESP32, o transístor do lado do painel](docs/img/pc817_dentro.png)

| PC817 | Pino 1 (ânodo) | Pino 2 (cátodo) | Pino 4 (coletor) | Pino 3 (emissor) |
|---|---|---|---|---|
| L3 (KS3) | 470 Ω → GPIO 16 | GND | ponto 46 | ponto comum |
| L4 (KS4) | 470 Ω → GPIO 17 | GND | ponto 47 | ponto comum |
| L5 (KS5) | 470 Ω → GPIO 18 | GND | ponto 48 | ponto comum |
| L6 (KS6) | 470 Ω → GPIO 19 | GND | ponto 49 | ponto comum |
| C1 (KI1) | 470 Ω → GPIO 21 | GND | ponto comum | ponto 50 |
| C2 (KI2) | 470 Ω → GPIO 22 | GND | ponto comum | ponto 51 |
| C3 (KI3) | 470 Ω → GPIO 23 | GND | ponto comum | ponto 52 |
| C4 (KI4) | 470 Ω → GPIO 4 | GND | ponto comum | ponto 53 |

Para carregar num botão, o ESP32 acende o PC817 do grupo e o da coluna durante ~150 ms. Cada LED gasta ~4,5 mA e nunca há mais de 2 acesos.

---

## 3. LEDs de estado e visor

### LEDs (HEF4894BT)
Posição 1–12 pela ordem em que os bits chegam, confirmada no carro.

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
| 2 e 3 | sem uso |

### Visor (LC75854, endereço 0x42)
- **Temperatura esquerda:** pinos S19–S36. Valores LO, 16,0 a 28,0 °C (passos de 0,5) e HI; em Fahrenheit, 60 a 84 °F (passos de 1). Os algarismos leem-se por tabela de padrões ([`analysis/visor_tabela.json`](analysis/visor_tabela.json)), testada com 163 de 163 registos (°C e °F, os dois lados). Indicador da unidade: D81 °F e D115 °C (esquerda), D9 °F e D43 °C (direita).
- **Temperatura direita:** o mesmo desenho, 72 bits antes (S1–S18). Confirmada em 6 valores.
- **Ventilação:** 12 barras. A 1.ª (D157) acende sempre com a ventilação ligada; as outras pela ordem D158, D159, D160, D156, D155, D154, D153, D149, D150, D151, D152. O D148 é o ícone da ventoinha.
- **Por descodificar:** os ícones (setas da distribuição do ar, AUTO no visor).

### Bus
- Relógio CCB a ~75 kHz (cada bit ~13 µs). O endereço é enviado LSB primeiro.
- O visor é reescrito a cada ~5 s e sempre que algo muda; os LEDs a cada ~1 s.
- Com o carro trancado o painel fica sem 5 V e arranca do zero quando o carro acorda.

Dicionário completo: [`analysis/dicionario.md`](analysis/dicionario.md).

---

## 4. Flat e protocolo

### A ficha do flat
![Ficha do flat com cada sinal escrito no pad: GND, STR, OE, CLOCK e CE na fila de baixo; DATA, DO e 5 V na fila de cima](analysis/crops/to_read/ficha_flat_sinais.jpg)

18 contactos, ficha Micro-MaTch de 2 filas × 9. C = fila de cima, B = fila de baixo, a contar da esquerda, vista do lado dos chips. Na numeração usada nas medições, o número N corresponde a B(10 − N) para N ≤ 9 e a C(19 − N) para N ≥ 10.

| Nº | Pad | Sinal | Detalhe |
|---|---|---|---|
| 2 | **B8** | GND | 0,001 Ω para HEF 10 e LC 59 |
| 3 | **B7** | STR (HEF pino 1) | 1,01 kΩ em série |
| 4 | **B6** | OE (HEF pino 19) | 1,001 kΩ em série; brilho dos LEDs (PWM): 0,175–0,349 V no carro |
| 7 | **B3** | CLOCK (LC 63, HEF 3) | 99,7 Ω para o LC, 1,009 kΩ para o HEF |
| 8 | **B2** | CE (LC 62) | 100 Ω; pull-up de ~10 kΩ para o 5 V na placa frontal |
| 13 | **C6** | 5 V | 0,001 Ω para HEF 20 e LC 56 |
| 16 | **C3** | DATA (LC 64, HEF 2) | 100 Ω para o LC, 1,01 kΩ para o HEF |
| 17 | **C2** | DO (LC 61) | 100 Ω; pull-up de ~10 kΩ para o 5 V |
| 1 | **B9** | 12 V | retroiluminação |
| 10 | **C9** | circuito da ventoinha V42 | |
| 15 | **C4** | retorno à massa do sensor G56 | não é o sinal da temperatura |
| 5 | **B5** | banco aquecido direito | pino central do comando; 0,47–4,53 V nas 7 posições |
| 14 | **C5** | banco aquecido esquerdo | pino central do comando; 0,54–4,57 V nas 7 posições |
| 11 | **C8** | LEDs dos bancos aquecidos | ~10 kΩ para GND |
| 12 | **C7** | LEDs dos visores | ~10 kΩ para GND |
| 9 | **B1** | sem ligação | |
| 6 | **B4** | sem ligação | |
| 18 | **C1** | sem ligação | |

### Fios soldados na ficha
![Os fios soldados na ficha do flat, com o sinal de cada um](analysis/crops/checklist/os_teus_fios.jpg)

| Cor | Pad | Sinal |
|---|---|---|
| preto | B8 | GND |
| verde (lado 4 fios) | C3 | DATA |
| verde (lado 5 fios) | B3 | CLOCK |
| vermelho (lado 5 fios) | B2 | CE |
| amarelo (lado 4 fios) | C2 | DO |
| azul | B7 | STR |
| amarelo (lado 5 fios) | B6 | OE |
| vermelho (lado 4 fios) | C6 | 5 V |
| branco (lado 5 fios) | B5 | banco direito |
| branco (lado 4 fios) | C5 | banco esquerdo |

Há cores repetidas nos dois lados: os dois vermelhos são o CE (lado 5 fios) e o 5 V (lado 4 fios).

### Como as duas placas falam
![O microcontrolador manda DATA e CLOCK para os dois chips da frente; o CE escolhe o LC75854 e o STR atualiza os LEDs do HEF4894BT](docs/img/bus.png)

### Protocolo CCB do LC75854
![Byte de endereço com o CE em baixo, depois os dados com o CE em cima](docs/img/ccb.png)

O microcontrolador envia primeiro um byte de endereço com o CE em baixo e depois sobe o CE para os dados. O 0x42 escreve no visor e o 0x43 lê as teclas. Os dados entram no flanco ascendente do CL; o DO só tem significado com o CE em baixo. O HEF4894BT recebe os mesmos bits mas só atualiza os LEDs quando o STR sobe.

### Carro e diagnóstico

| Informação | Para que serve | Fonte |
|---|---|---|
| Ficha exterior do J255: D12 = 12 V permanente (borne 30), D13 = massa, C13 = 12 V com ignição (borne 75). O borne 75 cai durante o arranque do motor. | Na montagem final o ESP32 usa os 5 V do painel (C6) e não precisa destes fios. Confirma com um voltímetro antes de os usar. | [Audi, grupo 017](https://workshop-manuals.com/audi/a4_mk2/heating_ventilation_air_conditioning_system/air_conditioning/self_diagnosis_v.a.g_inspection_service/reading_measured_value_block/measured_value_blocks_from_display_group_quot%3B011_to_display_group_quot%3B020/display_group_quot%3B017/) |
| O bus CCB envia os bits LSB primeiro, com o CE em baixo durante o byte de endereço. | Ao contrário, o endereço 0x43 aparece como 0xC2. | LC75854 p.7–8 |
| Com o pull-up de 10 kΩ do DO, um divisor 10k/15k só daria 2,14 V ao ESP32. | Na montagem final ficam os divisores de 22k/47k da montagem de teste, que funcionaram. | medições |
| Diagnóstico pelo endereço 08 (K-line); grupos de medição 009–016 (temperatura interior G56 em 011.1, rotação da V42 em 011.2, evaporador em 010.1…). O J255 está no CAN de conforto a 100 kbit/s. | As temperaturas reais dos sensores estão na K-line, não no flat. | [Audi, grupos](https://workshop-manuals.com/audi/a4_mk2/heating_ventilation_air_conditioning_system/air_conditioning/self_diagnosis_v.a.g_inspection_service/reading_measured_value_block/list_of_available_measured_value_blocks_%28display_groups%29/) |

---

## 5. Medições

### Bancada: sem alimentação, flat desligado

| Ponta preta | Ponta vermelha | Modo | Esperado | Medido | Foto |
|---|---|---|---|---|---|
| HEF pino 10 | B8 | apito | apita | 0,001 Ω | [ver](analysis/crops/checklist/m_gnd.jpg) |
| HEF pino 20 | C6 | apito | apita | 0,0001 Ω | [ver](analysis/crops/checklist/m_vdd.jpg) |
| HEF pino 2 | C3 | Ω | ≈ 1,0 kΩ | 1,019 kΩ | [ver](analysis/crops/checklist/m_data.jpg) |
| HEF pino 3 | B3 | Ω | ≈ 1,0 kΩ | 1,009 kΩ | [ver](analysis/crops/checklist/m_clk.jpg) |
| HEF pino 1 | B7 | Ω | ≈ 1,0 kΩ | 1,015 kΩ | [ver](analysis/crops/checklist/m_str.jpg) |
| HEF pino 19 | B6 | Ω | ≈ 1,0 kΩ | 1,013 kΩ | [ver](analysis/crops/checklist/m_oe.jpg) |
| pad C6 | C2 | Ω | ≈ 10 kΩ (pull-up do DO) | 10,01 kΩ | [ver](analysis/crops/checklist/m_do.jpg) |
| pad C6 | B2 | Ω | pull-up do CE | 10,01 kΩ | [ver](analysis/crops/checklist/m_ce.jpg) |
| pad B8 | C6 | Ω | não pode dar ~0 Ω | 11,38 MΩ | [ver](analysis/crops/checklist/m_short.jpg) |

<img src="analysis/crops/to_read/hef_pinos_teste.jpg" width="420" alt="HEF4894BT com os pinos usados no teste"> <img src="analysis/crops/to_read/ficha_flat_numeracao.jpg" width="420" alt="Pads da ficha marcados C1 a C9 e B1 a B9">

### No carro, módulo montado
Ponta preta no fio GND.

| Fio | Sinal | ACC ligado | ACC desligado (carro aberto) | Carro trancado |
|---|---|---|---|---|
| vermelho, lado 4 fios (C6) | 5 V | 5 V | 5 V | ~0 V |
| amarelo, lado 4 fios (C2) | DO | 5 V | 5 V | ~0 V |
| verde, lado 4 fios (C3) | DATA | 8 mV | 4,63 V | ~0 V |
| verde, lado 5 fios (B3) | CLOCK | ~0 V | ~0 V | ~0 V |
| vermelho, lado 5 fios (B2) | CE | ~0 V | 0,48 V | ~0 V |
| azul (B7) | STR | ~0 V | — | ~0 V |
| amarelo, lado 5 fios (B6) | OE | 0,195 V | ~0 V | ~0 V |
| branco, lado 5 fios (B5) | banco D | 0,77 V | 0,77 V | ~0 V |
| branco, lado 4 fios (C5) | banco E | 0,52 V | 0,52 V | ~0 V |

Com o carro trancado a centralina desliga o 5 V do painel; quando o carro acorda, o LC75854 arranca do zero e recebe o estado completo do visor.

### Testes no carro com o multímetro

| Teste | Fio | O que se fez | Medido |
|---|---|---|---|
| A. Iluminação | OE | médios desligados | 0,195 V (AC desligado) |
| | OE | médios ligados, roda no máximo | 0,34 V |
| | OE | roda da iluminação no mínimo e no máximo | mín 0,175 V · máx 0,349 V; luzes desligadas 0,175 V |
| B. Teclas | DO | sem tocar em nada | 5 V |
| | DO | recirculação carregada 3 s | 3,70–3,80 V (volta a 5 V ao largar) |
| | DO | + da temperatura carregado 3 s | 3,70–3,80 V; igual em todos os botões |
| C. Bus | CLOCK | sem tocar, 10 s | ~0 V (−3 mV) |
| | CLOCK | + da temperatura carregado | ~170 mV (temp − e +); ~100 mV com ECON e ↓ |
| | CE | + da temperatura carregado | 0,2–0,3 V; 135 mV com ↓ |
| | DATA | + da temperatura carregado | ~80 mV; 22 mV com ↓ (repouso 8–10 mV) |
| D. LEDs | STR | AC (ECON) várias vezes | ~1 mV: impulso demasiado curto para o multímetro |
| | OE | AC, recirc., ECON, AUTO, ↑, face, ↓ | não muda (175 mV) |

**Conclusões:** o OE é só o brilho dos LEDs (PWM que segue a roda de iluminação); o DO desce para ~3,75 V de média com qualquer botão; o bus está calado em repouso e mexe quando se carrega num botão.

### Comandos dos bancos aquecidos
Cada comando tem 7 posições, com degraus de ~0,67 V. Posição ≈ (V − 0,5) ÷ 0,67.

| Posição | Banco esquerdo (condutor) · C5 | Banco direito · B5 |
|---|---|---|
| 0 | 0,543 V | 0,470 V |
| 1 | 1,244 V | 1,119 V |
| 2 | 1,914 V | 1,90 V |
| 3 | 2,57 V | 2,55 V |
| 4 | 3,20 V | 3,20 V |
| 5 | 3,87 V | 3,84 V |
| 6 | 4,57 V | 4,53 V |

### Outras medições

| O quê | Medido | Notas |
|---|---|---|
| Díodo SD 78A (placa principal) | 6,28 kΩ / OL em Ω · 0,522 V / OL em modo díodo | Díodo bom. |
| Chip "M60" (placa principal) | marcação 42712G / BH734 | Infineon TLE4271-2G, regulador de 5 V. |
| Pistas seguidas na placa frontal | B1 e B4 sem ligação · B5 banco direito · C5 banco esquerdo · C7 LEDs dos visores · C8 LEDs dos bancos | |
| Resistências das pistas dos botões | `123` = 12 kΩ, em série entre o LC75854 e os botões | |

Medições em bruto: [`analysis/flat_raw_measurements.md`](analysis/flat_raw_measurements.md) e [`analysis/validacao_2026-12-05.md`](analysis/validacao_2026-12-05.md).

---

## 6. Montagem de teste e opções estudadas

### Montagem de teste
Leitura pelos 5 divisores e o ESP32 alimentado pelo USB do portátil.

![Montagem de teste: divisores na leitura e 8 PC817 nos botões](docs/img/montagem_teste.png)

![Os 5 divisores e o BC817 na placa de testes](docs/img/teste_divisores.png)

| Sinal | Em série | Ao GND | GPIO |
|---|---|---|---|
| DATA (C3) | 1 kΩ | 2 kΩ | 25 |
| CLOCK (B3) | 1 kΩ | 2 kΩ | 26 |
| CE (B2) | 22 kΩ | 47 kΩ | 27 |
| DO (C2) | 22 kΩ | 47 kΩ | 32 |
| STR (B7) | 1 kΩ | 2 kΩ | 33 |

O CE e o DO têm um pull-up de 10 kΩ na placa, por isso usam resistências maiores. Não ligues os fios do painel diretamente ao ESP32: ele aguenta no máximo 3,6 V e o painel trabalha a 5 V.

**Software**
- Firmware: [`work/esp32/ccb_sniffer/`](work/esp32/ccb_sniffer) (v9, com CAN e Bluetooth; usa a biblioteca ESP32-TWAI-CAN 1.0.1 e a BLE do core). Descodifica as escritas no visor (0x42), as leituras de teclas (0x43), os LEDs (HEF + STR) e a velocidade do relógio, e carrega nas teclas pelos PC817 (GPIO 16–19 e 21, 22, 23, 4). Desde a v9 também decifra sozinho o estado do clima ([`clima_estado.h`](work/esp32/ccb_sniffer/clima_estado.h)): temperaturas, ventilação, LEDs, °C/°F e ligado. A tabela das temperaturas é gerada a partir dos registos do visor por `python3 -I work/esp32/gerar_tabela_visor.py`. Comandos na série:

  | Comando | O que faz |
  |---|---|
  | `e` | estado do clima decifrado no ESP32 e os bytes do 0x6E1 |
  | `p11` | toque na tecla KD11: o ESP32 larga quando vê o painel ler a tecla 4 vezes (60–400 ms) |
  | `p11,120` | toque de duração fixa (30–1000 ms), para testes |
  | `h11` ou `h11,60000` | mantém a KD11 carregada até `h0` (no máximo 5 s, ou o tempo dado, até 60 s) |
  | `h0` | larga a tecla mantida pedida antes deste `h0` |
  | `g160` | pausa depois de cada toque, em ms |
  | `cs` / `cn` / `cl` | CAN: estado / modo normal (envia) / só a ouvir (arranca assim) |
  | `ct6E1,0102…` | envia uma trama CAN (só em modo normal) |

  Os toques entram numa fila de 16 e o próprio ESP32 impõe o ritmo, porque a série para o PC chega a atrasar-se 300–400 ms quando o visor muda. O `largado` diz quanto tempo a tecla esteve carregada e quantas vezes o painel a leu.
- Gravar no ESP32: `bash work/esp32/gravar_esp32.sh /dev/ttyUSB0`. O script só aceita `ttyUSB`: o `ttyACM` é o Teensy de outro projeto.
- Testes no PC: `g++ -std=c++17 -I work/esp32/ccb_sniffer work/esp32/test/test_estado.cpp -o /tmp/t && /tmp/t` (estado contra os registos do visor) e o mesmo com `test_decode.cpp` (descodificador).
- Página ao vivo: `python3 work/esp32/painel_live.py`. Abrir `http://localhost:8765` para o [controlo](#10-controlo) e `http://localhost:8765/debug` para os bits do visor, LEDs, teclas, bus e gravação.
- Captura em texto: `python3 work/esp32/capture.py` (guarda em `analysis/captures/`).

### Teste de 1 botão com 2 PC817
O teste mínimo antes de soldar os 8: a Recirculação com 2 PC817 ligados como na montagem final e aos mesmos GPIO. O ESP32 carrega no botão e o sniffer confirma se a centralina leu a tecla.

![Teste de um botão: dois PC817 entre os pontos 46 e 50, acesos pelo GPIO16 e pelo GPIO21](docs/img/teste_um_botao.png)

- **Peças:** 2 × PC817, 2 × 470 Ω, 2 fios soldados aos pontos 46 e 50, 2 fios ao GPIO16 (RX2) e ao GPIO21 do ESP32.
- **Porquê 2 e não 1:** no final o sinal passa por 2 PC817 seguidos (grupo e coluna); com 1 o botão também funciona, mas não testa a montagem final.
- **Ligações:** pino 2 dos dois ao GND do ESP32; pino 1 do PC817 do grupo por 470 Ω ao GPIO16; pino 1 do da coluna por 470 Ω ao GPIO21; pino 4 do grupo ao ponto 46; pino 3 do grupo ao pino 4 da coluna (ponto comum); pino 3 da coluna ao ponto 50.
- **Teste:** o comando `p11` carrega na tecla KD11 pelos PC817. Na página de depuração (`/debug`): "Testar botões", método PC817, "Recirculação · KD11". O LED da Recirculação muda e no registo aparece a tecla 11.
- **Se não funcionar:** confirmar a orientação (ponto = pino 1); durante o toque, ~1,1–1,2 V entre os pinos 1 e 2 de cada PC817; experimentar só 1 PC817 (4 no 46, 3 no 50). Se funcionar com 1 e não com 2, a margem é curta e os pontos 46–49 apanham-se do lado do chip da resistência de 12 kΩ.
- O ponto comum não liga ao GND.

### O BC817 (escrita pelo DO, só na montagem de teste)
![BC817 marcado 6B: 1 base, 2 emissor, 3 coletor](docs/img/bc817.png)

Só existe na montagem de teste; na montagem final o D13 comanda o relé do banco esquerdo.

| Ponta vermelha | Ponta preta | Esperado (modo díodo) |
|---|---|---|
| 1 · base | 2 · emissor | ~0,6–0,7 V |
| 1 · base | 3 · coletor | ~0,6–0,7 V |
| 2 ou 3 | 1 · base | OL |
| 2 | 3 (e ao contrário) | OL |

### As duas formas estudadas de carregar nos botões

| | A. PC817 na matriz (escolhida) | B. Cortar o DO |
|---|---|---|
| O que se faz | 8 PC817 ligados aos fios dos botões (4 grupos + 4 colunas) | Corta-se 1 condutor do flat (o DO) e o ESP32 fica no meio |
| Cortar algo? | Não | Sim, 1 condutor do flat |
| Botões físicos | Funcionam sempre, mesmo com o ESP32 avariado | Funcionam enquanto o ESP32 copia o DO, ou com o relé fechado |
| Peças | 8 PC817 + 8 × 470 Ω | relé + 10 kΩ + BC817 |
| Firmware | simples (acender 2 LEDs ~150 ms) | exigente (copiar o DO em tempo real) |

![Opção B: o relé em paralelo com o corte do DO](docs/img/corte_do.png)

![O flat de 18 condutores e o condutor do DO](docs/img/flat_corte.png)

### Proposta inicial
![Primeira proposta, com o SN74LVC245A na leitura](docs/img/esp_proposta.png)

Na montagem final o SN74LVC245A foi substituído pelos divisores de resistências da montagem de teste e o ESP32 é alimentado pelo C6.

---

## 7. Chips

![Placa principal com os chips identificados](analysis/crops/to_read/placa_principal_mapa.jpg)

| Chip | Placa | Função | Datasheet |
|---|---|---|---|
| Sanyo LC75854 | Frontal | Driver dos 3 LCD + leitura das 16 teclas (bus CCB) | [PDF](datasheets/LC75854_Sanyo.pdf) |
| NXP HEF4894BT | Frontal | 10 LEDs de estado (12 saídas open-drain) | [PDF](datasheets/HEF4894B_Nexperia.pdf) |
| BC817-25, BAV70 | Frontal | Circuito da ventoinha V42 | [BC817](datasheets/BC817_Nexperia.pdf), [BAV70](datasheets/BAV70_Nexperia.pdf) |
| Freescale MC9S12DG256CPV | Principal | Microcontrolador (LQFP-112), ressoador de 4 MHz | [PDF](datasheets/MC9S12DG256_NXP.pdf) |
| NXP TJA1054T | Principal | CAN de conforto, baixa velocidade | [PDF](datasheets/TJA1054_NXP.pdf) |
| ST L9637D | Principal | K-line (ISO 9141), diagnóstico | [PDF](datasheets/L9637_ST.pdf) |
| Infineon TLE4208G (×3) | Principal | Motores das comportas | [PDF](datasheets/TLE4208G_Infineon.pdf) |
| ON MC74HC4851A (×3) | Principal | Multiplexers analógicos | [PDF](datasheets/MC74HC4851A_onsemi.pdf) |
| LM2901D, LM2902D, LM2903 | Principal | Comparadores e amplificadores operacionais | [2901](datasheets/LM2901_TI.pdf), [2902](datasheets/LM2902_TI.pdf), [2903](datasheets/LM2903_ST.pdf) |
| ST L7805AB | Principal | Regulador de 5 V | [PDF](datasheets/L78_ST.pdf) |
| Infineon BTS611L1 (provável), BSP452 | Principal | Interruptores de potência | [BTS611](datasheets/BTS611L1_Infineon.pdf), [BSP452](datasheets/BSP452_Infineon.pdf) |
| Infineon TLE4271-2G ("M60") | Principal | Regulador de 5 V com reset e watchdog | [PDF](datasheets/TLE4271-2_Infineon.pdf) |

Inventário completo: [`analysis/chips.md`](analysis/chips.md).

---

## 8. Fotos

Clica numa miniatura para abrir a foto original.

### Fotos originais: as duas placas, dos dois lados (50)

<a href="fotos/01_placas/PXL_20261205_121924071.MACRO_FOCUS.jpg"><img src="analysis/thumbs/P01.jpg" width="140" alt="P01"></a> <a href="fotos/01_placas/PXL_20261205_121928002.MACRO_FOCUS.MP.jpg"><img src="analysis/thumbs/P02.jpg" width="140" alt="P02"></a> <a href="fotos/01_placas/PXL_20261205_121928848.MACRO_FOCUS.jpg"><img src="analysis/thumbs/P03.jpg" width="140" alt="P03"></a> <a href="fotos/01_placas/PXL_20261205_122622943.MACRO_FOCUS.jpg"><img src="analysis/thumbs/P04.jpg" width="140" alt="P04"></a> <a href="fotos/01_placas/PXL_20261205_122623972.MACRO_FOCUS.jpg"><img src="analysis/thumbs/P05.jpg" width="140" alt="P05"></a> <a href="fotos/01_placas/PXL_20261205_122624690.MACRO_FOCUS.jpg"><img src="analysis/thumbs/P06.jpg" width="140" alt="P06"></a> <a href="fotos/01_placas/PXL_20261205_122625569.MACRO_FOCUS.jpg"><img src="analysis/thumbs/P07.jpg" width="140" alt="P07"></a> <a href="fotos/01_placas/PXL_20261205_122626844.MACRO_FOCUS.jpg"><img src="analysis/thumbs/P08.jpg" width="140" alt="P08"></a> <a href="fotos/01_placas/PXL_20261205_122627769.MACRO_FOCUS.jpg"><img src="analysis/thumbs/P09.jpg" width="140" alt="P09"></a> <a href="fotos/01_placas/PXL_20261205_122628840.MACRO_FOCUS.jpg"><img src="analysis/thumbs/P10.jpg" width="140" alt="P10"></a> <a href="fotos/01_placas/PXL_20261205_122630453.MACRO_FOCUS.jpg"><img src="analysis/thumbs/P11.jpg" width="140" alt="P11"></a> <a href="fotos/01_placas/PXL_20261205_122631545.MACRO_FOCUS.jpg"><img src="analysis/thumbs/P12.jpg" width="140" alt="P12"></a> <a href="fotos/01_placas/PXL_20261205_122632457.MACRO_FOCUS.jpg"><img src="analysis/thumbs/P13.jpg" width="140" alt="P13"></a> <a href="fotos/01_placas/PXL_20261205_122633425.MACRO_FOCUS.jpg"><img src="analysis/thumbs/P14.jpg" width="140" alt="P14"></a> <a href="fotos/01_placas/PXL_20261205_122634301.MACRO_FOCUS.jpg"><img src="analysis/thumbs/P15.jpg" width="140" alt="P15"></a> <a href="fotos/01_placas/PXL_20261205_122635147.MACRO_FOCUS.jpg"><img src="analysis/thumbs/P16.jpg" width="140" alt="P16"></a> <a href="fotos/01_placas/PXL_20261205_122655480.MACRO_FOCUS.MP.jpg"><img src="analysis/thumbs/P17.jpg" width="140" alt="P17"></a> <a href="fotos/01_placas/PXL_20261205_122700759.MACRO_FOCUS.MP.jpg"><img src="analysis/thumbs/P18.jpg" width="140" alt="P18"></a> <a href="fotos/01_placas/PXL_20261205_122705856.MACRO_FOCUS.MP.jpg"><img src="analysis/thumbs/P19.jpg" width="140" alt="P19"></a> <a href="fotos/01_placas/PXL_20261205_122709485.MACRO_FOCUS.MP.jpg"><img src="analysis/thumbs/P20.jpg" width="140" alt="P20"></a> <a href="fotos/01_placas/PXL_20261205_122726515.MACRO_FOCUS.jpg"><img src="analysis/thumbs/P21.jpg" width="140" alt="P21"></a> <a href="fotos/01_placas/PXL_20261205_122727998.MACRO_FOCUS.jpg"><img src="analysis/thumbs/P22.jpg" width="140" alt="P22"></a> <a href="fotos/01_placas/PXL_20261205_122732112.MACRO_FOCUS.MP.jpg"><img src="analysis/thumbs/P23.jpg" width="140" alt="P23"></a> <a href="fotos/01_placas/PXL_20261205_122735149.MACRO_FOCUS.jpg"><img src="analysis/thumbs/P24.jpg" width="140" alt="P24"></a> <a href="fotos/01_placas/PXL_20261205_122738543.MACRO_FOCUS.MP.jpg"><img src="analysis/thumbs/P25.jpg" width="140" alt="P25"></a> <a href="fotos/01_placas/PXL_20261205_122740354.MACRO_FOCUS.jpg"><img src="analysis/thumbs/P26.jpg" width="140" alt="P26"></a> <a href="fotos/01_placas/PXL_20261205_122742784.MACRO_FOCUS.jpg"><img src="analysis/thumbs/P27.jpg" width="140" alt="P27"></a> <a href="fotos/01_placas/PXL_20261205_122743971.MACRO_FOCUS.jpg"><img src="analysis/thumbs/P28.jpg" width="140" alt="P28"></a> <a href="fotos/01_placas/PXL_20261205_122746123.MACRO_FOCUS.MP.jpg"><img src="analysis/thumbs/P29.jpg" width="140" alt="P29"></a> <a href="fotos/01_placas/PXL_20261205_122747443.MACRO_FOCUS.jpg"><img src="analysis/thumbs/P30.jpg" width="140" alt="P30"></a> <a href="fotos/01_placas/PXL_20261205_122750636.MACRO_FOCUS.jpg"><img src="analysis/thumbs/P31.jpg" width="140" alt="P31"></a> <a href="fotos/01_placas/PXL_20261205_122753529.MACRO_FOCUS.jpg"><img src="analysis/thumbs/P32.jpg" width="140" alt="P32"></a> <a href="fotos/01_placas/PXL_20261205_122755906.MACRO_FOCUS.MP.jpg"><img src="analysis/thumbs/P33.jpg" width="140" alt="P33"></a> <a href="fotos/01_placas/PXL_20261205_122757700.MACRO_FOCUS.MP.jpg"><img src="analysis/thumbs/P34.jpg" width="140" alt="P34"></a> <a href="fotos/01_placas/PXL_20261205_122759909.MACRO_FOCUS.MP.jpg"><img src="analysis/thumbs/P35.jpg" width="140" alt="P35"></a> <a href="fotos/01_placas/PXL_20261205_122804460.MACRO_FOCUS.jpg"><img src="analysis/thumbs/P36.jpg" width="140" alt="P36"></a> <a href="fotos/01_placas/PXL_20261205_122809815.MACRO_FOCUS.jpg"><img src="analysis/thumbs/P37.jpg" width="140" alt="P37"></a> <a href="fotos/01_placas/PXL_20261205_122821982.MACRO_FOCUS.jpg"><img src="analysis/thumbs/P38.jpg" width="140" alt="P38"></a> <a href="fotos/01_placas/PXL_20261205_122824849.MACRO_FOCUS.jpg"><img src="analysis/thumbs/P39.jpg" width="140" alt="P39"></a> <a href="fotos/01_placas/PXL_20261205_122826249.MACRO_FOCUS.jpg"><img src="analysis/thumbs/P40.jpg" width="140" alt="P40"></a> <a href="fotos/01_placas/PXL_20261205_122827695.MACRO_FOCUS.jpg"><img src="analysis/thumbs/P41.jpg" width="140" alt="P41"></a> <a href="fotos/01_placas/PXL_20261205_122828820.MACRO_FOCUS.jpg"><img src="analysis/thumbs/P42.jpg" width="140" alt="P42"></a> <a href="fotos/01_placas/PXL_20261205_122830215.MACRO_FOCUS.jpg"><img src="analysis/thumbs/P43.jpg" width="140" alt="P43"></a> <a href="fotos/01_placas/PXL_20261205_122831603.MACRO_FOCUS.jpg"><img src="analysis/thumbs/P44.jpg" width="140" alt="P44"></a> <a href="fotos/01_placas/PXL_20261205_122832697.MACRO_FOCUS.jpg"><img src="analysis/thumbs/P45.jpg" width="140" alt="P45"></a> <a href="fotos/01_placas/PXL_20261205_122833984.MACRO_FOCUS.jpg"><img src="analysis/thumbs/P46.jpg" width="140" alt="P46"></a> <a href="fotos/01_placas/PXL_20261205_122835437.MACRO_FOCUS.jpg"><img src="analysis/thumbs/P47.jpg" width="140" alt="P47"></a> <a href="fotos/01_placas/PXL_20261205_122836491.MACRO_FOCUS.jpg"><img src="analysis/thumbs/P48.jpg" width="140" alt="P48"></a> <a href="fotos/01_placas/PXL_20261205_122837573.MACRO_FOCUS.jpg"><img src="analysis/thumbs/P49.jpg" width="140" alt="P49"></a> <a href="fotos/01_placas/PXL_20261205_122841862.MACRO_FOCUS.MP.jpg"><img src="analysis/thumbs/P50.jpg" width="140" alt="P50"></a>

### Placa frontal sem a ventoinha e a frente do painel (4)

<a href="fotos/02_placa_frontal/PXL_20261205_125007542.jpg"><img src="analysis/thumbs/E01.jpg" width="140" alt="E01"></a> <a href="fotos/02_placa_frontal/PXL_20261205_125015987.MACRO_FOCUS.jpg"><img src="analysis/thumbs/E02.jpg" width="140" alt="E02"></a> <a href="fotos/02_placa_frontal/PXL_20261205_125023842.MACRO_FOCUS.MP.jpg"><img src="analysis/thumbs/E03.jpg" width="140" alt="E03"></a> <a href="fotos/02_placa_frontal/screenshot_2026-12-05_13-01-00.png"><img src="analysis/thumbs/E04.jpg" width="140" alt="E04"></a>

### Pormenores da placa frontal (zona da ventoinha e transístor 6B) (5)

<a href="fotos/03_pormenores_frontal/PXL_20261205_130756235.MACRO_FOCUS.jpg"><img src="analysis/thumbs/F01.jpg" width="140" alt="F01"></a> <a href="fotos/03_pormenores_frontal/PXL_20261205_130759141.MACRO_FOCUS.jpg"><img src="analysis/thumbs/F02.jpg" width="140" alt="F02"></a> <a href="fotos/03_pormenores_frontal/PXL_20261205_130807264.MACRO_FOCUS.jpg"><img src="analysis/thumbs/F03.jpg" width="140" alt="F03"></a> <a href="fotos/03_pormenores_frontal/PXL_20261205_130814157.MACRO_FOCUS.jpg"><img src="analysis/thumbs/F04.jpg" width="140" alt="F04"></a> <a href="fotos/03_pormenores_frontal/PXL_20261205_130912627.MACRO_FOCUS.MP.jpg"><img src="analysis/thumbs/F05.jpg" width="140" alt="F05"></a>

### Chips da placa principal ao pormenor (27)

<a href="fotos/04_chips_principal/PXL_20261205_132058485.MACRO_FOCUS.jpg"><img src="analysis/thumbs/G01.jpg" width="140" alt="G01"></a> <a href="fotos/04_chips_principal/PXL_20261205_132100769.MACRO_FOCUS.jpg"><img src="analysis/thumbs/G02.jpg" width="140" alt="G02"></a> <a href="fotos/04_chips_principal/PXL_20261205_132103814.MACRO_FOCUS.MP.jpg"><img src="analysis/thumbs/G03.jpg" width="140" alt="G03"></a> <a href="fotos/04_chips_principal/PXL_20261205_132108517.MACRO_FOCUS.jpg"><img src="analysis/thumbs/G04.jpg" width="140" alt="G04"></a> <a href="fotos/04_chips_principal/PXL_20261205_132110354.MACRO_FOCUS.jpg"><img src="analysis/thumbs/G05.jpg" width="140" alt="G05"></a> <a href="fotos/04_chips_principal/PXL_20261205_132122350.MACRO_FOCUS.jpg"><img src="analysis/thumbs/G06.jpg" width="140" alt="G06"></a> <a href="fotos/04_chips_principal/PXL_20261205_132140981.MACRO_FOCUS.jpg"><img src="analysis/thumbs/G07.jpg" width="140" alt="G07"></a> <a href="fotos/04_chips_principal/PXL_20261205_132152610.MACRO_FOCUS.jpg"><img src="analysis/thumbs/G08.jpg" width="140" alt="G08"></a> <a href="fotos/04_chips_principal/PXL_20261205_132201030.MACRO_FOCUS.jpg"><img src="analysis/thumbs/G09.jpg" width="140" alt="G09"></a> <a href="fotos/04_chips_principal/PXL_20261205_132212335.MACRO_FOCUS.jpg"><img src="analysis/thumbs/G10.jpg" width="140" alt="G10"></a> <a href="fotos/04_chips_principal/PXL_20261205_132216490.MACRO_FOCUS.jpg"><img src="analysis/thumbs/G11.jpg" width="140" alt="G11"></a> <a href="fotos/04_chips_principal/PXL_20261205_132219707.MACRO_FOCUS.MP.jpg"><img src="analysis/thumbs/G12.jpg" width="140" alt="G12"></a> <a href="fotos/04_chips_principal/PXL_20261205_132233099.MACRO_FOCUS.jpg"><img src="analysis/thumbs/G13.jpg" width="140" alt="G13"></a> <a href="fotos/04_chips_principal/PXL_20261205_132235427.MACRO_FOCUS.MP.jpg"><img src="analysis/thumbs/G14.jpg" width="140" alt="G14"></a> <a href="fotos/04_chips_principal/PXL_20261205_132239348.MACRO_FOCUS.jpg"><img src="analysis/thumbs/G15.jpg" width="140" alt="G15"></a> <a href="fotos/04_chips_principal/PXL_20261205_132241264.MACRO_FOCUS.MP.jpg"><img src="analysis/thumbs/G16.jpg" width="140" alt="G16"></a> <a href="fotos/04_chips_principal/PXL_20261205_132250285.MACRO_FOCUS.MP.jpg"><img src="analysis/thumbs/G17.jpg" width="140" alt="G17"></a> <a href="fotos/04_chips_principal/PXL_20261205_132251787.MACRO_FOCUS.MP.jpg"><img src="analysis/thumbs/G18.jpg" width="140" alt="G18"></a> <a href="fotos/04_chips_principal/PXL_20261205_132308114.MACRO_FOCUS.jpg"><img src="analysis/thumbs/G19.jpg" width="140" alt="G19"></a> <a href="fotos/04_chips_principal/PXL_20261205_132312724.MACRO_FOCUS.jpg"><img src="analysis/thumbs/G20.jpg" width="140" alt="G20"></a> <a href="fotos/04_chips_principal/PXL_20261205_132315723.MACRO_FOCUS.jpg"><img src="analysis/thumbs/G21.jpg" width="140" alt="G21"></a> <a href="fotos/04_chips_principal/PXL_20261205_132317417.MACRO_FOCUS.MP.jpg"><img src="analysis/thumbs/G22.jpg" width="140" alt="G22"></a> <a href="fotos/04_chips_principal/PXL_20261205_132319932.MACRO_FOCUS.jpg"><img src="analysis/thumbs/G23.jpg" width="140" alt="G23"></a> <a href="fotos/04_chips_principal/PXL_20261205_132334092.MACRO_FOCUS.jpg"><img src="analysis/thumbs/G24.jpg" width="140" alt="G24"></a> <a href="fotos/04_chips_principal/PXL_20261205_132338579.MACRO_FOCUS.MP.jpg"><img src="analysis/thumbs/G25.jpg" width="140" alt="G25"></a> <a href="fotos/04_chips_principal/PXL_20261205_132340833.MACRO_FOCUS.jpg"><img src="analysis/thumbs/G26.jpg" width="140" alt="G26"></a> <a href="fotos/04_chips_principal/PXL_20261205_132342561.MACRO_FOCUS.MP.jpg"><img src="analysis/thumbs/G27.jpg" width="140" alt="G27"></a>

### Os fios soldados na ficha do flat (3)

<a href="fotos/05_fios_flat/PXL_20261205_165437565.MACRO_FOCUS.jpg"><img src="analysis/thumbs/H01.jpg" width="140" alt="H01"></a> <a href="fotos/05_fios_flat/PXL_20261205_165444617.MACRO_FOCUS.MP.jpg"><img src="analysis/thumbs/H02.jpg" width="140" alt="H02"></a> <a href="fotos/05_fios_flat/PXL_20261205_165445657.MACRO_FOCUS.jpg"><img src="analysis/thumbs/H03.jpg" width="140" alt="H03"></a>

### O kit de resistências (1)

<a href="fotos/06_kit_resistencias/PXL_20261205_190722756.MACRO_FOCUS.jpg"><img src="analysis/thumbs/I01.jpg" width="140" alt="I01"></a>

### Comandos dos bancos aquecidos (8)

<a href="fotos/07_bancos/PXL_20261205_163411817.MACRO_FOCUS.jpg"><img src="analysis/thumbs/K01.jpg" width="140" alt="K01"></a> <a href="fotos/07_bancos/PXL_20261205_163430084.jpg"><img src="analysis/thumbs/K02.jpg" width="140" alt="K02"></a> <a href="fotos/07_bancos/PXL_20261205_163431967.jpg"><img src="analysis/thumbs/K03.jpg" width="140" alt="K03"></a> <a href="fotos/07_bancos/PXL_20261205_163438888.jpg"><img src="analysis/thumbs/K04.jpg" width="140" alt="K04"></a> <a href="fotos/07_bancos/PXL_20261205_163442762.jpg"><img src="analysis/thumbs/K05.jpg" width="140" alt="K05"></a> <a href="fotos/07_bancos/PXL_20261205_163448382.MACRO_FOCUS.jpg"><img src="analysis/thumbs/K06.jpg" width="140" alt="K06"></a> <a href="fotos/07_bancos/PXL_20261205_163451766.MACRO_FOCUS.MP.jpg"><img src="analysis/thumbs/K07.jpg" width="140" alt="K07"></a> <a href="fotos/07_bancos/PXL_20261205_163453595.MACRO_FOCUS.jpg"><img src="analysis/thumbs/K08.jpg" width="140" alt="K08"></a>

### Lado dos chips: os pontos dos botões (foto e desenho) (2)

<a href="fotos/08_pontos_botoes/PXL_20261206_124926585.MACRO_FOCUS.jpg"><img src="analysis/thumbs/J01.jpg" width="140" alt="J01"></a> <a href="fotos/08_pontos_botoes/screenshot_2026-12-06_13-02-40.png"><img src="analysis/thumbs/J02.jpg" width="140" alt="J02"></a>


---

## 9. Ficheiros e datasheets

| Ficheiro | Conteúdo |
|---|---|
| [`RELATORIO.html`](RELATORIO.html) | O relatório interativo (abre no browser) |
| [`analysis/dicionario.md`](analysis/dicionario.md) | Botões, LEDs e visor descodificados |
| [`analysis/validacao_2026-12-05.md`](analysis/validacao_2026-12-05.md) | Validação e medições |
| [`analysis/flat_raw_measurements.md`](analysis/flat_raw_measurements.md) | As medições em bruto do flat |
| [`analysis/chips.md`](analysis/chips.md) | Inventário de chips |
| [`analysis/captures/`](analysis/captures) | Gravações do bus feitas com o ESP32 |
| [`work/esp32/`](work/esp32) | Firmware, descodificador, testes e página ao vivo |
| [`work/html_gen/`](work/html_gen) | Gerador do relatório e das imagens deste README |
| [`datasheets/SOURCES.md`](datasheets/SOURCES.md) | Origem de cada datasheet |

Para regenerar: `python3 work/html_gen/build.py` (relatório) e `python3 -I work/html_gen/export_docs.py` (imagens em `docs/img/`).

### Datasheets
- [1N5817-1N5819 Diotec](datasheets/1N5817-1N5819_Diotec.pdf)
- [BAS21 Diodes](datasheets/BAS21_Diodes.pdf)
- [BAV70 Nexperia](datasheets/BAV70_Nexperia.pdf)
- [BC817 Nexperia](datasheets/BC817_Nexperia.pdf)
- [BSP452 Infineon](datasheets/BSP452_Infineon.pdf)
- [BTS611L1 Infineon](datasheets/BTS611L1_Infineon.pdf)
- [CD4050B TI](datasheets/CD4050B_TI.pdf)
- [CPC2330N IXYS](datasheets/CPC2330N_IXYS.pdf)
- [ESP32-WROOM-32E Espressif](datasheets/ESP32-WROOM-32E_Espressif.pdf)
- [ESP32 Espressif](datasheets/ESP32_Espressif.pdf)
- [HEF4894B Nexperia](datasheets/HEF4894B_Nexperia.pdf)
- [L78 ST](datasheets/L78_ST.pdf)
- [L9637 ST](datasheets/L9637_ST.pdf)
- [LBA110L IXYS](datasheets/LBA110L_IXYS.pdf)
- [LC75854 Sanyo](datasheets/LC75854_Sanyo.pdf)
- [LH1501BT Vishay](datasheets/LH1501BT_Vishay.pdf)
- [LM2901 TI](datasheets/LM2901_TI.pdf)
- [LM2902 TI](datasheets/LM2902_TI.pdf)
- [LM2903 ST](datasheets/LM2903_ST.pdf)
- [MC74HC4851A onsemi](datasheets/MC74HC4851A_onsemi.pdf)
- [MC9S12DG256FS NXP](datasheets/MC9S12DG256FS_NXP.pdf)
- [MC9S12DG256 NXP](datasheets/MC9S12DG256_NXP.pdf)
- [MCP41X1 42X1 Microchip](datasheets/MCP41X1_42X1_Microchip.pdf)
- [MCP4261 Microchip](datasheets/MCP4261_Microchip.pdf)
- [PC817 Sharp](datasheets/PC817_Sharp.pdf)
- [PDTC123J Nexperia](datasheets/PDTC123J_Nexperia.pdf)
- [SN74LVC245A TI](datasheets/SN74LVC245A_TI.pdf)
- [TJA1054 NXP](datasheets/TJA1054_NXP.pdf)
- [TLE4208G Infineon](datasheets/TLE4208G_Infineon.pdf)
- [TLE4271-2 Infineon](datasheets/TLE4271-2_Infineon.pdf)

## 10. Controlo
A página `http://localhost:8765` (com `python3 work/esp32/painel_live.py` a correr e o ESP32 ligado por USB) mostra o painel como no carro e carrega nos botões pelos PC817.

![Página de controlo: visor com as duas temperaturas e a ventilação, rodeado pelos 16 botões na disposição do painel](docs/img/controlo.png)

- **Disposição:** a mesma da frente do painel do A4 B7: AUTO nos cantos de cima, temperatura (− +) nos cantos de baixo, recirculação, ECON, recirculação automática e desembaciador da frente à esquerda do visor, distribuição do ar e desembaciador de trás à direita, ventilação (− +) por baixo do visor. No telemóvel fica em duas colunas, com o visor em cima.
- **°C ou °F:** a página lê as duas unidades (em °F, 60 a 84 em passos de 1; LO e HI iguais). A unidade muda-se no painel.
- **O que aparece vem do painel:** as temperaturas e a ventilação são lidas do visor e as luzes dos botões são os LEDs do painel. Se a leitura do visor não for certa aparece "—"; com o visor apagado aparece "Painel em repouso". As exceções são as respostas imediatas (a seguir).
- **Resposta imediata:** temperatura e ventilação − / + mudam logo o visor da página (o valor pedido fica um pouco mais fraco, com um ponto a piscar) e o servidor carrega no painel até ele mostrar o mesmo (`POST /alvo {campo, delta}`, evento `alvos`). Faz até 4 toques de cada vez, espera que o ESP32 os confirme ("largado") e que o visor assente, e recalcula; cliques rápidos somam-se. Desiste ao fim de 2 voltas ou 5 s sem avançar (ou logo, se o painel não leu as teclas) e a página volta ao valor do painel. Se o valor mudar por outra mão (botão físico, AUTO), ganha o painel. Nunca carrega em ventilação − no nível 1 (isso desliga: é o botão Desligar). Os botões com LED mudam a luz logo e mostram a do painel quando ela mudar (2 s no máximo).
- **Toque e manter:** nos outros botões, um clique é um toque. Se o botão ficar carregado mais de 0,35 s, passa a ficar carregado no painel até o soltares, como no carro: o AUTO mantido ~3 s iguala os dois lados (testado: 20,5 / 19,5 → 20,5 / 20,5). O ESP32 larga sozinho ao fim de 5 s.
- **Máximo de calor / de frio:** põe os dois lados em HI ou LO, um toque de cada vez em cada lado, até o visor confirmar (~14 s a partir de 19,5 °C). Em AUTO o painel sobe a ventilação sozinho.
- **Desligado:** o visor fica igual com o Climatronic desligado (só os LEDs apagam), por isso a página deduz o estado pelas teclas, também as carregadas à mão: ventilação − no nível 1 desliga; ventilação + e AUTO ligam.
- **Rapidez e fiabilidade:** o painel só conta uma tecla quando a lê ~4 vezes seguidas (a cada ~20 ms) e ignora um toque que chegue menos de ~150 ms depois do anterior. Com um tempo fixo de 120 ms às vezes só lia 2 vezes (quando estava ocupado a escrever o visor) e o toque perdia-se. Por isso o ESP32 mantém a tecla até ver as 4 leituras (80–120 ms na prática) e espera 160 ms antes da seguinte: ~0,26 s por toque, 64/64 contados em rajadas de 8 para cima e 8 para baixo.

## 11. CAN (rede de conforto)
O ESP32 está na rede de conforto do carro pelo MCP2562 (TX = G13, RX = G34, 100 kbit/s). Arranca **só a ouvir**: não envia nem confirma tramas até receber `cn`. Na primeira escuta recebeu 2689 tramas de 38 IDs em 12 s, sem erros.

| ID | Quem envia | Conteúdo |
|---|---|---|
| 0x6E1 | ESP32 (1 vez por segundo e quando o painel muda) | B0/B1 temperatura esq./dir. em meios graus da unidade do painel (0 = LO, 254 = HI, 255 = sem leitura); B2 ventilação (0 = desligado); B3 LEDs (bit 0 AUTO, 1 desemb. trás, 2 ar aos pés, 3 ar à cara, 4 ar ao para-brisas, 5 desemb. frente, 6 recirc. auto, 7 ECON); B4 bit 0 recirculação, 1 ligado, 2 visor em repouso, 3 °F, 4 teclas a caminho; B5 contador |
| 0x6E2 | quem comanda (ex.: o Teensy) | B0 código da tecla (KD 11–29); B1 0 = toque, 1 = manter (até largar ou 5 s), 2 = largar |

- Os dois IDs não aparecem em nenhuma das 7 gravações da rede de conforto nem na escuta ao vivo. Ficam na família do clima (xEx) e longe dos de diagnóstico (0x7xx).
- Desde o firmware v9 o estado é montado e enviado pelo próprio ESP32, a partir do visor, por isso funciona sem o PC. Os comandos do 0x6E2 também são tratados no firmware.
- Ligar o envio: `POST /can {"acao": "normal"}` (ou `ouvir` / `estado`).
- No visualizador do Teensy (projeto AUDI-A4-B6-DASHBOARD) os sinais estão em [`work/can/sinais_climatronic_esp32.json`](work/can/sinais_climatronic_esp32.json): importar com `python3 -I tools/canb.py signals …`. Aparecem na área «Clima», com um botão por tecla e «manter AUTO» para igualar os lados.
- Ao arrancar o visualizador, usar `CANB_WLED_PORT=/dev/esp32-wled-nao-ligado npm run dev`: sem isso o `tools/wled_serial.py` dele apanha o `/dev/ttyUSB0`, que é este ESP32.

## 12. Bluetooth (BLE)
O telemóvel fala com o ESP32 por BLE com **os mesmos bytes do CAN**: o estado são os 8 bytes do 0x6E1 (avisos quando muda) e os comandos são os 2 bytes do 0x6E2 (`[KD, ação]`). O nome anunciado é `Climatronic A4`, aberto, sem PIN. O protocolo completo, para a app, está em [`docs/protocolo-ble.md`](docs/protocolo-ble.md).

- O Bluetooth corre no núcleo 0 e a escuta do bus no núcleo 1. Para caber com o Bluetooth, cada bloco da escuta guarda até 4096 transições; o maior bloco visto foi de 743.
- Teste a partir do PC: `python3 -m venv work/esp32/.venv && work/esp32/.venv/bin/pip install bleak`, depois `work/esp32/.venv/bin/python -I work/esp32/ble_teste.py estado` (ou `toque 28`, `rajada 28 17`, `manter 24 3`).
