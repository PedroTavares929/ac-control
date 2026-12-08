#!/usr/bin/env python3
"""Desenha analysis/crops/to_read/placa_principal_mapa.jpg a partir da foto #20."""
import glob, os
from PIL import Image, ImageDraw, ImageOps, ImageFont
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
B = glob.glob('/usr/share/fonts/**/DejaVuSans-Bold.ttf', recursive=True)[0]
fs = ImageFont.truetype(B, 30); ft = ImageFont.truetype(B, 40)
im = ImageOps.exif_transpose(Image.open(os.path.join(ROOT, 'fotos/01_placas/PXL_20261205_122709485.MACRO_FOCUS.MP.jpg'))).convert('RGB')
W0, H0 = im.size; cv = Image.new('RGB', (W0, H0 + 200), 'white'); cv.paste(im, (0, 0)); im = cv
d = ImageDraw.Draw(im)
def box(cx, cy, w, h, col, label, pos='top', dx=0, dy=0, width=6):
    d.ellipse([cx - w/2, cy - h/2, cx + w/2, cy + h/2], outline=col, width=width)
    tw = d.textlength(label, font=fs); th = fs.size + 10
    if pos == 'top': tx, ty = cx - tw/2 + dx, cy - h/2 - th - 6
    elif pos == 'bottom': tx, ty = cx - tw/2 + dx, cy + h/2 + 8 + dy
    elif pos == 'left': tx, ty = cx - w/2 - tw - 20, cy - th/2
    else: tx, ty = cx + w/2 + 14, cy - th/2
    d.rectangle([tx - 6, ty - 2, tx + tw + 6, ty + th], fill=col); d.text((tx, ty + 2), label, fill='white', font=fs)
G = (0, 140, 60); BL = (20, 80, 200); BR = (150, 90, 0)
box(1210, 1650, 560, 470, G, 'MCU MC9S12DG256', pos='bottom')
box(1760, 1250, 330, 180, G, 'TLE4208G', width=5)
box(1760, 1450, 330, 180, G, 'TLE4208G', pos='right', width=5)
box(1760, 1650, 330, 180, G, 'TLE4208G', pos='right', width=5)
box(810, 1420, 450, 150, G, '3× HC4851A', width=5)
box(520, 1690, 150, 200, BL, 'TJA1054T (CAN conforto)', dx=-60)
box(600, 1905, 130, 120, BL, 'L9637D (K-line)', pos='bottom', dx=-60)
box(790, 1860, 190, 110, G, 'LM2901D', pos='bottom', dx=60, width=5)
box(2870, 1790, 150, 220, G, 'LM2902D', pos='bottom', dx=-80, width=5)
box(3400, 1790, 140, 150, G, 'BSP452', pos='bottom', dx=60, width=5)
box(2110, 1320, 200, 240, G, '220µF', width=5)
box(1965, 1880, 470, 150, BL, 'ficha do flat (18 pinos)', pos='right')
box(2310, 1550, 230, 330, G, 'TLE4271-2G (5 V + reset)', pos='left')
box(3320, 1555, 240, 330, G, 'BTS611L1?', dx=40)
box(3100, 1555, 230, 330, G, 'L7805 (5 V)', dx=-60)
box(3258, 1795, 140, 170, BR, 'díodo SD (depósito; díodo OK)', pos='bottom', dx=60, dy=60)
box(2315, 1280, 130, 180, G, 'díodo S4')
box(2500, 1740, 170, 130, G, 'LM2903', pos='bottom')
box(1252, 1373, 130, 90, G, '4 MHz')
crop = im.crop((60, 960, 3800, 2180)); W, H = crop.size
out = Image.new('RGB', (W, H + 150), 'white'); out.paste(crop, (0, 150)); od = ImageDraw.Draw(out)
od.text((20, 15), 'PLACA PRINCIPAL (lado dos componentes) — azul = interfaces úteis, verde = identificado, castanho = ver à lupa', fill='black', font=ft)
od.text((20, 75), 'Todos os chips identificados. Depósito junto ao díodo "SD 78A": díodo medido OK (0,522 V / OL); limpar com álcool isopropílico.', fill=(120, 70, 0), font=fs)
out.save(os.path.join(ROOT, 'analysis/crops/to_read/placa_principal_mapa.jpg'), quality=90)
print('ok', out.size)
