#!/usr/bin/env python3
"""analysis/crops/checklist/lc75854_botoes.jpg: pinos dos botões (46–53) e pinos de confirmação do LC75854, na orientação real da placa (foto E1).

Orientação: pino 1 no canto do "ponto", a mesma de lc75854_pinos.jpg, confirmada pelo utilizador a 6/12 nas pistas até à ficha do flat.
(Uma versão anterior pôs o pino 1 no "anel" e levou a 8 pontos errados, que eram linhas do visor.)
No referencial rodado de lc_leads_all.json: lado direito de cima para baixo = pinos 64 → 49; lado de baixo da esquerda para a direita = pinos 33 → 48.
"""
import glob, json, math, os
from PIL import Image, ImageDraw, ImageFont, ImageOps

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
R = json.load(open(os.path.join(os.path.dirname(__file__), 'lc_leads_all.json')))
B = glob.glob('/usr/share/fonts/**/DejaVuSans-Bold.ttf', recursive=True)[0]
f = ImageFont.truetype(B, 21); fb = ImageFont.truetype(B, 28); fs = ImageFont.truetype(B, 19)
CX0, CY0, S = 2560, 1580, 360
c45 = s45 = math.sqrt(0.5)


def back(u, v):  # referencial rodado (×3) -> recorte da foto E1 (×3)
    xr, yr = u / 3 - S / 2, v / 3 - S / 2
    x = c45 * xr - s45 * yr; y = s45 * xr + c45 * yr
    return (x + S / 2) * 3, (y + S / 2) * 3


E = ImageOps.exif_transpose(Image.open(os.path.join(ROOT, 'fotos/02_placa_frontal/PXL_20261205_125007542.jpg'))).convert('RGB')
z = E.crop((CX0, CY0, CX0 + S, CY0 + S)).resize((1080, 1080), Image.LANCZOS)
M = 300
cv = Image.new('RGB', (1080 + 2 * M, 1080 + 2 * M + 40), 'white'); cv.paste(z, (M, M + 40)); d = ImageDraw.Draw(cv)

KS = {46: ('KS3', (30, 90, 200)), 47: ('KS4', (20, 140, 70)), 48: ('KS5', (220, 110, 0)), 49: ('KS6', (140, 50, 180))}
KI = {50: 'KI1', 51: 'KI2', 52: 'KI3', 53: 'KI4'}
CHK = {56: ('VDD: apita com C6', (200, 35, 30)), 59: ('VSS: apita com B8', (30, 30, 30)),
       61: ('DO: ~100 Ω ao C2', (30, 120, 70)), 62: ('CE: ~100 Ω ao B2', (30, 120, 70)),
       63: ('CL: ~100 Ω ao B3', (30, 120, 70)), 64: ('DI: ~100 Ω ao C3', (30, 120, 70))}
pins = {}
for i, p in enumerate(R['right']):     # de cima para baixo = 64..49
    pins[64 - i] = (p, (c45, s45))
for i, p in enumerate(R['bottom']):    # da esquerda para a direita = 33..48
    pins[33 + i] = (p, (-c45, s45))


def pos(n):
    (u, v), _ = pins[n]
    x, y = back(u, v)
    return x + M, y + M + 40


def column(items, side):
    """Etiquetas em coluna (esquerda ou direita) com linha-guia até ao pino; sem sobreposições."""
    items = sorted(items, key=lambda it: pos(it[0])[1])
    last = -1e9
    for n, text, col in items:
        x, y = pos(n)
        ly = max(y, last + 36); last = ly
        t = f'{n} {text}'; tw = d.textlength(t, font=f)
        if side == 'left':
            x1 = 20 + tw + 12; d.line([(x, y), (x1 + 30, ly), (x1, ly)], fill=col, width=2)
            d.rectangle([20, ly - 15, x1, ly + 15], fill=col); d.text((26, ly), t, fill='white', font=f, anchor='lm')
        else:
            x0 = cv.width - 20 - tw - 12; d.line([(x, y), (x0 - 30, ly), (x0, ly)], fill=col, width=2)
            d.rectangle([x0, ly - 15, cv.width - 20, ly + 15], fill=col); d.text((x0 + 6, ly), t, fill='white', font=f, anchor='lm')
        d.ellipse([x - 9, y - 9, x + 9, y + 9], outline='white', width=6); d.ellipse([x - 9, y - 9, x + 9, y + 9], outline=col, width=3)


column([(49, 'KS6 (grupo roxo)', KS[49][1])] + [(n, KI[n] + ' (coluna ' + KI[n][-1] + ')', (90, 90, 90)) for n in KI] +
       [(n, CHK[n][0], CHK[n][1]) for n in CHK], 'right')
column([(n, KS[n][0] + {46: ' (grupo azul)', 47: ' (grupo verde)', 48: ' (grupo laranja)'}[n], KS[n][1]) for n in (46, 47, 48)], 'left')

for (x, y, t, col) in [(2643, 1785, 'anel', (0, 170, 200)), (2840, 1783, 'ponto = canto dos pinos 1 e 64', (230, 190, 0))]:
    X = (x - CX0) * 3 + M; Y = (y - CY0) * 3 + M + 40
    d.ellipse([X - 34, Y - 34, X + 34, Y + 34], outline=col, width=5)
    d.text((X, Y + 46), t, fill=col, font=fb, anchor='mt', stroke_width=4, stroke_fill='black')

d.text((20, 14), 'LC75854: pinos dos botões e de confirmação (pino 1 no canto do ponto)', fill='black', font=fb)
d.text((20, 52), 'Cor = grupo do botão (KS). KI1–KI4 = coluna. Os outros pinos marcados servem para confirmar a orientação.', fill=(60, 60, 60), font=fs)

# enquadramento: onde fica o chip na placa
ctx = E.crop((600, 520, 3900, 2400)).resize((290, 165), Image.LANCZOS); dc = ImageDraw.Draw(ctx)
sx, sy = 290 / 3300, 165 / 1880
def P(x, y): return (x - 600) * sx, (y - 520) * sy
for (x, y, w, h, t, col) in [(2742, 1780, 210, 210, 'LC75854', (255, 214, 0)), (1975, 975, 330, 120, 'ficha do flat', (255, 255, 255)),
                              (2730, 870, 190, 170, 'HEF4894BT', (255, 255, 255))]:
    x0, y0 = P(x - w / 2, y - h / 2); x1, y1 = P(x + w / 2, y + h / 2)
    dc.rectangle([x0, y0, x1, y1], outline=col, width=3)
    dc.text((x0, y1 + 2), t, fill=col, font=ImageFont.truetype(B, 11), stroke_width=2, stroke_fill='black')
cv.paste(ctx, (6, 380))
d.text((6, 352), 'Onde fica o chip:', fill='black', font=fs)
top = cv.crop((0, 0, cv.width, 90)); rest = cv.crop((0, 320, cv.width, cv.height))
out = Image.new('RGB', (cv.width, 90 + rest.height), 'white'); out.paste(top, (0, 0)); out.paste(rest, (0, 90))
out = out.crop((0, 0, out.width, 1215))   # sem a margem branca de baixo
out.save(os.path.join(ROOT, 'analysis/crops/checklist/lc75854_botoes.jpg'), quality=90); print('ok', out.size)
