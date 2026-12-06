#!/usr/bin/env python3
"""Exporta os diagramas do relatório para docs/img/*.png (para o README.md no GitHub).

Uso: python3 -I work/html_gen/export_docs.py   (precisa do google-chrome)
"""
import os, re, runpy, subprocess, tempfile

HERE = os.path.dirname(os.path.abspath(__file__))
ROOT = os.path.dirname(os.path.dirname(HERE))
OUT = os.path.join(ROOT, "docs", "img")
m = runpy.run_path(os.path.join(HERE, "build.py"), run_name="export")

FIGS = [("bus", "svg_bus", ()), ("ccb", "svg_ccb", ()), ("esp_proposta", "svg_esp", ()), ("teste_divisores", "svg_test", ()),
        ("bc817", "svg_bc817", ()), ("matriz", "svg_matrix", ()), ("pc817_matriz", "svg_optos", ()), ("pc817_ligacao", "svg_pc817", ()),
        ("pc817_dentro", "svg_pc817_inside", ()), ("corte_do", "svg_cut", ()), ("flat_corte", "svg_ribbon", ()),
        ("montagem_teste", "svg_full", ()), ("final_geral", "svg_final_main", ()), ("final_bancos", "svg_final_seats", ()),
        ("final_pinagem", "svg_pinouts", ()), ("botao_pernas", "svg_switch", ()), ("botao_dentro", "svg_button_zoom", ()),
        ("fios_grupos", "svg_buttons_net", ("ks",)), ("fios_colunas", "svg_buttons_net", ("ki",)), ("teste_um_botao", "svg_test_botao", ())]

CSS = """<link href="https://fonts.googleapis.com/css2?family=Barlow:wght@400;500;600;700&display=swap" rel="stylesheet">
<style>html,body{margin:0;background:#fff}svg{display:block}
svg .board{fill:#F4F6F4;stroke:#8C9590;stroke-width:1.4}
svg .h{font:600 15px Barlow,sans-serif;fill:#1C2226}
svg .s{font:13px Barlow,sans-serif;fill:#1C2226}
svg .n{font:600 11px Barlow,sans-serif;fill:#5B4A1E}</style>"""

os.makedirs(OUT, exist_ok=True)
with tempfile.TemporaryDirectory() as tmp:
    for name, fn, args in FIGS:
        svg = m[fn](*args)
        vb = re.search(r'viewBox="-?[\d.]+ -?[\d.]+ ([\d.]+) ([\d.]+)"', svg)
        w, h = float(vb.group(1)), float(vb.group(2))
        svg = svg.replace("<svg ", f'<svg width="{w:.0f}" height="{h:.0f}" ', 1)
        page = os.path.join(tmp, name + ".html")
        open(page, "w", encoding="utf-8").write("<!DOCTYPE html><meta charset=utf-8>" + CSS + svg)
        png = os.path.join(OUT, name + ".png")
        subprocess.run(["google-chrome", "--headless=new", "--disable-gpu", "--no-sandbox", "--hide-scrollbars",
                        "--force-device-scale-factor=2", f"--window-size={int(w)},{int(h)}", "--virtual-time-budget=4000",
                        f"--screenshot={png}", "file://" + page], capture_output=True, timeout=90)
        print(name, os.path.getsize(png) if os.path.exists(png) else "FALHOU")
