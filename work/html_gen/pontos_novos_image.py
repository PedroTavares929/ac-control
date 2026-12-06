#!/usr/bin/env python3
"""Pontos dos botões com a orientação certa do LC75854 (pino 1 no ponto), marcados pelo utilizador a 6/12 às 16:02
(Photos_extra6/screenshot_2026-12-06_16-02-27.png) e passados para a foto Photos_extra6/PXL_20261206_124926585.MACRO_FOCUS.jpg
com uma homografia SIFT.

Gera:
  analysis/crops/checklist/pontos_botoes.jpg        os pontos certos
  analysis/crops/checklist/pontos_botoes_mudar.jpg  de onde para onde passar cada fio (antigo → novo)
"""
import glob, math, os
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
         53: (1401, 631)}   # 53 marcado às 16:13 (Photos_extra6/screenshot_2026-12-06_16-13-08.png)
ANTIGOS = {46: (3562, 1210), 47: (3520, 1210), 48: (3480, 1204), 49: (3430, 1231), 50: (2568, 1278), 51: (1272, 1612),
           52: (1318, 1571), 53: (939, 1552)}
# onde pôr a etiqueta de cada ponto novo (deslocamento em pixéis da imagem final)
OFF = {53: (130, -40), 48: (-30, -120), 51: (150, 90), 52: (0, -120), 47: (-60, -205), 49: (60, -110), 46: (80, -40), 50: (80, 70)}

X0, Y0, X1, Y1 = 150, 330, 3960, 2180
K = 0.5
ML, MR, MT, MB = 30, 30, 150, 150
E = ImageOps.exif_transpose(Image.open(os.path.join(ROOT, 'Photos_extra6/PXL_20261206_124926585.MACRO_FOCUS.jpg'))).convert('RGB')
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


# ---------------------------------------------------------------- 1. os pontos certos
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

# ---------------------------------------------------------------- 2. de onde para onde
cv, d = canvas('Passar os fios: de onde (✕ antigo) para onde (● novo)',
               ['Cada seta leva o fio do pad antigo (errado, linha do visor) para o pad certo. A cor é a mesma do fio no desenho final.',
                'Os 8 fios mudam de sítio.'])


def arrow(d, a, b, col):
    (x0, y0), (x1, y1) = a, b
    ang = math.atan2(y1 - y0, x1 - x0)
    x1b, y1b = x1 - 22 * math.cos(ang), y1 - 22 * math.sin(ang)
    d.line([(x0, y0), (x1b, y1b)], fill='white', width=8); d.line([(x0, y0), (x1b, y1b)], fill=col, width=4)
    hx, hy = x1 - 16 * math.cos(ang), y1 - 16 * math.sin(ang)
    pts = [(hx, hy), (hx - 22 * math.cos(ang - 0.45), hy - 22 * math.sin(ang - 0.45)), (hx - 22 * math.cos(ang + 0.45), hy - 22 * math.sin(ang + 0.45))]
    d.polygon(pts, fill=col, outline='white')


for n, (x, y) in ANTIGOS.items():
    name, col, pc = NET[n]
    ox, oy = P(x, y)
    if n in NOVOS:
        arrow(d, (ox, oy), P(*NOVOS[n]), col)
for n, (x, y) in ANTIGOS.items():
    name, col, pc = NET[n]
    ox, oy = P(x, y)
    d.line([(ox - 12, oy - 12), (ox + 12, oy + 12)], fill='white', width=8); d.line([(ox - 12, oy + 12), (ox + 12, oy - 12)], fill='white', width=8)
    d.line([(ox - 12, oy - 12), (ox + 12, oy + 12)], fill=(200, 35, 30), width=4); d.line([(ox - 12, oy + 12), (ox + 12, oy - 12)], fill=(200, 35, 30), width=4)
for n, (x, y) in NOVOS.items():
    name, col, pc = NET[n]
    px, py = P(x, y)
    d.ellipse([px - 16, py - 16, px + 16, py + 16], fill=col, outline='white', width=4)
    tag(d, px + OFF[n][0] * 0.6, py + OFF[n][1] * 0.6, f'{n}', col)
# números dos pontos antigos (pequenos, ao lado do ✕), em coluna no grupo da direita para não se sobreporem
for i, n in enumerate([49, 48, 47, 46]):
    ox, oy = P(*ANTIGOS[n])
    d.text((ox - 6 + (i - 1.5) * 4, oy + 26 + i * 22), f'{n}', fill=NET[n][1], font=Fm, anchor='mm', stroke_width=3, stroke_fill='white')
for n in (50, 51, 52, 53):
    ox, oy = P(*ANTIGOS[n])
    d.text((ox, oy + 28), f'{n}', fill=NET[n][1], font=Fm, anchor='mm', stroke_width=3, stroke_fill='white')
# legenda em baixo
y = MT + CROP.height + 30
x = 18
for n in sorted(NET):
    name, col, pc = NET[n]
    t = f'{n} {name} → PC817 {pc}' + ('' if n in NOVOS else ' (por encontrar)')
    tw = d.textlength(t, font=Fm)
    if x + tw + 40 > cv.width:
        x = 18; y += 40
    d.rectangle([x, y - 15, x + 26, y + 15], fill=col); d.text((x + 34, y), t, fill='black', font=Fm, anchor='lm')
    x += tw + 70
cv.save(os.path.join(ROOT, 'analysis/crops/checklist/pontos_botoes_mudar.jpg'), quality=90)
print('pontos_botoes_mudar.jpg', cv.size)
