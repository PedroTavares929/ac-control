#!/usr/bin/env python3
"""Pontos dos botões com a orientação certa do LC75854 (pino 1 no ponto), marcados pelo utilizador a 6/12 às 16:02
(fotos/08_pontos_botoes/screenshot_2026-12-06_16-02-27.png) e passados para a foto fotos/08_pontos_botoes/PXL_20261206_124926585.MACRO_FOCUS.jpg
com uma homografia SIFT.

Gera analysis/crops/checklist/pontos_botoes.jpg.
"""
import glob, os
from PIL import Image, ImageDraw, ImageFont, ImageOps

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
B = glob.glob('/usr/share/fonts/**/DejaVuSans-Bold.ttf', recursive=True)[0]
R = glob.glob('/usr/share/fonts/**/DejaVuSans.ttf', recursive=True)[0]
F = ImageFont.truetype(B, 24); Fs = ImageFont.truetype(R, 20); Ft = ImageFont.truetype(B, 34); Fm = ImageFont.truetype(B, 20)

KS = {3: (30, 90, 200), 4: (20, 140, 70), 5: (220, 110, 0), 6: (140, 50, 180)}
KI = {1: (14, 140, 140), 2: (139, 90, 43), 3: (194, 24, 91), 4: (90, 110, 0)}
NET = {46: ('KS3', KS[3], 'L3'), 47: ('KS4', KS[4], 'L4'), 48: ('KS5', KS[5], 'L5'), 49: ('KS6', KS[6], 'L6'),
       50: ('KI1', KI[1], 'C1'), 51: ('KI2', KI[2], 'C2'), 52: ('KI3', KI[3], 'C3'), 53: ('KI4', KI[4], 'C4')}
# posição na foto (pixéis da foto original)
NOVOS = {46: (1546, 1605), 47: (2917, 1051), 48: (906, 1046), 49: (3335, 1030), 50: (1468, 1770), 51: (1473, 952), 52: (2224, 1035),
         53: (1401, 631)}   # 53 marcado às 16:13 (fotos/08_pontos_botoes/screenshot_2026-12-06_16-13-08.png)
# onde pôr a etiqueta de cada ponto novo (deslocamento em pixéis da imagem final)
OFF = {53: (130, -40), 48: (-30, -120), 51: (150, 90), 52: (0, -120), 47: (-60, -205), 49: (60, -110), 46: (80, -40), 50: (80, 70)}

X0, Y0, X1, Y1 = 150, 330, 3960, 2180
K = 0.5
ML, MR, MT, MB = 30, 30, 150, 150
E = ImageOps.exif_transpose(Image.open(os.path.join(ROOT, 'fotos/08_pontos_botoes/PXL_20261206_124926585.MACRO_FOCUS.jpg'))).convert('RGB')
CROP = E.crop((X0, Y0, X1, Y1)).resize((int((X1 - X0) * K), int((Y1 - Y0) * K)), Image.LANCZOS)


def canvas(title, sub):
    cv = Image.new('RGB', (CROP.width + ML + MR, CROP.height + MT + MB), 'white'); cv.paste(CROP, (ML, MT))
    d = ImageDraw.Draw(cv)
    d.text((18, 16), title, fill='black', font=Ft)
    for i, line in enumerate(sub):
        d.text((18, 66 + 28 * i), line, fill=(60, 60, 60), font=Fs)
    return cv, d


def P(x, y):
    return ML + (x - X0) * K, MT + (y - Y0) * K


def ring(d, x, y, col, r=16):
    d.ellipse([x - r, y - r, x + r, y + r], outline='white', width=8); d.ellipse([x - r, y - r, x + r, y + r], outline=col, width=5)


def tag(d, x, y, text, col, anchor='mm'):
    tw = d.textlength(text, font=F)
    if anchor == 'mm':
        x0 = x - tw / 2 - 8
    elif anchor == 'lm':
        x0 = x - 8
    else:
        x0 = x - tw - 8
    d.rectangle([x0, y - 18, x0 + tw + 16, y + 18], fill=col)
    d.text((x0 + 8, y), text, fill='white', font=F, anchor='lm')


cv, d = canvas('Onde soldar os fios dos botões (lado dos chips)',
               ['Pontos com a orientação certa do LC75854 (pino 1 no ponto). Cada um deve dar ~5 V (46–49) ou ~0 V (50–53) contra o fio preto.',
                'Os 8 pontos estão marcados: 46–49 são os grupos (KS3–KS6) e 50–53 as colunas (KI1–KI4).'])
for n, (x, y) in NOVOS.items():
    name, col, pc = NET[n]
    px, py = P(x, y); dx, dy = OFF[n]
    lx, ly = px + dx, py + dy
    d.line([(px, py), (lx, ly)], fill='white', width=6); d.line([(px, py), (lx, ly)], fill=col, width=3)
    ring(d, px, py, col)
    tag(d, lx, ly, f'{n} · {name} → PC817 {pc}', col)
cv = cv.crop((0, 0, cv.width, MT + CROP.height + 20))
cv.save(os.path.join(ROOT, 'analysis/crops/checklist/pontos_botoes.jpg'), quality=90)
print('pontos_botoes.jpg', cv.size)
