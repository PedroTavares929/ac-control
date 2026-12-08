#!/usr/bin/env python3
"""Pequeno comando para o Pixel por adb: carregar em elementos da app pelo nome e tirar capturas.

Uso (sempre com python3 -I):
  pixel.py lista                      mostra os elementos do ecrã (texto/descrição e posição)
  pixel.py toca "Texto"               carrega no primeiro elemento cujo texto ou descrição contém "Texto"
  pixel.py toca "Texto" 2             … no segundo
  pixel.py xy 670 1500                carrega num ponto
  pixel.py desliza 670 2200 670 800   desliza
  pixel.py captura nome.png           guarda a captura inteira
"""
import re
import subprocess
import sys
import time

TMP = '/sdcard/ui.xml'


def adb(*args, **kw):
    return subprocess.run(['adb', *args], capture_output=True, **kw)


def elementos():
    adb('shell', 'uiautomator', 'dump', TMP)
    xml = adb('exec-out', 'cat', TMP).stdout.decode('utf-8', 'replace')
    out = []
    for m in re.finditer(r'<node [^>]*?>', xml):
        n = m.group(0)
        texto = re.search(r' text="([^"]*)"', n)
        desc = re.search(r' content-desc="([^"]*)"', n)
        caixa = re.search(r' bounds="\[(\d+),(\d+)\]\[(\d+),(\d+)\]"', n)
        rotulo = ((texto.group(1) if texto else '') + ' ' + (desc.group(1) if desc else '')).strip()
        rotulo = rotulo.replace('&#10;', ' / ').replace('&amp;', '&')
        if rotulo and caixa:
            x1, y1, x2, y2 = map(int, caixa.groups())
            out.append((rotulo, (x1 + x2) // 2, (y1 + y2) // 2))
    return out


def main():
    cmd = sys.argv[1]
    if cmd == 'lista':
        for r, x, y in elementos():
            print(f'{x:5d} {y:5d}  {r[:80]}')
    elif cmd == 'toca':
        alvo, n = sys.argv[2], int(sys.argv[3]) if len(sys.argv) > 3 else 1
        achados = [(r, x, y) for r, x, y in elementos() if alvo.lower() in r.lower()]
        if len(achados) < n:
            sys.exit(f'não encontrei "{alvo}"')
        r, x, y = achados[n - 1]
        adb('shell', 'input', 'tap', str(x), str(y))
        print(f'toquei em "{r[:60]}" ({x},{y})')
        time.sleep(0.8)
    elif cmd == 'xy':
        adb('shell', 'input', 'tap', sys.argv[2], sys.argv[3])
        time.sleep(0.8)
    elif cmd == 'desliza':
        adb('shell', 'input', 'swipe', *sys.argv[2:6], '350')
        time.sleep(0.8)
    elif cmd == 'captura':
        with open(sys.argv[2], 'wb') as f:
            f.write(adb('exec-out', 'screencap', '-p').stdout)
        print('captura', sys.argv[2])


if __name__ == '__main__':
    main()
