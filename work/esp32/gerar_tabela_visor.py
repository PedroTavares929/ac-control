#!/usr/bin/env python3
# Gera a tabela das temperaturas do visor para o firmware (ccb_sniffer/visor_tabela.h) e os casos de teste para o PC
# (test/visor_casos.h), a partir dos registos analysis/captures/visor_registos.jsonl.
# Usa o build_tables() do painel_live.py, para a tabela do firmware ser a mesma da página.
# Uso: python3 -I work/esp32/gerar_tabela_visor.py
import importlib.util
import json
import os

AQUI = os.path.dirname(os.path.abspath(__file__))
spec = importlib.util.spec_from_file_location('painel_live', os.path.join(AQUI, 'painel_live.py'))
pl = importlib.util.module_from_spec(spec)
spec.loader.exec_module(pl)
pl.build_tables()
t = pl.tables['left']
# Os indicadores de unidade (D81 °F, D115 °C; no direito D9 e D43) ficam fora da assinatura: a unidade é lida à parte e
# os únicos LO e HI gravados são em °C, por isso com eles LO e HI em °F nunca davam leitura certa.
INDICADORES = (81, 115)
manter = [i for i, d in enumerate(t['bits']) if d not in INDICADORES]
bits = [t['bits'][i] for i in manter]
rows = [(v, tuple(sig[i] for i in manter)) for v, sig in t['rows']]
assert len(bits) == 68 and len(rows) == 52 and len({s for _, s in rows}) == 52, 'tabela inesperada'
assert all(d - 72 in pl.tables['right']['bits'] for d in bits if d > 72), 'o direito devia ser o esquerdo - 72'


def pack(sig):
    out = [0] * ((len(sig) + 7) // 8)
    for i, b in enumerate(sig):
        out[i // 8] |= b << (i % 8)
    return out


def idx(v):
    return pl.indice('left', v)


h = ['// Gerado por work/esp32/gerar_tabela_visor.py a partir de analysis/captures/visor_registos.jsonl. Não editar.',
     '// Temperatura do visor esquerdo: os bits D (1–164) que mudam com o valor (sem os indicadores °C/°F) e a assinatura',
     '// (bit i da assinatura = bit D VT_BITS[i]). O visor direito usa os mesmos bits 72 posições antes.',
     '#pragma once', '#include <stdint.h>',
     f'static const int VT_NBITS = {len(bits)}, VT_NVAL = {len(rows)};',
     'static const uint8_t VT_BITS[VT_NBITS] = {' + ', '.join(map(str, bits)) + '};',
     '// índice na escala (0 = LO, 1–25 = 16,0–28,0 °C ou 60–84 °F, 26 = HI) e 1 se o valor é em °F',
     'static const uint8_t VT_IDX[VT_NVAL] = {' + ', '.join(str(idx(v)) for v, _ in rows) + '};',
     'static const uint8_t VT_F[VT_NVAL] = {' + ', '.join('1' if v.endswith('F') else '0' for v, _ in rows) + '};',
     'static const uint8_t VT_SIG[VT_NVAL][(VT_NBITS + 7) / 8] = {']
for v, sig in rows:
    h.append('  {' + ', '.join(f'0x{b:02X}' for b in pack(sig)) + '},  // ' + v)
h.append('};')
with open(os.path.join(AQUI, 'ccb_sniffer', 'visor_tabela.h'), 'w', encoding='utf-8') as f:
    f.write('\n'.join(h) + '\n')

# Casos de teste: cada registo com a temperatura esquerda ou direita escrita à mão.
casos = []
for linha in open(pl.SNAP_PATH, encoding='utf-8'):
    r = json.loads(linha)
    esq, dir_ = (r.get(k, '').strip().upper() for k in ('left', 'right'))
    if not (esq or dir_):
        continue
    blocos = [r['blocks'][str(b)] for b in range(4)]
    # A ventilação escrita à mão está desatualizada em 10 registos: o esperado é a contagem de barras do painel_live.
    d = pl.dbits(r['blocks'])
    fan = sum(d.get(k, 0) for k in pl.FAN_BITS)
    casos.append((blocos, idx(esq) if esq else -1, idx(dir_) if dir_ else -1, fan, r.get('leds', ''), esq + '/' + dir_))
c = ['// Gerado por work/esp32/gerar_tabela_visor.py. Não editar.',
     '// Registos do visor com as temperaturas escritas à mão (-1 = não escrita) e as barras da ventilação.',
     '#pragma once',
     'struct CasoVisor { const char *blocos[4]; int esq, dir, fan; const char *leds, *nota; };',
     f'static const int N_CASOS = {len(casos)};',
     'static const CasoVisor CASOS[N_CASOS] = {']
for blocos, e, d, fan, leds, nota in casos:
    c.append('  {{' + ', '.join(f'"{b}"' for b in blocos) + f'}}, {e}, {d}, {fan}, "{leds}", "{nota}"}},')
c.append('};')
with open(os.path.join(AQUI, 'test', 'visor_casos.h'), 'w', encoding='utf-8') as f:
    f.write('\n'.join(c) + '\n')
print(f'tabela: {len(rows)} valores x {len(bits)} bits; casos de teste: {len(casos)}')
