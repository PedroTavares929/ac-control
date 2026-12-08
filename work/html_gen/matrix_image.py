#!/usr/bin/env python3
"""analysis/crops/checklist/matriz_botoes.jpg: os 16 botões pintados pela linha KS (grupo) e com a coluna KI."""
import glob, json, os
from PIL import Image, ImageDraw, ImageFont, ImageOps
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
B = glob.glob('/usr/share/fonts/**/DejaVuSans-Bold.ttf', recursive=True)[0]
f = ImageFont.truetype(B, 36); fs = ImageFont.truetype(B, 28); ft = ImageFont.truetype(B, 44)
BTN = json.load(open(os.path.join(os.path.dirname(__file__), 'buttons.json')))
KD = {'S1': 24, 'S2': 11, 'S3': 12, 'S6': 13, 'S7': 14, 'S4': 22, 'S5': 21, 'S8': 23, 'S16': 28, 'S9': 16,
      'S10': 17, 'S11': 18, 'S12': 19, 'S13': 29, 'S14': 27, 'S15': 26}
COL = {3: (30, 90, 200), 4: (20, 140, 70), 5: (220, 110, 0), 6: (140, 50, 180)}
E = ImageOps.exif_transpose(Image.open(os.path.join(ROOT, 'fotos/02_placa_frontal/PXL_20261205_125023842.MACRO_FOCUS.MP.jpg'))).convert('RGB')
X0, Y0 = 340, 780
im = E.crop((X0, Y0, X0 + 3240, Y0 + 1500)); d = ImageDraw.Draw(im)
for s, (x, y, name) in BTN.items():
    kd = KD[s]; ks = (kd - 1) // 5 + 1; ki = (kd - 1) % 5 + 1; c = COL[ks]
    x -= X0; y -= Y0
    d.ellipse([x - 58, y - 58, x + 58, y + 58], outline='white', width=14); d.ellipse([x - 58, y - 58, x + 58, y + 58], outline=c, width=9)
    t1 = f'KS{ks} · KI{ki}'; t2 = name + (' ?' if kd == 13 else '')
    w = max(d.textlength(t1, font=f), d.textlength(t2, font=fs)) + 20
    d.rectangle([x - w / 2, y + 66, x + w / 2, y + 66 + 84], fill=c)
    d.text((x, y + 70), t1, fill='white', font=f, anchor='mt'); d.text((x, y + 112), t2, fill='white', font=fs, anchor='mt')
out = Image.new('RGB', (im.width, im.height + 150), 'white'); out.paste(im, (0, 150)); od = ImageDraw.Draw(out)
od.text((16, 14), 'Botões agrupados: a cor é a linha KS (o grupo); KI é a coluna (a posição dentro do grupo)', fill='black', font=ft)
x = 16
for ks, c in COL.items():
    lab = {3: 'KS3: recirculação, ECON, rec. auto, desemb. frente', 4: 'KS4: ↑, face, ↓, desemb. trás',
           5: 'KS5: temp. esq. ±, vent. −, AUTO esq.', 6: 'KS6: temp. dir. ±, vent. +, AUTO dir.'}[ks]
    tw = od.textlength(lab, font=fs)
    od.rectangle([x, 78, x + tw + 20, 124], fill=c); od.text((x + 10, 84), lab, fill='white', font=fs); x += tw + 34
out = out.resize((out.width // 2, out.height // 2), Image.LANCZOS)
out.save(os.path.join(ROOT, 'analysis/crops/checklist/matriz_botoes.jpg'), quality=88); print('ok', out.size)
