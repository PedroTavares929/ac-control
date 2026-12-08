#!/usr/bin/env python3
"""analysis/crops/checklist/botoes_funcoes.jpg: as 16 teclas (S1–S16) do lado dos botões com a função de cada uma."""
import glob, json, os
from PIL import Image, ImageDraw, ImageFont, ImageOps
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
B = glob.glob('/usr/share/fonts/**/DejaVuSans-Bold.ttf', recursive=True)[0]
f = ImageFont.truetype(B, 34); fs = ImageFont.truetype(B, 28); ft = ImageFont.truetype(B, 40)
BTN = json.load(open(os.path.join(os.path.dirname(__file__), 'buttons.json')))
E = ImageOps.exif_transpose(Image.open(os.path.join(ROOT, 'fotos/02_placa_frontal/PXL_20261205_125023842.MACRO_FOCUS.MP.jpg'))).convert('RGB')
X0, Y0 = 340, 780
im = E.crop((X0, Y0, X0 + 3240, Y0 + 1500)); d = ImageDraw.Draw(im)
for s, (x, y, name) in BTN.items():
    x -= X0; y -= Y0
    d.ellipse([x - 52, y - 52, x + 52, y + 52], outline='white', width=12); d.ellipse([x - 52, y - 52, x + 52, y + 52], outline=(220, 30, 30), width=7)
    t1 = s; t2 = name
    w = max(d.textlength(t1, font=f), d.textlength(t2, font=fs)) + 18
    ly = y + 60
    d.rectangle([x - w / 2, ly, x + w / 2, ly + 76], fill=(220, 30, 30))
    d.text((x, ly + 4), t1, fill='white', font=f, anchor='mt'); d.text((x, ly + 42), t2, fill='white', font=fs, anchor='mt')
out = Image.new('RGB', (im.width, im.height + 70), 'white'); out.paste(im, (0, 70))
ImageDraw.Draw(out).text((16, 12), 'Placa frontal, lado dos botões (vista de frente, como no painel): função de cada tecla', fill='black', font=ft)
out = out.resize((out.width // 2, out.height // 2), Image.LANCZOS)
out.save(os.path.join(ROOT, 'analysis/crops/checklist/botoes_funcoes.jpg'), quality=88); print('ok', out.size)
