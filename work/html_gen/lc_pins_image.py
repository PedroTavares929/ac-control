#!/usr/bin/env python3
"""analysis/crops/checklist/lc75854_pinos.jpg: pinos 44–64 do LC75854 assinalados + enquadramento na placa (foto E1)."""
import glob, json, os
from PIL import Image, ImageDraw, ImageFont, ImageOps
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
L = json.load(open(os.path.join(os.path.dirname(__file__), 'lc_leads.json')))
B = glob.glob('/usr/share/fonts/**/DejaVuSans-Bold.ttf', recursive=True)[0]
f = ImageFont.truetype(B, 19); fb = ImageFont.truetype(B, 26); fs = ImageFont.truetype(B, 16)
E = ImageOps.exif_transpose(Image.open(os.path.join(ROOT, 'fotos/02_placa_frontal/PXL_20261205_125007542.jpg'))).convert('RGB')
z = E.crop((2560, 1580, 2920, 1940)).rotate(45, resample=Image.BICUBIC).resize((1080, 1080), Image.LANCZOS)
W, H = 1080 + 330, 1080 + 190
cv = Image.new('RGB', (W, H), 'white'); cv.paste(z, (0, 0)); d = ImageDraw.Draw(cv)
GRN = (30, 120, 70); RED = (200, 35, 30); BLK = (30, 30, 30); BLU = (30, 80, 200); ORG = (215, 110, 10); GRY = (120, 120, 120)
right = {64: ('DI', GRN), 63: ('CL', GRN), 62: ('CE', GRN), 61: ('DO', GRN), 60: ('OSC', GRY), 59: ('VSS (GND)', BLK), 58: ('VDD2', GRY),
         57: ('VDD1', GRY), 56: ('VDD (5 V)', RED), 55: ('TEST (GND)', BLK), 54: ('KI5', BLU), 53: ('KI4', BLU), 52: ('KI3', BLU),
         51: ('KI2', BLU), 50: ('KI1', BLU), 49: ('KS6', ORG)}
for i, y in enumerate(L['right_y']):          # top→bottom = 64→49
    n = 64 - i; name, col = right[n]
    d.ellipse([940 - 11, y - 11, 940 + 11, y + 11], outline=col, width=4)
    d.line([(951, y), (1092, y)], fill=col, width=2)
    d.rectangle([1094, y - 13, 1094 + d.textlength(f'{n} {name}', font=f) + 10, y + 13], fill=col)
    d.text((1099, y - 11), f'{n} {name}', fill='white', font=f)
bot = {48: 'KS5', 47: 'KS4', 46: 'KS3', 45: 'KS2', 44: 'KS1'}
for i, x in enumerate(L['bottom_x']):         # left→right = 33→48
    n = 33 + i
    if n in bot:
        d.ellipse([x - 11, 925 - 11, x + 11, 925 + 11], outline=ORG, width=4)
        d.line([(x, 936), (x, 1085)], fill=ORG, width=2)
        lab = Image.new('RGBA', (110, 26), ORG + (255,)); ImageDraw.Draw(lab).text((5, 2), f'{n} {bot[n]}', fill='white', font=f)
        lab = lab.rotate(90, expand=True); cv.paste(lab, (x - 13, 1088), lab)
    else:
        d.text((x, 1000), str(n), fill=GRY, font=fs, anchor='mm')
d.ellipse([772, 322, 858, 408], outline=(255, 215, 0), width=5)
d.text((560, 300), 'ponto = canto dos pinos 1 e 64', fill=(255, 215, 0), font=fb, stroke_width=4, stroke_fill='black')
# contexto: miniatura da placa (orientação da foto E1) com o chip e o canto do ponto
ctx = E.crop((1500, 500, 3700, 2400)).resize((330, 285), Image.LANCZOS); dc = ImageDraw.Draw(ctx)
sx, sy = 330 / 2200, 285 / 1900
cx, cy = (2742 - 1500) * sx, (1780 - 500) * sy; dc.ellipse([cx - 22, cy - 22, cx + 22, cy + 22], outline=(255, 215, 0), width=3)
px, py = (2840 - 1500) * sx, (1783 - 500) * sy; dc.ellipse([px - 5, py - 5, px + 5, py + 5], fill=(255, 215, 0))
cv.paste(ctx, (W - 330, H - 285 - 5))
d.text((W - 325, H - 285 - 34), 'na placa (como na foto E1):', fill='black', font=fs)
d.text((10, 1090), 'Vista do chip rodada 45°', fill='black', font=fb)
d.text((10, 1125), 'para os pinos ficarem direitos.', fill='black', font=fs)
d.text((10, 1150), 'Na placa, o ponto fica no canto', fill='black', font=fs)
d.text((10, 1172), 'virado para a etiqueta QR.', fill='black', font=fs)
os.makedirs(os.path.join(ROOT, 'analysis/crops/checklist'), exist_ok=True)
cv.save(os.path.join(ROOT, 'analysis/crops/checklist/lc75854_pinos.jpg'), quality=90); print('ok', cv.size)
