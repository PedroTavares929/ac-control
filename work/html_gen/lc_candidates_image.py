#!/usr/bin/env python3
"""analysis/crops/checklist/lc75854_candidatos.jpg: 16 pinos candidatos a DI (64), na orientação real da placa (foto E1)."""
import glob, json, math, os
from PIL import Image, ImageDraw, ImageFont, ImageOps
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
R = json.load(open(os.path.join(os.path.dirname(__file__), 'lc_leads_all.json')))
B = glob.glob('/usr/share/fonts/**/DejaVuSans-Bold.ttf', recursive=True)[0]
f = ImageFont.truetype(B, 24); fb = ImageFont.truetype(B, 28); fs = ImageFont.truetype(B, 19)
CX0, CY0, S = 2560, 1580, 360
c45 = s45 = math.sqrt(0.5)
def back(u, v):  # rotated(×3) -> E1 crop coords (×3)
    xr, yr = u / 3 - S / 2, v / 3 - S / 2
    x = c45 * xr - s45 * yr; y = s45 * xr + c45 * yr
    return (x + S / 2) * 3, (y + S / 2) * 3
E = ImageOps.exif_transpose(Image.open(os.path.join(ROOT, 'fotos/02_placa_frontal/PXL_20261205_125007542.jpg'))).convert('RGB')
z = E.crop((CX0, CY0, CX0 + S, CY0 + S)).resize((1080, 1080), Image.LANCZOS)
M = 260; cv = Image.new('RGB', (1080 + 2 * M, 1080 + 2 * M), 'white'); cv.paste(z, (M, M)); d = ImageDraw.Draw(cv)
groups = {  # nome: (pontos do mais perto do canto para o mais longe, cor, normal para fora na orientação da placa)
 'W': ([tuple(p) for p in R['right'][:4]], (200, 30, 30), (c45, s45)),
 'X': ([tuple(p) for p in R['top'][::-1][:4]], (210, 110, 0), (c45, -s45)),
 'Y': ([tuple(p) for p in R['left'][::-1][:4]], (30, 80, 200), (-c45, -s45)),
 'Z': ([tuple(p) for p in R['bottom'][:4]], (130, 50, 170), (-c45, s45)),
}
for name, (pts, col, (nx, ny)) in groups.items():
    for i, (u, v) in enumerate(pts):
        x, y = back(u, v); x += M; y += M
        d.ellipse([x - 9, y - 9, x + 9, y + 9], outline='white', width=6); d.ellipse([x - 9, y - 9, x + 9, y + 9], outline=col, width=3)
        dist = 80 + 52 * i
        lx, ly = x + nx * dist, y + ny * dist
        d.line([(x + nx * 10, y + ny * 10), (lx, ly)], fill=col, width=2)
        t = f'{name}{i + 1}'; tw = d.textlength(t, font=f)
        d.rectangle([lx - tw / 2 - 6, ly - 16, lx + tw / 2 + 6, ly + 16], fill=col); d.text((lx, ly), t, fill='white', font=f, anchor='mm')
for (x, y, t, col) in [(2840, 1783, 'ponto', (230, 190, 0)), (2643, 1785, 'anel', (0, 170, 200))]:
    X = (x - CX0) * 3 + M; Y = (y - CY0) * 3 + M
    d.ellipse([X - 34, Y - 34, X + 34, Y + 34], outline=col, width=5)
    d.text((X, Y + 46), t, fill=col, font=fb, anchor='mt', stroke_width=4, stroke_fill='black')
d.text((20, 16), 'LC75854 como o vês na placa (lado dos chips, ficha do flat em cima)', fill='black', font=fb)
d.text((20, 54), 'Vermelha fixa no pad C3. Com a preta (agulha), toca W1, W2… até dar ~100 Ω.', fill=(60, 60, 60), font=fs)
d.text((20, 80), 'W/X: os 4 primeiros pinos de cada lado junto ao ponto. Y/Z: junto ao anel. 1 = o mais perto do canto.', fill=(60, 60, 60), font=fs)
cv.save(os.path.join(ROOT, 'analysis/crops/checklist/lc75854_candidatos.jpg'), quality=90); print('ok', cv.size)
