#!/usr/bin/env python3
"""analysis/crops/checklist/os_teus_fios.jpg: que sinal tem cada fio soldado (foto H2, 2026-12-05)."""
import glob, os
from PIL import Image, ImageDraw, ImageFont, ImageOps
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
B = glob.glob('/usr/share/fonts/**/DejaVuSans-Bold.ttf', recursive=True)[0]
f = ImageFont.truetype(B, 22); ft = ImageFont.truetype(B, 24); fs = ImageFont.truetype(B, 17)
im = ImageOps.exif_transpose(Image.open(os.path.join(ROOT, 'fotos/05_fios_flat/PXL_20261205_165444617.MACRO_FOCUS.MP.jpg'))).convert('RGB')
z = im.crop((700, 1150, 1800, 2650)).resize((733, 1000), Image.LANCZOS)
M = 330; cv = Image.new('RGB', (733 + M + 440, 1000 + 90), 'white'); cv.paste(z, (M, 60)); d = ImageDraw.Draw(cv)
GRN = (30, 106, 76); RED = (200, 40, 31); GRY = (110, 118, 114)
left = [(350, 'B2 · CE', GRN, 'vermelho'), (425, 'B3 · CLOCK', GRN, 'verde'), (570, 'B5 · banco D', GRY, 'branco'),
        (645, 'B6 · OE', GRN, 'amarelo'), (720, 'B7 · STR', GRN, 'azul'), (790, 'B8 · GND', GRN, 'preto'), (865, 'B9 · 12 V: livre ✓', RED, '')]
right = [(345, 'C2 · DO', GRN, 'amarelo'), (410, 'C3 · DATA', GRN, 'verde'), (550, 'C5 · banco E', GRY, 'branco'), (625, 'C6 · 5 V: NÃO ao ESP32', RED, 'vermelho')]
for y, t, col, wc in left:
    y += 60; tw = d.textlength(t, font=f)
    d.rectangle([M - tw - 30, y - 16, M - 10, y + 16], fill=col); d.text((M - 20, y), t, fill='white', font=f, anchor='rm')
    if wc: d.text((M - tw - 38, y), f'({wc})', fill=(60, 60, 60), font=fs, anchor='rm')
for y, t, col, wc in right:
    y += 60; tw = d.textlength(t, font=f); x0 = M + 733 + 10
    d.rectangle([x0, y - 16, x0 + tw + 20, y + 16], fill=col); d.text((x0 + 10, y), t, fill='white', font=f, anchor='lm')
    if wc: d.text((x0 + tw + 28, y), f'({wc})', fill=(60, 60, 60), font=fs, anchor='lm')
d.text((14, 14), 'Os teus fios (soldados a 5/12): que sinal tem cada um', fill='black', font=ft)
fh = ImageFont.truetype(B, 30)
d.rectangle([M - 300, 250, M - 10, 296], fill=(40, 40, 40)); d.text((M - 155, 273), 'LADO 5 FIOS', fill='white', font=fh, anchor='mm')
d.rectangle([M + 743, 250, M + 1033, 296], fill=(40, 40, 40)); d.text((M + 888, 273), 'LADO 4 FIOS', fill='white', font=fh, anchor='mm')
d.text((14, 1000 + 66), 'Lado 5 fios = fila B (+ preto, GND). Lado 4 fios = fila C. Etiqueta os dois vermelhos: CE (lado 5) e 5 V (lado 4).', fill=(160, 0, 0), font=fs)
cv.save(os.path.join(ROOT, 'analysis/crops/checklist/os_teus_fios.jpg'), quality=90); print('ok', cv.size)
