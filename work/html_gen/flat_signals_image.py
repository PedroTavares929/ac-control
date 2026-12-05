#!/usr/bin/env python3
"""analysis/crops/to_read/ficha_flat_sinais.jpg: cada sinal no pad físico da ficha do flat (placa frontal, lado dos chips)."""
import glob, os
from PIL import Image, ImageDraw, ImageFont
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
B = glob.glob('/usr/share/fonts/**/DejaVuSans-Bold.ttf', recursive=True)[0]
R = glob.glob('/usr/share/fonts/**/DejaVuSans.ttf', recursive=True)[0]
fb = ImageFont.truetype(B, 19); fn = ImageFont.truetype(B, 15); fs = ImageFont.truetype(R, 19); ft = ImageFont.truetype(B, 24)
im = Image.open(os.path.join(ROOT, 'analysis/crops/front_chipside/e1_connector_region.jpg')).convert('RGB')
W, H = im.size; TOP = 170
c = Image.new('RGB', (W, H + TOP + 70), 'white'); c.paste(im, (0, TOP)); d = ImageDraw.Draw(c)
topx = [455, 521, 586, 651, 721, 787, 853, 917, 983]; botx = [492, 557, 622, 687, 752, 822, 887, 951, 1018]
pad = {n: ('B', 10 - n) for n in range(1, 10)}; pad.update({n: ('C', 19 - n) for n in range(10, 19)})
# classe: 1 = ESP32, 2 = alimentação (não ligar), 3 = ligado mas por confirmar, 0 = outro
SIG = {1: ('12 V', 2), 2: ('GND', 1), 3: ('STR', 1), 4: ('OE', 1), 5: ('banco D', 0), 6: ('NC', 0), 7: ('CLOCK', 1),
       8: ('CE', 1), 9: ('NC', 0), 10: ('V42', 0), 11: ('LEDs bancos', 0), 12: ('LEDs LCD', 0), 13: ('5 V', 2), 14: ('banco E', 0),
       15: ('G56 ret.', 0), 16: ('DATA', 1), 17: ('DO', 1), 18: ('NC', 0)}
GRN = (30, 106, 76); RED = (200, 40, 31); GREY = (110, 118, 114); ORG = (215, 120, 0)
for n, (row, k) in pad.items():
    x = (topx if row == 'C' else botx)[k - 1]; y = TOP + (248 if row == 'C' else 523)
    name, cls = SIG[n]; col = {1: GRN, 2: RED, 3: ORG}.get(cls, GREY)
    d.ellipse([x - 21, y - 21, x + 21, y + 21], outline=col, width=5)
    d.text((x, y), str(n), fill='white', font=fn, anchor='mm', stroke_width=3, stroke_fill=col)
    ly = y - 62 if row == 'C' else y + 62
    ly += ((-26 if k % 2 == 0 else 0) if row == 'C' else (26 if k % 2 == 0 else 0))
    tw = d.textlength(name, font=fb)
    d.line([(x, y - 21 if row == 'C' else y + 21), (x, ly + (11 if row == 'C' else -11))], fill=col, width=2)
    d.rectangle([x - tw / 2 - 5, ly - 12, x + tw / 2 + 5, ly + 12], fill=col if cls else (240, 242, 240), outline=col)
    d.text((x, ly), name, fill='white' if cls else (40, 44, 46), font=fb, anchor='mm')
d.text((14, 12), 'Ficha do flat na placa frontal (lado dos chips) — onde fica cada sinal', fill='black', font=ft)
d.text((14, 46), 'Círculo = o teu número de contacto. Verde = ESP32 (via buffer). Vermelho = alimentação, NÃO ligar ao ESP32.', fill=(60, 60, 60), font=fs)
d.text((14, 72), 'Cinzento = não é preciso para o ESP32. Medido em 2026-12-05: GND em B8, VDD em C6, DATA em C3 (1,016 kΩ).', fill=(60, 60, 60), font=fs)
d.text((14, H + TOP + 30), '← lado da resistência cilíndrica          o teu contacto 1 é o da ponta direita, fila de baixo (lado do HEF4894BT) →', fill='black', font=fs)
c.save(os.path.join(ROOT, 'analysis/crops/to_read/ficha_flat_sinais.jpg'), quality=92); print('ok', c.size)
