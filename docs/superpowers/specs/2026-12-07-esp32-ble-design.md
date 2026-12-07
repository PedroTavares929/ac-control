# ESP32 por Bluetooth (BLE): design

Data: 2026-12-07. Estado: aprovado pelo dono no chat ("siga"; BLE aberto, sem segurança).

## Intenção

O ESP32 passa a falar por BLE com a app Flutter (feita por outro agente), sem perder a série nem o CAN. No carro não há PC, por isso o ESP32 tem de saber o estado do clima sozinho. Hoje quem o decifra é o `painel_live.py`. Este trabalho deixa um protocolo fechado e testado, que o agente do Flutter liga ao seu `PainelLink`.

## Objetivos

1. **Leitura no firmware:** temperaturas (índice 0–26 e °C/°F), ventilação, LEDs, visor em repouso e ligado/desligado, como o `painel_live.py` faz hoje.
2. **BLE igual ao CAN:** o estado nos 8 bytes do 0x6E1 e os comandos nos 2 bytes do 0x6E2.
3. **0x6E1 enviado pelo firmware**, com os mesmos bytes de hoje. O `painel_live.py` deixa de o enviar, para nunca haver dois a publicar.
4. **Documento do protocolo** (`docs/protocolo-ble.md`) e um script de teste no PC (`work/esp32/ble_teste.py`).

**Não objetivos:** os alvos e a perseguição de valores (ficam na app), os bancos (não há hardware; o comando fica reservado), segurança BLE, mudar a app.

**Anti-objetivos:**
- Mudar as linhas da série (o `painel_live.py` lê-as por regex) ou os bytes do 0x6E1/0x6E2 (o visualizador do Teensy depende deles).
- A escuta do bus perder blocos ou leituras de tecla por causa do BLE.

## Restrições

- **Núcleos:** o núcleo 1 amostra a 100 %, com as interrupções desligadas até 60 ms. O Bluetooth está fixo no núcleo 0 (sdkconfig: `BTDM_CTRL_PINNED_TO_CORE=0` e `BLUEDROID_PINNED_TO_CORE=0`). O BLE arranca antes da amostragem, como o CAN.
- **Nada de escritas na flash em funcionamento:** sem emparelhamento, por isso nada é guardado.
- **Flash:** slot da app com 1 310 720 bytes; o firmware de hoje ocupa 307 872. Medir com o BLE.
- **Portas:** o ESP32 é o `/dev/ttyUSB*`; o `ttyACM*` é o Teensy (outro projeto) e nunca se usa.

## Abordagens

| | O quê | Decisão |
|---|---|---|
| **A (escolhida)** | Leitura do estado no firmware. O BLE leva o mesmo que o CAN: o estado (0x6E1) e as teclas (0x6E2). A perseguição de alvos fica na app. | O dono quer só o necessário, como no CAN. Um formato só para os dois. |
| B | Perseguição de alvos também no firmware ("põe a 22,5"). | Duplicava o `Controlador` da app, e a app já está planeada assim. |
| C | Só reencaminhar as linhas da série por BLE e decifrar na app. | Muito tráfego, e a app ficava a repetir o `painel_live.py`. O CAN continuava a precisar do PC. |

**Biblioteca BLE:** a `BLE` do core esp32 3.3.12 (Bluedroid), sem pacotes novos. Se não couber na flash ou na RAM, passa-se para NimBLE-Arduino. *(Decisão minha.)*

## Protocolo BLE: o mesmo do CAN

O dono pediu (2026-12-07) que o Bluetooth leve só o necessário, "como no CAN", sem bits do bus nem detalhes de como o painel funciona por trás. Por isso o BLE usa exatamente os bytes do 0x6E1 e do 0x6E2.

Nome anunciado "Climatronic A4". Aberto: sem PIN nem emparelhamento.

- Serviço `ed530001-f1ff-4df1-8bca-b6c42a874431`.
- **estado** `ed530002-…` (ler e avisar): os 8 bytes do 0x6E1.
  - B0/B1: temperatura esq./dir. em meios graus da unidade do painel; 0 = LO, 254 = HI, 255 = sem leitura.
  - B2: ventilação 1–12; 0 = desligado.
  - B3: bit 0 AUTO, 1 desemb. trás, 2 pés, 3 face, 4 para-brisas, 5 desemb. frente, 6 recirc. auto, 7 ECON.
  - B4: bit 0 recirculação, 1 ligado, 2 visor em repouso, 3 °F, 4 teclas a caminho.
  - B5: contador. B6/B7: 0, reservados aos bancos.

  Avisa quando B0–B4 mudam, no máximo a cada 50 ms. Ao ligar, a app lê uma vez.
- **comando** `ed530003-…` (escrever): os bytes do 0x6E2, `[KD, ação]`, com ação 0 = toque, 1 = manter (até largar, no máximo 5 s) e 2 = largar.
- Se o telemóvel se desligar a meio de um "manter", o ESP32 larga a tecla.
- Os bancos ficam para quando houver hardware (B6/B7 e uma ação nova).

## Leitura do estado no firmware

- **Tabela das temperaturas:** gerada por script (`work/esp32/gerar_tabela_visor.py`) a partir de `analysis/captures/visor_registos.jsonl`, com o mesmo `build_tables` do `painel_live.py`. Resulta em 52 valores × 70 bits, sem repetições, e a vizinha mais próxima com distância 0 conta como leitura certa. O direito usa os mesmos bits 72 posições antes.
- **Unidade:** D81/D9 = °F, D115/D43 = °C. **Repouso:** os 164 bits do visor apagados. **Ventilação:** número de barras de `FAN_BITS`.
- **Ligado:** a mesma regra do `painel_live.py`. A tecla conta à 3.ª leitura seguida, com menos de 100 ms entre leituras. Vent. − no nível 1 desliga quando os LEDs apagarem (3 s); Vent. +, AUTO esq. e AUTO dir. ligam. LEDs acesos mais de 3 s depois de um Vent. − contam como ligado.
- **Código:** `clima_estado.h`, sem Arduino (como o `ccb_decode.h`), testado no PC contra os 84 registos antes de gravar.
- **0x6E1:** os mesmos bytes que o `can_frame()` do `painel_live.py`. O bit 4 do B4 passa a "teclas a caminho". Sai 1 vez por segundo, ou logo que mude, com no máximo 5 por segundo, e só com o CAN em modo normal.

## Série

As linhas de hoje ficam iguais. Há duas novidades: o comando `e` mostra o estado numa linha `# ESTADO …`, e aparecem as linhas `# BLE ligado/desligado`.

## Verificação

1. Teste no PC (`work/esp32/test/test_estado.cpp`): os registos, a regra do ligado e os bytes do 0x6E1.
2. Compilar e ver o tamanho e a RAM livre.
3. Gravar (só com autorização: é preciso parar o `painel_live.py`) e testar a partir deste PC com `ble_teste.py`: ler o estado e fazer toques. Durante o teste, `blocos_perdidos` tem de ficar a 0.

## Fica ao critério de quem constrói

Nomes internos, a divisão do `.ino` e o formato da linha `# ESTADO`.
