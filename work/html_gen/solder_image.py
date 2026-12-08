#!/usr/bin/env python3
"""analysis/crops/checklist/soldar.jpg: pads onde soldar fios para medir/escutar."""
import glob, json, os
from PIL import Image, ImageDraw, ImageFont, ImageOps
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
C = json.load(open(os.path.join(os.path.dirname(__file__), 'probe_coords.json')))
PADS = {k: tuple(v) for k, v in C['pads'].items()}
X0, Y0, X1, Y1 = 1480, 520, 2760, 1300
B = glob.glob('/usr/share/fonts/**/DejaVuSans-Bold.ttf', recursive=True)[0]
fs = ImageFont.truetype(B, 15); fl = ImageFont.truetype(B, 24); ft = ImageFont.truetype(B, 28)
im = ImageOps.exif_transpose(Image.open(os.path.join(ROOT, 'fotos/02_placa_frontal/PXL_20261205_125007542.jpg'))).convert('RGB').crop((X0, Y0, X1, Y1))
d = ImageDraw.Draw(im)
WIRES = [('B8', 'GND', (25, 25, 25)), ('C3', 'DATA', (30, 140, 60)), ('B3', 'CLOCK', (30, 90, 210)), ('B2', 'CE', (235, 120, 20)),
         ('C2', 'DO', (245, 245, 245)), ('B7', 'STR', (230, 200, 20)), ('B6', 'OE', (140, 60, 190)), ('C6', '5 V (só medir)', (210, 30, 30)), ('B5', 'banco D (opc.)', (120, 120, 120)), ('C5', 'banco E (opc.)', (120, 120, 120)), ('C8', 'LEDs bancos (opc.)', (120, 120, 120))]
for k, (x, y) in PADS.items():
    x -= X0; y -= Y0
    d.text((x, y - 30 if k[0] == 'C' else y + 16), k, fill='white', font=fs, anchor='mt', stroke_width=3, stroke_fill='black')
fl = ImageFont.truetype(B, 22)
levels = {'C': [], 'B': []}
items = sorted(WIRES, key=lambda w: PADS[w[0]][0])
for pad, name, col in items:
    x, y = PADS[pad]; x -= X0; y -= Y0
    d.ellipse([x - 16, y - 16, x + 16, y + 16], outline='black', width=8); d.ellipse([x - 16, y - 16, x + 16, y + 16], outline=col, width=5)
    up = pad[0] == 'C'; tw = d.textlength(name, font=fl)
    lx0, lx1 = x - tw / 2 - 8, x + tw / 2 + 8
    lv = 0
    while lv < len(levels[pad[0]]) and levels[pad[0]][lv] > lx0 - 6: lv += 1
    if lv == len(levels[pad[0]]): levels[pad[0]].append(lx1)
    else: levels[pad[0]][lv] = lx1
    ly = (y - 70 - lv * 36) if up else (y + 52 + lv * 36)
    lc = col if col != (245, 245, 245) else (90, 90, 90)
    d.line([(x, y - 16 if up else y + 16), (x, ly + (28 if up else 0))], fill=lc, width=3)
    tc = 'black' if col in [(245, 245, 245), (230, 200, 20)] else 'white'
    d.rectangle([lx0, ly - 2, lx1, ly + 28], fill=col, outline='black'); d.text((x, ly + 13), name, fill=tc, font=fl, anchor='mm')
x, y = PADS['B9']; x -= X0; y -= Y0
d.line([(x - 15, y - 15), (x + 15, y + 15)], fill=(210, 30, 30), width=6); d.line([(x - 15, y + 15), (x + 15, y - 15)], fill=(210, 30, 30), width=6)
d.text((x + 24, y + 20), 'B9 = 12 V: NÃO soldar', fill=(210, 30, 30), font=fl, stroke_width=3, stroke_fill='white')
out = Image.new('RGB', (im.width, im.height + 50), 'white'); out.paste(im, (0, 50))
ImageDraw.Draw(out).text((12, 10), 'Fios a soldar na placa frontal (módulo desligado)', fill='black', font=ft)
out.save(os.path.join(ROOT, 'analysis/crops/checklist/soldar.jpg'), quality=90); print('ok', out.size)
