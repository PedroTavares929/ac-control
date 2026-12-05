# Climatronic do Audi A4 B7 (J255) → ESP32 por Bluetooth

Engenharia inversa do painel do ar condicionado para o ler e comandar a partir do telemóvel, com um ESP32 ligado ao flat entre as duas placas do módulo.

## Por onde começar
- **`RELATORIO.html`**: o relatório completo, com os diagramas, as medições e as fotos. Abre-o no browser depois de clonar o repositório (o GitHub não mostra páginas HTML).
- `RELATORIO.md`: resumo curto.

## O que está feito
- Flat de 18 contactos mapeado e validado com o multímetro, na bancada e no carro.
- Bus CCB descodificado com o ESP32: teclas (código KD de cada botão), LEDs de estado (HEF4894BT) e visores (temperaturas LO/16–28/HI e as 12 barras da ventilação).
- Montagem de teste em uso: leitura por 5 divisores de resistências (`work/esp32/`, página em `painel_live.py`).
- Montagem final desenhada (secção "Diagrama final" do relatório): CD4050BE na leitura, 8 PC817 nos botões, 2 LBA110L + MCP4261 nos bancos aquecidos, ESP32 alimentado pelos 5 V do painel através de um 1N5819.

## Pastas
| Pasta | Conteúdo |
|---|---|
| `Photos*/` | Fotos originais das placas e dos comandos dos bancos |
| `analysis/` | Medições, análises, dicionário do painel, recortes das fotos e capturas do bus (`captures/`) |
| `datasheets/` | Datasheets de todos os chips (origem de cada um em `SOURCES.md`) |
| `work/esp32/` | Firmware do ESP32 (`ccb_sniffer/`), descodificador, testes e a página ao vivo |
| `work/html_gen/` | Gerador do relatório: `python3 work/html_gen/build.py` |
| `work/scratchpad_2026-12-05/` | Material de trabalho intermédio |
