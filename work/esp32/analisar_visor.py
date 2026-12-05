#!/usr/bin/env python3
"""Descobre que bits do visor formam cada segmento, a partir de analysis/captures/visor_registos.jsonl.

Cada registo tem o valor que o visor mostrava (temp. esq., temp. dir., ventilação) e os 4 blocos de bits.
Para cada algarismo de cada temperatura, compara o padrão "segmento aceso" esperado (7 segmentos) com
cada bit do visor ao longo dos registos. Um bit que acompanha sempre o mesmo segmento é esse segmento.

Uso: python3 work/esp32/analisar_visor.py
"""
import json
import os
import sys
from collections import defaultdict

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
SEG = {'0': 'abcdef', '1': 'bc', '2': 'abdeg', '3': 'abcdg', '4': 'bcfg', '5': 'acdfg',
       '6': 'acdefg', '7': 'abc', '8': 'abcdefg', '9': 'abcdfg', ' ': ''}


def digits(value):
    """'22.5' -> {'dezenas':'2','unidades':'2','decimas':'5'}; LO/HI/vazio -> None."""
    v = value.strip().replace(',', '.').upper()
    try:
        f = float(v)
    except ValueError:
        return None
    s = f'{f:4.1f}'          # ' 9.5' / '22.0'
    return {'dezenas': s[0], 'unidades': s[1], 'decimas': s[3]}


def main():
    path = os.path.join(ROOT, 'analysis', 'captures', 'visor_registos.jsonl')
    if not os.path.exists(path):
        sys.exit('Ainda não há registos (analysis/captures/visor_registos.jsonl).')
    snaps = [json.loads(l) for l in open(path, encoding='utf-8') if l.strip()]
    print(f'{len(snaps)} registos\n')
    bitvec = {}  # (bloco, posição) -> lista 0/1 por registo
    for i, s in enumerate(snaps):
        for b, bits in s['blocks'].items():
            for j, c in enumerate(bits):
                bitvec.setdefault((int(b), j + 1), [None] * len(snaps))[i] = int(c)
    variable = {k: v for k, v in bitvec.items() if None not in v and len(set(v)) > 1}
    print(f'{len(variable)} bits mudam entre registos\n')

    used = set()
    for side, key in (('Temp. esq.', 'left'), ('Temp. dir.', 'right')):
        rows = [(i, digits(s.get(key, ''))) for i, s in enumerate(snaps)]
        rows = [(i, d) for i, d in rows if d]
        if len(rows) < 3:
            print(f'{side}: poucos registos com valor ({len(rows)})\n')
            continue
        idx = [i for i, _ in rows]
        print(f'== {side} ({len(rows)} registos com valor)')
        for pos in ('dezenas', 'unidades', 'decimas'):
            seen = sorted({d[pos] for _, d in rows})
            for seg in 'abcdefg':
                want = [1 if seg in SEG[d[pos]] else 0 for _, d in rows]
                if len(set(want)) < 2:
                    continue
                hits = [k for k, v in variable.items() if [v[i] for i in idx] == want]
                if hits:
                    used.update(hits)
                label = ', '.join(f'b{b}:{p}' for b, p in hits) if hits else '—'
                print(f'  {pos:9s} seg {seg}: {label}')
            print(f'  ({pos}: algarismos vistos {"".join(seen)})')
        print()

    fan_rows = [(i, s['fan']) for i, s in enumerate(snaps) if s.get('fan', '').strip().isdigit()]
    if len(fan_rows) >= 3:
        print('== Ventilação: bits que acendem a partir de cada nível')
        idx = [i for i, _ in fan_rows]
        lv = [int(f) for _, f in fan_rows]
        for k, v in sorted(variable.items()):
            vals = [v[i] for i in idx]
            for n in sorted(set(lv)):
                if vals == [1 if x >= n else 0 for x in lv] and len(set(vals)) > 1:
                    print(f'  nível ≥{n}: b{k[0]}:{k[1]}')
                    used.add(k)
        print()

    rest = sorted(set(variable) - used)
    if rest:
        print('== Bits que mudam e ainda não têm explicação (ícones, setas, AUTO, etc.):')
        by_note = defaultdict(list)
        for k in rest:
            on = [snaps[i].get('note') or f"esq {snaps[i].get('left')} dir {snaps[i].get('right')}" for i, x in enumerate(variable[k]) if x]
            by_note[k] = on
        for k in rest:
            print(f'  b{k[0]}:{k[1]} aceso em {len(by_note[k])}/{len(snaps)} registos; ex.: {by_note[k][:3]}')


if __name__ == '__main__':
    main()
