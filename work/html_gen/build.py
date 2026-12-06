#!/usr/bin/env python3
"""Gera RELATORIO.html (relatório visual) a partir de template + SVGs desenhados aqui."""
import os

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
PINOF = {"KS3": 46, "KS4": 47, "KS5": 48, "KS6": 49, "KI1": 50, "KI2": 51, "KI3": 52, "KI4": 53}  # ponto onde soldar = pino do LC75854
INK = "#1C2226"; MUTED = "#5D666B"; PCB = "#1E6A4C"; GOLD = "#9A6B12"; RED = "#C8281F"; LINE = "#B9C1BD"


def resistor(x, y, label, vertical=False, color=INK):
    if vertical:
        return (f'<rect x="{x-6}" y="{y-17}" width="12" height="34" fill="#fff" stroke="{color}" stroke-width="1.6"/>'
                f'<text x="{x+12}" y="{y+4}" class="s">{label}</text>')
    return (f'<rect x="{x-17}" y="{y-6}" width="34" height="12" fill="#fff" stroke="{color}" stroke-width="1.6"/>'
            f'<text x="{x}" y="{y-11}" class="s" text-anchor="middle">{label}</text>')


def svg_bus():
    o = []
    # placa principal
    o.append(f'<rect x="10" y="30" width="230" height="430" rx="6" class="board"/>')
    o.append('<text x="24" y="56" class="h">Placa principal</text>')
    o.append('<rect x="24" y="92" width="120" height="330" rx="4" fill="#fff" stroke="#8C9590"/>')
    o.append('<text x="84" y="262" class="s" text-anchor="middle" transform="rotate(-90 84 262)">MC9S12DG256 (lógica a 5 V)</text>')
    # flat
    o.append('<rect x="300" y="60" width="64" height="400" rx="4" fill="#E7D9B4" stroke="#8B7440"/>')
    o.append('<text x="332" y="50" class="h" text-anchor="middle">Flat</text>')
    # placa frontal
    o.append('<rect x="410" y="20" width="580" height="450" rx="6" class="board"/>')
    o.append('<text x="980" y="44" class="h" text-anchor="end">Placa frontal</text>')
    # LC75854
    o.append('<rect x="650" y="62" width="150" height="150" rx="4" fill="#fff" stroke="#8C9590"/>')
    o.append('<text x="725" y="230" class="h" text-anchor="middle">LC75854</text>')
    # HEF
    o.append('<rect x="650" y="240" width="150" height="150" rx="4" fill="#fff" stroke="#8C9590"/>')
    o.append('<text x="725" y="408" class="h" text-anchor="middle">HEF4894BT</text>')
    rows = [  # nome, contacto flat, y, cor, destino
        ("DATA", 16, 85, INK), ("CLOCK", 7, 115, INK), ("CE", 8, 150, PCB), ("DO", 17, 185, PCB),
        ("STR", 3, 330, GOLD), ("OE", 4, 360, GOLD), ("5 V", 13, 410, MUTED), ("GND", 2, 440, MUTED)]
    for name, c, y, col in rows:
        w = 3 if col == INK else 2
        o.append(f'<line x1="144" y1="{y}" x2="300" y2="{y}" stroke="{col}" stroke-width="{w}"/>')
        o.append(f'<text x="152" y="{y-6}" class="s" fill="{col}">{name}</text>')
        o.append(f'<circle cx="332" cy="{y}" r="11" fill="#fff" stroke="#8B7440"/>')
        o.append(f'<text x="332" y="{y+4}" class="n" text-anchor="middle">{c}</text>')
    # LC lines (100 ohm each)
    lc = [("DI", 85, INK), ("CL", 115, INK), ("CE", 150, PCB), ("DO", 185, PCB)]
    for pin, y, col in lc:
        w = 3 if col == INK else 2
        o.append(f'<line x1="364" y1="{y}" x2="650" y2="{y}" stroke="{col}" stroke-width="{w}"/>')
        o.append(resistor(600, y, "100 Ω", color=col))
        o.append(f'<text x="658" y="{y+4}" class="s">{pin}</text>')
    o.append('<text x="790" y="89" class="s" text-anchor="end">64</text><text x="790" y="119" class="s" text-anchor="end">63</text>')
    o.append('<text x="790" y="154" class="s" text-anchor="end">62</text><text x="790" y="189" class="s" text-anchor="end">61</text>')
    # DO pull-up (front board side)
    o.append(f'<line x1="630" y1="185" x2="630" y2="200" stroke="{PCB}" stroke-width="2"/>')
    o.append(f'<circle cx="630" cy="185" r="3.5" fill="{PCB}"/>')
    o.append(f'<rect x="624" y="200" width="12" height="26" fill="#fff" stroke="{PCB}" stroke-width="1.6"/>')
    o.append(f'<line x1="630" y1="226" x2="630" y2="236" stroke="{PCB}" stroke-width="2"/>')
    o.append(f'<line x1="545" y1="150" x2="545" y2="200" stroke="{PCB}" stroke-width="2"/>')
    o.append(f'<circle cx="545" cy="150" r="3.5" fill="{PCB}"/>')
    o.append(f'<rect x="539" y="200" width="12" height="26" fill="#fff" stroke="{PCB}" stroke-width="1.6"/>')
    o.append(f'<line x1="545" y1="226" x2="545" y2="236" stroke="{PCB}" stroke-width="2"/>')
    o.append(f'<line x1="545" y1="236" x2="630" y2="236" stroke="{PCB}" stroke-width="2"/>')
    o.append('<text x="530" y="222" class="s" text-anchor="end">pull-ups ≈10 kΩ</text>')
    o.append('<text x="530" y="236" class="s" text-anchor="end">para 5 V (CE e DO)</text>')
    # branches to HEF (D from DATA, CP from CLOCK) via 1k
    for xj, ysrc, ydst, pin in ((450, 85, 262, "D"), (475, 115, 292, "CP")):
        o.append(f'<circle cx="{xj}" cy="{ysrc}" r="4" fill="{INK}"/>')
        o.append(f'<line x1="{xj}" y1="{ysrc}" x2="{xj}" y2="{ydst}" stroke="{INK}" stroke-width="3"/>')
        o.append(f'<line x1="{xj}" y1="{ydst}" x2="650" y2="{ydst}" stroke="{INK}" stroke-width="3"/>')
        o.append(resistor(580, ydst, "1 kΩ"))
        o.append(f'<text x="658" y="{ydst+4}" class="s">{pin}</text>')
    o.append('<text x="790" y="266" class="s" text-anchor="end">2</text><text x="790" y="296" class="s" text-anchor="end">3</text>')
    for pin, y, num in (("STR", 330, 1), ("OE", 360, 19)):
        o.append(f'<line x1="364" y1="{y}" x2="650" y2="{y}" stroke="{GOLD}" stroke-width="2"/>')
        o.append(resistor(580, y, "1 kΩ", color=GOLD))
        o.append(f'<text x="658" y="{y+4}" class="s">{pin}</text>')
        o.append(f'<text x="790" y="{y+4}" class="s" text-anchor="end">{num}</text>')
    # power
    o.append(f'<line x1="364" y1="410" x2="520" y2="410" stroke="{MUTED}" stroke-width="2"/>')
    o.append(f'<line x1="364" y1="440" x2="520" y2="440" stroke="{MUTED}" stroke-width="2"/>')
    o.append('<text x="528" y="414" class="s">VDD de LC (56) e HEF (20)</text>')
    o.append('<text x="528" y="444" class="s">GND de LC (59) e HEF (10)</text>')
    # outputs
    o.append(f'<line x1="800" y1="110" x2="840" y2="110" stroke="{MUTED}" stroke-width="2" marker-end="url(#arr)"/>')
    o.append('<text x="846" y="104" class="s">3 visores LCD</text>')
    o.append(f'<line x1="800" y1="170" x2="840" y2="170" stroke="{MUTED}" stroke-width="2" marker-start="url(#arr)"/>')
    o.append('<text x="846" y="166" class="s">16 teclas</text><text x="846" y="181" class="s">(matriz KS × KI)</text>')
    o.append(f'<line x1="800" y1="315" x2="840" y2="315" stroke="{MUTED}" stroke-width="2" marker-end="url(#arr)"/>')
    o.append('<text x="846" y="311" class="s">10 LEDs de estado</text><text x="846" y="326" class="s">(saídas open-drain)</text>')
    defs = (f'<defs><marker id="arr" viewBox="0 0 10 10" refX="9" refY="5" markerWidth="7" markerHeight="7" orient="auto-start-reverse">'
            f'<path d="M0,0 L10,5 L0,10 z" fill="{MUTED}"/></marker></defs>')
    return (f'<svg viewBox="0 0 1000 480" role="img" aria-labelledby="t-bus"><title id="t-bus">Topologia do bus entre as duas placas</title>'
            + defs + "".join(o) + "</svg>")


def wave(points, y, col=INK, w=2):
    """points: list of (x, level) with level 1=high 0=low; draws square wave."""
    hi, lo = y - 14, y + 14
    d = []
    for i, (x, lv) in enumerate(points):
        yy = hi if lv else lo
        if i == 0:
            d.append(f"M{x},{yy}")
        else:
            prev = hi if points[i - 1][1] else lo
            d.append(f"L{x},{prev} L{x},{yy}")
    return f'<path d="{" ".join(d)}" fill="none" stroke="{col}" stroke-width="{w}"/>'


def clocks(x0, n, period, y, end):
    pts = [(x0 - 20, 0)]
    for i in range(n):
        x = x0 + i * period
        pts += [(x, 0), (x + period / 2, 1), (x + period, 0)]
    pts.append((end, 0))
    # convert to transitions
    clean = []
    for p in pts:
        if not clean or clean[-1][1] != p[1]:
            clean.append(p)
    clean.append((end, 0))
    return clean


def bus(x1, x2, y, label, col=INK):
    hi, lo = y - 14, y + 14
    return (f'<path d="M{x1},{y} L{x1+8},{hi} L{x2-8},{hi} L{x2},{y} L{x2-8},{lo} L{x1+8},{lo} Z" fill="#fff" stroke="{col}" stroke-width="1.8"/>'
            f'<text x="{(x1+x2)/2}" y="{y+5}" class="s" text-anchor="middle">{label}</text>')


def svg_ccb():
    o = []
    ys = {"CE": 60, "CL": 120, "DI": 180, "DO": 240}
    for k, y in ys.items():
        o.append(f'<text x="14" y="{y+5}" class="h">{k}</text>')
        o.append(f'<line x1="60" y1="{y}" x2="990" y2="{y}" stroke="#E3E7E4"/>')
    # Phase A: display write (x 80..470)
    o.append(wave([(70, 1), (100, 0), (260, 1), (450, 0), (480, 0)], ys["CE"], PCB))
    a = [(70, 0)]
    for i in range(8):
        x = 110 + i * 18; a += [(x, 1), (x + 9, 0)]
    for i in range(9):
        x = 280 + i * 18; a += [(x, 1), (x + 9, 0)]
    a.append((480, 0))
    o.append(wave(a, ys["CL"]))
    o.append(f'<text x="366" y="{ys["CL"]-22}" class="s" text-anchor="middle">56 bits de dados</text>')
    o.append('<path d="M60,180 L104,180" stroke="#1C2226" stroke-width="2"/>')
    o.append(bus(104, 256, ys["DI"], "endereço 0x42"))
    o.append(bus(274, 450, ys["DI"], "D1…D44 + controlo"))
    o.append(wave([(60, 1), (480, 1)], ys["DO"], MUTED))
    o.append('<text x="270" y="290" class="s" text-anchor="middle">Escrita no display: 4 transferências seguidas, todas em menos de 30 ms</text>')
    # Phase B: key read (x 520..990)
    o.append(f'<line x1="500" y1="20" x2="500" y2="300" stroke="{LINE}" stroke-dasharray="4 4"/>')
    o.append(wave([(520, 1), (600, 0), (760, 1), (960, 0), (990, 0)], ys["CE"], PCB))
    b = [(520, 0)]
    for i in range(8):
        x = 610 + i * 18; b += [(x, 1), (x + 9, 0)]
    for i in range(9):
        x = 780 + i * 18; b += [(x, 1), (x + 9, 0)]
    b.append((990, 0))
    o.append(wave(b, ys["CL"]))
    o.append(f'<text x="946" y="{ys["CL"]+5}" class="s">…</text>')
    o.append(bus(604, 756, ys["DI"], "endereço 0x43"))
    o.append(wave([(520, 1), (545, 0), (760, 0)], ys["DO"], RED))
    o.append(f'<text x="560" y="{ys["DO"]-22}" class="s" fill="{RED}">DO desce: há tecla</text>')
    o.append(bus(772, 958, ys["DO"], "KD1…KD30 + SA", RED))
    o.append(wave([(958, 1), (990, 1)], ys["DO"], MUTED))
    o.append('<text x="745" y="290" class="s" text-anchor="middle">Leitura de teclas: só com CE em baixo o DO tem significado</text>')
    o.append(f'<text x="180" y="{ys["CE"]-22}" class="s" text-anchor="middle" fill="{PCB}">CE em baixo durante o endereço</text>')
    return ('<svg viewBox="0 0 1000 300" role="img" aria-labelledby="t-ccb"><title id="t-ccb">Protocolo CCB do LC75854</title>'
            + "".join(o) + "</svg>")


def box(x, y, w, h, title, lines=(), fill="#fff", stroke="#8C9590", tcol=INK):
    s = f'<rect x="{x}" y="{y}" width="{w}" height="{h}" rx="6" fill="{fill}" stroke="{stroke}" stroke-width="1.6"/>'
    s += f'<text x="{x+14}" y="{y+26}" class="h" fill="{tcol}">{title}</text>'
    for i, l in enumerate(lines):
        s += f'<text x="{x+14}" y="{y+48+i*18}" class="s">{l}</text>'
    return s


def svg_esp():
    o = []
    o.append(box(10, 30, 210, 250, "Flat (escutar)", ["C3  DATA (16)", "B3  CLOCK (7)", "B2  CE (8)", "C2  DO (17)", "B7  STR (3)", "B6  OE (4)", "B8  GND (2)"], fill="#F3EBD3", stroke="#8B7440"))
    o.append(box(300, 70, 210, 150, "SN74LVC245A", ["alimentado a 3,3 V", "sentido fixo A → B", "aceita entradas de 5 V", "6 canais usados"]))
    o.append(box(600, 30, 200, 250, "ESP32", ["GPIO 25  DATA", "GPIO 26  CLOCK", "GPIO 27  CE", "GPIO 32  DO", "GPIO 33  STR", "GPIO 23  OE", "GPIO x   optos"], fill="#E5EFEA", stroke=PCB))
    o.append(box(860, 100, 130, 100, "Telemóvel", ["app por BLE"]))
    for y in (110, 140, 170):
        o.append(f'<line x1="220" y1="{y}" x2="300" y2="{y}" stroke="{INK}" stroke-width="2" marker-end="url(#a2)"/>')
        o.append(f'<line x1="510" y1="{y}" x2="600" y2="{y}" stroke="{INK}" stroke-width="2" marker-end="url(#a2)"/>')
    o.append(f'<line x1="800" y1="150" x2="860" y2="150" stroke="{PCB}" stroke-width="2" marker-end="url(#a2)" marker-start="url(#a2)"/>')
    o.append('<text x="830" y="140" class="s" text-anchor="middle">BLE</text>')
    # write path
    o.append(box(560, 330, 280, 110, "Optoacopladores / PhotoMOS", ["1 por botão a controlar", "fecham o contacto ≥ 50 ms"]))
    o.append(box(150, 330, 330, 110, "Teclas da placa frontal", ["em paralelo com cada tecla (KSn ↔ KIm)", "o LC75854 lê-as como um dedo"], fill="#F3EBD3", stroke="#8B7440"))
    o.append(f'<line x1="700" y1="280" x2="700" y2="330" stroke="{RED}" stroke-width="2" marker-end="url(#a2r)"/>')
    o.append(f'<line x1="560" y1="385" x2="480" y2="385" stroke="{RED}" stroke-width="2" marker-end="url(#a2r)"/>')
    o.append(f'<text x="712" y="310" class="s" fill="{RED}">escrever</text>')
    o.append(f'<text x="400" y="60" class="s" text-anchor="middle" fill="{INK}">ler</text>')
    defs = (f'<defs><marker id="a2" viewBox="0 0 10 10" refX="9" refY="5" markerWidth="7" markerHeight="7" orient="auto-start-reverse"><path d="M0,0 L10,5 L0,10 z" fill="{INK}"/></marker>'
            f'<marker id="a2r" viewBox="0 0 10 10" refX="9" refY="5" markerWidth="7" markerHeight="7" orient="auto-start-reverse"><path d="M0,0 L10,5 L0,10 z" fill="{RED}"/></marker></defs>')
    return ('<svg viewBox="0 0 1000 460" role="img" aria-labelledby="t-esp"><title id="t-esp">Ligação proposta do ESP32</title>'
            + defs + "".join(o) + "</svg>")




COL = {"preto": "#1a1a1a", "castanho": "#7a4a1e", "vermelho": "#d42a1e", "laranja": "#f07c00", "amarelo": "#f2cc0c",
       "verde": "#2a9d3a", "azul": "#2a5fd0", "violeta": "#8a3fc8", "cinzento": "#8a8a8a", "branco": "#ffffff"}
BANDS = {"220 Ω": ["vermelho", "vermelho", "preto", "preto", "castanho"],
         "470 Ω": ["amarelo", "violeta", "preto", "preto", "castanho"],
         "1 kΩ": ["castanho", "preto", "preto", "castanho", "castanho"],
         "2 kΩ": ["vermelho", "preto", "preto", "castanho", "castanho"],
         "4,7 kΩ": ["amarelo", "violeta", "preto", "castanho", "castanho"],
         "22 kΩ": ["vermelho", "vermelho", "preto", "vermelho", "castanho"],
         "47 kΩ": ["amarelo", "violeta", "preto", "vermelho", "castanho"],
         "47,5 kΩ": ["amarelo", "violeta", "verde", "vermelho", "castanho"]}


def res_h(cx, cy, val, scale=1.0, label=True, label_dy=-14):
    """Resistência horizontal com riscas (corpo azul como as do kit)."""
    w, h = 50 * scale, 16 * scale
    x0, y0 = cx - w / 2, cy - h / 2
    o = [f'<rect x="{x0}" y="{y0}" width="{w}" height="{h}" rx="{h/2}" fill="#86c5e8" stroke="#2c5f80" stroke-width="1.2"/>']
    offs = [0.20, 0.32, 0.44, 0.56, 0.80]
    for c, f in zip(BANDS[val], offs):
        o.append(f'<rect x="{x0 + w*f - 2.5*scale}" y="{y0}" width="{5*scale}" height="{h}" fill="{COL[c]}" stroke="#333" stroke-width="0.4"/>')
    if label:
        o.append(f'<text x="{cx}" y="{cy + label_dy*scale}" class="s" text-anchor="middle">{val}</text>')
    return "".join(o)


def res_v(cx, cy, val, label=True):
    """Resistência vertical com riscas."""
    w, h = 16, 44
    x0, y0 = cx - w / 2, cy - h / 2
    o = [f'<rect x="{x0}" y="{y0}" width="{w}" height="{h}" rx="8" fill="#86c5e8" stroke="#2c5f80" stroke-width="1.2"/>']
    offs = [0.20, 0.32, 0.44, 0.56, 0.80]
    for c, f in zip(BANDS[val], offs):
        o.append(f'<rect x="{x0}" y="{y0 + h*f - 2.5}" width="{w}" height="5" fill="{COL[c]}" stroke="#333" stroke-width="0.4"/>')
    if label:
        o.append(f'<text x="{cx + 14}" y="{cy + 5}" class="s">{val}</text>')
    return "".join(o)


def res_kit_table():
    rows = [("1 kΩ", 3, "em série: DATA, CLOCK, STR"), ("2 kΩ", 3, "ao GND: DATA, CLOCK, STR"),
            ("22 kΩ", 2, "em série: CE, DO"), ("47 kΩ", 3, "ao GND: CE, DO + base do transístor"),
            ("4,7 kΩ", 1, "do GPIO 13 à base do transístor")]
    out = ['<div class="tbl"><table class="kit"><thead><tr><th>Como é</th><th>Valor</th><th>Qtd</th><th>Para quê</th></tr></thead><tbody>']
    for val, q, use in rows:
        svg = f'<svg viewBox="0 0 170 40" class="res" role="img" aria-label="{val}: ' + ", ".join(BANDS[val]) + '">' \
              f'<line x1="2" y1="20" x2="168" y2="20" stroke="#999" stroke-width="3"/>' + res_h(85, 20, val, scale=2.2, label=False) + '</svg>'
        names = " · ".join(BANDS[val])
        out.append(f'<tr><td>{svg}<div class="bandnames">{names}</div></td><td><b>{val}</b></td><td class="num">{q}</td><td>{use}</td></tr>')
    out.append('</tbody></table></div>')
    return "".join(out)


def svg_bc817():
    G = "#1C2226"; Y = "#C9A400"; PCB = "#1E6A4C"
    o = []
    # pacote SOT-23 visto de cima
    o.append('<rect x="120" y="110" width="160" height="90" rx="8" fill="#2b2b2b" stroke="#000" stroke-width="2"/>')
    o.append('<text x="200" y="168" text-anchor="middle" style="font:700 34px Barlow,sans-serif;fill:#e8e8e8">6B</text>')
    o.append('<rect x="186" y="50" width="28" height="60" fill="#c9c9c9" stroke="#777" stroke-width="1.5"/>')
    o.append('<rect x="138" y="200" width="28" height="60" fill="#c9c9c9" stroke="#777" stroke-width="1.5"/>')
    o.append('<rect x="234" y="200" width="28" height="60" fill="#c9c9c9" stroke="#777" stroke-width="1.5"/>')
    def tag(x, y, t1, t2, col, anchor="middle"):
        return (f'<rect x="{x-82}" y="{y-20}" width="164" height="44" rx="6" fill="{col}"/>'
                f'<text x="{x}" y="{y-1}" text-anchor="middle" style="font:700 16px Barlow,sans-serif;fill:#fff">{t1}</text>'
                f'<text x="{x}" y="{y+17}" text-anchor="middle" style="font:500 14px Barlow,sans-serif;fill:#fff">{t2}</text>')
    o.append(f'<line x1="200" y1="50" x2="200" y2="32" stroke="{Y}" stroke-width="3"/>')
    o.append(tag(200, 14, "3 · COLETOR (C)", "→ fio do DO (C2)", "#a88800"))
    o.append(f'<line x1="152" y1="260" x2="110" y2="300" stroke="{PCB}" stroke-width="3"/>')
    o.append(tag(100, 322, "1 · BASE (B)", "→ 4,7 kΩ → GPIO 13", PCB))
    o.append(f'<line x1="248" y1="260" x2="290" y2="300" stroke="{G}" stroke-width="3"/>')
    o.append(tag(300, 322, "2 · EMISSOR (E)", "→ GND", G))
    o.append('<text x="200" y="372" text-anchor="middle" class="s">visto de cima, com a marcação virada para ti</text>')
    # símbolo
    bx = 470
    o.append(f'<line x1="{bx}" y1="150" x2="{bx}" y2="210" stroke="{G}" stroke-width="5"/>')
    o.append(f'<path d="M{bx},168 L{bx+40},140 V90" fill="none" stroke="{Y}" stroke-width="3"/>')
    o.append(f'<path d="M{bx},192 L{bx+40},220 V270" fill="none" stroke="{G}" stroke-width="3"/>')
    o.append(f'<path d="M{bx+40},220 L{bx+24},218 M{bx+40},220 L{bx+32},206" fill="none" stroke="{G}" stroke-width="3"/>')
    o.append(f'<path d="M{bx+40},270 V282 M{bx+28},282 H{bx+52} M{bx+32},288 H{bx+48} M{bx+36},294 H{bx+44}" fill="none" stroke="{G}" stroke-width="2.5"/>')
    o.append(f'<text x="{bx+50}" y="100" class="s">C → DO (C2)</text>')
    o.append(f'<text x="{bx+50}" y="262" class="s">E → GND</text>')
    o.append(f'<line x1="{bx-120}" y1="180" x2="{bx}" y2="180" stroke="{PCB}" stroke-width="3"/>')
    o.append(res_h(bx - 70, 180, "4,7 kΩ", label=True))
    o.append(f'<text x="{bx-128}" y="184" class="s" text-anchor="end">GPIO 13</text>')
    o.append(f'<circle cx="{bx-30}" cy="180" r="4" fill="{PCB}"/><line x1="{bx-30}" y1="180" x2="{bx-30}" y2="222" stroke="{G}" stroke-width="2"/>')
    o.append(res_v(bx - 30, 244, "47 kΩ", label=False))
    o.append(f'<text x="{bx-44}" y="248" class="s" text-anchor="end">47 kΩ</text>')
    o.append(f'<path d="M{bx-30},266 V280 M{bx-42},280 H{bx-18} M{bx-38},286 H{bx-22} M{bx-34},292 H{bx-26}" fill="none" stroke="{G}" stroke-width="2.5"/>')
    o.append(f'<text x="540" y="322" class="s" text-anchor="middle">o mesmo circuito, em esquema</text>')
    return ('<svg viewBox="0 -34 640 424" role="img" aria-labelledby="t-bc"><title id="t-bc">BC817: pernas e ligações</title>' + "".join(o) + "</svg>")


def svg_test():
    o = []
    G = "#1C2226"; RED = "#C8281F"; PCB = "#1E6A4C"; Y = "#C9A400"
    def gnd(x, y):
        return f'<path d="M{x},{y} V{y+8} M{x-10},{y+8} H{x+10} M{x-6},{y+13} H{x+6} M{x-3},{y+18} H{x+3}" fill="none" stroke="{G}" stroke-width="2"/>'
    SP = 110; Y0 = 145
    rows = [("DATA · C3", "verde, lado 4 fios", "#2E8B57", "1 kΩ", "2 kΩ", "GPIO 25"),
            ("CLOCK · B3", "verde, lado 5 fios", "#2E8B57", "1 kΩ", "2 kΩ", "GPIO 26"),
            ("CE · B2", "vermelho, lado 5 fios", "#C0392B", "22 kΩ", "47 kΩ", "GPIO 27"),
            ("DO · C2", "amarelo, lado 4 fios", Y, "22 kΩ", "47 kΩ", "GPIO 32"),
            ("STR · B7", "azul, lado 5 fios", "#2F5FC4", "1 kΩ", "2 kΩ", "GPIO 33")]
    yG = Y0 + SP * 5
    # caixas
    o.append(f'<rect x="10" y="60" width="250" height="{yG + 130 - 60}" rx="8" fill="#F3EBD3" stroke="#8B7440" stroke-width="1.6"/>')
    o.append('<text x="26" y="88" class="h">Fios do painel</text>')
    o.append(f'<rect x="720" y="60" width="200" height="{yG + 130 - 60}" rx="8" fill="#E5EFEA" stroke="{PCB}" stroke-width="1.8"/>')
    o.append('<text x="736" y="88" class="h">ESP32 DevKit</text><text x="736" y="106" class="s" fill="#5D666B">USB do portátil</text>')
    o.append('<text x="490" y="40" class="s" text-anchor="middle" fill="#5D666B">cada fio: resistência em série + resistência ao GND → o ESP32 recebe ~3,3 V</text>')
    for i, (lab, cor, col, r1, r2, gp) in enumerate(rows):
        y = Y0 + SP * i
        o.append(f'<text x="26" y="{y-4}" class="h">{lab}</text><text x="26" y="{y+14}" class="s" fill="#5D666B">fio {cor}</text>')
        o.append(f'<circle cx="252" cy="{y}" r="5" fill="{col}"/>')
        o.append(f'<line x1="252" y1="{y}" x2="320" y2="{y}" stroke="{col}" stroke-width="3.5"/>')
        o.append(f'<line x1="320" y1="{y}" x2="720" y2="{y}" stroke="{G}" stroke-width="2.5"/>')
        o.append(res_h(370, y, r1, scale=1.2, label_dy=-14))
        o.append(f'<circle cx="460" cy="{y}" r="4" fill="{G}"/>')
        o.append(f'<line x1="460" y1="{y}" x2="460" y2="{y+12}" stroke="{G}" stroke-width="2"/>')
        o.append(res_v(460, y + 34, r2))
        o.append(f'<line x1="460" y1="{y+56}" x2="460" y2="{y+62}" stroke="{G}" stroke-width="2"/>')
        o.append(gnd(460, y + 62))
        o.append(f'<text x="736" y="{y+5}" class="s"><tspan style="font-weight:600">{gp}</tspan> ← {lab.split(" ")[0]}</text>')
    o.append('<text x="26" y="' + str(yG + 4) + '" class="h">GND · B8</text><text x="26" y="' + str(yG + 22) + '" class="s" fill="#5D666B">fio preto, lado 5 fios</text>')
    o.append(f'<circle cx="252" cy="{yG}" r="5" fill="{G}"/><line x1="252" y1="{yG}" x2="720" y2="{yG}" stroke="{G}" stroke-width="3.5"/>')
    o.append(f'<text x="490" y="{yG-8}" class="s" text-anchor="middle">GND comum (ligar primeiro)</text>')
    o.append(f'<text x="736" y="{yG+5}" class="s" style="font-weight:600">GND</text>')
    o.append(f'<text x="26" y="{yG+50}" class="s" fill="{RED}" style="font-weight:600">Não ligar:</text>')
    o.append(f'<text x="26" y="{yG+68}" class="s" fill="{RED}">5 V · C6 (vermelho, lado 4 fios)</text>')
    o.append(f'<text x="26" y="{yG+86}" class="s" fill="{RED}">OE · B6 (amarelo, lado 5 fios)</text>')
    o.append(f'<text x="26" y="{yG+110}" class="s" fill="#5D666B">bancos (brancos): para depois</text>')
    o.append(f'<text x="736" y="{yG+60}" class="s" style="font-weight:600">GPIO 13</text><text x="736" y="{yG+78}" class="s">→ escrever (depois)</text>')
    # escrita pelo DO: BC817
    yDO = Y0 + SP * 3; yT = yG + 230; bx = 600
    o.append(f'<circle cx="290" cy="{yDO}" r="5" fill="{Y}"/>')
    o.append(f'<path d="M290,{yDO} V{yT-60} H{bx+30} V{yT-12}" fill="none" stroke="{Y}" stroke-width="3"/>')
    o.append(f'<text x="300" y="{yT-68}" class="s">derivação do fio do DO (antes da resistência de 22 kΩ)</text>')
    o.append(f'<circle cx="{bx+5}" cy="{yT}" r="46" fill="none" stroke="#777" stroke-width="1.4"/>')
    o.append(f'<line x1="{bx}" y1="{yT-25}" x2="{bx}" y2="{yT+25}" stroke="{G}" stroke-width="5"/>')
    o.append(f'<path d="M{bx},{yT-10} L{bx+30},{yT-30} V{yT-12}" fill="none" stroke="{G}" stroke-width="2.5"/>')
    o.append(f'<path d="M{bx},{yT+10} L{bx+30},{yT+30} V{yT+70}" fill="none" stroke="{G}" stroke-width="2.5"/>')
    o.append(f'<path d="M{bx+30},{yT+30} L{bx+15},{yT+28} M{bx+30},{yT+30} L{bx+23},{yT+16}" fill="none" stroke="{G}" stroke-width="2.5"/>')
    o.append(gnd(bx + 30, yT + 70))
    o.append(f'<line x1="{bx-130}" y1="{yT}" x2="{bx}" y2="{yT}" stroke="{PCB}" stroke-width="2.5"/>')
    o.append(res_h(bx - 95, yT, "4,7 kΩ", scale=1.2))
    o.append(f'<circle cx="{bx-60}" cy="{yT}" r="4" fill="{PCB}"/><line x1="{bx-60}" y1="{yT}" x2="{bx-60}" y2="{yT+20}" stroke="{G}" stroke-width="2"/>')
    o.append(res_v(bx - 60, yT + 42, "47 kΩ", label=False))
    o.append(f'<text x="{bx-76}" y="{yT+47}" class="s" text-anchor="end">47 kΩ</text>')
    o.append(gnd(bx - 60, yT + 64))
    o.append(f'<path d="M920,{yG+56} H960 V{yT+120} H{bx-160} V{yT} H{bx-130}" fill="none" stroke="{PCB}" stroke-width="2.5"/>')
    o.append(f'<text x="{bx-150}" y="{yT+112}" class="s" fill="{PCB}">do GPIO 13</text>')
    lx = 700
    o.append(f'<text x="{lx}" y="{yT-36}" class="h">BC817 (“6B”)</text>')
    o.append(f'<text x="{lx}" y="{yT-14}" class="s">3 · coletor → fio do DO</text>')
    o.append(f'<text x="{lx}" y="{yT+6}" class="s">1 · base ← 4,7 kΩ ← GPIO 13</text>')
    o.append(f'<text x="{lx}" y="{yT+26}" class="s">2 · emissor → GND</text>')
    o.append(f'<text x="{lx}" y="{yT+50}" class="s" fill="#5D666B">47 kΩ da base ao GND: fica</text>')
    o.append(f'<text x="{lx}" y="{yT+68}" class="s" fill="#5D666B">desligado enquanto o ESP32 arranca</text>')
    H = yT + 140
    return (f'<svg viewBox="0 0 1000 {H}" role="img" aria-labelledby="t-test"><title id="t-test">Montagem: ler o painel com divisores e escrever pelo DO com um BC817</title>'
            + "".join(o) + "</svg>")

MATRIX = {3: ["Recirculação", "ECON", "Recirc. auto", "Desemb. frente"],
          4: ["Ar ↑", "Ar → face", "Ar ↓ pés", "Desemb. trás"],
          5: ["Temp. esq. +", "Temp. esq. −", "Ventilação −", "AUTO esq."],
          6: ["Temp. dir. +", "Temp. dir. −", "Ventilação +", "AUTO dir."]}
KSCOL = {3: "#1E5AC8", 4: "#148C46", 5: "#DC6E00", 6: "#8C32B4"}


def svg_matrix():
    G = "#1C2226"; o = []
    x0, y0, dx, dy = 320, 90, 165, 110
    # chip
    o.append(f'<rect x="20" y="60" width="150" height="{4*dy+40}" rx="6" fill="#2b2b2b"/>')
    o.append('<text x="95" y="95" text-anchor="middle" style="font:700 18px Barlow,sans-serif;fill:#eee">LC75854</text>')
    for r, ks in enumerate((3, 4, 5, 6)):
        y = y0 + 40 + r * dy; c = KSCOL[ks]
        o.append(f'<text x="160" y="{y+5}" text-anchor="end" style="font:600 14px Barlow,sans-serif;fill:#eee">KS{ks} · pino {43+ks}</text>')
        o.append(f'<line x1="170" y1="{y}" x2="{x0+3*dx+60}" y2="{y}" stroke="{c}" stroke-width="5"/>')
        o.append(f'<text x="{x0+3*dx+70}" y="{y+5}" class="s" fill="{c}" style="font-weight:600">linha KS{ks}</text>')
    yb = y0 + 40 + 4 * dy
    for k in range(4):
        x = x0 + k * dx + 40
        o.append(f'<line x1="{x}" y1="{y0}" x2="{x}" y2="{yb+40}" stroke="{G}" stroke-width="3" stroke-dasharray="7 4"/>')
        o.append(f'<path d="M{x},{yb+40} V{yb+60} H120 V{y0+4*dy+60}" fill="none" stroke="{G}" stroke-width="3" stroke-dasharray="7 4" opacity=".0"/>')
        o.append(f'<text x="{x}" y="{y0-12}" text-anchor="middle" class="h">coluna KI{k+1}</text>')
        o.append(f'<text x="{x}" y="{yb+60}" text-anchor="middle" class="s">pino {50+k}</text>')
    for r, ks in enumerate((3, 4, 5, 6)):
        y = y0 + 40 + r * dy; c = KSCOL[ks]
        for k in range(4):
            x = x0 + k * dx + 40
            # botão: ligação da linha (diagonal) à coluna
            bx, by = x - 34, y
            o.append(f'<circle cx="{bx}" cy="{by}" r="5" fill="{c}"/>')
            o.append(f'<line x1="{bx}" y1="{by}" x2="{x-12}" y2="{by+26}" stroke="{G}" stroke-width="2.5"/>')
            o.append(f'<line x1="{x-6}" y1="{by+26}" x2="{x}" y2="{by+26}" stroke="{G}" stroke-width="2.5"/>')
            o.append(f'<circle cx="{x}" cy="{by+26}" r="4" fill="{G}"/>')
            o.append(f'<rect x="{x-152}" y="{by+34}" width="140" height="24" rx="4" fill="{c}" opacity=".12" stroke="{c}"/>')
            o.append(f'<text x="{x-82}" y="{by+51}" text-anchor="middle" class="s" style="font-weight:600">{MATRIX[ks][k]}</text>')
    o.append(f'<text x="20" y="{yb+110}" class="s">Cada botão liga a linha do seu grupo (KS) à coluna da sua posição (KI). O chip põe uma linha KS a 5 V de cada vez e vê em que coluna KI</text>')
    o.append(f'<text x="20" y="{yb+130}" class="s">aparece tensão: linha + coluna = botão. Ex.: KS5 a 5 V e tensão em KI1 → “Temp. esq. +” (KD = 5 × (KS − 1) + KI = 21).</text>')
    return (f'<svg viewBox="0 0 1000 {yb+145}" role="img" aria-labelledby="t-mx"><title id="t-mx">Matriz de teclas do LC75854: 4 linhas KS × 4 colunas KI</title>' + "".join(o) + "</svg>")


def svg_optos():
    G = "#1C2226"; PCB = "#1E6A4C"; o = []
    def opto(x, y, label, col):
        s = f'<rect x="{x}" y="{y}" width="96" height="46" rx="5" fill="#fff" stroke="#555" stroke-width="1.5"/>'
        s += f'<text x="{x+48}" y="{y+19}" text-anchor="middle" style="font:700 13px Barlow,sans-serif;fill:{col}">{label}</text>'
        s += f'<text x="{x+48}" y="{y+36}" text-anchor="middle" class="s">PC817</text>'
        return s
    nodeX = 560
    for i, ks in enumerate((3, 4, 5, 6)):
        y = 60 + i * 80; c = KSCOL[ks]
        o.append(f'<text x="20" y="{y+28}" class="h" fill="{c}">KS{ks}</text><text x="70" y="{y+28}" class="s">(pata KS de um botão do grupo)</text>')
        o.append(f'<line x1="290" y1="{y+23}" x2="330" y2="{y+23}" stroke="{c}" stroke-width="4"/>')
        o.append(opto(330, y, f"linha L{ks}", c))
        o.append(f'<path d="M426,{y+23} H{nodeX}" fill="none" stroke="{G}" stroke-width="2.5"/>')
        o.append(f'<text x="378" y="{y+62}" text-anchor="middle" class="s" fill="{PCB}">LED ← GPIO</text>')
    o.append(f'<line x1="{nodeX}" y1="83" x2="{nodeX}" y2="{60+3*80+23}" stroke="{G}" stroke-width="5"/>')
    o.append(f'<text x="{nodeX+8}" y="50" class="h">ponto comum</text>')
    for k in range(4):
        y = 60 + k * 80
        o.append(f'<path d="M{nodeX},{y+23} H620" fill="none" stroke="{G}" stroke-width="2.5"/>')
        o.append(opto(620, y, f"coluna C{k+1}", G))
        o.append(f'<line x1="716" y1="{y+23}" x2="770" y2="{y+23}" stroke="{G}" stroke-width="4"/>')
        o.append(f'<text x="778" y="{y+28}" class="h">KI{k+1}</text><text x="822" y="{y+28}" class="s">(pata KI)</text>')
        o.append(f'<text x="668" y="{y+62}" text-anchor="middle" class="s" fill="{PCB}">LED ← GPIO</text>')
    o.append('<text x="20" y="400" class="s">Para “Temp. esq. +” (KS5 · KI1) o ESP32 acende só o LED do L5 e do C1 durante ~120 ms: KS5 → ponto comum → KI1, como um dedo.</text>')
    o.append('<text x="20" y="420" class="s">Em cada PC817: coletor (pino 4) do lado da linha KS, emissor (pino 3) do lado da coluna KI. LED: GPIO → 470 Ω → pino 1; pino 2 → GND.</text>')
    o.append('<text x="20" y="440" class="s">Com os LEDs apagados os PC817 ficam abertos: os botões físicos funcionam como sempre, e se o ESP32 falhar o painel fica como de fábrica.</text>')
    return ('<svg viewBox="0 0 1000 455" role="img" aria-labelledby="t-op"><title id="t-op">Escrita sem cortar: 8 PC817 na matriz de teclas</title>' + "".join(o) + "</svg>")


def svg_pc817():
    G = "#1C2226"; PCB = "#1E6A4C"; RED = "#C8281F"; o = []
    def chip(x, y, title, col):
        s = f'<rect x="{x}" y="{y}" width="150" height="110" rx="6" fill="#2b2b2b"/>'
        s += f'<circle cx="{x+14}" cy="{y+14}" r="5" fill="#bbb"/>'
        s += f'<text x="{x+75}" y="{y+52}" text-anchor="middle" style="font:700 16px Barlow,sans-serif;fill:#eee">PC817</text>'
        s += f'<text x="{x+75}" y="{y+72}" text-anchor="middle" style="font:600 13px Barlow,sans-serif;fill:{col}">{title}</text>'
        for py, lab, side in ((y + 25, "1 (+)", "L"), (y + 85, "2 (−)", "L"), (y + 85, "3 E", "R"), (y + 25, "4 C", "R")):
            px = x - 18 if side == "L" else x + 150
            s += f'<rect x="{px}" y="{py-5}" width="18" height="10" fill="#c9c9c9" stroke="#777"/>'
            tx = x + 26 if side == "L" else x + 124
            s += f'<text x="{tx}" y="{py+4}" text-anchor="{"start" if side=="L" else "end"}" style="font:600 12px Barlow,sans-serif;fill:#ddd">{lab}</text>'
        return s
    # chip de linha
    o.append(chip(260, 60, "linha L5 (KS5)", "#DC6E00"))
    o.append(chip(260, 260, "coluna C1 (KI1)", "#eee"))
    # lado do LED (ESP32)
    o.append(f'<path d="M150,85 H200" stroke="{PCB}" stroke-width="2.5"/>')
    o.append(res_h(175, 85, "1 kΩ", scale=1.0, label=False) if False else res_h(175, 85, "4,7 kΩ", label=False) if False else '')
    for y, gp in ((85, "GPIO 18"), (285, "GPIO 21")):
        o.append(f'<text x="20" y="{y+5}" class="h" fill="{PCB}">{gp}</text>')
        o.append(f'<line x1="95" y1="{y}" x2="242" y2="{y}" stroke="{PCB}" stroke-width="2.5"/>')
        o.append(res_h(150, y, "470 Ω" if False else "4,7 kΩ", label=False).replace("4,7 kΩ", "") if False else "")
    # resistências de 470 Ω desenhadas à mão (o kit tem 470 Ω)
    for y in (85, 285):
        o.append(f'<rect x="125" y="{y-7}" width="50" height="14" rx="7" fill="#86c5e8" stroke="#2c5f80"/>')
        for f_, c in zip((0.2, 0.32, 0.44, 0.56, 0.8), ("#f2cc0c", "#8a3fc8", "#1a1a1a", "#1a1a1a", "#7a4a1e")):
            o.append(f'<rect x="{125+50*f_-2.5}" y="{y-7}" width="5" height="14" fill="{c}"/>')
        o.append(f'<text x="150" y="{y-12}" text-anchor="middle" class="s">470 Ω</text>')
        o.append(f'<path d="M242,{y+60} H215 V{y+78} M203,{y+78} H227 M207,{y+83} H223 M211,{y+88} H219" fill="none" stroke="{G}" stroke-width="2"/>')
        o.append(f'<text x="200" y="{y+108}" class="s" text-anchor="middle">GND do ESP32</text>')
    # lado do transístor (painel)
    o.append(f'<path d="M428,85 H470" stroke="#DC6E00" stroke-width="3"/>')
    o.append('<text x="478" y="80" class="h" fill="#DC6E00">pata KS de um botão</text><text x="478" y="98" class="s">do grupo laranja (KS5, ex.: Temp. esq. +)</text>')
    o.append(f'<path d="M428,145 H445 V285 H428" fill="none" stroke="{G}" stroke-width="3"/>')
    o.append(f'<circle cx="445" cy="215" r="5" fill="{G}"/><text x="458" y="220" class="h">ponto comum</text>')
    o.append('<text x="458" y="238" class="s">(também liga ao pino 3 de L3, L4, L6 e ao pino 4 de C2, C3, C4)</text>')
    o.append(f'<path d="M428,345 H470" stroke="{G}" stroke-width="3"/>')
    o.append('<text x="478" y="340" class="h">pata KI de um botão</text><text x="478" y="358" class="s">da coluna KI1 (ex.: Recirculação)</text>')
    o.append(f'<text x="20" y="440" class="s">Pinos: 1 = ânodo do LED (+), 2 = cátodo do LED (−), 3 = emissor (E), 4 = coletor (C). O ponto no chip marca o pino 1.</text>')
    o.append(f'<text x="20" y="460" class="s" fill="{RED}">O lado do LED (pinos 1 e 2) é do ESP32; o lado do transístor (pinos 3 e 4) é do painel. Não há ligação elétrica entre os dois lados.</text>')
    return ('<svg viewBox="0 0 1000 472" role="img" aria-labelledby="t-pc"><title id="t-pc">Como ligar um PC817 de linha e um de coluna</title>' + "".join(o) + "</svg>")


def svg_pc817_inside():
    G = "#1C2226"; PCB = "#1E6A4C"; o = []
    o.append('<rect x="250" y="30" width="420" height="230" rx="10" fill="#2b2b2b"/>')
    o.append('<text x="460" y="58" text-anchor="middle" style="font:700 17px Barlow,sans-serif;fill:#eee">dentro do PC817</text>')
    # LED
    o.append('<path d="M330,110 V200" stroke="#ddd" stroke-width="3"/>')
    o.append('<path d="M305,140 H355 L330,175 Z" fill="#E0372C" stroke="#E0372C"/>')
    o.append('<path d="M305,178 H355" stroke="#E0372C" stroke-width="4"/>')
    o.append('<text x="345" y="222" class="s" style="fill:#ddd">LED (um díodo que acende)</text>')
    # luz
    for dy in (0, 26):
        o.append(f'<path d="M375,{140+dy} L445,{140+dy}" stroke="#ffb02e" stroke-width="3"/><path d="M445,{140+dy} l-10,-6 v12 z" fill="#ffb02e"/>')
    o.append('<text x="410" y="125" text-anchor="middle" style="font:600 13px Barlow,sans-serif;fill:#ffb02e">luz</text>')
    # fototransístor
    o.append('<line x1="500" y1="125" x2="500" y2="185" stroke="#ddd" stroke-width="5"/>')
    o.append('<path d="M500,140 L560,105 V80 M500,170 L560,205 V230" fill="none" stroke="#ddd" stroke-width="3"/>')
    o.append('<path d="M560,205 l-14,-2 l6,-11 z" fill="#ddd"/>')
    o.append('<text x="565" y="160" style="font:13px Barlow,sans-serif;fill:#ddd">transístor</text><text x="565" y="176" style="font:13px Barlow,sans-serif;fill:#ddd">que conduz</text><text x="565" y="192" style="font:13px Barlow,sans-serif;fill:#ddd">com luz</text>')
    # pinos
    o.append(f'<path d="M330,110 V90 H200" stroke="{PCB}" stroke-width="3" fill="none"/><text x="60" y="95" class="h" fill="{PCB}">1 (+) ← GPIO</text>')
    o.append(f'<path d="M330,200 V250 H200" stroke="{G}" stroke-width="3" fill="none"/><text x="60" y="255" class="h">2 (−) → GND</text>')
    o.append(f'<path d="M560,80 V75 H720" stroke="#DC6E00" stroke-width="3" fill="none"/><text x="730" y="80" class="h" fill="#DC6E00">4 coletor ← lado com 5 V</text>')
    o.append(f'<path d="M560,230 V245 H720" stroke="{G}" stroke-width="3" fill="none"/><text x="730" y="250" class="h">3 emissor → lado que recebe</text>')
    o.append('<text x="20" y="300" class="s">ESP32 põe o GPIO a 3,3 V → o LED acende → a luz faz o transístor conduzir → os pinos 4 e 3 ficam ligados, como um botão carregado.</text>')
    o.append('<text x="20" y="320" class="s">GPIO a 0 V → LED apagado → pinos 4 e 3 abertos, como um botão solto. Os dois lados nunca se tocam eletricamente: só a luz passa.</text>')
    return ('<svg viewBox="0 0 1000 335" role="img" aria-labelledby="t-in"><title id="t-in">O que está dentro de um PC817</title>' + "".join(o) + "</svg>")


def svg_cut():
    G = "#1C2226"; PCB = "#1E6A4C"; RED = "#C8281F"; Y = "#C9A400"; o = []
    # placa frontal
    o.append('<rect x="10" y="40" width="280" height="300" rx="8" class="board"/>')
    o.append('<text x="26" y="66" class="h">Placa frontal</text>')
    o.append('<rect x="30" y="120" width="120" height="60" rx="4" fill="#2b2b2b"/><text x="90" y="155" text-anchor="middle" style="font:700 14px Barlow,sans-serif;fill:#eee">LC75854</text>')
    o.append(f'<path d="M150,150 H330" stroke="{Y}" stroke-width="4"/><text x="160" y="142" class="s">DO (lado dos botões)</text>')
    o.append(f'<path d="M220,150 V132 M220,100 V88" fill="none" stroke="{G}" stroke-width="2"/>')
    o.append('<rect x="214" y="100" width="12" height="32" fill="#fff" stroke="#555"/>')
    o.append('<text x="220" y="82" text-anchor="middle" class="s">5 V</text><text x="232" y="120" class="s">10 kΩ (já existe)</text>')
    # flat + corte
    o.append(f'<path d="M330,150 H430" stroke="{Y}" stroke-width="4"/>')
    o.append(f'<path d="M570,150 H670" stroke="{Y}" stroke-width="4"/>')
    o.append(f'<text x="500" y="160" text-anchor="middle" style="font:700 30px Barlow,sans-serif;fill:{RED}">✂</text>')
    o.append(f'<text x="500" y="105" text-anchor="middle" class="s" fill="{RED}" style="font-weight:600">corte no condutor do DO</text>')
    o.append(f'<path d="M430,150 L450,140 M550,160 L570,150" stroke="{Y}" stroke-width="4"/>')
    # relé
    o.append('<rect x="405" y="215" width="190" height="90" rx="6" fill="#e8eef8" stroke="#3a5a99"/>')
    o.append(f'<path d="M430,150 V240 H462 M570,150 V240 H538" fill="none" stroke="{Y}" stroke-width="3"/>')
    o.append('<circle cx="462" cy="240" r="4" fill="#3a5a99"/><circle cx="538" cy="240" r="4" fill="#3a5a99"/><path d="M462,240 L538,240" stroke="#3a5a99" stroke-width="4"/>')
    o.append('<text x="440" y="232" text-anchor="middle" class="s">COM</text><text x="560" y="232" text-anchor="middle" class="s">NC</text>')
    o.append('<text x="500" y="270" text-anchor="middle" class="h">relé (módulo Arduino)</text>')
    o.append('<text x="500" y="290" text-anchor="middle" class="s">fechado sem corrente</text>')
    # placa principal
    o.append('<rect x="670" y="40" width="300" height="300" rx="8" class="board"/>')
    o.append('<text x="686" y="66" class="h">Placa principal</text>')
    o.append('<rect x="830" y="120" width="120" height="60" rx="4" fill="#2b2b2b"/><text x="890" y="155" text-anchor="middle" style="font:700 14px Barlow,sans-serif;fill:#eee">MCU</text>')
    o.append(f'<path d="M670,150 H830" stroke="{Y}" stroke-width="4"/><text x="680" y="142" class="s">DO (lado da centralina)</text>')
    # ESP32
    o.append(f'<rect x="300" y="380" width="400" height="120" rx="8" fill="#E5EFEA" stroke="{PCB}" stroke-width="1.8"/>')
    o.append('<text x="316" y="406" class="h">ESP32</text>')
    o.append(f'<path d="M380,150 V380" stroke="{PCB}" stroke-width="2.5" stroke-dasharray="6 4"/><text x="316" y="436" class="s">GPIO 32 lê o DO dos botões</text><text x="316" y="452" class="s">(divisor 22k/47k, já montado)</text>')
    o.append(f'<path d="M620,150 V380" stroke="{PCB}" stroke-width="2.5" stroke-dasharray="6 4"/><text x="520" y="436" class="s">GPIO 13 → BC817 escreve</text><text x="520" y="452" class="s">o DO para a centralina</text>')
    o.append(f'<path d="M620,190 H700 V230 M692,230 H708" fill="none" stroke="{G}" stroke-width="2"/><rect x="694" y="196" width="12" height="28" fill="#fff" stroke="#555"/>')
    o.append('<text x="712" y="212" class="s">+10 kΩ ao 5 V (novo, deste lado)</text>')
    o.append(f'<path d="M500,305 V380" stroke="#3a5a99" stroke-width="2.5" stroke-dasharray="6 4"/><text x="512" y="372" class="s" fill="#3a5a99">GPIO 14 → IN do relé</text>')
    o.append('<text x="20" y="535" class="s">ESP32 a funcionar: abre o relé e copia em tempo real o DO dos botões para a centralina, juntando as teclas que quer “carregar”.</text>')
    o.append(f'<text x="20" y="555" class="s" fill="{RED}">ESP32 desligado ou parado: o relé fecha (NC) e liga o DO direto, como de fábrica. Se o ESP32 bloquear com o relé aberto, os botões físicos param.</text>')
    return ('<svg viewBox="0 0 1000 570" role="img" aria-labelledby="t-cut"><title id="t-cut">Opção do corte do DO com o ESP32 no meio e relé de segurança</title>' + "".join(o) + "</svg>")


def svg_ribbon():
    o = []; RED = "#C8281F"; Y = "#C9A400"
    order = []
    for k in range(1, 10):
        order += [f"C{k}", f"B{k}"]
    names = {"C2": "DO", "C3": "DATA", "C6": "5 V", "B2": "CE", "B3": "CLOCK", "B7": "STR", "B8": "GND", "B9": "12 V", "B6": "OE"}
    x0 = 120; w = 38
    o.append(f'<rect x="{x0-10}" y="40" width="{18*w+20}" height="60" rx="4" fill="#d8c9a0" stroke="#8B7440"/>')
    o.append(f'<text x="{x0-10}" y="182" class="s" style="font-weight:600">← lado da resistência cilíndrica</text>')
    o.append(f'<text x="{x0+18*w+10}" y="182" text-anchor="end" class="s" style="font-weight:600">lado do HEF4894BT →</text>')
    for i, p in enumerate(order):
        x = x0 + i * w + w / 2
        col = Y if p == "C2" else "#a08c5c"
        o.append(f'<line x1="{x}" y1="40" x2="{x}" y2="100" stroke="{col}" stroke-width="{8 if p=="C2" else 3}"/>')
        o.append(f'<text x="{x}" y="120" text-anchor="middle" class="s">{p}</text>')
        if p in names:
            o.append(f'<text x="{x}" y="{138 if p[0]=="C" else 156}" text-anchor="middle" class="s" style="font-weight:600" fill="{RED if p=="C2" else "#333"}">{names[p]}</text>')
    xc = x0 + 2 * w + w / 2
    o.append(f'<text x="{xc}" y="30" text-anchor="middle" style="font:700 22px Barlow,sans-serif;fill:{RED}">✂</text>')
    o.append(f'<text x="{x0}" y="210" class="s">O flat alterna as filas da ficha: C1, B1, C2, B2, C3… O DO (C2) é o 3.º condutor a contar do lado da resistência cilíndrica.</text>')
    o.append(f'<text x="{x0}" y="230" class="s" fill="{RED}">Antes de cortar: espeta uma agulha no isolamento desse condutor e confirma com o apito que liga ao fio amarelo do lado de 4 fios (DO).</text>')
    return ('<svg viewBox="0 0 1000 245" role="img" aria-labelledby="t-rib"><title id="t-rib">Qual condutor do flat cortar</title>' + "".join(o) + "</svg>")


def svg_full():
    G = "#1C2226"; PCB = "#1E6A4C"; RED = "#C8281F"; o = []
    P = 56; Y0 = 150; EX0, EX1 = 430, 590
    left = ["EN", "VP·36", "VN·39", "D34", "D35", "D32", "D33", "D25", "D26", "D27", "D14", "D12", "D13", "GND", "VIN"]
    right = ["D23", "D22", "TX0·1", "RX0·3", "D21", "D19", "D18", "D5", "TX2·17", "RX2·16", "D4", "D2", "D15", "GND", "3V3"]
    yl = {n: Y0 + i * P for i, n in enumerate(left)}; yr = {n: Y0 + i * P for i, n in enumerate(right)}
    used_l = {"D32", "D33", "D25", "D26", "D27", "GND"}
    used_r = {"D23", "D22", "D21", "D19", "D18", "TX2·17", "RX2·16", "D4", "GND"}
    H = Y0 + 15 * P + 40
    o.append(f'<rect x="{EX0}" y="{Y0-60}" width="{EX1-EX0}" height="{15*P+40}" rx="10" fill="#1d2a24" stroke="#000"/>')
    o.append(f'<text x="{(EX0+EX1)/2}" y="{Y0-32}" text-anchor="middle" style="font:700 16px Barlow,sans-serif;fill:#eee">ESP32 DevKit</text>')
    o.append(f'<rect x="{(EX0+EX1)/2-30}" y="{Y0+15*P-34}" width="60" height="22" rx="3" fill="#888"/><text x="{(EX0+EX1)/2}" y="{Y0+15*P-18}" text-anchor="middle" style="font:600 11px Barlow,sans-serif;fill:#111">USB</text>')
    for n, y in yl.items():
        c = "#ffb02e" if n in used_l else "#8a958f"
        o.append(f'<circle cx="{EX0}" cy="{y}" r="6" fill="{c}" stroke="#000"/>')
        o.append(f'<text x="{EX0+12}" y="{y+5}" style="font:600 13px Barlow,sans-serif;fill:{"#fff" if n in used_l else "#9aa"}">{n}</text>')
    for n, y in yr.items():
        c = "#ffb02e" if n in used_r else "#8a958f"
        o.append(f'<circle cx="{EX1}" cy="{y}" r="6" fill="{c}" stroke="#000"/>')
        o.append(f'<text x="{EX1-12}" y="{y+5}" text-anchor="end" style="font:600 13px Barlow,sans-serif;fill:{"#fff" if n in used_r else "#9aa"}">{n}</text>')

    def gsym(x, y):
        return f'<path d="M{x},{y} V{y+6} M{x-9},{y+6} H{x+9} M{x-6},{y+11} H{x+6} M{x-3},{y+16} H{x+3}" fill="none" stroke="{G}" stroke-width="2"/>'

    # ---- leitura (lado esquerdo)
    o.append('<text x="20" y="60" class="h">LER (ficha do flat → ESP32)</text>')
    reads = [("D32", "DO", "C2", "amarelo, lado 4 fios", "22 kΩ", "47 kΩ", "#C9A400"),
             ("D33", "STR", "B7", "azul, lado 5 fios", "1 kΩ", "2 kΩ", "#2F5FC4"),
             ("D25", "DATA", "C3", "verde, lado 4 fios", "1 kΩ", "2 kΩ", "#2E8B57"),
             ("D26", "CLOCK", "B3", "verde, lado 5 fios", "1 kΩ", "2 kΩ", "#2E8B57"),
             ("D27", "CE", "B2", "vermelho, lado 5 fios", "22 kΩ", "47 kΩ", "#C0392B")]
    for pin, sig, pad, cor, r1, r2, col in reads:
        y = yl[pin]
        o.append(f'<text x="20" y="{y-4}" class="h">{sig} · {pad}</text><text x="20" y="{y+12}" class="s" fill="#5D666B">{cor}</text>')
        o.append(f'<circle cx="190" cy="{y}" r="5" fill="{col}"/><line x1="190" y1="{y}" x2="240" y2="{y}" stroke="{col}" stroke-width="3.5"/>')
        o.append(f'<line x1="240" y1="{y}" x2="{EX0}" y2="{y}" stroke="{G}" stroke-width="2.5"/>')
        o.append(res_h(275, y, r1, label_dy=-10))
        o.append(f'<circle cx="340" cy="{y}" r="4" fill="{G}"/><path d="M340,{y} V{y+20} H350" fill="none" stroke="{G}" stroke-width="2"/>')
        o.append(res_h(375, y + 20, r2, label=False))
        o.append(f'<text x="375" y="{y+42}" text-anchor="middle" class="s">{r2}</text>')
        o.append(f'<path d="M400,{y+20} H410" stroke="{G}" stroke-width="2"/>' + gsym(410, y + 20))
    yg = yl["GND"]
    o.append(f'<text x="20" y="{yg-4}" class="h">GND · B8</text><text x="20" y="{yg+12}" class="s" fill="#5D666B">preto, lado 5 fios</text>')
    o.append(f'<circle cx="190" cy="{yg}" r="5" fill="{G}"/><line x1="190" y1="{yg}" x2="{EX0}" y2="{yg}" stroke="{G}" stroke-width="3.5"/>')
    o.append(f'<text x="20" y="{yl["EN"]+5}" class="s" fill="{RED}">Na bancada o ESP32 vai pelo USB: não ligar 5 V (C6), 12 V (B9), OE (B6).</text>')
    o.append(f'<text x="20" y="{yl["VP·36"]+5}" class="s" fill="#5D666B">Bancos e montagem final: ver “Diagrama final”.</text>')

    # ---- escrita (lado direito): 8 PC817
    o.append(f'<text x="{EX1+20}" y="60" class="h">ESCREVER (8 PC817 → patas dos botões)</text>')
    ops = [("RX2·16", "L3", "row", "KS3", "Recirculação", "#1E5AC8"), ("TX2·17", "L4", "row", "KS4", "Ar ↑", "#148C46"),
           ("D18", "L5", "row", "KS5", "Temp. esq. +", "#DC6E00"), ("D19", "L6", "row", "KS6", "Temp. dir. +", "#8C32B4"),
           ("D21", "C1", "col", "KI1", "Recirculação", G), ("D22", "C2", "col", "KI2", "ECON", G),
           ("D23", "C3", "col", "KI3", "Ventilação −", G), ("D4", "C4", "col", "KI4", "Desemb. frente", G)]
    OX = 700; BUS = 860; GB = 650
    ys = sorted(yr[p] for p, *_ in ops)
    o.append(f'<line x1="{GB}" y1="{min(ys)+12}" x2="{GB}" y2="{yr["GND"]}" stroke="{G}" stroke-width="2.5"/>')
    o.append(f'<line x1="{EX1}" y1="{yr["GND"]}" x2="{GB}" y2="{yr["GND"]}" stroke="{G}" stroke-width="2.5"/>')
    o.append(f'<text x="{GB+6}" y="{yr["GND"]-6}" class="s">GND dos LEDs</text>')
    o.append(f'<line x1="{BUS}" y1="{min(ys)}" x2="{BUS}" y2="{max(ys)+12}" stroke="{G}" stroke-width="5"/>')
    o.append(f'<text x="{BUS}" y="{min(ys)-30}" text-anchor="middle" class="h">ponto</text><text x="{BUS}" y="{min(ys)-14}" text-anchor="middle" class="h">comum</text>')
    for pin, name, kind, line, btn, col in ops:
        y = yr[pin]
        o.append(f'<line x1="{EX1}" y1="{y}" x2="{OX}" y2="{y}" stroke="{PCB}" stroke-width="2.5"/>')
        o.append(res_h(625, y, "470 Ω" if False else "1 kΩ", label=False).replace('', '') if False else '')
        o.append(f'<rect x="602" y="{y-6}" width="40" height="12" rx="6" fill="#86c5e8" stroke="#2c5f80"/>')
        for f_, c in zip((0.2, 0.32, 0.44, 0.56, 0.8), ("#f2cc0c", "#8a3fc8", "#1a1a1a", "#1a1a1a", "#7a4a1e")):
            o.append(f'<rect x="{602+40*f_-2}" y="{y-6}" width="4" height="12" fill="{c}"/>')
        o.append(f'<rect x="{OX}" y="{y-10}" width="90" height="44" rx="4" fill="#2b2b2b"/><circle cx="{OX+9}" cy="{y-2}" r="3" fill="#bbb"/>')
        o.append(f'<text x="{OX+45}" y="{y+12}" text-anchor="middle" style="font:700 12px Barlow,sans-serif;fill:#eee">PC817 {name}</text>')
        o.append(f'<text x="{OX+6}" y="{y+4}" style="font:700 10px Barlow,sans-serif;fill:#ffb02e">1</text><text x="{OX+6}" y="{y+28}" style="font:700 10px Barlow,sans-serif;fill:#ffb02e">2</text>')
        o.append(f'<text x="{OX+84}" y="{y+4}" text-anchor="end" style="font:700 10px Barlow,sans-serif;fill:#ffb02e">4</text><text x="{OX+84}" y="{y+28}" text-anchor="end" style="font:700 10px Barlow,sans-serif;fill:#ffb02e">3</text>')
        o.append(f'<path d="M{OX},{y+24} H{GB}" stroke="{G}" stroke-width="1.8"/><circle cx="{GB}" cy="{y+24}" r="3" fill="{G}"/>')
        tx = BUS + 30
        if kind == "row":
            o.append(f'<path d="M{OX+90},{y} H{BUS-8} a8,8 0 0 1 16,0 H{tx}" fill="none" stroke="{col}" stroke-width="3"/>')
            o.append(f'<path d="M{OX+90},{y+24} H{BUS}" stroke="{G}" stroke-width="2"/><circle cx="{BUS}" cy="{y+24}" r="4" fill="{G}"/>')
            o.append(f'<text x="{tx+4}" y="{y+4}" class="h" fill="{col}">ponto {PINOF[line]} · {line}</text><text x="{tx+4}" y="{y+20}" class="s">({btn})</text>')
        else:
            o.append(f'<path d="M{OX+90},{y} H{BUS}" stroke="{G}" stroke-width="2"/><circle cx="{BUS}" cy="{y}" r="4" fill="{G}"/>')
            o.append(f'<path d="M{OX+90},{y+24} H{BUS-8} a8,8 0 0 1 16,0 H{tx}" fill="none" stroke="{G}" stroke-width="3"/>')
            o.append(f'<text x="{tx+4}" y="{y+28}" class="h">ponto {PINOF[line]} · {line}</text><text x="{tx+4}" y="{y+44}" class="s">({btn})</text>')
    o.append(f'<text x="20" y="{H-14}" class="s">PC817: 1 = LED + (vem do ESP32 pela resistência de 470 Ω: amarelo · violeta · preto · preto · castanho), 2 = LED − (GND), 4 = coletor, 3 = emissor.</text>')
    o.append(f'<text x="20" y="{H+6}" class="s">As linhas que saltam por cima do “ponto comum” não lhe estão ligadas; os pontos pretos são ligações.</text>')
    o.append(f'<text x="20" y="{H+26}" class="s">O BC817 no DO e o GPIO 13 deixam de ser precisos nesta opção: podes retirá-lo (ou deixá-lo; o firmware mantém-no desligado).</text>')
    return (f'<svg viewBox="0 0 1000 {H+40}" role="img" aria-labelledby="t-full"><title id="t-full">Ligação completa: ESP32 DevKit, leitura do flat e 8 PC817 nos botões</title>' + "".join(o) + "</svg>")


# ---------------------------------------------------------------- diagrama final
C5V = "#C8281F"; C33 = "#D9822B"; CSPI = "#2F5FC4"; CREL = "#8C32B4"; CADC = "#148C46"; CHIP = "#2b2b2b"; PINC = "#ffb02e"
CCAN = "#0E7C86"
LEFT30 = ["EN", "VP·36", "VN·39", "D34", "D35", "D32", "D33", "D25", "D26", "D27", "D14", "D12", "D13", "GND", "VIN"]
RIGHT30 = ["D23", "D22", "TX0·1", "RX0·3", "D21", "D19", "D18", "D5", "TX2·17", "RX2·16", "D4", "D2", "D15", "GND", "3V3"]


def gsym(x, y, col=INK):
    return f'<path d="M{x},{y} V{y+6} M{x-9},{y+6} H{x+9} M{x-6},{y+11} H{x+6} M{x-3},{y+16} H{x+3}" fill="none" stroke="{col}" stroke-width="2"/>'


def tag(x, y, text, col, anchor="start"):
    """Etiqueta de ligação: etiquetas com o mesmo texto são o mesmo fio."""
    w = 16 + 6.9 * len(text)
    x0 = x if anchor == "start" else (x - w if anchor == "end" else x - w / 2)
    return (f'<rect x="{x0:.0f}" y="{y-11}" width="{w:.0f}" height="22" rx="11" fill="{col}"/>'
            f'<text x="{x0 + w/2:.0f}" y="{y+4}" text-anchor="middle" style="font:600 12px Barlow,sans-serif;fill:#fff">{text}</text>')


def ln(pts, col=INK, w=2.2):
    d = "M" + " L".join(f"{x},{y}" for x, y in pts)
    return f'<path d="{d}" fill="none" stroke="{col}" stroke-width="{w}" stroke-linejoin="round"/>'


def dot(x, y, col=INK):
    return f'<circle cx="{x}" cy="{y}" r="4" fill="{col}"/>'


def chip_txt(x, y, t, anchor="start", col="#eee", size=11, weight=600):
    return f'<text x="{x}" y="{y}" text-anchor="{anchor}" style="font:{weight} {size}px Barlow,sans-serif;fill:{col}">{t}</text>'


def esp32_body(o, used_l, used_r, P=56, Y0=150, EX0=430, EX1=590):
    yl = {n: Y0 + i * P for i, n in enumerate(LEFT30)}; yr = {n: Y0 + i * P for i, n in enumerate(RIGHT30)}
    o.append(f'<rect x="{EX0}" y="{Y0-60}" width="{EX1-EX0}" height="{15*P+40}" rx="10" fill="#1d2a24" stroke="#000"/>')
    o.append(f'<text x="{(EX0+EX1)/2}" y="{Y0-32}" text-anchor="middle" style="font:700 16px Barlow,sans-serif;fill:#eee">ESP32 DevKit</text>')
    o.append(f'<rect x="{(EX0+EX1)/2-30}" y="{Y0+15*P-34}" width="60" height="22" rx="3" fill="#888"/><text x="{(EX0+EX1)/2}" y="{Y0+15*P-18}" text-anchor="middle" style="font:600 11px Barlow,sans-serif;fill:#111">USB</text>')
    for n, y in yl.items():
        u = n in used_l
        o.append(f'<circle cx="{EX0}" cy="{y}" r="6" fill="{PINC if u else "#8a958f"}" stroke="#000"/>')
        o.append(f'<text x="{EX0+12}" y="{y+5}" style="font:600 13px Barlow,sans-serif;fill:{"#fff" if u else "#9aa"}">{n}</text>')
    for n, y in yr.items():
        u = n in used_r
        o.append(f'<circle cx="{EX1}" cy="{y}" r="6" fill="{PINC if u else "#8a958f"}" stroke="#000"/>')
        o.append(f'<text x="{EX1-12}" y="{y+5}" text-anchor="end" style="font:600 13px Barlow,sans-serif;fill:{"#fff" if u else "#9aa"}">{n}</text>')
    return yl, yr


def svg_final_main():
    """Figura 1: ESP32, leitura pelos 5 divisores de resistências, alimentação pelo C6 e 8 PC817 nos botões."""
    G = INK; o = []
    P = 56; Y0 = 150; EX0, EX1 = 430, 590
    used_l = {"VP·36", "VN·39", "D34", "D35", "D32", "D33", "D25", "D26", "D27", "D14", "D13", "GND", "VIN"}
    used_r = {"D23", "D22", "D21", "D19", "D18", "D5", "TX2·17", "RX2·16", "D4", "D2", "D15", "3V3"}
    yl, yr = esp32_body(o, used_l, used_r, P, Y0, EX0, EX1)
    H = Y0 + 15 * P + 40

    # ---- leitura pelos divisores (os mesmos da montagem de teste)
    o.append('<text x="20" y="60" class="h">LER: flat → divisores → ESP32</text>')
    reads = [("D34", "DO", "C2", "amarelo, lado 4 fios", "22 kΩ", "47 kΩ", "#C9A400"),
             ("D35", "STR", "B7", "azul, lado 5 fios", "1 kΩ", "2 kΩ", "#2F5FC4"),
             ("D25", "DATA", "C3", "verde, lado 4 fios", "1 kΩ", "2 kΩ", "#2E8B57"),
             ("D26", "CLOCK", "B3", "verde, lado 5 fios", "1 kΩ", "2 kΩ", "#2E8B57"),
             ("D27", "CE", "B2", "vermelho, lado 5 fios", "22 kΩ", "47 kΩ", "#C0392B")]
    NX = 300                                    # nó do divisor
    for pin, sig, pad, cor, r_serie, r_gnd, col in reads:
        y = yl[pin]
        o.append(f'<text x="20" y="{y-4}" class="h">{sig} · {pad}</text><text x="20" y="{y+12}" class="s" style="fill:{MUTED}">{cor}</text>')
        o.append(dot(190, y, col) + ln([(190, y), (220, y)], col, 3.5))
        o.append(res_h(245, y, r_serie, scale=0.9))
        o.append(ln([(270, y), (EX0, y)], G, 2.5) + dot(NX, y, G))
        o.append(ln([(NX, y), (NX, y + 22), (318, y + 22)], G, 2))
        o.append(res_h(342, y + 22, r_gnd, scale=0.8, label=False))
        o.append(ln([(362, y + 22), (378, y + 22)], G, 2) + gsym(378, y + 22))
        o.append(f'<text x="390" y="{y+30}" class="s">{r_gnd}</text>')
    o.append(f'<text x="20" y="752" class="s"><tspan font-weight="600">Divisores:</tspan> os mesmos da montagem de teste.</text>')
    o.append('<text x="20" y="770" class="s">DATA, CLOCK e STR: 1 kΩ em série, 2 kΩ ao GND.</text>')
    o.append('<text x="20" y="788" class="s">CE e DO: 22 kΩ e 47 kΩ (já têm pull-up de 10 kΩ na placa).</text>')

    # ---- alimentação
    yg, yv = yl["GND"], yl["VIN"]
    o.append(f'<text x="20" y="{yg-4}" class="h">GND · B8</text><text x="20" y="{yg+12}" class="s" style="fill:{MUTED}">preto, lado 5 fios</text>')
    o.append(dot(190, yg, G) + ln([(190, yg), (EX0, yg)], G, 3.5))
    o.append(f'<text x="20" y="{yv-4}" class="h" style="fill:{C5V}">5 V · C6</text><text x="20" y="{yv+12}" class="s" style="fill:{MUTED}">vermelho, lado 4 fios</text>')
    o.append(dot(190, yv, C5V) + ln([(190, yv), (282, yv)], C5V, 3.5))
    o.append(f'<path d="M282,{yv-10} L282,{yv+10} L304,{yv} Z" fill="{G}"/><line x1="306" y1="{yv-10}" x2="306" y2="{yv+10}" stroke="{G}" stroke-width="3"/>')
    o.append(f'<text x="294" y="{yv-16}" class="s" text-anchor="middle">1N5819</text>')
    o.append(ln([(306, yv), (EX0, yv)], C5V, 3.5))
    o.append(f'<text x="196" y="{yv+28}" class="s" style="fill:{MUTED}">risca do díodo virada para o ESP32</text>')

    # ---- etiquetas para a figura dos bancos (lado esquerdo)
    for pin, txt, col in (("VP·36", "lê comando esq.", CADC), ("VN·39", "lê comando dir.", CADC),
                          ("D14", "SCK do MCP4261", CSPI), ("D13", "relé banco esq.", CREL)):
        y = yl[pin]
        o.append(tag(418, y, txt, col, "end") + ln([(418, y), (EX0, y)], col, 2.5))
    # PC817 C1 e C2 saem do lado esquerdo (D32, D33): resistência de 470 Ω e etiqueta igual à do lado direito
    for pin, txt in (("D32", "PC817 C1"), ("D33", "PC817 C2")):
        y = yl[pin]
        o.append(ln([(372, y), (EX0, y)], PCB, 2.5) + res_h(402, y, "470 Ω", scale=0.8, label=False) + tag(372, y, txt, G, "end"))

    # ---- escrita: 8 PC817
    o.append(f'<text x="{EX1+20}" y="60" class="h">ESCREVER: 8 PC817 → pontos 46 a 53</text>')
    ops = [("RX2·16", "L3", "row", "KS3", "Recirculação", "#1E5AC8"), ("TX2·17", "L4", "row", "KS4", "Ar ↑", "#148C46"),
           ("D18", "L5", "row", "KS5", "Temp. esq. +", "#DC6E00"), ("D19", "L6", "row", "KS6", "Temp. dir. +", "#8C32B4"),
           ("TX0·1", "C1", "col", "KI1", "Recirculação", G), ("RX0·3", "C2", "col", "KI2", "ECON", G),
           ("D23", "C3", "col", "KI3", "Ventilação −", G), ("D4", "C4", "col", "KI4", "Desemb. frente", G)]
    OX = 700; BUS = 860; GB = 686
    VIA_TAG = {"TX0·1": "PC817 C1", "RX0·3": "PC817 C2"}    # vêm do D32/D33, do outro lado do ESP32
    ys = sorted(yr[p] for p, *_ in ops)
    o.append(ln([(GB, min(ys) + 12), (GB, max(ys) + 24)], G, 2.5) + gsym(GB, max(ys) + 24))
    o.append(f'<line x1="{BUS}" y1="{min(ys)}" x2="{BUS}" y2="{max(ys)+12}" stroke="{G}" stroke-width="5"/>')
    o.append(f'<text x="{BUS}" y="{min(ys)-30}" text-anchor="middle" class="h">ponto</text><text x="{BUS}" y="{min(ys)-14}" text-anchor="middle" class="h">comum</text>')
    for pin, name, kind, line, btn, col in ops:
        y = yr[pin]
        if pin in VIA_TAG:
            o.append(ln([(684, y), (OX, y)], PCB, 2.5) + tag(612, y, VIA_TAG[pin], G))
        else:
            o.append(ln([(EX1, y), (OX, y)], PCB, 2.5))
            o.append(f'<rect x="602" y="{y-6}" width="40" height="12" rx="6" fill="#86c5e8" stroke="#2c5f80"/>')
            for f_, c in zip((0.2, 0.32, 0.44, 0.56, 0.8), ("#f2cc0c", "#8a3fc8", "#1a1a1a", "#1a1a1a", "#7a4a1e")):
                o.append(f'<rect x="{602+40*f_-2}" y="{y-6}" width="4" height="12" fill="{c}"/>')
        o.append(f'<rect x="{OX}" y="{y-10}" width="90" height="44" rx="4" fill="{CHIP}"/><circle cx="{OX+9}" cy="{y-2}" r="3" fill="#bbb"/>')
        o.append(chip_txt(OX + 45, y + 12, f"PC817 {name}", "middle", size=12, weight=700))
        o.append(chip_txt(OX + 6, y + 4, "1", col=PINC, size=10) + chip_txt(OX + 6, y + 28, "2", col=PINC, size=10))
        o.append(chip_txt(OX + 84, y + 4, "4", "end", col=PINC, size=10) + chip_txt(OX + 84, y + 28, "3", "end", col=PINC, size=10))
        o.append(f'<path d="M{OX},{y+24} H{GB}" stroke="{G}" stroke-width="1.8"/>' + f'<circle cx="{GB}" cy="{y+24}" r="3" fill="{G}"/>')
        tx = BUS + 30
        if kind == "row":
            o.append(f'<path d="M{OX+90},{y} H{BUS-8} a8,8 0 0 1 16,0 H{tx}" fill="none" stroke="{col}" stroke-width="3"/>')
            o.append(f'<path d="M{OX+90},{y+24} H{BUS}" stroke="{G}" stroke-width="2"/>' + dot(BUS, y + 24, G))
            o.append(f'<text x="{tx+4}" y="{y+4}" class="h" style="fill:{col}">ponto {PINOF[line]} · {line}</text><text x="{tx+4}" y="{y+20}" class="s">({btn})</text>')
        else:
            o.append(f'<path d="M{OX+90},{y} H{BUS}" stroke="{G}" stroke-width="2"/>' + dot(BUS, y, G))
            o.append(f'<path d="M{OX+90},{y+24} H{BUS-8} a8,8 0 0 1 16,0 H{tx}" fill="none" stroke="{G}" stroke-width="3"/>')
            o.append(f'<text x="{tx+4}" y="{y+28}" class="h">ponto {PINOF[line]} · {line}</text><text x="{tx+4}" y="{y+44}" class="s">({btn})</text>')

    # ---- etiquetas para a figura dos bancos (lado direito)
    for pin, txt, col in (("D5", "CS", CSPI), ("D2", "relé banco dir.", CREL), ("D15", "SDI do MCP4261", CSPI),
                          ("D21", "CAN TX", CCAN), ("D22", "CAN RX", CCAN), ("3V3", "VIO do MCP2562", CCAN)):
        y = yr[pin]
        o.append(ln([(EX1, y), (598, y)], col, 2.5) + tag(598, y, txt, col))
    # MCP2562 (transceptor CAN), no canto de baixo
    cx, top = 840, 790
    o.append(f'<text x="{cx}" y="{top-14}" class="h" text-anchor="middle">MCP2562 (CAN)</text>')
    o.append(f'<rect x="{cx-37}" y="{top}" width="74" height="118" rx="5" fill="{CHIP}"/><circle cx="{cx-26}" cy="{top+13}" r="3.5" fill="#777"/>')
    pins_l = [(1, "TXD ← CAN TX", CCAN), (2, "VSS: GND", G), (3, "VDD: 5 V (C6)", C5V), (4, "RXD → CAN RX", CCAN)]
    pins_r = [(8, "STBY: GND", G), (7, "CANH", CCAN), (6, "CANL", CCAN), (5, "VIO ← 3V3", CCAN)]
    for i in range(4):
        y = top + 20 + 26 * i
        (pl, tl, cl), (pr, tr, cr) = pins_l[i], pins_r[i]
        o.append(chip_txt(cx - 29, y + 4, str(pl), col=PINC) + chip_txt(cx + 29, y + 4, str(pr), "end", col=PINC))
        o.append(f'<text x="{cx-45}" y="{y+4}" class="s" text-anchor="end" style="fill:{cl}">{tl}</text>')
        o.append(f'<text x="{cx+45}" y="{y+4}" class="s" style="fill:{cr}">{tr}</text>')
    o.append(f'<text x="{cx}" y="{top+140}" class="s" text-anchor="middle" style="fill:{MUTED}">CANH e CANL → bus CAN do carro</text>')
    o.append(f'<text x="20" y="{H-10}" class="s">PC817: 1 = LED + (vem do ESP32 pela resistência de 470 Ω), 2 = LED − (GND), 4 = coletor, 3 = emissor.</text>')
    o.append(f'<text x="20" y="{H+8}" class="s">As linhas que saltam por cima do “ponto comum” não lhe estão ligadas. O símbolo de terra é o GND do painel (B8).</text>')
    o.append(f'<text x="20" y="{H+26}" class="s">Etiquetas coloridas: continuam na figura dos bancos, na etiqueta com o mesmo nome.</text>')
    o.append(f'<text x="20" y="{H+44}" class="s">PC817 C1 e C2: ligam ao D32 e ao D33 pelas etiquetas pretas (o TX0 e o RX0 ficam livres, são do USB).</text>')
    return (f'<svg viewBox="0 0 1000 {H+58}" role="img" aria-labelledby="t-fin1"><title id="t-fin1">Ligação final: ESP32, divisores de resistências na leitura, alimentação pelo C6 com díodo, 8 PC817 nos botões e MCP2562 no CAN</title>' + "".join(o) + "</svg>")


def svg_final_seats():
    """Figura 2: bancos aquecidos com 2 × LBA110L e 1 × MCP4261."""
    G = INK; o = []
    seats = [("esquerdo", 70, "D13", "C5", "VP·36", "9 (P0W)"), ("direito", 330, "D2", "B5", "VN·39", "6 (P1W)")]
    for nome, y0, relay, pad, adc, mcp in seats:
        o.append(f'<text x="20" y="{y0}" class="h">Banco {nome} · comando ligado ao {pad}</text>')
        # LEDs do relé: um GPIO, duas resistências
        o.append(tag(20, y0 + 75, relay, CREL))
        x_tag_end = 20 + 16 + 6.9 * len(relay)
        o.append(ln([(x_tag_end, y0 + 75), (260, y0 + 75)], CREL, 2.2) + dot(150, y0 + 75, CREL))
        o.append(ln([(150, y0 + 75), (150, y0 + 135), (260, y0 + 135)], CREL, 2.2))
        o.append(res_h(205, y0 + 75, "220 Ω", label_dy=-13) + res_h(205, y0 + 135, "220 Ω", label_dy=-13))
        # LBA110L
        bx0, bx1 = 260, 380
        o.append(f'<text x="{(bx0+bx1)/2}" y="{y0+46}" class="h" text-anchor="middle">LBA110L</text>')
        o.append(f'<rect x="{bx0}" y="{y0+55}" width="{bx1-bx0}" height="130" rx="5" fill="{CHIP}"/><circle cx="{bx0+10}" cy="{y0+64}" r="3.5" fill="#777"/>')
        for i, (pl, ll, pr, lr) in enumerate(((1, "+ LED NF", 8, "NF"), (2, "− LED NF", 7, "NF"), (3, "+ LED NA", 6, "NA"), (4, "− LED NA", 5, "NA"))):
            y = y0 + 75 + 30 * i
            o.append(chip_txt(bx0 + 6, y + 4, str(pl), col=PINC) + chip_txt(bx0 + 18, y + 4, ll, col="#ddd", size=10, weight=500))
            o.append(chip_txt(bx1 - 6, y + 4, str(pr), "end", col=PINC) + chip_txt(bx1 - 18, y + 4, lr, "end", col="#ddd", size=10, weight=500))
        for yp in (y0 + 105, y0 + 165):  # pinos 2 e 4 → GND
            o.append(ln([(bx0, yp), (244, yp)], G, 2) + gsym(244, yp))
        # contactos
        ya, yb = y0 + 75, y0 + 120
        o.append(ln([(bx1, ya), (600, ya)], G, 2.4) + dot(600, ya))
        o.append(ln([(bx1, y0 + 105), (410, y0 + 105)], G, 2.4) + ln([(bx1, y0 + 135), (410, y0 + 135)], G, 2.4))
        o.append(ln([(410, y0 + 105), (410, y0 + 135)], G, 2.4) + dot(410, y0 + 105) + dot(410, y0 + 135) + dot(410, yb))
        o.append(ln([(410, yb), (600, yb)], G, 2.4) + dot(600, yb))
        # corte na pista original
        o.append(ln([(600, ya), (600, yb)], "#B9C1BD", 4))
        o.append(f'<path d="M591,{y0+88} l18,18 M609,{y0+88} l-18,18" stroke="{RED}" stroke-width="3.2"/>')
        o.append(f'<text x="616" y="{y0+102}" class="s" style="fill:{RED}" font-weight="600">cortar a pista aqui</text>')
        o.append(f'<text x="606" y="{ya-8}" class="s" font-weight="600">A</text><text x="588" y="{yb+16}" class="s" text-anchor="end" font-weight="600">B</text>')
        o.append(ln([(600, yb), (600, y0 + 146)], G, 2.4) + f'<path d="M594,{y0+142} L600,{y0+152} L606,{y0+142}" fill="{G}"/>')
        o.append(f'<text x="612" y="{y0+152}" class="s">segue para o flat {pad} → centralina</text>')
        # potenciómetro do comando
        o.append(ln([(600, ya), (748, ya)], G, 2.4) + f'<path d="M742,{ya-5} L752,{ya} L742,{ya+5}" fill="{G}"/>')
        o.append(f'<rect x="754" y="{y0+45}" width="12" height="60" fill="#fff" stroke="{G}" stroke-width="1.8"/>')
        o.append(ln([(760, y0 + 45), (760, y0 + 33)], MUTED, 1.6) + ln([(760, y0 + 105), (760, y0 + 117)], MUTED, 1.6))
        o.append(f'<text x="772" y="{y0+70}" class="h">comando do banco</text><text x="772" y="{y0+86}" class="s">potenciómetro 10 kΩ, pino central</text>')
        o.append(f'<text x="772" y="{y0+104}" class="s" style="fill:{MUTED}">(as pontas já estão ligadas no painel)</text>')
        # divisor para o ESP32 ler o comando
        o.append(dot(520, ya) + ln([(520, ya), (520, y0 + 38), (540, y0 + 38)], CADC, 2))
        o.append(res_h(565, y0 + 38, "47,5 kΩ", label_dy=24) + ln([(590, y0 + 38), (630, y0 + 38)], CADC, 2) + dot(610, y0 + 38, CADC))
        o.append(res_h(655, y0 + 38, "47,5 kΩ", label_dy=24) + ln([(680, y0 + 38), (700, y0 + 38)], G, 2) + gsym(700, y0 + 38))
        o.append(ln([(610, y0 + 38), (610, y0 + 22)], CADC, 2) + tag(610, y0 + 14, f"{adc} · lê o comando", CADC, "middle"))
        # NA → MCP4261
        o.append(ln([(bx1, y0 + 165), (860, y0 + 165)], CSPI, 2.4) + tag(990, y0 + 165, f"MCP4261 pino {mcp}", CSPI, "end"))

    # ---- MCP4261
    o.append('<text x="20" y="575" class="h">MCP4261-103E/P: os 2 potenciómetros digitais (vista de cima)</text>')
    bx0, bx1, by0 = 430, 570, 596
    pitch = 34; pins_y = [by0 + 24 + pitch * i for i in range(7)]
    o.append(f'<rect x="{bx0}" y="{by0}" width="{bx1-bx0}" height="{pitch*7+14}" rx="5" fill="{CHIP}"/><circle cx="{bx0+10}" cy="{by0+10}" r="3.5" fill="#777"/>')
    left = [(1, "CS", "tag", "D5 · CS", CSPI), (2, "SCK", "tag", "D14 · SCK", CSPI), (3, "SDI", "tag", "D15 · SDI", CSPI),
            (4, "VSS", "gnd", None, None), (5, "P1B", "gnd", None, None), (6, "P1W", "tag", "LBA110L dir. pino 5", CSPI),
            (7, "P1A", "tag", "5 V · C6", C5V)]
    right = [(14, "VDD", "tag", "5 V · C6", C5V), (13, "SDO", "nc", "não ligar", None), (12, "SHDN", "tag", "5 V · C6", C5V),
             (11, "WP", "gnd", None, None), (10, "P0B", "gnd", None, None), (9, "P0W", "tag", "LBA110L esq. pino 5", CSPI),
             (8, "P0A", "tag", "5 V · C6", C5V)]
    for (n, name, kind, txt, col), y in zip(left, pins_y):
        o.append(chip_txt(bx0 + 6, y + 4, str(n), col=PINC) + chip_txt(bx0 + 22, y + 4, name, col="#ddd", size=11, weight=500))
        if kind == "tag":
            o.append(ln([(405, y), (bx0, y)], col, 2.2) + tag(405, y, txt, col, "end"))
        else:
            o.append(ln([(bx0, y), (410, y)], G, 2) + gsym(410, y))
    for (n, name, kind, txt, col), y in zip(right, pins_y):
        o.append(chip_txt(bx1 - 6, y + 4, str(n), "end", col=PINC) + chip_txt(bx1 - 24, y + 4, name, "end", col="#ddd", size=11, weight=500))
        if kind == "tag":
            o.append(ln([(bx1, y), (595, y)], col, 2.2) + tag(595, y, txt, col))
        elif kind == "gnd":
            o.append(ln([(bx1, y), (590, y)], G, 2) + gsym(590, y))
        else:
            o.append(f'<text x="{bx1+12}" y="{y+4}" class="s" style="fill:{RED}">{txt}</text>')
    yb = by0 + pitch * 7 + 14
    o.append(f'<text x="20" y="{yb+26}" class="s">Pinos 8–10 = potenciómetro 0 (banco esquerdo). Pinos 5–7 = potenciómetro 1 (banco direito).</text>')
    o.append(f'<text x="20" y="{yb+44}" class="s">Condensador de 100 nF entre os pinos 14 e 4, encostado ao chip. WP a GND protege a memória interna; o ESP32 só muda a posição.</text>')
    H = yb + 60
    return (f'<svg viewBox="0 0 1000 {H}" role="img" aria-labelledby="t-fin2"><title id="t-fin2">Bancos aquecidos: dois LBA110L e um MCP4261 ligados ao ESP32</title>' + "".join(o) + "</svg>")


def dip(o, cx, top, n, labels, title, pitch=26, w=74):
    """Chip DIP visto de cima com a legenda de cada pino."""
    half = n // 2
    h = pitch * half + 14
    o.append(f'<text x="{cx}" y="{top-14}" class="h" text-anchor="middle">{title}</text>')
    o.append(f'<rect x="{cx-w/2}" y="{top}" width="{w}" height="{h}" rx="5" fill="{CHIP}"/>')
    o.append(f'<path d="M{cx-9},{top} a9,9 0 0 0 18,0" fill="#F4F6F4"/><circle cx="{cx-w/2+11}" cy="{top+13}" r="3.5" fill="#777"/>')
    for i in range(half):
        y = top + 20 + pitch * i
        pl, pr = i + 1, n - i
        o.append(f'<rect x="{cx-w/2-10}" y="{y-4}" width="10" height="8" fill="#c9c9c9"/><rect x="{cx+w/2}" y="{y-4}" width="10" height="8" fill="#c9c9c9"/>')
        o.append(chip_txt(cx - w / 2 + 8, y + 4, str(pl), col=PINC) + chip_txt(cx + w / 2 - 8, y + 4, str(pr), "end", col=PINC))
        lt, lc = labels[pl]; rt, rc = labels[pr]
        o.append(f'<text x="{cx-w/2-16}" y="{y+4}" class="s" text-anchor="end" style="fill:{lc}">{lt}</text>')
        o.append(f'<text x="{cx+w/2+16}" y="{y+4}" class="s" style="fill:{rc}">{rt}</text>')
    return top + h


def svg_pinouts():
    """Figura 3: pinagem dos 4 chips, vista de cima (ponto/meia-lua = pino 1)."""
    G = INK; M = MUTED; o = []
    mcp = {1: ("CS ← D5", CSPI), 2: ("SCK ← D14", CSPI), 3: ("SDI ← D15", CSPI), 4: ("GND", G), 5: ("P1B: GND", G),
           6: ("P1W → LBA dir. 5", CSPI), 7: ("P1A: 5 V", C5V), 8: ("P0A: 5 V", C5V), 9: ("P0W → LBA esq. 5", CSPI),
           10: ("P0B: GND", G), 11: ("WP: GND", G), 12: ("SHDN: 5 V", C5V), 13: ("SDO: não ligar", RED), 14: ("VDD: 5 V (C6)", C5V)}
    lba = {1: ("+ LED NF ← 220 Ω ← GPIO", CREL), 2: ("− LED NF: GND", G), 3: ("+ LED NA ← 220 Ω ← GPIO", CREL), 4: ("− LED NA: GND", G),
           5: ("NA ← MCP4261 (wiper)", CSPI), 6: ("NA → B (centralina)", G), 7: ("NF → B (centralina)", G), 8: ("NF ← A (comando)", G)}
    pc = {1: ("+ LED ← 470 Ω ← GPIO", PCB), 2: ("− LED: GND", G), 3: ("emissor", G), 4: ("coletor", G)}
    can = {1: ("TXD ← D21 (CAN TX)", CCAN), 2: ("VSS: GND", G), 3: ("VDD: 5 V (C6)", C5V), 4: ("RXD → D22 (CAN RX)", CCAN),
           5: ("VIO ← 3V3 do ESP32", CCAN), 6: ("CANL → bus CAN", CCAN), 7: ("CANH → bus CAN", CCAN), 8: ("STBY: GND (sempre ativo)", G)}
    b1 = dip(o, 250, 50, 14, mcp, "MCP4261-103E/P (bancos)")
    b4 = dip(o, 250, b1 + 70, 8, can, "MCP2562-E/P (CAN)")
    b2 = dip(o, 750, 50, 8, lba, "LBA110L (1 por banco)")
    b3 = dip(o, 750, b2 + 70, 4, pc, "PC817 (8, botões)")
    H = max(b4, b3) + 60
    o.append(f'<text x="20" y="{H-28}" class="s" style="fill:{M}">Chip visto de cima, com as pernas para baixo. O pino 1 fica junto do ponto ou à esquerda da meia-lua.</text>')
    o.append(f'<text x="20" y="{H-10}" class="s" style="fill:{M}">A contagem desce pela esquerda e volta a subir pela direita.</text>')
    return (f'<svg viewBox="0 0 1000 {H}" role="img" aria-labelledby="t-pin"><title id="t-pin">Pinagem vista de cima: MCP4261, MCP2562, LBA110L e PC817</title>' + "".join(o) + "</svg>")



def svg_switch():
    """Botão de pressão SMD visto do lado dos botões, com o nome de cada perna."""
    G = INK; o = []
    cx, cy, w, h = 200, 178, 150, 160
    x0, y0 = cx - w / 2, cy - h / 2
    for lx, ly, n in ((x0 + 22, y0 - 34, 1), (x0 + w - 52, y0 - 34, 2), (x0 + 22, y0 + h, 3), (x0 + w - 52, y0 + h, 4)):
        o.append(f'<rect x="{lx}" y="{ly}" width="30" height="34" rx="3" fill="#C9CDD0" stroke="{G}" stroke-width="1.6"/>')
        tx = lx + 15; ty = ly - 10 if ly < y0 else ly + 58
        o.append(f'<circle cx="{tx}" cy="{ty-6}" r="15" fill="#FFD600" stroke="{G}" stroke-width="1.6"/><text x="{tx}" y="{ty}" text-anchor="middle" style="font:700 16px Barlow,sans-serif;fill:{G}">{n}</text>')
    for sx in (x0 - 10, x0 + w):
        o.append(f'<rect x="{sx}" y="{cy-30}" width="10" height="60" rx="2" fill="#E2C26B" stroke="#9A7A2A"/>')
    o.append(f'<rect x="{x0}" y="{y0}" width="{w}" height="{h}" rx="8" fill="#B8B2AA" stroke="{G}" stroke-width="2"/>')
    o.append(f'<circle cx="{cx}" cy="{cy}" r="42" fill="#9C958C"/><circle cx="{cx}" cy="{cy}" r="34" fill="#E8B46A" stroke="#B07D35" stroke-width="2"/>')
    o.append(f'<text x="{cx}" y="{y0-80}" text-anchor="middle" class="s">cima (lado do “TOP” da placa)</text>')
    o.append(f'<text x="{x0-18}" y="{cy+4}" text-anchor="end" class="s" style="fill:{MUTED}">aba (ignorar)</text>')
    o.append(f'<text x="{x0+w+18}" y="{cy+4}" class="s" style="fill:{MUTED}">aba (ignorar)</text>')
    H = y0 + h + 80
    return (f'<svg viewBox="0 0 400 {H:.0f}" role="img" aria-labelledby="t-sw"><title id="t-sw">Botão visto de cima: pernas 1 e 2 em cima, 3 e 4 em baixo</title>' + "".join(o) + "</svg>")

# ---------------------------------------------------------------- ligações dos botões, nas posições reais
BTN_KD = {"S1": 24, "S2": 11, "S3": 12, "S6": 13, "S7": 14, "S4": 22, "S5": 21, "S8": 23, "S16": 28, "S9": 16,
          "S10": 17, "S11": 18, "S12": 19, "S13": 29, "S14": 27, "S15": 26}
BTN_SHORT = {"Ar ↑ (para-brisas)": "Ar ↑", "Ar → (face)": "Ar →", "Ar ↓ (pés)": "Ar ↓", "Temp. esq. −": "T. esq. −", "Temp. esq. +": "T. esq. +",
             "Temp. dir. −": "T. dir. −", "Temp. dir. +": "T. dir. +", "Ventilação −": "Vent. −", "Ventilação +": "Vent. +", "Recirculação": "Recirc."}
KI_COL = {1: "#0E8C8C", 2: "#8B5A2B", 3: "#C2185B", 4: "#5A6E00"}
NETS = {"ks": {3: ["S2", "S3", "S6", "S7"], 4: ["S9", "S10", "S11", "S12"], 5: ["S1", "S4", "S5", "dip", "S8"], 6: ["S13", "S15", "S14", "dip", "S16"]},
        "ki": {1: ["S5", "S2", "S9", "S15"], 2: ["S4", "S3", "S10", "S14"], 3: ["S6", "S8", "S16", "S11"], 4: ["S1", "S7", "S12", "S13"]}}
MEASURE = {"S2": 1, "S10": 2, "S8": 3, "S13": 4}


def btn_xy():
    import json
    B = json.load(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "buttons.json"), encoding="utf-8"))
    return {s: (40 + (x - 340) * 920 / 3240, 70 + (y - 780) * 460 / 1500, name) for s, (x, y, name) in B.items()}


def svg_buttons_net(kind):
    """Os 16 botões nas posições reais (lado dos botões) e os 4 fios de grupo (KS) ou de coluna (KI) que os ligam."""
    P = btn_xy(); o = []
    o.append('<rect x="20" y="40" width="960" height="500" rx="18" fill="#E4EFE9" stroke="#8C9590" stroke-width="1.5"/>')
    o.append('<text x="36" y="66" class="s" style="fill:#5D666B">Placa da frente, lado dos botões (como a vês com os botões virados para ti)</text>')
    nets = NETS[kind]
    for n, path in nets.items():
        col = KSCOL[n] if kind == "ks" else KI_COL[n]
        pts = []
        for i, s in enumerate(path):
            if s == "dip":
                a, b = P[path[i - 1]], P[path[i + 1]]
                pts += [(a[0], 424), (b[0], 424)]
            else:
                pts.append(P[s][:2])
        o.append(ln(pts, col, 5))
    for s, (x, y, name) in P.items():
        kd = BTN_KD[s]; ks = (kd - 1) // 5 + 1; ki = (kd - 1) % 5 + 1
        ring = KSCOL[ks] if kind == "ks" else KI_COL[ki]
        o.append(f'<circle cx="{x:.0f}" cy="{y:.0f}" r="19" fill="#fff" stroke="{ring}" stroke-width="5"/><circle cx="{x:.0f}" cy="{y:.0f}" r="11" fill="#E8B46A"/>')
        lab = BTN_SHORT.get(name, name)
        sub = f"KS{ks}" if kind == "ks" else f"KI{ki}"
        o.append(f'<text x="{x:.0f}" y="{y+36:.0f}" text-anchor="middle" style="font:600 12px Barlow,sans-serif;fill:#1C2226;paint-order:stroke;stroke:#E4EFE9;stroke-width:5px;stroke-linejoin:round;">{lab}</text>')
        o.append(f'<text x="{x:.0f}" y="{y+50:.0f}" text-anchor="middle" style="font:600 11px Barlow,sans-serif;fill:{ring};paint-order:stroke;stroke:#E4EFE9;stroke-width:5px;stroke-linejoin:round;">{sub}</text>')
        if s in MEASURE:
            o.append(f'<circle cx="{x+20:.0f}" cy="{y-20:.0f}" r="11" fill="#FFD600" stroke="#1C2226" stroke-width="1.5"/>'
                     f'<text x="{x+20:.0f}" y="{y-15:.0f}" text-anchor="middle" style="font:700 13px Barlow,sans-serif;fill:#1C2226">{MEASURE[s]}</text>')
    # legenda
    y = 572
    title = "Os 4 fios dos GRUPOS (KS): cada um junta os botões do mesmo grupo" if kind == "ks" else "Os 4 fios das COLUNAS (KI): cada um junta um botão de cada grupo"
    o.append(f'<text x="20" y="{y}" class="h">{title}</text>')
    for k, (n, path) in enumerate(nets.items()):
        col = KSCOL[n] if kind == "ks" else KI_COL[n]
        names = ", ".join(BTN_SHORT.get(P[s][2], P[s][2]) for s in path if s != "dip")
        pin = 46 + n - 3 if kind == "ks" else 49 + n
        lx = 20 + (k % 2) * 490; ly = y + 30 + (k // 2) * 26
        o.append(ln([(lx, ly - 4), (lx + 34, ly - 4)], col, 5))
        o.append(f'<text x="{lx+44}" y="{ly}" class="s"><tspan font-weight="600" style="fill:{col}">{"KS" if kind == "ks" else "KI"}{n} → pino {pin}:</tspan> {names}</text>')
    H = y + 90
    return (f'<svg viewBox="0 0 1000 {H}" role="img" aria-labelledby="t-net-{kind}"><title id="t-net-{kind}">Ligações dos botões: fios dos {"grupos KS" if kind == "ks" else "colunas KI"}, com os botões nas posições reais</title>' + "".join(o) + "</svg>")


def svg_button_zoom():
    """Um botão por dentro: uma dupla vai ao fio do grupo, a outra ao fio da coluna."""
    G = INK; o = []
    cx, cy = 170, 150
    o.append(f'<rect x="{cx-70}" y="{cy-75}" width="140" height="150" rx="8" fill="#B8B2AA" stroke="{G}" stroke-width="2"/>')
    for lx, ly, n in ((cx - 50, cy - 105, 1), (cx + 20, cy - 105, 2), (cx - 50, cy + 75, 3), (cx + 20, cy + 75, 4)):
        o.append(f'<rect x="{lx}" y="{ly}" width="30" height="30" rx="3" fill="#C9CDD0" stroke="{G}" stroke-width="1.6"/>')
        o.append(f'<text x="{lx+15}" y="{ly+21}" text-anchor="middle" style="font:700 15px Barlow,sans-serif;fill:{G}">{n}</text>')
    # contactos por dentro
    o.append(ln([(cx - 35, cy - 75), (cx - 35, cy - 40), (cx + 35, cy - 40), (cx + 35, cy - 75)], KSCOL[3], 4))
    o.append(ln([(cx - 35, cy + 75), (cx - 35, cy + 40), (cx + 35, cy + 40), (cx + 35, cy + 75)], KI_COL[1], 4))
    o.append(f'<path d="M{cx-22},{cy+4} L{cx+22},{cy-14}" stroke="{G}" stroke-width="4" stroke-linecap="round"/><circle cx="{cx-22}" cy="{cy+4}" r="4" fill="{G}"/>')
    o.append(f'<text x="{cx}" y="{cy+24}" text-anchor="middle" style="font:600 11px Barlow,sans-serif;fill:{G}">carregar = fechar</text>')
    # fios para fora
    o.append(ln([(cx + 35, cy - 105), (cx + 35, cy - 125), (430, cy - 125)], KSCOL[3], 5))
    o.append(ln([(cx + 35, cy + 105), (cx + 35, cy + 125), (430, cy + 125)], KI_COL[1], 5))
    o.append(f'<text x="440" y="{cy-129}" class="h" style="fill:{KSCOL[3]}">dupla do GRUPO → fio KS3</text>')
    o.append(f'<text x="440" y="{cy-110}" class="s">vai aos outros botões do grupo (ECON, Recirc. auto, Desemb. frente) e ao pino 46</text>')
    o.append(f'<text x="440" y="{cy+121}" class="h" style="fill:{KI_COL[1]}">dupla da COLUNA → fio KI1</text>')
    o.append(f'<text x="440" y="{cy+140}" class="s">vai aos botões da coluna 1 (Ar ↑, Temp. esq. +, Temp. dir. +) e ao pino 50</text>')
    o.append(f'<text x="440" y="{cy-30}" class="s">Exemplo: a Recirculação. As duas pernas de cima estão sempre ligadas</text>')
    o.append(f'<text x="440" y="{cy-12}" class="s">entre si (uma dupla) e as duas de baixo também (a outra dupla).</text>')
    o.append(f'<text x="440" y="{cy+12}" class="s">Aqui desenhei 1+2 e 3+4, mas na tua placa podem ser 1+3 e 2+4:</text>')
    o.append(f'<text x="440" y="{cy+30}" class="s">é isso que o primeiro passo das medições descobre.</text>')
    return (f'<svg viewBox="0 0 1000 300" role="img" aria-labelledby="t-zoom"><title id="t-zoom">Um botão por dentro: uma dupla de pernas vai ao fio do grupo e a outra ao fio da coluna</title>' + "".join(o) + "</svg>")


def svg_test_botao():
    """Teste mínimo de um botão (Recirculação) com 2 PC817, acesos pelo ESP32 (GPIO16 e GPIO21, os pinos da montagem final)."""
    G = INK; o = []
    BX0, BX1 = 300, 450
    rows = [(60, "PC817 do GRUPO", "faz de L3", KSCOL[3], "ponto 46", "KS3 · grupo azul"),
            (260, "PC817 da COLUNA", "faz de C1", KI_COL[1], "ponto 50", "KI1 · coluna 1")]
    # cada PC817 com o seu GPIO (os mesmos da montagem final)
    for y, pin, sub in ((85, "GPIO16", "pino RX2"), (285, "GPIO21", "pino D21")):
        o.append(f'<text x="20" y="{y-4}" class="h" style="fill:{CREL}">{pin}</text><text x="20" y="{y+13}" class="s">{sub} do ESP32</text>')
        o.append(ln([(130, y), (190, y)], CREL, 3))
    for y0, title, sub, col, pt, net in rows:
        y1, y2 = y0 + 25, y0 + 85
        o.append(ln([(190, y1), (225, y1)], CREL, 3) + res_h(250, y1, "470 Ω", label_dy=-13) + ln([(275, y1), (BX0, y1)], CREL, 3))
        o.append(f'<rect x="{BX0}" y="{y0}" width="{BX1-BX0}" height="110" rx="6" fill="{CHIP}"/><circle cx="{BX0+14}" cy="{y0+14}" r="5" fill="#bbb"/>')
        o.append(chip_txt((BX0 + BX1) / 2, y0 + 52, title, "middle", size=14, weight=700))
        o.append(chip_txt((BX0 + BX1) / 2, y0 + 70, sub, "middle", col="#ddd", size=12, weight=500))
        o.append(chip_txt(BX0 + 8, y1 + 4, "1", col=PINC, size=13) + chip_txt(BX0 + 8, y2 + 4, "2", col=PINC, size=13))
        o.append(chip_txt(BX1 - 8, y1 + 4, "4", "end", col=PINC, size=13) + chip_txt(BX1 - 8, y2 + 4, "3", "end", col=PINC, size=13))
        o.append(ln([(BX0, y2), (270, y2)], G, 2.4) + gsym(270, y2) + f'<text x="222" y="{y2+36}" class="s">GND do ESP32</text>')
        o.append(f'<circle cx="700" cy="{y1 if y0 == 60 else y2}" r="13" fill="#E9B949" stroke="#9A7A2A" stroke-width="2"/>')
    # lado do painel
    o.append(ln([(BX1, 85), (687, 85)], KSCOL[3], 3.5))
    o.append(f'<text x="722" y="81" class="h" style="fill:{KSCOL[3]}">ponto 46</text><text x="722" y="98" class="s">KS3 · grupo azul (pad dourado)</text>')
    o.append(ln([(BX1, 145), (500, 145), (500, 285), (BX1, 285)], G, 3) + dot(500, 215))
    o.append('<text x="512" y="210" class="h">ponto comum</text><text x="512" y="227" class="s">só junta estes dois pinos</text>')
    o.append(ln([(BX1, 345), (687, 345)], KI_COL[1], 3.5))
    o.append(f'<text x="722" y="341" class="h" style="fill:{KI_COL[1]}">ponto 50</text><text x="722" y="358" class="s">KI1 · coluna 1 (pad dourado)</text>')
    o.append('<rect x="670" y="40" width="310" height="340" rx="14" fill="none" stroke="#8C9590" stroke-dasharray="6 5"/>')
    o.append('<text x="966" y="62" class="s" text-anchor="end" style="fill:#5D666B">painel (lado dos chips)</text>')
    o.append('<text x="20" y="420" class="s"><tspan font-weight="600">Funcionamento:</tspan> o ESP32 liga o GPIO16 e o GPIO21 durante 120 ms → os LEDs acendem → os transístores ligam o ponto 46 ao 50 → o painel vê a Recirculação.</text>')
    o.append('<text x="20" y="440" class="s">Na montagem de teste o GND do ESP32 já está ligado ao fio preto (B8), por isso não é preciso mais nenhum fio. O ponto preto em cada PC817 marca o pino 1.</text>')
    return ('<svg viewBox="0 0 1000 455" role="img" aria-labelledby="t-tb"><title id="t-tb">Teste de um botão: dois PC817 entre os pontos 46 e 50, acesos pelo GPIO16 e pelo GPIO21</title>' + "".join(o) + "</svg>")


# ---------------------------------------------------------------- blocos de texto da página
def key_table():
    keys = [("Recirculação", 11, 3, 1), ("ECON", 12, 3, 2), ("Recirculação automática", "13?", 3, 3), ("Desembaciador frente", 14, 3, 4),
            ("Ar ↑ (para-brisas)", 16, 4, 1), ("Ar → (face)", 17, 4, 2), ("Ar ↓ (pés)", 18, 4, 3), ("Desembaciador trás", 19, 4, 4),
            ("Temp. esq. +", 21, 5, 1), ("Temp. esq. −", 22, 5, 2), ("Ventilação −", 23, 5, 3), ("AUTO esq.", 24, 5, 4),
            ("Temp. dir. +", 26, 6, 1), ("Temp. dir. −", 27, 6, 2), ("Ventilação +", 28, 6, 3), ("AUTO dir.", 29, 6, 4)]
    rows = "".join(f'<tr><td>{n}</td><td class="num">{kd}</td><td>KS{ks}</td><td>KI{ki}</td></tr>' for n, kd, ks, ki in keys)
    return ('<h3>Código de cada botão (lido no bus)</h3>'
            '<div class="tbl"><table><thead><tr><th>Botão</th><th>KD</th><th>Linha</th><th>Coluna</th></tr></thead><tbody>' + rows + '</tbody></table></div>'
            '<p class="hint">KD = 5 × (KS − 1) + KI. Na leitura (endereço 0x43) as teclas soltas saem a 0 e a carregada a 1; o pedido repete-se a cada ~20 ms enquanto o botão está carregado. '
            'Os 16 foram confirmados a 6 de dezembro: cada toque pelos PC817 foi lido no bus e acendeu o LED certo.</p>')


def leds_visor():
    leds = [("1 e 4", "AUTO (acendem os dois com AUTO esq.)"), ("5", "Desembaciador trás"), ("6", "Ar ↓ (pés)"), ("7", "Ar → (face)"),
            ("8", "Ar ↑ (para-brisas)"), ("9", "Desembaciador frente"), ("10", "Recirculação automática"), ("11", "ECON"),
            ("12", "Recirculação"), ("2 e 3", "sem uso")]
    rows = "".join(f'<tr><td class="num">{p}</td><td>{n}</td></tr>' for p, n in leds)
    return ('<h2>LEDs de estado e visor</h2>'
            '<div class="cols"><div><h3>LEDs (HEF4894BT)</h3><p class="hint">Posição 1–12 pela ordem em que os bits chegam. Confirmado no carro a 5 de dezembro.</p>'
            '<div class="tbl"><table><thead><tr><th>Posição</th><th>LED</th></tr></thead><tbody>' + rows + '</tbody></table></div></div>'
            '<div><h3>Visor (LC75854, endereço 0x42)</h3><ul>'
            '<li><b>Temperatura esquerda:</b> pinos S19–S36. Valores LO, 16,0 a 28,0 °C (passos de 0,5) e HI; em Fahrenheit, 60 a 84 °F (passos de 1). Os algarismos leem-se por tabela de padrões (<a href="analysis/visor_tabela.json">visor_tabela.json</a>), testada com 163 de 163 registos (°C e °F, os dois lados). Indicador da unidade: D81 °F e D115 °C (esquerda), D9 °F e D43 °C (direita).</li>'
            '<li><b>Temperatura direita:</b> o mesmo desenho, 72 bits antes (S1–S18). Confirmada em 6 valores.</li>'
            '<li><b>Ventilação:</b> 12 barras. A 1.ª (D157) acende sempre com a ventilação ligada; as outras pela ordem D158, D159, D160, D156, D155, D154, D153, D149, D150, D151, D152. O D148 é o ícone da ventoinha.</li>'
            '<li><b>Por descodificar:</b> os ícones (setas da distribuição do ar, AUTO no visor).</li></ul>'
            '<h3>Bus</h3><ul><li>Relógio CCB a ~75 kHz (cada bit ~13 µs). Endereço enviado LSB primeiro.</li>'
            '<li>O visor é reescrito a cada ~5 s e sempre que algo muda; os LEDs a cada ~1 s.</li>'
            '<li>Com o carro trancado o painel fica sem 5 V e arranca do zero quando o carro acorda.</li></ul>'
            '<p class="hint">Dicionário completo: <a href="analysis/dicionario.md">analysis/dicionario.md</a>.</p></div></div>')


def outras_medicoes():
    rows = [
        ("LC75854: resistência de cada pino ao pad do flat",
         "64 → C3: 1,6 MΩ · 63 → B3: 71 kΩ · 62 → B2: 71,8 kΩ · 61 → C2: 67 kΩ · 59 → B8: 130 kΩ · 56 → C6: 23 kΩ · 55: sem pista",
         "Medido com o pino 1 no ponto (a orientação certa), mas o 64 devia dar ~100 Ω ao C3: medição a repetir."),
        ("CE ao 5 V (C6)", "10,01 kΩ", "O CE também tem pull-up de 10 kΩ, como o DO."),
        ("Díodo SD 78A (placa principal)", "6,28 kΩ / OL em Ω · 0,522 V / OL em modo díodo", "Díodo bom."),
        ("Chip “M60” (placa principal)", "marcação 42712G / BH734", "Infineon TLE4271-2G, regulador de 5 V."),
        ("Pistas seguidas na placa frontal", "B1 e B4 sem ligação · B5 banco direito · C5 banco esquerdo · C7 LEDs dos visores · C8 LEDs dos bancos (~10 kΩ ao GND)", "—"),
        ("Módulo avariado (só registo)", "DO a 0,41 V · B4 com 1,95 V", "No módulo bom o DO está a 5 V e o B4 não tem ligação."),
    ]
    body = "".join(f'<tr><td>{a}</td><td>{b}</td><td>{c}</td></tr>' for a, b, c in rows)
    return ('<h2>Outras medições</h2><div class="tbl"><table><thead><tr><th>O quê</th><th>Medido</th><th>Notas</th></tr></thead><tbody>' + body +
            '</tbody></table></div><p class="hint">Medições em bruto: <a href="analysis/flat_raw_measurements.md">flat_raw_measurements.md</a> e '
            '<a href="analysis/validacao_2026-12-05.md">validacao_2026-12-05.md</a>.</p>')


GALLERY = [("Photos", "P", "Fotos originais: as duas placas, dos dois lados"),
           ("Photos_extra", "E", "Placa frontal sem a ventoinha e a frente do painel"),
           ("Photos_extra2", "F", "Pormenores da placa frontal (zona da ventoinha e transístor 6B)"),
           ("Photos_extra3", "G", "Chips da placa principal ao pormenor"),
           ("Photos_extra4", "H", "Os fios soldados na ficha do flat"),
           ("Photos_extra5", "I", "O kit de resistências"),
           ("Photos_bancos", "K", "Comandos dos bancos aquecidos"),
           ("Photos_extra6", "J", "Lado dos chips: os pontos dos botões (foto e desenho)")]


def gallery():
    from PIL import Image, ImageOps
    out = []
    tdir = os.path.join(ROOT, "analysis", "thumbs")
    os.makedirs(tdir, exist_ok=True)
    for folder, pre, title in GALLERY:
        d = os.path.join(ROOT, folder)
        if not os.path.isdir(d):
            continue
        files = sorted(f for f in os.listdir(d) if f.lower().endswith((".jpg", ".jpeg", ".png")))
        cells = []
        for i, f in enumerate(files, 1):
            code = f"{pre}{i:02d}"
            thumb = os.path.join(tdir, code + ".jpg")
            if not os.path.exists(thumb):
                im = ImageOps.exif_transpose(Image.open(os.path.join(d, f))).convert("RGB")
                im.thumbnail((480, 480)); im.save(thumb, quality=72, optimize=True)
            cells.append(f'<a href="{folder}/{f}" target="_blank"><img src="analysis/thumbs/{code}.jpg" alt="{title}, foto {code}" loading="lazy"><span>{code}</span></a>')
        out.append(f'<h3>{title} <span class="hint">({len(files)})</span></h3><div class="gal">' + "".join(cells) + "</div>")
    return "".join(out) + '<p class="hint">Clica numa foto para a abrir em tamanho original.</p>'


def datasheets_list():
    d = os.path.join(ROOT, "datasheets")
    files = sorted(f for f in os.listdir(d) if f.lower().endswith(".pdf"))
    items = "".join(f'<li><a href="datasheets/{f}">{f[:-4].replace("_", " ")}</a></li>' for f in files)
    return f'<h3>Datasheets ({len(files)})</h3><ul class="dsl">{items}</ul>'


def main():
    tpl = open(os.path.join(os.path.dirname(__file__), "template.html"), encoding="utf-8").read()
    html = tpl.replace("{{SVG_BUS}}", svg_bus()).replace("{{SVG_CCB}}", svg_ccb()).replace("{{SVG_ESP}}", svg_esp()).replace("{{SVG_TEST}}", svg_test()).replace("{{SVG_MATRIX}}", svg_matrix()).replace("{{SVG_OPTOS}}", svg_optos()).replace("{{SVG_PC817}}", svg_pc817()).replace("{{SVG_INSIDE}}", svg_pc817_inside()).replace("{{SVG_CUT}}", svg_cut()).replace("{{SVG_RIBBON}}", svg_ribbon()).replace("{{SVG_FULL}}", svg_full()).replace("{{SVG_BC817}}", svg_bc817()).replace("{{RES_KIT}}", res_kit_table()).replace("{{SVG_FINAL_MAIN}}", svg_final_main()).replace("{{SVG_FINAL_SEATS}}", svg_final_seats()).replace("{{SVG_PINOUTS}}", svg_pinouts()).replace("{{SVG_SWITCH}}", svg_switch()).replace("{{SVG_TEST_BOTAO}}", svg_test_botao()).replace("{{SVG_BTN_ZOOM}}", svg_button_zoom()).replace("{{SVG_NET_KS}}", svg_buttons_net("ks")).replace("{{SVG_NET_KI}}", svg_buttons_net("ki")).replace("{{KEY_TABLE}}", key_table()).replace("{{LEDS_VISOR}}", leds_visor()).replace("{{OUTRAS_MEDICOES}}", outras_medicoes()).replace("{{GALLERY}}", gallery()).replace("{{DATASHEETS}}", datasheets_list())
    codex = os.path.join(os.path.dirname(__file__), "codex_section.html")
    html = html.replace("{{CODEX}}", open(codex, encoding="utf-8").read() if os.path.exists(codex) else
                        "<p>A revisão independente com o Codex (gpt-astra@xhigh) ainda está a correr. Esta secção é preenchida quando terminar.</p>")
    out = os.path.join(ROOT, "RELATORIO.html")
    open(out, "w", encoding="utf-8").write(html)
    print("escrito", out, len(html))


if __name__ == "__main__":
    main()
