#!/usr/bin/env python3
"""Gera analysis/crops/checklist/m_<chave>.jpg: onde pôr a ponta preta e a vermelha em cada medição."""
import glob, json, os
from PIL import Image, ImageDraw, ImageFont, ImageOps
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
C = json.load(open(os.path.join(os.path.dirname(__file__), 'probe_coords.json')))
PADS = {k: tuple(v) for k, v in C['pads'].items()}; PINS = {int(k): tuple(v) for k, v in C['pins'].items()}
X0, Y0, X1, Y1 = 1480, 600, 3200, 1200
B = glob.glob('/usr/share/fonts/**/DejaVuSans-Bold.ttf', recursive=True)[0]
f_small = ImageFont.truetype(B, 14); f_lab = ImageFont.truetype(B, 30)
base = ImageOps.exif_transpose(Image.open(os.path.join(ROOT, 'fotos/02_placa_frontal/PXL_20261205_125007542.jpg'))).convert('RGB').crop((X0, Y0, X1, Y1))

def loc(spec):
    kind, val = spec
    x, y = (PINS[val] if kind == 'pin' else PADS[val])
    return x - X0, y - Y0

def draw(key, black, red, title):
    im = base.copy(); d = ImageDraw.Draw(im)
    for k, (x, y) in PADS.items():  # pad labels
        x -= X0; y -= Y0; ty = y - 30 if k[0] == 'C' else y + 16
        d.text((x, ty), k, fill='white', font=f_small, anchor='mt', stroke_width=3, stroke_fill='black')
    for n, (x, y) in PINS.items():  # HEF pin numbers
        x -= X0; y -= Y0; tx = x - 16 if n <= 10 else x + 16
        d.text((tx, y), str(n), fill='white', font=f_small, anchor='rm' if n <= 10 else 'lm', stroke_width=3, stroke_fill='black')
    def mark(spec, col, txt, side):
        x, y = loc(spec)
        d.ellipse([x - 17, y - 17, x + 17, y + 17], outline='white', width=9)
        d.ellipse([x - 17, y - 17, x + 17, y + 17], outline=col, width=5)
        tw = d.textlength(txt, font=f_lab)
        lx, ly = (x - tw / 2, y - 95) if side == 'up' else (x - tw / 2, y + 60)
        lx = max(8, min(lx, im.width - tw - 8))
        d.line([(x, y - 17 if side == 'up' else y + 17), (lx + tw / 2, ly + (38 if side == 'up' else 0))], fill=col, width=4)
        d.rectangle([lx - 8, ly - 4, lx + tw + 8, ly + 38], fill=col)
        d.text((lx, ly), txt, fill='white', font=f_lab)
    if black:
        mark(black[0], (20, 20, 20), black[1], black[2])
    if red:
        mark(red[0], (205, 30, 30), red[1], red[2])
    out = Image.new('RGB', (im.width, im.height + 56), 'white'); out.paste(im, (0, 56))
    ImageDraw.Draw(out).text((14, 10), title, fill='black', font=f_lab)
    out = out.resize((out.width * 3 // 4, out.height * 3 // 4), Image.LANCZOS)
    os.makedirs(os.path.join(ROOT, 'analysis/crops/checklist'), exist_ok=True)
    out.save(os.path.join(ROOT, f'analysis/crops/checklist/m_{key}.jpg'), quality=88)

M = {  # chave: (preta, vermelha, título)
 'gnd':  ((('pin', 10), 'PRETA: HEF pino 10', 'down'), (('pad', 'B8'), 'VERMELHA: B8', 'down'), 'GND: modo apito'),
 'vdd':  ((('pin', 20), 'PRETA: HEF pino 20', 'up'), (('pad', 'C6'), 'VERMELHA: C6', 'up'), 'VDD: modo apito'),
 'data': ((('pin', 2), 'PRETA: HEF pino 2', 'up'), (('pad', 'C3'), 'VERMELHA: C3', 'up'), 'DATA: modo Ω (escala 2k)'),
 'clk':  ((('pin', 3), 'PRETA: HEF pino 3', 'up'), (('pad', 'B3'), 'VERMELHA: B3', 'down'), 'CLOCK: modo Ω (escala 2k)'),
 'str':  ((('pin', 1), 'PRETA: HEF pino 1', 'up'), (('pad', 'B7'), 'VERMELHA: B7', 'down'), 'STR: modo Ω (escala 2k)'),
 'oe':   ((('pin', 19), 'PRETA: HEF pino 19', 'up'), (('pad', 'B6'), 'VERMELHA: B6', 'down'), 'OE: modo Ω (escala 2k)'),
 'do':   ((('pad', 'C6'), 'PRETA: C6', 'up'), (('pad', 'C2'), 'VERMELHA: C2', 'down'), 'DO: modo Ω (escala 20k)'),
 'ce':   ((('pad', 'C6'), 'PRETA: C6', 'up'), (('pad', 'B2'), 'VERMELHA: B2', 'down'), 'CE: modo Ω (escala 20k ou mais)'),
 'short':((('pad', 'B8'), 'PRETA: B8', 'down'), (('pad', 'C6'), 'VERMELHA: C6', 'up'), 'Curto 5 V ↔ GND: modo Ω'),
 'v5':   (None, (('pad', 'C6'), 'VERMELHA: C6', 'up'), 'Ligado, V DC. Preta no negativo da fonte'),
 'vdo':  (None, (('pad', 'C2'), 'VERMELHA: C2', 'up'), 'Ligado, V DC. Preta no negativo da fonte'),
 'vce':  (None, (('pad', 'B2'), 'VERMELHA: B2 (depois B3 e C3)', 'down'), 'Ligado, V DC. Preta no negativo da fonte'),
 'vstr': (None, (('pad', 'B7'), 'VERMELHA: B7', 'down'), 'Ligado, V DC. Preta no negativo da fonte'),
 'voe':  (None, (('pad', 'B6'), 'VERMELHA: B6', 'down'), 'Ligado, V DC. Preta no negativo da fonte'),
}
for k, (b, r, t) in M.items():
    draw(k, b, r, t)
print('ok', len(M))
