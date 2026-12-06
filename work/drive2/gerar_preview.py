#!/usr/bin/env python3
"""Gera work/drive2/preview.html a partir de post_ru.md (pré-visualização local do post do drive2.ru)."""
import html, os, re
D = os.path.dirname(os.path.abspath(__file__))
md = open(os.path.join(D, 'post_ru.md'), encoding='utf-8').read().splitlines()
title = md[0].lstrip('# ').strip()
body = []
for ln in md[1:]:
    ln = ln.strip()
    if not ln:
        continue
    m = re.match(r'\[ФОТО \d+: (.+)\]', ln)
    if m:
        cls = ' class="desenho"' if m.group(1).startswith('d') else ''
        body.append(f'<figure{cls}><img src="fotos/{m.group(1)}" alt=""></figure>')
    else:
        body.append(f'<p>{html.escape(ln)}</p>')
page = f'''<!DOCTYPE html><html lang="ru"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1">
<title>{html.escape(title)}</title>
<style>body{{margin:0;background:#eef0f2;font:17px/1.55 Georgia,"PT Serif",serif;color:#222}}
main{{max-width:760px;margin:24px auto;background:#fff;padding:28px 36px 40px;border-radius:6px;box-shadow:0 1px 4px rgba(0,0,0,.12)}}
.meta{{font:14px system-ui,sans-serif;color:#8a8f94;margin-bottom:6px}}
h1{{font:700 28px/1.25 system-ui,sans-serif;margin:0 0 22px}}
figure{{margin:22px -36px}}figure.desenho{{margin:22px 0;border:1px solid #e3e6e8}}img{{display:block;width:100%}}p{{margin:0 0 16px}}
.aviso{{max-width:760px;margin:16px auto 0;font:14px system-ui,sans-serif;color:#555}}</style></head><body>
<p class="aviso">Pré-visualização local do post para o drive2.ru (não publicado).</p>
<main><div class="meta">Бортжурнал · Audi</div><h1>{html.escape(title)}</h1>
{chr(10).join(body)}
</main></body></html>'''
open(os.path.join(D, 'preview.html'), 'w', encoding='utf-8').write(page)
missing = [f for f in re.findall(r'fotos/([^"]+)', page) if not os.path.exists(os.path.join(D, 'fotos', f))]
print('imagens:', len(re.findall('<figure', page)), 'em falta:', missing)
