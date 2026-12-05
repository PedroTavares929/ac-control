# Audi A4 B7 Climatronic (J255): sinais do flat e ligação ao ESP32

**O relatório completo é o `RELATORIO.html`** (abre no navegador). Tem tabelas, esquemas, fotos, a calculadora da
ficha e a checklist de validação. Este ficheiro é só um resumo.

Para regenerar o HTML: `python3 work/html_gen/build.py`. O mapa da placa principal regenera-se com `work/html_gen/map_main.py`.

## Resumo (5 de dezembro de 2026)

- **Ficha do flat** (C = fila de cima, B = fila de baixo, contados da esquerda, vista do lado dos chips):

  | Sinal | Teu nº | Pad |
  |---|---|---|
  | GND | 2 | B8 |
  | STR | 3 | B7 |
  | OE | 4 | B6 |
  | CLOCK | 7 | B3 |
  | CE | 8 | B2 |
  | DATA | 16 | C3 |
  | DO | 17 | C2 |
  | 5 V (não ligar ao ESP32) | 13 | C6 |
  | 12 V (não ligar ao ESP32) | 1 | B9 |

  Regra: teu nº N → B(10−N) para N ≤ 9; C(19−N) para N ≥ 10.
- **ESP32:** ler através de um SN74LVC245A a 3,3 V. Enviar comandos com PhotoMOS em paralelo com as teclas.
  Alimentar a partir de um 12 V com ignição (documentação Audi: C13 = borne 75, D13 = massa; confirmar com voltímetro).
- **Falta:** a validação final no módulo onde vai ficar o ESP32 (checklist no HTML, secção "Validação final").

## Ficheiros principais

- `RELATORIO.html`: relatório completo
- `analysis/chips.md`: inventário de chips
- `analysis/flat_raw_measurements.md`, `analysis/flat_signal_analysis.md`: medições e análise
- `analysis/datasheet_facts.md`: factos dos datasheets com página
- `datasheets/` + `SOURCES.md`: 23 datasheets
- `work/`: material intermédio (scripts, recortes, renders)
