"""Junta os frames do ambiente_test (CAPTURAS=1) numa folha por estado, recortados à cabine."""
import collections, pathlib
from PIL import Image, ImageDraw

aqui = pathlib.Path(__file__).parent
grupos = collections.defaultdict(list)
for png in sorted((aqui / 'frames').glob('*.png')):
    nome, ms = png.stem.rsplit('_', 1)
    x, y, w, h = map(float, png.with_suffix('.txt').read_text().split())
    grupos[nome].append((int(ms), Image.open(png).crop((int(x), int(y), int(x + w), int(y + h)))))
for nome, fs in grupos.items():
    w, h = fs[0][1].size
    folha = Image.new('RGB', (len(fs) * (w + 16) + 16, h + 56), (10, 14, 20))
    d = ImageDraw.Draw(folha)
    for k, (ms, img) in enumerate(fs):
        folha.paste(img, (16 + k * (w + 16), 44))
        d.text((16 + k * (w + 16), 16), f'{nome}  {ms} ms', fill=(200, 205, 215))
    folha.save(aqui / f'{nome}.png')
    print(nome, folha.size)
