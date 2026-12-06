#!/usr/bin/env python3
"""analysis/crops/checklist/pontos_botoes.jpg: os 8 pontos onde soldar os fios dos botões (lado dos chips).

Pontos marcados pelo utilizador a 6/12 (Photos_extra6/screenshot_2026-12-06_13-02-40.png) e passados para a foto
Photos_extra6/PXL_20261206_124926585.MACRO_FOCUS.jpg com uma homografia SIFT. Cada ponto fica depois da resistência
123 (12 kΩ), do lado dos botões.
"""
import glob, os
from PIL import Image, ImageDraw, ImageFont, ImageOps

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
B = glob.glob('/usr/share/fonts/**/DejaVuSans-Bold.ttf', recursive=True)[0]
R = glob.glob('/usr/share/fonts/**/DejaVuSans.ttf', recursive=True)[0]
F = ImageFont.truetype(B, 26); Fs = ImageFont.truetype(R, 21); Ft = ImageFont.truetype(B, 34); Fm = ImageFont.truetype(B, 22)

KS = {3: (30, 90, 200), 4: (20, 140, 70), 5: (220, 110, 0), 6: (140, 50, 180)}
KI = {1: (14, 140, 140), 2: (139, 90, 43), 3: (194, 24, 91), 4: (90, 110, 0)}
# pino: (x, y na foto, nome, cor, PC817, botões, lado da etiqueta)
PTS = [
    (46, (3562, 1210), 'KS3 · grupo azul', KS[3], 'L3', 'Recirc., ECON, Recirc. auto, Desemb. frente', 'r'),
    (47, (3520, 1210), 'KS4 · grupo verde', KS[4], 'L4', 'Ar ↑, Ar →, Ar ↓, Desemb. trás', 'r'),
    (48, (3480, 1204), 'KS5 · grupo laranja', KS[5], 'L5', 'AUTO esq., T. esq. ±, Vent. −', 'r'),
    (49, (3430, 1231), 'KS6 · grupo roxo', KS[6], 'L6', 'AUTO dir., T. dir. ±, Vent. +', 'r'),
    (50, (2568, 1278), 'KI1 · coluna 1', KI[1], 'C1', 'Recirc., Ar ↑, T. esq. +, T. dir. +', 'r'),
    (51, (1272, 1612), 'KI2 · coluna 2', KI[2], 'C2', 'ECON, Ar →, T. esq. −, T. dir. −', 'l'),
    (52, (1318, 1571), 'KI3 · coluna 3', KI[3], 'C3', 'Recirc. auto, Ar ↓, Vent. −, Vent. +', 'l'),
    (53, (939, 1552), 'KI4 · coluna 4', KI[4], 'C4', 'Desemb. frente e trás, AUTO esq. e dir.', 'l'),
]
X0, Y0, X1, Y1 = 150, 330, 3960, 2180          # recorte da foto (só a placa)
K = 0.5                                         # escala do recorte
ML, MR, MT, MB = 640, 600, 150, 470              # margens brancas para as etiquetas e os pormenores

E = ImageOps.exif_transpose(Image.open(os.path.join(ROOT, 'Photos_extra6/PXL_20261206_124926585.MACRO_FOCUS.jpg'))).convert('RGB')
crop = E.crop((X0, Y0, X1, Y1)).resize((int((X1 - X0) * K), int((Y1 - Y0) * K)), Image.LANCZOS)
W, H = crop.width + ML + MR, crop.height + MT + MB
cv = Image.new('RGB', (W, H), 'white'); cv.paste(crop, (ML, MT)); d = ImageDraw.Draw(cv)


def P(x, y):
    return ML + (x - X0) * K, MT + (y - Y0) * K


# chips para te orientares
for (cx, cy, w, h, t) in [(2830, 1545, 300, 300, 'LC75854'), (2780, 625, 260, 230, 'HEF4894BT'), (2140, 714, 480, 150, 'ficha do flat')]:
    a = P(cx - w / 2, cy - h / 2); b = P(cx + w / 2, cy + h / 2)
    d.rectangle([a, b], outline=(255, 255, 255), width=3)
    d.text((a[0], b[1] + 4), t, fill='white', font=Fm, stroke_width=3, stroke_fill='black')

# etiquetas em coluna, com linha-guia até ao ponto (ordem escolhida para as linhas não se cruzarem)
def place(items, side):
    items = sorted(items, key=lambda it: -it[1][0]) if side == 'r' else sorted(items, key=lambda it: it[1][1])
    n = len(items); step = 96
    if side == 'r':
        start = MT + (crop.height - step * (n - 1)) / 2
    else:
        start = sum(P(*it[1])[1] for it in items) / n - step * (n - 1) / 2
    for i, (pin, (x, y), name, col, pc, btns, _) in enumerate(items):
        px, py = P(x, y)
        ly = start + i * step
        t1 = f'{pin} · {name}'; t2 = f'→ PC817 {pc}'
        w1 = d.textlength(t1, font=F) + 16
        if side == 'r':
            lx0 = ML + crop.width + 24; d.line([(px, py), (lx0 - 20, ly), (lx0, ly)], fill=col, width=3)
            d.rectangle([lx0, ly - 20, lx0 + w1, ly + 18], fill=col); d.text((lx0 + 8, ly), t1, fill='white', font=F, anchor='lm')
            d.text((lx0 + w1 + 10, ly), t2, fill=col, font=Fm, anchor='lm')
            d.text((lx0 + 2, ly + 34), btns, fill=(60, 60, 60), font=Fs, anchor='lm')
        else:
            lx0 = ML - 24; d.line([(px, py), (lx0 + 20, ly), (lx0, ly)], fill=col, width=3)
            d.rectangle([lx0 - w1, ly - 20, lx0, ly + 18], fill=col); d.text((lx0 - w1 + 8, ly), t1, fill='white', font=F, anchor='lm')
            d.text((lx0 - w1 - 10, ly), t2, fill=col, font=Fm, anchor='rm')
            d.text((lx0, ly + 34), btns, fill=(60, 60, 60), font=Fs, anchor='rm')
        d.ellipse([px - 15, py - 15, px + 15, py + 15], outline='white', width=7); d.ellipse([px - 15, py - 15, px + 15, py + 15], outline=col, width=4)


place([p for p in PTS if p[6] == 'r'], 'r')
place([p for p in PTS if p[6] == 'l'], 'l')

# pormenores ampliados dos pontos que estão muito juntos
def inset(box, zoom, pins, dest, title):
    x0, y0, x1, y1 = box
    z = E.crop(box).resize((int((x1 - x0) * zoom), int((y1 - y0) * zoom)), Image.LANCZOS)
    dz = ImageDraw.Draw(z)
    for pin, (x, y), name, col, pc, btns, _ in PTS:
        if pin not in pins:
            continue
        zx, zy = (x - x0) * zoom, (y - y0) * zoom
        dz.ellipse([zx - 22, zy - 22, zx + 22, zy + 22], outline='white', width=8); dz.ellipse([zx - 22, zy - 22, zx + 22, zy + 22], outline=col, width=5)
        lab = f'{pin}'; tw = dz.textlength(lab, font=F)
        ty = zy - 58 if pin != 49 else zy + 58
        dz.rectangle([zx - tw / 2 - 8, ty - 18, zx + tw / 2 + 8, ty + 18], fill=col); dz.text((zx, ty), lab, fill='white', font=F, anchor='mm')
    cv.paste(z, dest)
    d.rectangle([dest[0] - 2, dest[1] - 2, dest[0] + z.width + 2, dest[1] + z.height + 2], outline=(120, 120, 120), width=2)
    d.text((dest[0], dest[1] - 34), title, fill='black', font=Fm)
    return z.size


ytop = MT + crop.height + 60
inset((880, 1480, 1380, 1680), 1.3, (51, 52, 53), (ML + 40, ytop), 'Pormenor: 51, 52 e 53 (lado esquerdo)')
inset((3380, 1140, 3620, 1300), 2.4, (46, 47, 48, 49), (ML + crop.width - 600, ytop), 'Pormenor: 46 a 49 (à direita)')

d.text((18, 18), 'Onde soldar os 8 fios dos botões (lado dos chips)', fill='black', font=Ft)
d.text((18, 66), 'Pads dourados encontrados a 6/12. Cada um fica depois da resistência 123 (12 kΩ), do lado dos botões: '
                 'deve dar ~12 kΩ ao seu pino do LC75854 e ~0 Ω aos botões do seu fio.', fill=(60, 60, 60), font=Fs)
d.text((18, 96), 'Cor azul/verde/laranja/roxo = grupo (KS, vai ao PC817 L3–L6). Outras cores = coluna (KI, vai ao PC817 C1–C4).',
       fill=(60, 60, 60), font=Fs)
# 6/12: estes pads afinal são linhas do visor (seguidos a partir do canto errado do LC75854). Faixa de aviso por cima.
FB = ImageFont.truetype(B, 40)
banner = Image.new('RGB', (cv.width, 130), (200, 35, 30)); db = ImageDraw.Draw(banner)
db.text((24, 18), 'ERRADO: estes 8 pads são linhas do visor (~2,5 V). Não soldar.', fill='white', font=FB)
db.text((24, 78), 'Foram seguidos a partir do canto errado do LC75854. A refazer com o pino 1 no canto do ponto.', fill='white', font=F)
out = Image.new('RGB', (cv.width, cv.height + 130), 'white'); out.paste(banner, (0, 0)); out.paste(cv, (0, 130))
ov = Image.new('RGBA', (crop.width, crop.height), (200, 35, 30, 60)); out.paste(Image.alpha_composite(out.crop((ML, MT + 130, ML + crop.width, MT + 130 + crop.height)).convert('RGBA'), ov).convert('RGB'), (ML, MT + 130))
out.save(os.path.join(ROOT, 'analysis/crops/checklist/pontos_botoes_antigos.jpg'), quality=90); print('ok', out.size)
