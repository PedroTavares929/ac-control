#!/usr/bin/env python3
"""Interface web ao vivo para o ESP32 (ccb_sniffer).

Uso:  python3 work/esp32/painel_live.py [/dev/ttyUSB0]

  http://localhost:8765/        controlo: temperaturas, ventilação e os 16 botões (pelos PC817)
  http://localhost:8765/debug   depuração: bits do visor, LEDs, teclas, bus e gravação

Grava quando carregas em "Gravar" (depuração): analysis/captures/sessao_AAAAMMDD_HHMMSS.log (tudo, com RAW e marcas).
"""
import datetime
import glob
import http.server
import json
import os
import queue
import re
import socketserver
import sys
import threading
import time

import serial

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
PORT_HTTP = 8765

state = {
    'connected': False, 'port': None, 'banner': [], 'display': {}, 'display_changed': {}, 'leds': None,
    'leds_changed': [], 'keys': None, 'keys_ms': None, 'do_events': 0, 'bus': {}, 'pins': {}, 'counts': {},
    'recording': None, 'last_rx': 0, 'log': [], 'snaps': 0, 'last_snap': None, 'blank': None,
    'power': None, 'macro': None,
    # Alvos: o valor que a página pediu e que o painel ainda não mostra ('left'/'right' -> '23.5', '70F', 'LO', 'HI';
    # 'fan' -> '1'..'12'). Cada mudança soma 1 à versão (começa na hora do arranque, para a página não ficar presa a
    # versões de um servidor anterior). unidade = 'C' ou 'F', lida no visor.
    'alvos': {}, 'alvos_v': int(time.time() * 1000), 'unidade': 'C',
}

# Os 16 botões (KD = 5 × (KS − 1) + KI), confirmados pelos PC817 a 2026-12-06.
BUTTONS = {11: 'Recirculação', 12: 'ECON', 13: 'Recirc. automática', 14: 'Desemb. frente', 16: 'Ar ↑ para-brisas',
           17: 'Ar → face', 18: 'Ar ↓ pés', 19: 'Desemb. trás', 21: 'Temp. esq. +', 22: 'Temp. esq. −', 23: 'Ventilação −',
           24: 'AUTO esq.', 26: 'Temp. dir. +', 27: 'Temp. dir. −', 28: 'Ventilação +', 29: 'AUTO dir.'}
# Toques da página de controlo. O ritmo é imposto pelo ESP32 (firmware v6: fila de 16 e uma pausa depois de cada
# toque, que o servidor acerta para PAUSA ao ligar): o servidor só encaminha. Toque curto = 'p<KD>,TOQUE'. Manter (a página só pede depois de 0,35 s
# carregado; no carro, AUTO mantido iguala os dois lados) = 'h<KD>' e, ao soltar, 'h0'. O ESP32 larga sozinho
# ao fim de 5 s. Cada 'h0' larga o "manter" pedido antes dele, por isso a ordem dos pedidos chega.
# Medido a 2026-12-06: o painel só conta uma tecla com ~3–4 leituras seguidas (a cada ~20 ms) e ignora um toque que
# chegue menos de ~150 ms depois de largar o anterior. Com um tempo fixo (120 ms) às vezes só havia 2 leituras,
# quando o painel estava ocupado a escrever o visor. Firmware v7: TOQUE = 0 = o ESP32 larga só depois de ver o
# painel ler a tecla 4 vezes (60–400 ms).
TOQUE = 0            # ms; 0 = até 4 leituras
PAUSA = 160          # ms depois de largar, antes do toque seguinte
holds = set()        # ids de "manter" em curso
last_key = [None, 0.0, 0]   # [KD, hora da última leitura, leituras seguidas]: um toque só conta à 3.ª leitura
pending_off = 0.0           # hora de um "ventilação −" no nível 1: desligado só quando os LEDs apagarem
macro_lock = threading.Lock()
# Sincronização (alvos): a página muda o valor logo e uma thread carrega no painel até ele mostrar o mesmo.
cv = threading.Condition()  # acorda quem espera por um "largado" do ESP32 ou por uma leitura nova do visor
toques = {}                 # KD -> [toques largados, toques largados sem o painel ler a tecla], contados pelo ESP32
mudou_em = {}               # campo -> hora (PC) da última mudança do valor lido no visor
largado_em = {}             # KD -> hora (PC) do último "largado"
desde = {}                  # campo -> hora em que o alvo apareceu (para o registo do tempo que levou)
acordar = threading.Event() # um alvo mudou: a thread não espera pela volta seguinte
em_ronda = threading.Event()  # há toques da sincronização a caminho do ESP32
pendentes = {}              # KD -> [toques nossos ainda sem "largado", hora do último]: uma leitura dessa tecla é nossa
early = set()        # ids largados antes de o pedido de manter chegar
lock = threading.Lock()
listeners = []
rec_file = None
ser_ref = None
ser_lock = threading.Lock()


SNAP_PATH = os.path.join(ROOT, 'analysis', 'captures', 'visor_registos.jsonl')
tables = {}   # campo -> {'bits': [índices D], 'rows': [(valor, assinatura)]}


def dbits(blocks):
    # 4 blocos -> {número D (1..164): 0/1}. Bloco 0 tem D1–D44, os outros 40 bits cada.
    out = {}
    for b in range(4):
        sb = blocks.get(str(b)) or blocks.get(b)
        if not sb:
            return None
        n = 44 if b == 0 else 40
        for i in range(n):
            out[(i + 1) if b == 0 else 44 + 40 * (b - 1) + i + 1] = int(sb[i])
    return out


def build_tables():
    global tables
    if not os.path.exists(SNAP_PATH):
        return
    snaps = []
    for l in open(SNAP_PATH, encoding='utf-8'):
        try:
            r = json.loads(l)
        except Exception:
            continue
        d = dbits(r.get('blocks', {}))
        if d:
            snaps.append((r, d))
    new = {}
    for field in ('left',):
        rows = [(r[field].strip().upper(), d) for r, d in snaps if r.get(field, '').strip()]
        vals = sorted({v for v, _ in rows})
        if len(vals) < 2:
            continue
        keys = list(range(73, 145))      # só os pinos do visor esquerdo (S19–S36): o direito não interfere
        # bits que mudam com o valor, mas não entre registos com o mesmo valor
        noisy = set()
        for v in vals:
            same = [d for vv, d in rows if vv == v]
            for k in keys:
                if len({d[k] for d in same}) > 1:
                    noisy.add(k)
        varying = [k for k in keys if len({d[k] for _, d in rows}) > 1 and k not in noisy]
        table = []
        for v in vals:
            same = [d for vv, d in rows if vv == v]
            table.append((v, tuple(same[-1][k] for k in varying)))
        new[field] = {'bits': varying, 'rows': table}
    # O visor direito usa o mesmo desenho do esquerdo, 18 pinos (72 bits) antes: S1–S18 = S19–S36.
    if 'left' in new:
        lb = new['left']['bits']
        keep = [i for i, k in enumerate(lb) if k > 72]
        new['right'] = {'bits': [lb[i] - 72 for i in keep],
                        'rows': [(v, tuple(sig[i] for i in keep)) for v, sig in new['left']['rows']]}
    tables = new


# Valores em °C ("20.5") e em °F ("70F", 60 a 84 em passos de 1; LO e HI são iguais nas duas unidades).
# Indicador da unidade no visor: esquerdo D81 = °F, D115 = °C; direito D9 = °F, D43 = °C.

# Ventilação: 12 barras. A 1.ª (D157) está sempre acesa com a ventilação ligada; as outras 11 acendem
# por esta ordem a cada toque no +. Nível = número de barras acesas (1 a 12).
FAN_BITS = [157, 158, 159, 160, 156, 155, 154, 153, 149, 150, 151, 152]

# Ordem dos valores de temperatura, a de cada toque no + (27 em cada unidade, por isso a posição é a mesma nas duas).
TEMPS_C = ['LO'] + [f'{i / 2:.1f}' for i in range(32, 57)] + ['HI']
TEMPS_F = ['LO'] + [f'{i}F' for i in range(60, 85)] + ['HI']
LIMITES = {'left': (0, 26), 'right': (0, 26), 'fan': (1, 12)}   # ventilação nunca abaixo de 1: o − no 1 desliga
TECLA_ALVO = {('left', 1): 21, ('left', -1): 22, ('right', 1): 26, ('right', -1): 27, ('fan', 1): 28, ('fan', -1): 23}
CAMPO_DA_TECLA = {kd: c for (c, _), kd in TECLA_ALVO.items()}
NOMES = {'left': 'Temp. esq.', 'right': 'Temp. dir.', 'fan': 'Ventilação'}
LOTE = 4           # toques por volta, no máximo; depois confirma no visor e recalcula
DESISTE_S = 5.0    # sem avançar este tempo (ou 2 voltas), larga o alvo e a página volta ao valor do painel


def indice(campo, valor):
    # posição de um valor na ordem do painel (LO e HI estão na mesma posição em °C e em °F); None se não for conhecido
    if valor is None:
        return None
    if campo == 'fan':
        return int(valor) if str(valor).isdigit() else None
    for esc in (TEMPS_C, TEMPS_F):
        if valor in esc:
            return esc.index(valor)
    return None


def rotulo(campo, i, unidade):
    return str(i) if campo == 'fan' else (TEMPS_F if unidade == 'F' else TEMPS_C)[i]


def bonito(campo, valor):
    # para as mensagens da página: '22.5' -> '22,5 °C', '70F' -> '70 °F', ventilação '7' -> 'nível 7'
    if campo == 'fan':
        return f'nível {valor}'
    if valor.endswith('F'):
        return valor[:-1] + ' °F'
    return valor.replace('.', ',') + ' °C' if valor[:1].isdigit() else valor


def decode_values():
    with lock:
        d = dbits(state['display'])
    if not d:
        return None
    out = {}
    for field, t in tables.items():
        sig = tuple(d.get(k, 0) for k in t['bits'])
        best = min(t['rows'], key=lambda r: sum(a != b for a, b in zip(r[1], sig)))
        dist = sum(a != b for a, b in zip(best[1], sig))
        out[field] = {'value': best[0], 'dist': dist, 'nbits': len(t['bits'])}
    bars = sum(d.get(k, 0) for k in FAN_BITS)
    contiguous = all(d.get(k, 0) for k in FAN_BITS[:bars])
    out['fan'] = {'value': str(bars), 'dist': 0 if contiguous else 1, 'nbits': bars}
    return out


def now():
    return datetime.datetime.now().strftime('%H:%M:%S.%f')[:-3]


def push(kind, data):
    msg = json.dumps({'kind': kind, 'data': data})
    for q in list(listeners):
        try:
            q.put_nowait(msg)
        except queue.Full:
            pass


def add_log(text):
    with lock:
        state['log'].append(text)
        del state['log'][:-300]
    push('log', text)


def record(line):
    global rec_file
    if rec_file:
        rec_file.write(f'{now()} {line}\n')


RE_VISOR = re.compile(r'VISOR 0x42 bloco (\d) \((\d+) bits\): ([01 ]+)$')
RE_LEDS = re.compile(r'LEDS \(HEF, (\d+) bits enviados\): ([01]+)')
RE_TECLAS = re.compile(r'TECLAS 0x43 \((\d+) bits\) DO: ([01]+)')
RE_DIF = re.compile(r'repouso=(\d) -> diferente: (.*)$')
RE_BLOCO = re.compile(r'BLOCO (\d+) transicoes, (\d+) us, mudaram:([A-Z ]*), fim D(\d) C(\d) E(\d) O(\d) S(\d)(.*)$')
RE_CLK = re.compile(r'CLOCK min alto (\d+) ns / baixo (\d+) ns \(~(\d+) kHz\)')
RE_NS = re.compile(r'(\d+) ns/amostra')
RE_LOST = re.compile(r'(\d+) blocos perdidos')
RE_COUNTS = re.compile(r'# visor=(\d+) teclas=(\d+) outros=(\d+) leds=(\d+) pedidos=(\d+) blocos_perdidos=(\d+)')
RE_LARGADO = re.compile(r'^# PC817 KD(\d+): largado ao fim de \d+ ms, (\d+) leituras')


def visor_lido(old_dv, dv):
    # Chamada a cada leitura nova do visor: guarda quando cada valor mudou e acorda quem espera por ele.
    t = time.time()
    for f in dv:
        if not old_dv or (old_dv.get(f) or {}).get('value') != dv[f]['value']:
            mudou_em[f] = t
    with cv:
        cv.notify_all()


def handle(line):
    record(line)
    if line.startswith('RAW '):
        return
    with lock:
        state['last_rx'] = time.time()
    body = re.sub(r'^\[\d+ ms\]\s*', '', line)
    m = RE_VISOR.search(body)
    if m:
        blk, bits = int(m.group(1)), m.group(3).replace(' ', '')
        with lock:
            old = state['display'].get(blk)
            changed = [i for i in range(min(len(bits), len(old or ''))) if old[i] != bits[i]] if old else []
            state['display'][blk] = bits
            if changed:
                state['display_changed'][blk] = {'t': time.time(), 'bits': changed}
        push('display', {'block': blk, 'bits': bits, 'changed': changed})
        with lock:
            d = dbits(state['display'])
        if d is not None:
            blank = not any(d.values())     # visor apagado: painel em repouso (carro trancado ou sem 5 V)
            # unidade: esquerdo D81 = °F, D115 = °C; direito D9 = °F, D43 = °C (também acesos com LO e HI)
            unidade = 'F' if d.get(81) or d.get(9) else 'C' if d.get(115) or d.get(43) else None
            with lock:
                was, state['blank'] = state['blank'], blank
                if unidade:
                    state['unidade'] = unidade
            if was != blank:
                push('panel', {'blank': blank})
        dv = decode_values()
        if dv is not None:
            with lock:
                old_dv = state.get('decoded')
                state['decoded'] = dv
            visor_lido(old_dv, dv)
            push('decoded', dv)
            if old_dv and any(old_dv.get(f, {}).get('value') != dv[f]['value'] for f in dv):
                add_log(f'{now()} VALORES: ' + ', '.join(f"{f}={dv[f]['value']}" for f in dv))
        if changed:
            add_log(f'{now()} visor bloco {blk}: mudaram os bits {",".join(str(c + 1) for c in changed)}')
        return
    m = RE_LEDS.search(body)
    if m:
        bits = m.group(2)
        with lock:
            old = state['leds']
            changed = [i for i in range(12) if old and old[i] != bits[i]]
            state['leds'] = bits
        push('leds', {'bits': bits, 'changed': changed})
        global pending_off
        if '1' not in bits and time.time() - pending_off < 3:
            set_power(False)
        elif '1' in bits and time.time() - pending_off > 3:
            set_power(True)             # (logo a seguir ao toque ainda podem chegar os LEDs de antes)
        if changed:
            add_log(f'{now()} LEDs: mudaram as posicoes {",".join(str(c + 1) for c in changed)} -> {bits}')
        return
    m = RE_TECLAS.search(body)
    if m:
        with lock:
            state['keys'] = {'bits': m.group(2), 'diff': None}
        return
    m = RE_DIF.search(body)
    if m:
        k = re.search(r'KD(\d+)', m.group(2))
        if k:
            kd, t = int(k.group(1)), time.time()
            if kd != last_key[0] or t - last_key[1] > 0.1:
                last_key[0], last_key[2] = kd, 0
            last_key[1] = t
            last_key[2] += 1
            if last_key[2] == 3:            # o painel só conta a tecla com ~3–4 leituras seguidas
                on_key_press(kd)
        with lock:
            k = state['keys'] or {'bits': ''}
            k['diff'] = m.group(2)
            k['t'] = now()
            state['keys'] = k
        push('keys', k)
        add_log(f'{now()} TECLA: {m.group(2)}')
        return
    if 'DO desceu' in body:
        with lock:
            state['do_events'] += 1
        push('do', {'level': 0})
        add_log(f'{now()} DO desceu (pedido de tecla)')
        return
    if 'DO subiu' in body:
        push('do', {'level': 1})
        return
    m = RE_BLOCO.search(body)
    if m:
        bus = {'n': int(m.group(1)), 'us': int(m.group(2)), 'changed': m.group(3).split()}
        pins = dict(zip(['DATA', 'CLOCK', 'CE', 'DO', 'STR'], [int(m.group(i)) for i in range(4, 9)]))
        rest = m.group(9)
        c = RE_CLK.search(rest)
        if c:
            bus.update({'hi_ns': int(c.group(1)), 'lo_ns': int(c.group(2)), 'khz': int(c.group(3))})
        n = RE_NS.search(rest)
        if n:
            bus['ns_sample'] = int(n.group(1))
        lost = RE_LOST.search(rest)
        bus['lost'] = int(lost.group(1)) if lost else 0
        bus['cut'] = 'CORTADO' in rest
        bus['full'] = 'BUFFER CHEIO' in rest
        with lock:
            state['bus'] = bus
            state['pins'] = pins
        push('bus', {'bus': bus, 'pins': pins})
        return
    m = RE_COUNTS.search(line)
    if m:
        keys = ['visor', 'teclas', 'outros', 'leds', 'pedidos', 'perdidos']
        with lock:
            state['counts'] = dict(zip(keys, map(int, m.groups())))
        push('counts', state['counts'])
        return
    m = RE_LARGADO.search(line)
    if m:       # o ESP32 largou uma tecla: conta para quem espera pelos seus toques (a linha segue para o registo)
        kd = int(m.group(1))
        with cv:
            n = toques.setdefault(kd, [0, 0])
            n[0] += 1
            n[1] += m.group(2) == '0'
            largado_em[kd] = time.time()
            if kd in pendentes:
                pendentes[kd][0] = max(0, pendentes[kd][0] - 1)
            cv.notify_all()
    if line.startswith('#'):
        with lock:
            state['banner'].append(line)
            del state['banner'][:-6]
        add_log(f'{now()} {line}')
        return
    add_log(f'{now()} {body}')


def serial_loop(port_arg):
    while True:
        # o ESP32 (CH340/CP210x) aparece como ttyUSB; o ttyACM é o Teensy do projeto do CAN, nunca usar
        port = port_arg or next(iter(sorted(glob.glob('/dev/ttyUSB*'))), None)
        if not port:
            with lock:
                state['connected'] = False
            push('status', {'connected': False, 'port': None})
            time.sleep(1)
            continue
        try:
            ser = serial.Serial(port, 921600, timeout=0.3)
        except Exception as e:
            push('status', {'connected': False, 'port': port, 'error': str(e)})
            time.sleep(1)
            continue
        global ser_ref
        ser_ref = ser
        with ser_lock:
            ser.write(f'h0\ng{PAUSA}\n'.encode())   # larga qualquer tecla que tenha ficado carregada; acerta a pausa
        with lock:
            state['connected'], state['port'] = True, port
        push('status', {'connected': True, 'port': port})
        buf = b''
        last_s = 0
        try:
            while True:
                data = ser.read(4096)
                if time.time() - last_s > 5:
                    with ser_lock:
                        ser.write(b's')
                    last_s = time.time()
                if not data:
                    continue
                buf += data
                while b'\n' in buf:
                    raw, buf = buf.split(b'\n', 1)
                    handle(raw.decode('utf-8', 'replace').rstrip('\r'))
        except Exception as e:
            with lock:
                state['connected'] = False
            push('status', {'connected': False, 'port': port, 'error': str(e)})
            try:
                ser.close()
            except Exception:
                pass
            time.sleep(1)


def set_power(on):
    with lock:
        was, state['power'] = state['power'], on
    if was != on:
        push('power', {'on': on})
        add_log(f'{now()} CLIMATRONIC: {"ligado" if on else "desligado"}')


def on_key_press(kd):
    # O visor não mostra se o Climatronic está desligado: deduz-se das teclas (também as carregadas à mão) e dos LEDs.
    # Ventilação − no nível 1 desliga, e aí os LEDs apagam todos (visto a 2026-12-06; o visor fica igual).
    # Ventilação + e AUTO ligam.
    global pending_off
    with lock:
        fan = (state.get('decoded') or {}).get('fan', {}).get('value')
        leds = state.get('leds') or ''
    if kd == 23 and fan == '1':
        if '1' in leds:
            pending_off = time.time()   # confirma quando os LEDs apagarem
        else:
            set_power(False)            # os LEDs já estavam apagados: não há outra confirmação
    elif kd in (24, 28, 29):
        pending_off = 0.0
        set_power(True)
    # Uma tecla de temperatura/ventilação lida sem toque nosso a caminho é outra mão (o botão físico, ou a página de
    # depuração): ganha ela, e o alvo desse campo cai. AUTO também mexe na ventilação e nas temperaturas.
    if nosso(kd):
        return
    if kd in CAMPO_DA_TECLA:
        largar_alvo([CAMPO_DA_TECLA[kd]], texto=f'{BUTTONS[kd]} carregado no painel: fica o valor do painel')
    elif kd in (24, 29):
        largar_alvo(list(LIMITES), texto='AUTO carregado no painel')


def nosso(kd):
    # Há um toque desta tecla pedido por este servidor e ainda sem "largado" (as leituras da tecla chegam antes dele)?
    # Os 5 s cobrem uma linha perdida ou um toque recusado com a fila do ESP32 cheia.
    with cv:
        n, t = pendentes.get(kd, (0, 0))
    return n > 0 and time.time() - t < 5


def pedir(kd, cmd):
    # manda um toque ou um "manter" ao ESP32 e conta-o como nosso até chegar o "largado"
    with cv:
        p = pendentes.setdefault(kd, [0, 0])
        p[0] += 1
        p[1] = time.time()
    send(cmd)


def atalho(nome):
    # quente/frio: um toque de cada vez em cada lado que ainda não está em HI/LO, até o visor confirmar (passar do
    # HI ou do LO não faz nada). desligar: ventilação − até o Climatronic desligar (espera pelo visor entre toques,
    # porque é o nível 1 lido no visor que diz que o − seguinte desliga). ligar: um toque em AUTO.
    try:
        t = time.time()     # deixa acabar os toques da sincronização que já estão na fila do ESP32 (até 4 s)
        while em_ronda.is_set() and time.time() - t < 4:
            time.sleep(0.05)
        if nome == 'ligar':
            tap(24)
        elif nome == 'desligar':
            for _ in range(16):
                if state['power'] is False or not (state['connected'] and ser_ref):
                    break
                tap(23)
                for _ in range(12):             # espera pelo visor e pelos LEDs (até 1,2 s)
                    time.sleep(0.1)
                    if state['power'] is False:
                        break
        else:
            alvo = 'HI' if nome == 'quente' else 'LO'
            for _ in range(70):
                with lock:
                    d = state.get('decoded') or {}
                teclas = []
                for lado, mais, menos in (('left', 21, 22), ('right', 26, 27)):
                    v = d.get(lado, {})
                    if not (v.get('dist') == 0 and v.get('value') == alvo):
                        teclas.append(mais if alvo == 'HI' else menos)
                if not teclas or not (state['connected'] and ser_ref):
                    break
                for kd in teclas:
                    tap(kd)
                    time.sleep((max(TOQUE, 120) + PAUSA) / 1000 + 0.02)
    finally:
        with lock:
            state['macro'] = None
        push('macro', {'nome': None})
        macro_lock.release()


# ------------------------------------------------------------------ CAN: estado do clima no 0x6E1 (pelo ESP32)
# B0/B1 temperatura esq./dir. em meios graus da unidade do painel (°C ×2, °F ×2), 0 = LO, 254 = HI, 255 = sem leitura;
# B2 ventilação (0 = desligado); B3 LEDs: 0 AUTO, 1 desemb. trás, 2 ar aos pés, 3 ar à cara, 4 ar ao para-brisas,
# 5 desemb. frente, 6 recirc. auto, 7 ECON; B4: 0 recirculação, 1 ligado, 2 visor em repouso, 3 °F, 4 a sincronizar;
# B5 contador. Só sai com o CAN do ESP32 em modo normal ('cn').
CAN_ID_ESTADO = 0x6E1
can_tx = False
can_seq = 0


def can_frame():
    with lock:
        d = state.get('decoded') or {}
        leds = state.get('leds') or '0' * 12
        power, blank = state.get('power'), state.get('blank')
        alvos = dict(state.get('alvos') or {})

    def temp(v):
        if not v or v.get('dist') != 0:
            return 255
        x = v['value']
        if x == 'LO':
            return 0
        if x == 'HI':
            return 254
        return int(round(float(x.rstrip('F')) * 2))
    fan = (d.get('fan') or {}).get('value')
    fanv = 0 if power is False else (int(fan) if fan and str(fan).isdigit() else 0)
    L = lambda i: leds[i - 1] == '1' if len(leds) >= i else False
    b3 = ((L(1) or L(4)) << 0) | (L(5) << 1) | (L(6) << 2) | (L(7) << 3) | (L(8) << 4) | (L(9) << 5) | (L(10) << 6) | (L(11) << 7)
    f = str((d.get('left') or {}).get('value', '')).endswith('F') or str((d.get('right') or {}).get('value', '')).endswith('F')
    b4 = (L(12) << 0) | ((power is not False) << 1) | (bool(blank) << 2) | (f << 3) | (bool(alvos) << 4)
    return bytes([temp(d.get('left')), temp(d.get('right')), fanv, b3, b4])


def can_publisher():
    global can_seq
    last, t_last = None, 0.0
    while True:
        time.sleep(0.05)
        if not (can_tx and ser_ref and state['connected']):
            continue
        fr = can_frame()
        dt = time.time() - t_last
        # 1 por segundo, ou logo que mude, mas nunca mais de 5 por segundo (~0,1–0,7 % da rede de 100 kbit/s)
        if (fr != last and dt >= 0.2) or dt >= 1.0:
            can_seq = (can_seq + 1) & 0xFF
            try:
                send(f'ct{CAN_ID_ESTADO:03X},' + (fr + bytes([can_seq, 0, 0])).hex().upper())
            except Exception:
                pass
            last, t_last = fr, time.time()


def send(cmd):
    with ser_lock:
        ser_ref.write((cmd + '\n').encode())


def tap(kd):
    pedir(kd, f'p{kd}' if TOQUE == 0 else f'p{kd},{TOQUE}')


# ---------- Alvos: a página muda já, o servidor acerta o painel a seguir ----------

def publicar_alvos(nota=None):
    with lock:
        state['alvos_v'] += 1
        out = {'alvos': dict(state['alvos']), 'v': state['alvos_v'], 'unidade': state['unidade'], 'nota': nota}
    push('alvos', out)
    return out


def real(campo):
    # posição do valor que o visor mostra, só se a leitura for certa (dist 0); senão None
    with lock:
        v = (state.get('decoded') or {}).get(campo) or {}
        certo = v.get('dist') == 0 and state['blank'] is False and state['connected']
    return indice(campo, v.get('value')) if certo else None


def mudar_alvo(campo, delta):
    # Soma delta ao alvo do campo (ou ao valor do painel, se não houver alvo) e limita-o. Tudo dentro do lock: cliques
    # rápidos chegam em pedidos paralelos e nenhum se pode perder. Devolve None se não houver leitura certa.
    with lock:
        v = (state.get('decoded') or {}).get(campo) or {}
        r = indice(campo, v.get('value')) if v.get('dist') == 0 and state['blank'] is False else None
        antes = state['alvos'].get(campo)
        base = indice(campo, antes) if antes is not None else r
        if base is None:
            return None
        lo, hi = LIMITES[campo]
        i = min(hi, max(lo, base + delta))
        alvos = dict(state['alvos'])        # cópia nova: o /state pode estar a escrever a antiga
        # Igual ao painel e sem alvo antes: nada a fazer. Com alvo antes fica, mesmo igual ao painel, porque pode haver
        # toques a caminho; a thread larga-o quando o visor confirmar.
        if antes is None and i == r:
            pass
        else:
            alvos[campo] = rotulo(campo, i, state['unidade'])
            if antes is None:
                desde[campo] = time.time()
        state['alvos'] = alvos
        state['alvos_v'] += 1
        out = {'alvos': dict(alvos), 'v': state['alvos_v'], 'unidade': state['unidade'], 'nota': None}
        depois = alvos.get(campo)
    push('alvos', out)
    if depois != antes:
        add_log(f'{now()} ### ALVO {NOMES[campo]}: {antes or "—"} -> {depois} (painel {v.get("value")})')
        acordar.set()
    return out


def largar_alvo(campos, so_se=None, nota=None, texto=None):
    # Tira os alvos destes campos (se so_se for dado, só os que ainda valem isso: um clique novo ganha) e avisa a página.
    with lock:
        alvos = dict(state['alvos'])
        tirados = [c for c in campos if c in alvos and (so_se is None or alvos[c] == so_se)]
        for c in tirados:
            del alvos[c]
        state['alvos'] = alvos
    if tirados:
        publicar_alvos(nota)
        if texto:
            add_log(f'{now()} ### ALVO {", ".join(NOMES[c] for c in tirados)}: {texto}')
    return bool(tirados)


def sincronizar():
    # Thread: para cada campo com alvo, compara com o visor (só leituras certas) e carrega no painel na direção do alvo,
    # no máximo LOTE toques de cada vez. Espera que o ESP32 confirme esses toques ("largado") e que o visor assente,
    # recalcula e repete. Larga o alvo quando o painel lá chega, quando não avança (2 voltas ou DESISTE_S, ou logo se o
    # painel não leu nenhuma tecla) e quando o valor anda sozinho para onde não carregámos (a mão no painel ganha).
    seg = {}    # campo -> {'alvo', 'melhor': distância mais curta vista, 't': hora do último avanço, 'voltas', 'ligou'}
    while True:
        try:
            if not volta(seg):
                acordar.wait(0.5)
                acordar.clear()
        except Exception as e:      # nunca morre: regista e tenta de novo
            add_log(f'{now()} ### ALVO: erro na sincronização: {e!r}')
            em_ronda.clear()
            time.sleep(1)


def volta(seg):
    with lock:
        alvos = dict(state['alvos'])
        ligado = state['connected'] and ser_ref is not None and state['blank'] is False
        macro, power, u = state['macro'], state['power'], state['unidade']
    for c in list(seg):
        if c not in alvos:
            del seg[c]
    if not alvos or macro:
        seg.clear()         # depois de um atalho a contagem recomeça (o tempo parado não é "sem avançar")
        return False
    if not ligado:
        largar_alvo(list(alvos), nota='Sem ligação ao painel: ficam os valores do painel.', texto='sem ligação ao painel')
        return False
    agora = time.time()
    plano = []      # (campo, alvo, KD, toques, posição antes, sentido; 0 = só ligar)
    for campo, alvo in alvos.items():
        e = seg.get(campo)
        if not e or e['alvo'] != alvo:      # alvo novo ou mudado por um clique: conta de novo
            e = seg[campo] = {'alvo': alvo, 'melhor': None, 't': agora, 'voltas': 0, 'ligou': e['ligou'] if e else False}
        r, t = real(campo), indice(campo, alvo)
        if t is None:
            largar_alvo([campo], alvo, texto=f'valor desconhecido {alvo}')
            continue
        if r is None:                       # leitura incerta: espera, mas não para sempre
            if agora - e['t'] > DESISTE_S:
                largar_alvo([campo], alvo, nota=f'{NOMES[campo]}: o visor não se lê bem; fica o valor do painel.',
                            texto='desisti: leitura do visor incerta')
            continue
        if r == t:
            if largar_alvo([campo], alvo):
                add_log(f'{now()} ### ALVO {NOMES[campo]}: painel em {alvo} ao fim de {agora - desde.get(campo, agora):.1f} s')
            continue
        if e['melhor'] is None or abs(t - r) < e['melhor']:
            e['melhor'], e['t'], e['voltas'] = abs(t - r), agora, 0
        if e['voltas'] >= 2 or agora - e['t'] > DESISTE_S:
            largar_alvo([campo], alvo, nota=f'{NOMES[campo]}: o painel não chegou a {bonito(campo, alvo)}; fica o valor do painel.',
                        texto=f'desisti: o painel não avança (está em {rotulo(campo, r, u)}, alvo {alvo})')
            continue
        s = 1 if t > r else -1
        if campo == 'fan' and power is False and not e['ligou']:
            e['ligou'] = True               # desligado: ventilação + liga; depois recalcula
            plano.append((campo, alvo, 28, 1, r, 0))
            continue
        n = min(abs(t - r), LOTE)
        if campo == 'fan' and s < 0 and r - n <= 1:
            # O toque que leva a ventilação ao 1 vai sozinho e só com o visor assente em 2: um − a mais no 1 desligava.
            # (Visto a 2026-12-06: o painel às vezes lê a tecla 4 vezes e não conta o toque; por isso também espera
            # 1,5 s depois do último −, para um toque contado com o visor atrasado não passar por perdido.)
            if r > 2:
                n = r - 2
            elif agora - mudou_em.get('fan', 0) < 0.6 or agora - largado_em.get(23, 0) < 1.5:
                continue
        e['voltas'] += 1
        plano.append((campo, alvo, TECLA_ALVO[(campo, s)], n, r, s))
    if not plano:
        return False
    executar(plano)
    return True


def executar(plano):
    em_ronda.set()
    try:
        with cv:
            antes = {kd: list(toques.get(kd, [0, 0])) for _, _, kd, _, _, _ in plano}
        pedidos = {}
        for campo, alvo, kd, n, r, s in plano:
            for _ in range(n):
                tap(kd)
            pedidos[kd] = pedidos.get(kd, 0) + n
            add_log(f'{now()} ### ALVO {NOMES[campo]}: {n} × {BUTTONS[kd]} (painel {rotulo(campo, r, state["unidade"])}, alvo {alvo})')
        total = sum(pedidos.values())
        # 1) Espera que o ESP32 largue todos os toques. A série para o PC atrasa-se, mas estas linhas chegam sempre;
        #    mesmo assim há limite (linha perdida, fila do ESP32 cheia).
        fim = time.time() + 0.6 * total + 2.0
        with cv:
            while any(toques.get(kd, [0, 0])[0] < antes[kd][0] + n for kd, n in pedidos.items()) and time.time() < fim:
                cv.wait(0.2)
        if state['macro']:
            return
        # 2) Espera que o visor mostre o esperado (até 1 s depois do último "largado"): quase sempre já mostra.
        esperado = {}
        for campo, alvo, kd, n, r, s in plano:
            if s:
                lo, hi = (0, 26) if campo != 'fan' else (0, 12)
                esperado[campo] = min(hi, max(lo, r + n * s))
        fim = time.time() + 1.0
        with cv:
            while time.time() < fim and any(real(c) != v for c, v in esperado.items()):
                cv.wait(0.1)
        # 3) Avalia: o valor só pode ter andado entre 0 e n passos no sentido dos nossos toques.
        u = state['unidade']
        for campo, alvo, kd, n, r, s in plano:
            if not s:
                continue
            r1 = real(campo)
            if r1 is not None and not 0 <= (r1 - r) * s <= n:
                time.sleep(0.4)             # uma leitura a meio de uma escrita do visor pode enganar: confirma
                r1 = real(campo)
                if r1 is not None and not 0 <= (r1 - r) * s <= n:
                    largar_alvo([campo], alvo, texto=f'mudou no painel ({rotulo(campo, r, u)} -> {rotulo(campo, r1, u)}):'
                                ' fica o valor do painel')
                    continue
            with cv:
                sem_leitura = toques.get(kd, [0, 0])[1] - antes[kd][1]
            if r1 == r and sem_leitura:
                largar_alvo([campo], alvo, nota=f'{NOMES[campo]}: o painel não leu as teclas; fica o valor do painel.',
                            texto=f'desisti: o painel não leu {sem_leitura} toque(s)')
    finally:
        em_ronda.clear()


class Handler(http.server.BaseHTTPRequestHandler):
    def log_message(self, *a):
        pass

    def _json(self, obj, code=200):
        body = json.dumps(obj).encode()
        self.send_response(code)
        self.send_header('Content-Type', 'application/json')
        self.send_header('Content-Length', str(len(body)))
        self.end_headers()
        self.wfile.write(body)

    def do_GET(self):
        if self.path in ('/', '/debug'):
            body = (CONTROL if self.path == '/' else PAGE).encode()
            self.send_response(200)
            self.send_header('Content-Type', 'text/html; charset=utf-8')
            self.send_header('Content-Length', str(len(body)))
            self.end_headers()
            self.wfile.write(body)
        elif self.path == '/state':
            with lock:
                self._json(state)
        elif self.path == '/events':
            q = queue.Queue(maxsize=2000)
            listeners.append(q)
            self.send_response(200)
            self.send_header('Content-Type', 'text/event-stream')
            self.send_header('Cache-Control', 'no-cache')
            self.end_headers()
            try:
                while True:
                    try:
                        msg = q.get(timeout=10)
                        self.wfile.write(f'data: {msg}\n\n'.encode())
                    except queue.Empty:
                        self.wfile.write(b': ping\n\n')
                    self.wfile.flush()
            except Exception:
                pass
            finally:
                listeners.remove(q)
        else:
            self.send_error(404)

    def do_POST(self):
        global rec_file, TOQUE
        n = int(self.headers.get('Content-Length') or 0)
        data = json.loads(self.rfile.read(n) or b'{}')
        if self.path == '/record':
            if data.get('on') and not rec_file:
                os.makedirs(os.path.join(ROOT, 'analysis', 'captures'), exist_ok=True)
                name = datetime.datetime.now().strftime('sessao_%Y%m%d_%H%M%S.log')
                rec_file = open(os.path.join(ROOT, 'analysis', 'captures', name), 'a', encoding='utf-8', buffering=1)
                with lock:
                    state['recording'] = 'analysis/captures/' + name
                add_log(f'{now()} *** a gravar em analysis/captures/{name}')
            elif not data.get('on') and rec_file:
                rec_file.close()
                rec_file = None
                add_log(f'{now()} *** gravação parada: {state["recording"]}')
                with lock:
                    state['recording'] = None
            push('rec', {'file': state['recording']})
            self._json({'file': state['recording']})
        elif self.path == '/tecla':
            kd = int(data.get('kd', 0))
            tid = str(data.get('id', ''))[:40]
            if kd not in BUTTONS:
                self._json({'ok': False, 'erro': 'botão desconhecido'}, 400)
                return
            if not (state['connected'] and ser_ref):
                self._json({'ok': False, 'erro': 'ESP32 desligado'}, 503)
                return
            if tid and tid not in early:
                holds.add(tid)
                pedir(kd, f'h{kd}')
                tipo = 'manter'
            else:
                early.discard(tid)
                tap(kd)
                tipo = 'toque'
            record(f'### CONTROLO: {BUTTONS[kd]} (KD{kd}) {tipo}')
            add_log(f'{now()} ### CONTROLO: {BUTTONS[kd]} (KD{kd}) {tipo}')
            # AUTO mexe na ventilação (e mantido iguala as temperaturas); um toque direto numa tecla de temperatura ou
            # ventilação manda nesse campo: em ambos os casos os alvos em causa deixam de valer.
            if kd in (24, 29):
                largar_alvo(list(LIMITES), texto='AUTO carregado')
            elif kd in CAMPO_DA_TECLA:
                largar_alvo([CAMPO_DA_TECLA[kd]], texto=f'{BUTTONS[kd]} carregado diretamente')
            self._json({'ok': True})
        elif self.path == '/alvo':
            # {campo: left|right|fan, delta: ±n}: soma ao alvo (ou ao valor do painel) e a thread acerta o painel
            campo = data.get('campo')
            try:
                delta = int(data.get('delta', 0))
            except (TypeError, ValueError):
                delta = 0
            if campo not in LIMITES or not delta or abs(delta) > 30:
                self._json({'ok': False, 'erro': 'pedido desconhecido'}, 400)
                return
            if not (state['connected'] and ser_ref):
                self._json({'ok': False, 'erro': 'ESP32 desligado'}, 503)
                return
            if state['macro']:
                self._json({'ok': False, 'erro': 'ainda está a fazer o pedido anterior'}, 409)
                return
            out = mudar_alvo(campo, delta)
            if out is None:
                self._json({'ok': False, 'erro': 'sem leitura certa do visor'}, 409)
                return
            self._json({'ok': True, **out})
        elif self.path == '/atalho':
            nome = str(data.get('nome'))
            texto = {'quente': 'máximo de calor', 'frio': 'máximo de frio', 'desligar': 'desligar', 'ligar': 'ligar'}.get(nome)
            if not texto:
                self._json({'ok': False, 'erro': 'pedido desconhecido'}, 400)
                return
            if not (state['connected'] and ser_ref):
                self._json({'ok': False, 'erro': 'ESP32 desligado'}, 503)
                return
            if not macro_lock.acquire(blocking=False):
                self._json({'ok': False, 'erro': 'ainda está a fazer o pedido anterior'}, 409)
                return
            with lock:
                state['macro'] = nome
            push('macro', {'nome': nome})
            record(f'### CONTROLO: {texto}')
            add_log(f'{now()} ### CONTROLO: {texto}')
            # o atalho manda: calor/frio nas temperaturas; desligar/ligar em tudo (o painel desligado não se acerta)
            largar_alvo(['left', 'right'] if nome in ('quente', 'frio') else list(LIMITES), texto=texto)
            threading.Thread(target=atalho, args=(nome,), daemon=True).start()
            self._json({'ok': True})
        elif self.path == '/largar':
            tid = str(data.get('id', ''))[:40]
            if tid in holds:
                holds.discard(tid)
                if ser_ref:
                    send('h0')
            elif tid:
                early.add(tid)
                if len(early) > 100:
                    early.clear()
            self._json({'ok': True})
        elif self.path == '/can':
            # comandos do CAN no ESP32 (firmware v8): estado, ouvir, normal
            global can_tx
            cmd = {'estado': 'cs', 'ouvir': 'cl', 'normal': 'cn'}.get(str(data.get('acao')))
            if not cmd or not ser_ref:
                self._json({'ok': False}, 400)
                return
            send(cmd)
            if cmd in ('cn', 'cl'):
                can_tx = cmd == 'cn'      # o estado só sai no 0x6E1 com o CAN em modo normal
            add_log(f'{now()} ### CAN: {data.get("acao")}')
            self._json({'ok': True})
        elif self.path == '/afinar':
            # afinar com o servidor a correr (testes): {"toque": ms, "pausa": ms depois de cada toque, no ESP32}
            TOQUE = int(data.get('toque', TOQUE))
            TOQUE = 0 if TOQUE == 0 else min(1000, max(30, TOQUE))
            if 'pausa' in data and ser_ref:
                send(f"g{min(2000, max(20, int(data['pausa'])))}")
            add_log(f'{now()} CONTROLO: toque {TOQUE} ms, pausa {data.get("pausa", "igual")}')
            self._json({'toque': TOQUE})
        elif self.path == '/press':
            kd, reps = int(data.get('kd', 0)), int(data.get('reps', 1))
            label = str(data.get('label', ''))[:40]
            if not (1 <= kd <= 30 and 1 <= reps <= 10) or not ser_ref:
                self._json({'ok': False}, 400)
                return
            method = data.get('method') if data.get('method') in ('pc817', 'hold', 'release') else 'do'
            if method in ('hold', 'release'):
                cmd = f'h{kd},60000' if method == 'hold' else 'h0'
                record(f'### TESTE PC817 {method}: {label} (KD{kd})')
                add_log(f'{now()} ### TESTE PC817 {method}: {label} (KD{kd})')
                with ser_lock:
                    ser_ref.write((cmd + '\n').encode())
            elif method == 'pc817':
                record(f'### TESTE PC817: {label} (KD{kd})')
                add_log(f'{now()} ### TESTE PC817: {label} (KD{kd})')
                with ser_lock:
                    ser_ref.write(f'p{kd}\n'.encode())
            else:
                record(f'### TESTE: {label} (KD{kd} x{reps})')
                add_log(f'{now()} ### TESTE: {label} (KD{kd} x{reps})')
                with ser_lock:
                    ser_ref.write(f'k{kd}x{reps}\n'.encode())
            self._json({'ok': True})
        elif self.path == '/snap':
            entry = {k: str(data.get(k, '')).strip()[:20] for k in ('left', 'right', 'fan', 'note')}
            entry['note'] = str(data.get('note', '')).strip()[:80]
            with lock:
                entry['blocks'] = {str(k): v for k, v in state['display'].items()}
                entry['leds'] = state['leds']
            entry['t'] = now()
            os.makedirs(os.path.join(ROOT, 'analysis', 'captures'), exist_ok=True)
            path = os.path.join(ROOT, 'analysis', 'captures', 'visor_registos.jsonl')
            with open(path, 'a', encoding='utf-8') as f:
                f.write(json.dumps(entry, ensure_ascii=False) + '\n')
            with lock:
                state['snaps'] = sum(1 for _ in open(path, encoding='utf-8'))
                state['last_snap'] = {k: entry[k] for k in ('left', 'right', 'fan', 'note', 't')}
            record('### VISOR: ' + json.dumps({k: entry[k] for k in ('left', 'right', 'fan', 'note')}, ensure_ascii=False))
            add_log(f"{now()} ### VISOR registado: esq={entry['left']} dir={entry['right']} vent={entry['fan']} {entry['note']}")
            push('snap', {'count': state['snaps'], 'last': state['last_snap']})
            build_tables()
            self._json({'ok': True, 'count': state['snaps']})
        elif self.path == '/mark':
            text = str(data.get('text', '')).strip()[:120]
            if text:
                record(f'### MARCA: {text}')
                add_log(f'{now()} ### MARCA: {text}')
            self._json({'ok': True})
        else:
            self.send_error(404)


class Server(socketserver.ThreadingMixIn, http.server.HTTPServer):
    daemon_threads = True
    allow_reuse_address = True


PAGE = r'''<!DOCTYPE html>
<html lang="pt-PT"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width, initial-scale=1">
<title>Climatronic ao vivo</title>
<style>
:root{--g:#2A2E33;--paper:#EEF0EE;--ink:#1C2226;--muted:#5D666B;--pcb:#1E6A4C;--red:#E0372C;--gold:#9A6B12;--rule:#CDD3CF}
*{box-sizing:border-box}body{margin:0;background:var(--paper);color:var(--ink);font:15px/1.45 "Barlow",system-ui,sans-serif}
header{background:var(--g);color:#eee;padding:14px 20px;display:flex;gap:18px;align-items:center;flex-wrap:wrap}
header h1{font:600 22px "Barlow Condensed",system-ui,sans-serif;margin:0}
.pill{padding:3px 10px;border-radius:999px;font-weight:600;font-size:13px}.on{background:#1E6A4C}.off{background:#8a2a22}.warn{background:#9A6B12}
button{font:600 14px system-ui;padding:7px 14px;border-radius:6px;border:1px solid #1E6A4C;background:#1E6A4C;color:#fff;cursor:pointer}
button.rec{background:#C8281F;border-color:#C8281F}button.ghost{background:#fff;color:var(--ink);border-color:#9aa39f}
button:focus-visible{outline:3px solid var(--red);outline-offset:2px}
main{display:grid;grid-template-columns:1.6fr 1fr;gap:16px;padding:16px 20px;max-width:1400px;margin:0 auto}
section{background:#fff;border:1px solid var(--rule);border-radius:8px;padding:12px 14px}
h2{font:600 17px "Barlow Condensed",system-ui,sans-serif;margin:0 0 8px}
.row{display:flex;align-items:center;gap:8px;margin:5px 0;flex-wrap:wrap}.lab{width:70px;font-weight:600;font-size:13px}
.bits{display:flex;gap:2px;flex-wrap:nowrap}.bit{width:13px;height:18px;border-radius:2px;background:#dfe4e1;position:relative}
.bit.one{background:#C8281F}.bit.ctl{outline:1px solid #9A6B12}.bit.ctl.one{background:#9A6B12}.bit.dd{outline:1px dashed #555}
.bit.gap{margin-left:6px}.bit.chg{box-shadow:0 0 0 3px #2b8cff}
.leds{display:flex;gap:8px}.led{width:34px;height:34px;border-radius:50%;background:#2d2f33;border:2px solid #111;display:grid;place-items:center;color:#aaa;font-size:12px}
.led.one{background:#ffb02e;color:#222;box-shadow:0 0 12px #ffb02e}.led.chg{border-color:#2b8cff}
.kv{display:grid;grid-template-columns:auto 1fr;gap:3px 12px;font-size:14px}.kv b{color:var(--muted);font-weight:600}
.pins{display:flex;gap:8px}.pin{padding:4px 8px;border-radius:5px;background:#dfe4e1;font-weight:600;font-size:13px}.pin.one{background:#1E6A4C;color:#fff}
#log{height:300px;overflow:auto;font:12.5px/1.35 ui-monospace,Menlo,monospace;background:#16191c;color:#d8dcd9;border-radius:6px;padding:8px;white-space:pre-wrap}
.marks{display:flex;flex-wrap:wrap;gap:6px}.marks button{background:#fff;color:var(--ink);border-color:#9aa39f;font-weight:500}
.marks button:hover{border-color:#1E6A4C}#press button:not(:disabled){border-color:#C8281F}button:disabled{opacity:.45;cursor:not-allowed}
input[type=text]{font:inherit;padding:6px 8px;border:1px solid #9aa39f;border-radius:6px;min-width:220px}
.hint{color:var(--muted);font-size:13px}.ctrl{font-size:13px;margin-top:6px}
@media(max-width:1000px){main{grid-template-columns:1fr}}
</style></head><body>
<header><h1>Climatronic ao vivo</h1><a href="/" style="color:#ddd;margin-right:10px">Controlo</a><span id="conn" class="pill off">ESP32 desligado</span><span id="age" class="hint" style="color:#bbb"></span>
<span style="flex:1"></span><span id="recname" class="hint" style="color:#ddd"></span><button id="rec" class="rec">● Gravar</button></header>
<main>
<div>
<section style="background:#1A1C1F;color:#eee;border-color:#000"><h2 style="color:#ddd">Valores lidos do painel</h2>
<div style="display:flex;gap:28px;flex-wrap:wrap;align-items:baseline" id="vals"></div>
<p class="hint" style="color:#9aa">Comparação com a tabela feita a partir dos teus registos. “≈” quando o padrão não é exatamente igual a nenhum registado.</p></section>
<section style="margin-top:16px"><h2>Visor (LC75854, escrita 0x42)</h2>
<div id="disp"></div>
<div class="ctrl" id="ctl"></div>
<p class="hint">Vermelho = bit a 1. Dourado = bits de controlo. Contorno azul = mudou na última atualização. O visor é reescrito a cada ~5 s e quando algo muda.</p></section>
<section style="margin-top:16px"><h2>LEDs de estado (HEF4894B)</h2><div class="leds" id="leds"></div>
<p class="hint">Posições 1–12 pela ordem em que os bits chegam. Atualizados a cada ~1 s.</p></section>
<section style="margin-top:16px;border-color:#1E6A4C"><h2>Descodificar o visor</h2>
<p class="hint">1) Carrega no botão físico (ex.: Temp. esq. +). 2) Quando o visor mudar, escreve o que ele mostra e carrega <b>Enter</b> (ou Registar). Escreve LO/HI se for o caso. Os campos que não mudaram podem ficar como estão.</p>
<div class="row"><span class="lab">Temp. esq.</span><button class="ghost" data-f="left" data-d="-0.5">−0,5</button><input type="text" id="sl" style="min-width:80px;width:80px" placeholder="22.0"><button class="ghost" data-f="left" data-d="0.5">+0,5</button>
<span class="lab" style="margin-left:14px">Temp. dir.</span><button class="ghost" data-f="right" data-d="-0.5">−0,5</button><input type="text" id="sr" style="min-width:80px;width:80px" placeholder="22.0"><button class="ghost" data-f="right" data-d="0.5">+0,5</button></div>
<div class="row"><span class="lab">Ventilação</span><button class="ghost" data-f="fan" data-d="-1">−1</button><input type="text" id="sf" style="min-width:60px;width:60px" placeholder="3"><button class="ghost" data-f="fan" data-d="1">+1</button>
<span class="lab" style="margin-left:14px">Nota</span><input type="text" id="sn" placeholder="ex.: AUTO, ↓ pés, ecrã do meio…"></div>
<div class="row"><span class="lab">Varrimento</span><select id="sweep"><option value="">nenhum (escrevo eu)</option>
<option value="left:1">Temp. esq. a subir (LO → HI)</option><option value="left:-1">Temp. esq. a descer (HI → LO)</option>
<option value="right:1">Temp. dir. a subir (LO → HI)</option><option value="right:-1">Temp. dir. a descer (HI → LO)</option>
<option value="fan:1">Ventilação a subir</option><option value="fan:-1">Ventilação a descer</option></select>
<span class="hint">depois de cada registo, o campo passa sozinho para o valor seguinte</span></div>
<div class="row"><button id="snapbtn">Registar o que o visor mostra</button><span class="hint" id="snapinfo">0 registos</span></div></section>
<section style="margin-top:16px;border-color:#C8281F"><h2>Testar botões</h2>
<p class="hint"><b>PC817:</b> o ESP32 acende o PC817 do grupo e o da coluna dessa tecla durante 150 ms (GPIO 16–19 e 21, 22, 23, 4). No teste de 1 botão só a Recirculação (KD11) está ligada. <b>DO:</b> o método antigo, pelo BC817 no GPIO 13. Vê o resultado no registo (linha TECLAS e # PC817 / # INJ).</p>
<div class="row"><label><input type="checkbox" id="arm"> <b>Ativar escrita</b></label>
<label style="margin-left:12px">método <select id="meth"><option value="pc817">PC817</option><option value="do">DO (BC817)</option></select></label>
<label style="margin-left:12px">repetições <select id="reps"><option>1</option><option>3</option><option>6</option></select></label></div>
<div class="marks" id="press"></div></section>
<section style="margin-top:16px"><h2>Marcas (para descodificar)</h2>
<p class="hint">Com a gravação ligada: clica na marca e logo a seguir carrega <b>uma vez</b> no botão do painel. Espera ~3 s entre botões.</p>
<div class="marks" id="marks"></div>
<div class="row" style="margin-top:8px"><input type="text" id="free" placeholder="outra marca (ex.: destrancar)"><button class="ghost" id="addmark">Marcar</button></div></section>
</div>
<div>
<section><h2>Teclas e DO</h2><div class="kv" id="keys"></div></section>
<section style="margin-top:16px"><h2>Bus</h2><div class="pins" id="pins"></div><div class="kv" id="bus" style="margin-top:8px"></div></section>
<section style="margin-top:16px"><h2>Registo</h2><div id="log"></div></section>
</div>
</main>
<script>
const MARKS=["destrancar","ACC ligado","AUTO esq.","AUTO dir.","Recirculação","ECON","OFF","Ventilação +","Ventilação −",
"Temp. esq. +","Temp. esq. −","Temp. dir. +","Temp. dir. −","Ar ↑ para-brisas","Ar → face","Ar ↓ pés","Desemb. frente","Desemb. trás","luzes ligadas","luzes desligadas"];
const $=id=>document.getElementById(id);
const KEYS=[["Recirculação",11],["ECON",12],["Recirc. automática",13],["Desemb. frente",14],["Ar ↑ para-brisas",16],["Ar → face",17],["Ar ↓ pés",18],
["Desemb. trás",19],["Temp. esq. +",21],["Temp. esq. −",22],["Ventilação −",23],["AUTO esq.",24],["Temp. dir. +",26],["Temp. dir. −",27],["Ventilação +",28],["AUTO dir.",29]];
let S={display:{},leds:null,keys:null,bus:{},pins:{},counts:{}}, last=0, chg={}, ledchg=[];
function post(u,b){return fetch(u,{method:'POST',headers:{'Content-Type':'application/json'},body:JSON.stringify(b)}).then(r=>r.json())}
KEYS.forEach(([n,kd])=>{const b=document.createElement('button');b.textContent=n+' · KD'+kd;b.disabled=true;
  b.onclick=()=>post('/press',{kd:kd,reps:+$('reps').value,label:n,method:$('meth').value});$('press').appendChild(b)});
$('arm').onchange=()=>{document.querySelectorAll('#press button').forEach(b=>b.disabled=!$('arm').checked)};
const FID={left:'sl',right:'sr',fan:'sf'};
const SEQ=['LO'];for(let t=16;t<=28.001;t+=0.5)SEQ.push(t.toFixed(1));SEQ.push('HI');
function stepVal(f,dir){const el=$(FID[f]);const cur=(el.value||el.placeholder).trim().toUpperCase().replace(',','.');
  if(f==='fan'){const n=parseInt(cur);el.value=String(isNaN(n)?0:Math.max(0,n+dir));return}
  let i=SEQ.indexOf(cur);if(i<0){const v=parseFloat(cur);i=isNaN(v)?0:SEQ.indexOf((Math.round(v*2)/2).toFixed(1));if(i<0)i=0}
  el.value=SEQ[Math.min(SEQ.length-1,Math.max(0,i+dir))]}
document.querySelectorAll('button[data-f]').forEach(b=>b.onclick=()=>stepVal(b.dataset.f,parseFloat(b.dataset.d)>0?1:-1));
function snap(){post('/snap',{left:$('sl').value,right:$('sr').value,fan:$('sf').value,note:$('sn').value}).then(r=>{$('snapinfo').textContent=r.count+' registos';$('sn').value='';
  const sw=$('sweep').value;if(sw){const [f,d]=sw.split(':');stepVal(f,+d);$(FID[f]).select()}})}
$('snapbtn').onclick=snap;['sl','sr','sf','sn'].forEach(id=>$(id).onkeydown=e=>{if(e.key==='Enter')snap()});
MARKS.forEach(m=>{const b=document.createElement('button');b.textContent=m;b.onclick=()=>post('/mark',{text:m});$('marks').appendChild(b)});
$('addmark').onclick=()=>{const v=$('free').value.trim();if(v){post('/mark',{text:v});$('free').value=''}};
$('free').onkeydown=e=>{if(e.key==='Enter')$('addmark').click()};
let recOn=false;
$('rec').onclick=()=>post('/record',{on:!recOn}).then(r=>setRec(r.file));
function setRec(f){recOn=!!f;$('rec').textContent=recOn?'■ Parar gravação':'● Gravar';$('recname').textContent=f?('a gravar: '+f):''}
function drawDisplay(){
  const d=$('disp');d.innerHTML='';
  for(const blk of [0,1,2,3]){
    const bits=S.display[blk];const row=document.createElement('div');row.className='row';
    row.innerHTML='<span class="lab">bloco '+blk+'</span>';const w=document.createElement('div');w.className='bits';
    const ch=chg[blk]&&Date.now()-chg[blk].t<6000?new Set(chg[blk].bits):new Set();
    (bits||'').split('').forEach((c,i)=>{const s=document.createElement('span');
      const isCtl=(blk===0&&i>=44&&i<54)||(blk>0&&i>=40&&i<54);const isDD=i>=54;
      s.className='bit'+(c==='1'?' one':'')+(isCtl?' ctl':'')+(isDD?' dd':'')+(i%8===0&&i?' gap':'')+(ch.has(i)?' chg':'');
      s.title=(blk===0?'D'+(i+1):'bit '+(i+1))+' = '+c;w.appendChild(s)});
    if(!bits){w.innerHTML='<span class="hint">à espera…</span>'}
    row.appendChild(w);d.appendChild(row)}
  const b0=S.display[0];
  if(b0&&b0.length===56){const g=i=>b0[i-1];
    $('ctl').innerHTML='Controlo (bloco 0): <b>visor '+(g(53)==='0'?'LIGADO':'DESLIGADO')+'</b> (SC='+g(53)+') · S0S1='+g(47)+g(48)+' · K0K1='+g(49)+g(50)+' · P0P1='+g(51)+g(52)+' · DR='+g(54)}
}
const LEDN=['AUTO','—','—','AUTO','Desemb. trás','Ar ↓','Ar →','Ar ↑','Desemb. frente','Recirc. auto','ECON','Recirc.'];
function drawVals(){const v=S.decoded||{};const lab={left:'Temp. esq.',right:'Temp. dir.',fan:'Ventilação (barras, 12 máx.)'};
  let h='';for(const f of ['left','right','fan']){const x=v[f];
    h+='<div><div style="color:#9aa;font-size:13px">'+lab[f]+'</div><div style="font:700 44px Barlow Condensed,system-ui;color:#E0372C;text-shadow:0 0 10px rgba(224,55,44,.5)">'+
    (x?((x.dist?'≈':'')+x.value.replace('.',',')):'<span style="font-size:16px;color:#777">falta registar</span>')+'</div></div>'}
  const on=(S.leds||'').split('').map((c,i)=>c==='1'?LEDN[i]:null).filter(x=>x&&x!=='—');
  h+='<div><div style="color:#9aa;font-size:13px">LEDs acesos</div><div style="font-size:18px;color:#ffb02e">'+([...new Set(on)].join(' · ')||'nenhum')+'</div></div>';
  $('vals').innerHTML=h}
function drawLeds(){const l=$('leds');l.innerHTML='';const b=S.leds||'';for(let i=0;i<12;i++){const s=document.createElement('div');
  s.className='led'+(b[i]==='1'?' one':'')+(ledchg.includes(i)?' chg':'');s.textContent=i+1;l.appendChild(s)}}
function drawKeys(){const k=S.keys;const doL=S.pins.DO;
  $('keys').innerHTML='<b>DO agora</b><span>'+(doL===undefined?'—':(doL?'1 (repouso, alto)':'0 (há tecla / pedido)'))+'</span>'+
  '<b>Última leitura</b><span>'+(k?(k.diff||'')+' <span class="hint">'+(k.t||'')+'</span>':'nenhuma ainda (carrega num botão)')+'</span>'+
  '<b>Bits DO</b><span style="font-family:ui-monospace,monospace;font-size:12px">'+(k?k.bits:'—')+'</span>'+
  '<b>Pedidos</b><span>'+(S.counts.pedidos??'—')+'</span>'}
function drawBus(){const p=$('pins');p.innerHTML='';for(const n of ['DATA','CLOCK','CE','DO','STR']){const s=document.createElement('span');
  s.className='pin'+(S.pins[n]?' one':'');s.textContent=n+' '+(S.pins[n]??'?');p.appendChild(s)}
  const b=S.bus,c=S.counts;
  $('bus').innerHTML='<b>Relógio</b><span>'+(b.khz?('~'+b.khz+' kHz (alto '+b.hi_ns+' ns, baixo '+b.lo_ns+' ns)'):'—')+'</span>'+
  '<b>Amostragem</b><span>'+(b.ns_sample?b.ns_sample+' ns/amostra':'—')+'</span>'+
  '<b>Tramas</b><span>visor '+(c.visor??'—')+' · teclas '+(c.teclas??'—')+' · LEDs '+(c.leds??'—')+'</span>'+
  '<b>Perdidos</b><span>'+(b.lost||0)+(b.cut?' · CORTADO':'')+(b.full?' · BUFFER CHEIO':'')+'</span>'}
function addLog(t){const l=$('log');const at=l.scrollTop+l.clientHeight>=l.scrollHeight-20;l.textContent+=t+'\n';
  if(l.textContent.length>60000)l.textContent=l.textContent.slice(-40000);if(at)l.scrollTop=l.scrollHeight}
function setConn(c,port){$('conn').className='pill '+(c?'on':'off');$('conn').textContent=c?('ESP32 ligado ('+port+')'):'ESP32 desligado'}
fetch('/state').then(r=>r.json()).then(st=>{S=Object.assign(S,st);$('snapinfo').textContent=(st.snaps||0)+' registos';setConn(st.connected,st.port);setRec(st.recording);
  (st.log||[]).forEach(addLog);drawDisplay();drawLeds();drawKeys();drawBus();drawVals()});
const es=new EventSource('/events');
es.onmessage=e=>{const m=JSON.parse(e.data),d=m.data;last=Date.now();
  if(m.kind==='display'){S.display[d.block]=d.bits;if(d.changed.length)chg[d.block]={t:Date.now(),bits:d.changed};drawDisplay()}
  else if(m.kind==='leds'){S.leds=d.bits;if(d.changed.length)ledchg=d.changed;drawLeds();drawVals()}
  else if(m.kind==='keys'){S.keys=d;drawKeys()}
  else if(m.kind==='bus'){S.bus=d.bus;S.pins=d.pins;drawBus();drawKeys()}
  else if(m.kind==='counts'){S.counts=d;drawBus();drawKeys()}
  else if(m.kind==='log'){addLog(d)}
  else if(m.kind==='status'){setConn(d.connected,d.port)}
  else if(m.kind==='decoded'){S.decoded=d;drawVals()}
  else if(m.kind==='rec'){setRec(d.file)}
  else if(m.kind==='snap'){$('snapinfo').textContent=d.count+' registos (último: esq '+d.last.left+', dir '+d.last.right+', vent '+d.last.fan+')'}};
setInterval(()=>{$('age').textContent=last?('último dado há '+Math.round((Date.now()-last)/1000)+' s'):'';drawDisplay()},1000);
</script></body></html>'''


CONTROL = r'''<!DOCTYPE html>
<html lang="pt-PT"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width, initial-scale=1">
<title>Climatronic</title>
<link rel="preconnect" href="https://fonts.googleapis.com"><link rel="preconnect" href="https://fonts.gstatic.com" crossorigin>
<link href="https://fonts.googleapis.com/css2?family=Barlow+Semi+Condensed:wght@400;500;600&display=swap" rel="stylesheet">
<style>
:root{
  --sala:#1F2225;      /* fundo à volta do painel */
  --plastico:#2B2F33;  /* frente do painel */
  --tecla:#3A3F44;     /* botão */
  --legenda:#DADDE0;   /* letras dos botões, como as do carro */
  --apagado:#8B9398;   /* textos secundários */
  --luz:#FF4D2E;       /* iluminação vermelha do Audi: LEDs e algarismos */
  --vidro:#170E0C;     /* janela do visor */
  --fantasma:#3B201B;  /* segmentos apagados do visor */
  --frio:#5EA8FF;      /* só no atalho do máximo de frio */
}
*{box-sizing:border-box}
html{background:var(--sala)}
body{margin:0;min-height:100vh;color:var(--legenda);font:500 16px/1.35 "Barlow Semi Condensed",system-ui,sans-serif;
  display:flex;flex-direction:column;align-items:center;padding:20px 14px 28px;
  background:radial-gradient(120% 80% at 50% 0%,#2A2E32 0%,var(--sala) 60%)}
a{color:var(--apagado)}a:hover{color:var(--legenda)}
.estado{width:100%;max-width:980px;display:flex;justify-content:space-between;align-items:baseline;gap:12px;
  font-size:15px;color:var(--apagado);margin:0 4px 12px}
.estado b{font-weight:500;color:var(--legenda)}
.ponto{display:inline-block;width:8px;height:8px;border-radius:50%;margin-right:8px;background:#6F7A80;vertical-align:1px}
.ok .ponto{background:#6DBB78}.mal .ponto{background:var(--luz)}

.painel{width:100%;max-width:980px;border-radius:22px;padding:22px;
  background:linear-gradient(180deg,#32373B 0%,var(--plastico) 38%,#262A2E 100%);
  box-shadow:0 1px 0 rgba(255,255,255,.07) inset,0 -2px 0 rgba(0,0,0,.35) inset,0 18px 40px rgba(0,0,0,.45)}

/* visor */
.visor{position:relative;border-radius:10px;padding:14px 20px 10px;background:var(--vidro);
  box-shadow:0 0 0 2px #121416,0 3px 10px rgba(0,0,0,.7) inset;
  display:grid;grid-template-columns:1fr auto 1fr;align-items:end;gap:10px}
.visor::after{content:"";position:absolute;inset:0;border-radius:10px;pointer-events:none;
  background:linear-gradient(165deg,rgba(255,255,255,.05) 0%,rgba(255,255,255,0) 35%)}
.temp{font-weight:600;font-size:clamp(40px,5.6vw,62px);line-height:.9;letter-spacing:.01em;font-variant-numeric:tabular-nums;
  color:var(--luz);text-shadow:0 0 14px rgba(255,77,46,.45)}
.temp sup{font-size:.38em;font-weight:500;vertical-align:.95em;margin-left:2px}
.zona.dir{text-align:right}
.rotulo.pequeno{font-size:14px;margin-top:6px}
.rotulo{display:block;margin-top:8px;font-size:15px;color:#A9675B}
.temp.nada{color:var(--fantasma);text-shadow:none}
.vent{display:flex;flex-direction:column;align-items:center;padding-bottom:2px}
.barras{display:flex;align-items:flex-end;gap:3px;height:44px}
.barras i{display:block;width:6px;border-radius:1px;background:var(--fantasma)}
.barras i.on{background:var(--luz);box-shadow:0 0 8px rgba(255,77,46,.5)}
.aviso{grid-column:1/-1;text-align:center;font-size:20px;color:#A9675B;padding:22px 0 18px}
/* a acertar: o visor da página já mostra o valor pedido; o painel vai lá ter, um toque de cada vez */
.sinc{display:inline-block;width:6px;height:6px;border-radius:50%;margin-left:7px;vertical-align:2px;
  background:var(--luz);box-shadow:0 0 6px rgba(255,77,46,.8);opacity:0;transition:opacity .2s}
.a-acertar .sinc{opacity:1;animation:sinc 1.2s ease-in-out infinite}
@keyframes sinc{50%{opacity:.3}}
.a-acertar .temp{opacity:.8;text-shadow:0 0 6px rgba(255,77,46,.25)}
.vent .rotulo{white-space:nowrap}
.barras i.on.vem{background:rgba(255,77,46,.5);box-shadow:none}

/* frente do painel: a mesma disposição do A4 B7 (vista de frente) */
.frente{display:grid;grid-template-columns:1fr 1fr 2.5fr 1fr 1fr;gap:16px 18px;align-items:stretch;
  grid-template-areas:
    "autoE recirc lcd  arup   autoD"
    ".     econ   lcd  arface ."
    "tempE rauto  vent ardown tempD"
    ".     defF   desl defR   ."}
.visor{grid-area:lcd}
.a-autoE{grid-area:autoE}.a-autoD{grid-area:autoD}.a-recirc{grid-area:recirc}.a-econ{grid-area:econ}.a-rauto{grid-area:rauto}
.a-defF{grid-area:defF}.a-defR{grid-area:defR}.a-arup{grid-area:arup}.a-arface{grid-area:arface}.a-ardown{grid-area:ardown}
.a-tempE{grid-area:tempE}.a-tempD{grid-area:tempD}.a-vent{grid-area:vent;width:72%;justify-self:center}
.a-desl{grid-area:desl;width:72%;justify-self:center;gap:10px;font-size:16px;letter-spacing:0}
.a-desl svg{width:22px;height:22px}
.tecla{position:relative;min-height:64px;touch-action:manipulation;user-select:none;-webkit-user-select:none;-webkit-touch-callout:none;padding:16px 6px 8px;border:0;border-radius:7px;cursor:pointer;
  display:flex;align-items:center;justify-content:center;
  font:inherit;font-size:18px;font-weight:600;letter-spacing:.04em;color:var(--legenda);
  background:linear-gradient(180deg,#43494E 0%,var(--tecla) 55%,#33383C 100%);
  box-shadow:0 1px 0 rgba(255,255,255,.09) inset,0 -1px 0 rgba(0,0,0,.4) inset,0 2px 0 #1B1E20,0 4px 8px rgba(0,0,0,.35);
  transition:transform .06s,box-shadow .06s}
.tecla svg{width:48px;height:34px;fill:none;stroke:currentColor;stroke-width:1.7;stroke-linecap:round;stroke-linejoin:round}
.tecla svg text{fill:currentColor;stroke:none;font:600 8px "Barlow Semi Condensed",sans-serif}
.tecla:active,.tecla.carregada{transform:translateY(2px);
  box-shadow:0 1px 0 rgba(255,255,255,.06) inset,0 0 0 #1B1E20,0 1px 3px rgba(0,0,0,.4)}
.tecla:focus-visible{outline:2px solid var(--legenda);outline-offset:3px}
.tecla:disabled{cursor:not-allowed;color:#6B7378}
/* balanceiros: temperatura e ventilação, duas metades juntas como no carro */
.balanco{display:grid;grid-template-columns:1fr 1fr;gap:2px;border-radius:7px;background:#1B1E20;box-shadow:0 4px 8px rgba(0,0,0,.35)}
.balanco .tecla{box-shadow:0 1px 0 rgba(255,255,255,.09) inset,0 -1px 0 rgba(0,0,0,.4) inset,0 2px 0 #1B1E20;padding-top:8px}
.balanco .tecla:first-child{border-radius:7px 2px 2px 7px}.balanco .tecla:last-child{border-radius:2px 7px 7px 2px}
.balanco .sinal{font-size:30px;font-weight:400;line-height:1}
.balanco svg{width:34px;height:34px}.balanco svg.pequena{width:24px;height:24px}
.led{position:absolute;top:7px;left:50%;width:22px;height:3px;margin-left:-11px;border-radius:2px;background:#24272A;
  box-shadow:0 1px 0 rgba(255,255,255,.06)}
.tecla.on .led{background:var(--luz);box-shadow:0 0 6px 1px rgba(255,77,46,.7)}
.tecla.enviada::after{content:"";position:absolute;inset:-3px;border-radius:9px;border:1px solid rgba(218,221,224,.35);
  animation:enviada .6s ease-out forwards}
@keyframes enviada{to{opacity:0;inset:-8px}}
.atalhos{width:100%;max-width:980px;display:flex;gap:14px;margin-top:16px}
.atalho{flex:1;min-height:52px;border:0;border-radius:10px;cursor:pointer;font:inherit;font-size:17px;font-weight:600;
  color:var(--legenda);background:var(--plastico);box-shadow:0 1px 0 rgba(255,255,255,.07) inset,0 6px 14px rgba(0,0,0,.35);
  display:flex;align-items:center;justify-content:center;gap:10px}
.atalho i{display:block;width:12px;height:12px;border-radius:50%}
.atalho.quente i{background:var(--luz);box-shadow:0 0 8px rgba(255,77,46,.7)}
.atalho.frio i{background:var(--frio);box-shadow:0 0 8px rgba(94,168,255,.7)}
.atalho:focus-visible{outline:2px solid var(--legenda);outline-offset:3px}
.atalho:disabled{cursor:not-allowed;color:#6B7378}
.atalho.ativo{color:#fff}
.nota{max-width:980px;width:100%;margin:14px 4px 0;font-size:15px;color:var(--apagado)}

@media (max-width:760px){
  body{padding:14px 10px 22px}
  .painel{padding:14px;border-radius:18px}
  .frente{grid-template-columns:1fr 1fr;gap:12px 14px;
    grid-template-areas:"lcd lcd" "tempE tempD" "vent vent" "desl desl" "autoE autoD" "recirc arup" "econ arface" "rauto ardown" "defF defR"}
  .a-vent,.a-desl{width:60%;justify-self:center}
  .visor{padding:14px 14px 10px;gap:6px}
  .temp{font-size:clamp(34px,11vw,56px)}
  .temp sup{font-size:.32em}
  .tecla{min-height:58px}
}
@media (prefers-reduced-motion:reduce){.tecla{transition:none}.tecla.enviada::after{animation:none;opacity:0}.a-acertar .sinc{animation:none}}
</style></head><body>

<div class="estado" id="estado"><span id="estado-txt"><span class="ponto"></span>A ligar…</span><a href="/debug">Ver bus e bits</a></div>

<main class="painel"><div class="frente">
  <section class="visor" id="visor" aria-live="polite">
    <div class="zona" id="z-esq"><div class="temp nada" id="t-esq">—</div><span class="rotulo">Condutor<i class="sinc" aria-hidden="true"></i></span></div>
    <div class="vent" id="z-vent"><div class="barras" id="barras" aria-hidden="true"></div><span class="rotulo"><span id="v-txt">Ventilação</span><i class="sinc" aria-hidden="true"></i></span></div>
    <div class="zona dir" id="z-dir"><div class="temp nada" id="t-dir">—</div><span class="rotulo">Passageiro<i class="sinc" aria-hidden="true"></i></span></div>
  </section>
  <button class="tecla a-autoE" data-kd="24" data-led="auto" title="AUTO (condutor)" aria-label="AUTO (condutor)"><span class="led"></span>AUTO</button>
  <button class="tecla a-recirc" data-kd="11" data-led="recirc" title="Recirculação" aria-label="Recirculação"><span class="led"></span><svg viewBox="0 0 36 24" aria-hidden="true"><path d="M2 19v-4l5.5-1.6L11.5 7h13l4.5 6.4L34 15v4z"/><path d="M21.5 14a3.5 3.5 0 1 1-3.5-3.5"/><path d="M16.6 9 18.2 10.5 16.7 12"/></svg></button>
  <button class="tecla a-econ" data-kd="12" data-led="econ" title="ECON (sem ar condicionado)" aria-label="ECON (sem ar condicionado)"><span class="led"></span>ECON</button>
  <button class="tecla a-rauto" data-kd="13" data-led="rauto" title="Recirculação automática" aria-label="Recirculação automática"><span class="led"></span><svg viewBox="0 0 36 24" aria-hidden="true"><path d="M2 19v-4l5.5-1.6L11.5 7h13l4.5 6.4L34 15v4z"/><path d="M21.5 14a3.5 3.5 0 1 1-3.5-3.5"/><path d="M16.6 9 18.2 10.5 16.7 12"/><text x="27" y="12">A</text></svg></button>
  <button class="tecla a-defF" data-kd="14" data-led="frente" title="Desembaciador da frente" aria-label="Desembaciador da frente"><span class="led"></span><svg viewBox="0 0 36 24" aria-hidden="true"><path d="M3 20q15-4.5 30 0L29.5 5q-11.5-3-23 0z"/><path d="M12 17q-1.4-1.6 0-3.2t0-3.2"/><path d="M18 17q-1.4-1.6 0-3.2t0-3.2"/><path d="M24 17q-1.4-1.6 0-3.2t0-3.2"/><path d="M10.6 11.2 12 9.6l1.4 1.6M16.6 11.2 18 9.6l1.4 1.6M22.6 11.2 24 9.6l1.4 1.6"/></svg></button>
  <button class="tecla a-arup" data-kd="16" data-led="para" title="Ar ao para-brisas" aria-label="Ar ao para-brisas"><span class="led"></span><svg viewBox="0 0 36 24" aria-hidden="true"><circle cx="11" cy="5.5" r="2.2"/><path d="M10.5 9.3 9.3 16.5h6.2l1.8 6"/><path d="M6.5 8.5 5.6 18h4"/><path d="M17 2.5h9" stroke-dasharray="2 2"/><path d="M28 15 22 5.5"/><path d="M21.8 9.4 22 5.5l3.4 1.8"/></svg></button>
  <button class="tecla a-arface" data-kd="17" data-led="face" title="Ar à cara" aria-label="Ar à cara"><span class="led"></span><svg viewBox="0 0 36 24" aria-hidden="true"><circle cx="11" cy="5.5" r="2.2"/><path d="M10.5 9.3 9.3 16.5h6.2l1.8 6"/><path d="M6.5 8.5 5.6 18h4"/><path d="M32 6h-15"/><path d="M20 3l-3 3 3 3"/></svg></button>
  <button class="tecla a-ardown" data-kd="18" data-led="pes" title="Ar aos pés" aria-label="Ar aos pés"><span class="led"></span><svg viewBox="0 0 36 24" aria-hidden="true"><circle cx="11" cy="5.5" r="2.2"/><path d="M10.5 9.3 9.3 16.5h6.2l1.8 6"/><path d="M6.5 8.5 5.6 18h4"/><path d="M32 12l-9 9"/><path d="M23 17v4h4"/></svg></button>
  <button class="tecla a-defR" data-kd="19" data-led="tras" title="Desembaciador de trás" aria-label="Desembaciador de trás"><span class="led"></span><svg viewBox="0 0 36 24" aria-hidden="true"><rect x="4" y="4" width="28" height="16" rx="2.5"/><path d="M12 17q-1.4-1.6 0-3.2t0-3.2"/><path d="M18 17q-1.4-1.6 0-3.2t0-3.2"/><path d="M24 17q-1.4-1.6 0-3.2t0-3.2"/><path d="M10.6 11.2 12 9.6l1.4 1.6M16.6 11.2 18 9.6l1.4 1.6M22.6 11.2 24 9.6l1.4 1.6"/></svg></button>
  <button class="tecla a-autoD" data-kd="29" data-led="auto" title="AUTO (passageiro)" aria-label="AUTO (passageiro)"><span class="led"></span>AUTO</button>
  <div class="balanco a-tempE"><button class="tecla" data-kd="22" title="Baixar a temperatura do condutor" aria-label="Baixar a temperatura do condutor"><span class="sinal">−</span></button><button class="tecla" data-kd="21" title="Subir a temperatura do condutor" aria-label="Subir a temperatura do condutor"><span class="sinal">+</span></button></div>
  <div class="balanco a-vent"><button class="tecla" data-kd="23" title="Menos ventilação" aria-label="Menos ventilação"><svg class="pequena" viewBox="0 0 24 24" aria-hidden="true"><circle cx="12" cy="12" r="1.6"/><g><path d="M12 10.4c-.6-3.6 1.4-6.6 4-6.4 1.8.2 1.6 3.4-1.8 5.8"/></g><path transform="rotate(120 12 12)" d="M12 10.4c-.6-3.6 1.4-6.6 4-6.4 1.8.2 1.6 3.4-1.8 5.8"/><path transform="rotate(240 12 12)" d="M12 10.4c-.6-3.6 1.4-6.6 4-6.4 1.8.2 1.6 3.4-1.8 5.8"/></svg></button><button class="tecla" data-kd="28" title="Mais ventilação" aria-label="Mais ventilação"><svg viewBox="0 0 24 24" aria-hidden="true"><circle cx="12" cy="12" r="1.6"/><g><path d="M12 10.4c-.6-3.6 1.4-6.6 4-6.4 1.8.2 1.6 3.4-1.8 5.8"/></g><path transform="rotate(120 12 12)" d="M12 10.4c-.6-3.6 1.4-6.6 4-6.4 1.8.2 1.6 3.4-1.8 5.8"/><path transform="rotate(240 12 12)" d="M12 10.4c-.6-3.6 1.4-6.6 4-6.4 1.8.2 1.6 3.4-1.8 5.8"/></svg></button></div>
  <div class="balanco a-tempD"><button class="tecla" data-kd="27" title="Baixar a temperatura do passageiro" aria-label="Baixar a temperatura do passageiro"><span class="sinal">−</span></button><button class="tecla" data-kd="26" title="Subir a temperatura do passageiro" aria-label="Subir a temperatura do passageiro"><span class="sinal">+</span></button></div>
  <button class="tecla a-desl" id="desligar" title="Desligar o Climatronic"><svg viewBox="0 0 24 24" aria-hidden="true"><path d="M12 3v8"/><path d="M6.3 6.8a8 8 0 1 0 11.4 0"/></svg><span id="desligar-txt">Desligar</span></button>
</div></main>
<div class="atalhos">
  <button class="atalho quente" id="max-quente" data-nome="quente"><i></i>Máximo de calor</button>
  <button class="atalho frio" id="max-frio" data-nome="frio"><i></i>Máximo de frio</button>
</div>
<p class="nota">A temperatura e a ventilação mudam logo aqui; o painel vai lá ter, um toque de cada vez, e o ponto vermelho pisca até lá chegar. Os outros botões funcionam como no carro: carregar e manter mantém (por exemplo, o AUTO mantido iguala os dois lados). Máximo de calor e de frio põem os dois lados em HI ou LO.</p>

<script>
const $=id=>document.getElementById(id);
const LED={1:'auto',4:'auto',5:'tras',6:'pes',7:'face',8:'para',9:'frente',10:'rauto',11:'econ',12:'recirc'};
const S={connected:false,leds:null,decoded:null,blank:null,lastLed:0,power:null,macro:null,alvos:{},alvosV:-1,unidade:'C',msg:null};
const keys=[...document.querySelectorAll('.tecla[data-kd]')];
for(let i=0;i<12;i++)$('barras').appendChild(Object.assign(document.createElement('i'),{style:'height:'+(22+i*78/11)+'%'}));

// Temperatura e ventilação: um clique muda logo o visor da página e pede /alvo; o servidor carrega no painel até ele
// mostrar o mesmo. Com pedidos por responder manda o valor previsto aqui (cliques rápidos somam-se); depois, o alvo do
// servidor; sem alvo, o que o painel mostra.
const PASSO={21:['left',1],22:['left',-1],26:['right',1],27:['right',-1],28:['fan',1],23:['fan',-1]};
const TC=['LO'],TF=['LO'];for(let i=32;i<=56;i++)TC.push((i/2).toFixed(1));for(let i=60;i<=84;i++)TF.push(i+'F');TC.push('HI');TF.push('HI');
const EM_VOO={left:0,right:0,fan:0},PREVISTO={};
const OTIM={};   // LED mudado na página antes de o painel confirmar: grupo -> {on, era (no painel ao clicar), ate}
function indice(f,v){if(v==null)return null;if(f==='fan'){const n=parseInt(v);return isNaN(n)?null:n}
  let i=TC.indexOf(v);if(i<0)i=TF.indexOf(v);return i<0?null:i}
function unidade(){const d=S.decoded||{};for(const f of ['left','right']){const v=(d[f]||{}).value||'';if(/F$/.test(v))return 'F';if(/^\d/.test(v))return 'C'}return S.unidade}
function rotulo(f,i){return f==='fan'?String(i):(unidade()==='F'?TF:TC)[i]}
function lido(f){const v=(S.decoded||{})[f];return v&&v.dist===0&&!S.blank&&S.connected?v.value:null}
function pedido(f){return S.connected&&!S.blank?(EM_VOO[f]?PREVISTO[f]:S.alvos[f]??null):null}
function novosAlvos(r){if(r&&r.v>S.alvosV){S.alvosV=r.v;S.alvos=r.alvos||{};if(r.unidade)S.unidade=r.unidade}}
function aceso(g){return !!S.leds&&!S.blank&&[...S.leds].some((b,i)=>b==='1'&&LED[i+1]===g)}

function temp(el,f,v){
  const real=lido(f),alvo=pedido(f),x=alvo??real,sinc=alvo!=null&&alvo!==real;
  el.parentNode.classList.toggle('a-acertar',sinc);
  el.classList.toggle('nada',x==null);
  if(x==null){el.textContent='—';el.title=v&&v.dist>0?'Leitura incerta':'';return}
  el.title=sinc?'A acertar: o painel ainda mostra '+(real?real.replace('.',','):'—'):'';
  const f2=/F$/.test(x);
  if(/^\d/.test(x)){el.innerHTML=x.replace('F','').replace('.',',')+'<sup>'+(f2?'°F':'°C')+'</sup>'}else el.textContent=x;
}
function render(){
  const d=S.decoded||{},stale=S.connected&&S.lastLed&&Date.now()-S.lastLed>4000;
  let cls='',txt;
  if(S.msg&&Date.now()<S.msg.ate){cls=S.msg.cls;txt=S.msg.t}
  else{
    if(!S.connected){cls='mal';txt='ESP32 desligado. Liga o cabo USB.'}
    else if(stale){cls='mal';txt='Sem dados do painel há '+Math.round((Date.now()-S.lastLed)/1000)+' s.'}
    else if(S.blank){txt='Painel em repouso (carro trancado ou sem 5 V).'}
    else if(S.power===false){txt='<b>Climatronic desligado.</b> Liga com ventilação + ou AUTO.'}
    else{cls='ok';txt='<b>Painel ligado</b>'}
    if(S.macro)txt+=' &nbsp;'+{quente:'A pôr no máximo de calor…',frio:'A pôr no máximo de frio…',desligar:'A desligar…',ligar:'A ligar…'}[S.macro];
  }
  $('estado-txt').className=cls;$('estado-txt').innerHTML='<span class="ponto"></span>'+txt;

  temp($('t-esq'),'left',d.left);temp($('t-dir'),'right',d.right);
  const f=d.fan,showFan=f&&!S.blank&&S.connected,real=showFan&&f.dist===0?parseInt(f.value)||0:null,alvo=pedido('fan');
  const n=alvo!=null?+alvo:showFan?parseInt(f.value)||0:0,off=S.power===false&&showFan&&alvo==null;
  // a acertar: as barras que o painel ainda não acendeu ficam mais fracas (desligado, são todas)
  const sinc=alvo!=null&&(+alvo!==real||S.power===false),ja=S.power===false?0:real??0;
  [...$('barras').children].forEach((b,i)=>{b.classList.toggle('on',!off&&i<n);b.classList.toggle('vem',sinc&&i>=ja)});
  $('z-vent').classList.toggle('a-acertar',sinc);
  $('v-txt').textContent=!showFan?'Ventilação':off?'Desligado':alvo!=null?'Ventilação '+n+' de 12':f.dist>0?'Ventilação: leitura incerta':n===0?'Ventilação desligada':'Ventilação '+n+' de 12';
  for(const b of document.querySelectorAll('.atalho')){b.disabled=!S.connected||!!S.macro;b.classList.toggle('ativo',S.macro===b.dataset.nome)}
  $('desligar').disabled=!S.connected||!!S.macro;$('desligar-txt').textContent=S.power===false?'Ligar':'Desligar';
  $('desligar').title=S.power===false?'Ligar o Climatronic (AUTO)':'Desligar o Climatronic';

  const lit=new Set();if(S.leds&&!S.blank)[...S.leds].forEach((b,i)=>{if(b==='1'&&LED[i+1])lit.add(LED[i+1])});
  // LED previsto: até o painel mudar esse LED, ou 2 s no máximo
  for(const g in OTIM){const o=OTIM[g];if(Date.now()>o.ate||lit.has(g)!==o.era)delete OTIM[g];else if(o.on)lit.add(g);else lit.delete(g)}
  keys.forEach(k=>{k.disabled=!S.connected;if(k.dataset.led)k.classList.toggle('on',lit.has(k.dataset.led))});
}
let seq=0;
const post=(u,b)=>fetch(u,{method:'POST',headers:{'Content-Type':'application/json'},body:JSON.stringify(b),keepalive:true}).then(r=>r.json());
function aviso(t,cls){S.msg={t,cls:cls??'',ate:Date.now()+4000};render()}
function erro(t){aviso(t,'mal')}
function anel(k){k.classList.remove('enviada');void k.offsetWidth;k.classList.add('enviada')}
function otimista(g){const o=OTIM[g];OTIM[g]={on:g==='auto'||!(o?o.on:aceso(g)),era:aceso(g),ate:Date.now()+2000};render();setTimeout(render,2050)}
// Temperatura e ventilação: cada clique é um passo (sem manter).
function passo(k){
  if(k.disabled)return;
  const [f,dl]=PASSO[k.dataset.kd];anel(k);
  const i=indice(f,EM_VOO[f]?PREVISTO[f]:S.alvos[f]??lido(f));
  if(i==null){erro('Sem leitura certa do painel.');return}
  const j=Math.min(f==='fan'?12:26,Math.max(f==='fan'?1:0,i+dl));
  if(j===i){if(f==='fan'&&dl<0&&S.power!==false)aviso('Ventilação no mínimo. Para desligar, usa o botão Desligar.');return}
  PREVISTO[f]=rotulo(f,j);EM_VOO[f]++;render();
  post('/alvo',{campo:f,delta:dl}).then(r=>{if(r.ok)novosAlvos(r);else erro('Não deu: '+r.erro+'.')})
    .catch(()=>erro('Sem ligação ao servidor.')).finally(()=>{EM_VOO[f]--;render()});
}
// Outros botões: toque curto ao soltar; se o botão ficar carregado mais de 0,35 s, passa a "manter" até soltares (como no carro).
function carregar(k){
  if(k._t||k._id||k.disabled)return;
  k.classList.add('carregada');anel(k);
  k._t=setTimeout(()=>{k._t=null;const id='m'+(++seq)+'-'+Date.now();k._id=id;
    k._pedido=post('/tecla',{kd:+k.dataset.kd,id}).then(r=>{if(!r.ok)erro('Botão não carregado: '+r.erro+'.')}).catch(()=>erro('Sem ligação ao servidor.'))},350);
}
function largar(k){
  k.classList.remove('carregada');
  if(k._t){clearTimeout(k._t);k._t=null;
    if(k.dataset.led)otimista(k.dataset.led);
    post('/tecla',{kd:+k.dataset.kd}).then(r=>{if(!r.ok)erro('Toque não enviado: '+r.erro+'.')}).catch(()=>erro('Sem ligação ao servidor.'));return}
  const id=k._id;if(!id)return;k._id=null;
  // só larga depois de o pedido de manter ter chegado
  (k._pedido||Promise.resolve()).finally(()=>post('/largar',{id}).catch(()=>{}));
}
keys.forEach(k=>{
  k.addEventListener('contextmenu',e=>e.preventDefault());
  if(PASSO[k.dataset.kd]){k.addEventListener('click',()=>passo(k));return}
  k.addEventListener('pointerdown',e=>{if(e.button!==0)return;k.setPointerCapture(e.pointerId);carregar(k)});
  for(const ev of ['pointerup','pointercancel','lostpointercapture'])k.addEventListener(ev,()=>largar(k));
  k.addEventListener('keydown',e=>{if((e.key==='Enter'||e.key===' ')&&!e.repeat){e.preventDefault();carregar(k)}});
  k.addEventListener('keyup',e=>{if(e.key==='Enter'||e.key===' '){e.preventDefault();largar(k)}});
  k.addEventListener('blur',()=>largar(k));
});
$('desligar').addEventListener('click',()=>post('/atalho',{nome:S.power===false?'ligar':'desligar'})
  .then(r=>{if(!r.ok)erro('Não deu: '+r.erro+'.')}).catch(()=>erro('Sem ligação ao servidor.')));
for(const b of document.querySelectorAll('.atalho'))b.addEventListener('click',()=>
  post('/atalho',{nome:b.dataset.nome}).then(r=>{if(!r.ok)erro('Não deu: '+r.erro+'.')}).catch(()=>erro('Sem ligação ao servidor.')));
addEventListener('pagehide',()=>keys.forEach(k=>{if(k._id)largar(k)}));
fetch('/state').then(r=>r.json()).then(st=>{Object.assign(S,{connected:st.connected,leds:st.leds,decoded:st.decoded,blank:st.blank,power:st.power,macro:st.macro});
  novosAlvos({alvos:st.alvos,v:st.alvos_v,unidade:st.unidade});if(st.leds)S.lastLed=Date.now();render()});
const es=new EventSource('/events');
es.onmessage=e=>{const m=JSON.parse(e.data),d=m.data;
  if(m.kind==='leds'){S.leds=d.bits;S.lastLed=Date.now()}
  else if(m.kind==='decoded')S.decoded=d;
  else if(m.kind==='panel')S.blank=d.blank;
  else if(m.kind==='power')S.power=d.on;
  else if(m.kind==='macro')S.macro=d.nome;
  else if(m.kind==='status')S.connected=d.connected;
  else if(m.kind==='alvos'){novosAlvos(d);if(d.nota){erro(d.nota);return}}
  else return;
  render()};
es.onerror=()=>{S.connected=false;render()};
es.onopen=()=>fetch('/state').then(r=>r.json()).then(st=>{S.connected=st.connected;novosAlvos({alvos:st.alvos,v:st.alvos_v,unidade:st.unidade});render()});
setInterval(render,1000);
</script></body></html>'''


def main():
    port = sys.argv[1] if len(sys.argv) > 1 else None
    build_tables()
    threading.Thread(target=serial_loop, args=(port,), daemon=True).start()
    threading.Thread(target=can_publisher, daemon=True).start()
    threading.Thread(target=sincronizar, daemon=True).start()
    srv = Server(('127.0.0.1', PORT_HTTP), Handler)
    print(f'Controlo em http://localhost:{PORT_HTTP}  ·  depuração em http://localhost:{PORT_HTTP}/debug  (Ctrl+C para sair)', flush=True)
    try:
        srv.serve_forever()
    except KeyboardInterrupt:
        pass


if __name__ == '__main__':
    main()
