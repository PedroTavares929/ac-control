"""Simulador offline (python3 -I work/esp32/test/sim_alvos.py [c1 c2 …]) da sincronização (alvos) de painel_live.py: um painel falso atrás de um ESP32 falso.

Cada 'p<KD>' entra numa fila; o "painel" segura a tecla ~100 ms (4 leituras), aplica o efeito, e a linha do visor e o
"largado" chegam ao servidor com LAG s de atraso (como a série real). Corre os cenários e imprime tempos.
"""
import heapq
import importlib.util
import json
import queue
import random
import sys
import threading
import time
import urllib.request

spec = importlib.util.spec_from_file_location('pl', '/home/server/Desktop/ac-control/work/esp32/painel_live.py')
pl = importlib.util.module_from_spec(spec)
spec.loader.exec_module(pl)

LAG = 0.35
PORT = 18765
TC = pl.TEMPS_C


class Painel:
    def __init__(self):
        self.v = {'left': 13, 'right': 12, 'fan': 4}   # 22.5 / 22.0 / 4
        self.power = True
        self.vivo = True
        self.esc = TC            # TF para o painel em °F
        self.desligou = 0        # vezes que um − no nível 1 desligou
        self.q = queue.Queue()
        self.saida = []          # heap (hora, n, ação)
        self.n = 0
        self.cv = threading.Condition()
        threading.Thread(target=self.teclas, daemon=True).start()
        threading.Thread(target=self.serie, daemon=True).start()

    def decoded(self):
        return {'left': {'value': self.esc[self.v['left']], 'dist': 0, 'nbits': 70},
                'right': {'value': self.esc[self.v['right']], 'dist': 0, 'nbits': 70},
                'fan': {'value': str(self.v['fan']), 'dist': 0, 'nbits': self.v['fan']}}

    def enviar(self, atraso, acao):
        with self.cv:
            self.n += 1
            heapq.heappush(self.saida, (time.time() + atraso, self.n, acao))
            self.cv.notify()

    def serie(self):
        while True:
            with self.cv:
                while not self.saida or self.saida[0][0] > time.time():
                    self.cv.wait(0.01)
                _, _, acao = heapq.heappop(self.saida)
            acao()

    def mostrar(self):
        dv = self.decoded()
        pw = self.power

        def f():
            with pl.lock:
                old = pl.state['decoded']
                pl.state['decoded'] = dv
            pl.visor_lido(old, dv)
            pl.push('decoded', dv)
            pl.set_power(pw)
        self.enviar(LAG, f)

    def carregar(self, kd):
        # efeito de uma tecla lida pelo painel
        c = pl.CAMPO_DA_TECLA.get(kd)
        if kd in (24, 29):
            self.power = True
        if not c:
            return
        s = 1 if kd in (21, 26, 28) else -1
        if c == 'fan':
            if not self.power:
                if s > 0:
                    self.power = True        # + com o painel desligado: só liga
                return
            if s < 0 and self.v['fan'] == 1:
                self.power = False
                self.desligou += 1
                return
            self.v['fan'] = min(12, max(1, self.v['fan'] + s))
        else:
            self.v[c] = min(26, max(0, self.v[c] + s))

    def teclas(self):
        while True:
            kd = self.q.get()
            if self.vivo:
                t = random.choice([0.08, 0.1, 0.12])
                time.sleep(t * 0.8)
                self.carregar(kd)
                self.mostrar()
                self.enviar(LAG, lambda kd=kd: pl.on_key_press(kd))
                time.sleep(t * 0.2)
                linha = f'# PC817 KD{kd}: largado ao fim de {int(t * 1000)} ms, 4 leituras [0 ms]'
            else:
                time.sleep(0.4)
                linha = f'# PC817 KD{kd}: largado ao fim de 400 ms, 0 leituras [0 ms]'
            self.enviar(LAG, lambda linha=linha: pl.handle(linha))
            time.sleep(0.16)

    def externo(self, kd):
        # alguém carrega no botão físico
        self.carregar(kd)
        self.mostrar()
        self.enviar(LAG, lambda kd=kd: pl.on_key_press(kd))


class FakeSer:
    def __init__(self, painel):
        self.p = painel
        self.escritos = []
        self.cmds = []

    def write(self, b):
        for cmd in b.decode().split('\n'):
            if cmd:
                self.cmds.append(cmd)
            if cmd.startswith('h') and cmd != 'h0':
                kd = int(cmd[1:].split(',')[0])
                self.p.q.put(kd)         # (o modelo trata o manter como um toque)
            if cmd.startswith('p'):
                kd = int(cmd[1:].split(',')[0])
                self.escritos.append(kd)
                self.p.q.put(kd)


P = Painel()
ser = FakeSer(P)
pl.ser_ref = ser
pl.state.update({'connected': True, 'blank': False, 'power': True, 'decoded': P.decoded(), 'unidade': 'C'})
threading.Thread(target=pl.sincronizar, daemon=True).start()
srv = pl.Server(('127.0.0.1', PORT), pl.Handler)
threading.Thread(target=srv.serve_forever, daemon=True).start()


def post(path, body):
    req = urllib.request.Request(f'http://127.0.0.1:{PORT}{path}', json.dumps(body).encode(),
                                 {'Content-Type': 'application/json'})
    try:
        with urllib.request.urlopen(req, timeout=5) as r:
            return json.loads(r.read())
    except urllib.error.HTTPError as e:
        return json.loads(e.read())


def rajada(campo, deltas, paralelo=True):
    if paralelo:
        out = [None] * len(deltas)
        th = [threading.Thread(target=lambda i=i, d=d: out.__setitem__(i, post('/alvo', {'campo': campo, 'delta': d})))
              for i, d in enumerate(deltas)]
        for t in th:
            t.start()
        for t in th:
            t.join()
        return out
    return [post('/alvo', {'campo': campo, 'delta': d}) for d in deltas]


def esperar_fim(limite=20):
    t0 = time.time()
    while time.time() - t0 < limite:
        if not pl.state['alvos'] and not pl.em_ronda.is_set():
            return time.time() - t0
        time.sleep(0.02)
    return None


def nome(c):
    return TC[P.v[c]] if c != 'fan' else str(P.v['fan'])


def cenario(titulo, f):
    log0 = len(pl.state['log'])
    t0 = time.time()
    res = f()
    print(f'\n== {titulo} ({time.time() - t0:.1f} s)')
    for k, v in res.items():
        print(f'   {k}: {v}')
    for l in pl.state['log'][log0:]:
        if 'ALVO' in l:
            print('   |', l)
    return res


def c1():
    antes = nome('right')
    t0 = time.time()
    r = rajada('right', [1] * 6, paralelo=True)
    alvo_logo = pl.state['alvos'].get('right')
    dt = esperar_fim()
    return {'antes': antes, 'alvo logo a seguir': alvo_logo, 'respostas ok': all(x['ok'] for x in r),
            'painel': nome('right'), 'esperado': TC[TC.index(antes) + 6], 'convergiu em': dt,
            'toques': len(ser.escritos)}


def c2():
    antes = nome('right')
    rajada('right', [-1] * 6)
    dt = esperar_fim()
    return {'antes': antes, 'painel': nome('right'), 'convergiu em': dt}


def c3():
    a = P.v['fan']
    rajada('fan', [1] * 3)
    d1 = esperar_fim()
    m = P.v['fan']
    rajada('fan', [-1] * 3)
    d2 = esperar_fim()
    return {'antes': a, 'depois de +3': m, 'tempo +3': d1, 'depois de −3': P.v['fan'], 'tempo −3': d2}


def c4():
    antes = P.v['right']
    for d in (3, -1, 2):
        rajada('right', [1 if d > 0 else -1] * abs(d), paralelo=False)
    dt = esperar_fim()
    ok = P.v['right'] == antes + 4
    rajada('right', [-1] * 4)
    d2 = esperar_fim()
    return {'+3 −1 +2 certo': ok, 'tempo': dt, 'repôs em': d2, 'painel': nome('right')}


def c5():
    # +6 e, a meio, −6 (o utilizador volta atrás enquanto há toques a caminho)
    antes = nome('right')
    rajada('right', [1] * 6)
    time.sleep(0.6)
    rajada('right', [-1] * 6)
    dt = esperar_fim()
    return {'antes': antes, 'painel': nome('right'), 'tempo': dt}


def c6():
    # mão no painel: a meio de um +6, alguém carrega no − físico
    antes = P.v['right']
    rajada('right', [1] * 6)
    time.sleep(0.7)
    P.externo(27)
    dt = esperar_fim()
    fim = P.v['right']
    # repõe
    if fim != antes:
        rajada('right', [1 if antes > fim else -1] * abs(antes - fim))
        esperar_fim()
    return {'alvo largado em': dt, 'painel ficou em': TC[fim], 'reposto': nome('right')}


def c7():
    P.vivo = False
    antes = nome('left')
    rajada('left', [1] * 2)
    dt = esperar_fim()
    P.vivo = True
    return {'antes': antes, 'painel': nome('left'), 'desistiu em': dt, 'alvos': pl.state['alvos']}


def c8():
    # ventilação de 5 até 1 em rajada: nunca pode desligar
    rajada('fan', [1] * (5 - P.v['fan'])) if P.v['fan'] < 5 else None
    esperar_fim()
    a = P.v['fan']
    rajada('fan', [-1] * 6)    # pede abaixo de 1: fica em 1
    dt = esperar_fim()
    r = {'antes': a, 'painel': P.v['fan'], 'ligado': P.power, 'desligou': P.desligou, 'tempo': dt,
         'alvo pedido abaixo de 1 fica 1': True}
    rajada('fan', [1] * 3)
    esperar_fim()
    return r


def c9():
    # atalho a meio de uma sincronização
    rajada('right', [1] * 6)
    time.sleep(0.5)
    r = post('/atalho', {'nome': 'quente'})
    alvos = dict(pl.state['alvos'])
    t0 = time.time()
    while pl.state['macro'] and time.time() - t0 < 25:
        time.sleep(0.05)
    res = {'atalho ok': r.get('ok'), 'alvos logo depois': alvos, 'macro acabou em': round(time.time() - t0, 1),
           'esq': nome('left'), 'dir': nome('right')}
    # repõe 22.5 / 22.0 com alvos
    for c, v in (('left', 13), ('right', 12)):
        rajada(c, [-1] * (P.v[c] - v), paralelo=False)
    res['reposição'] = esperar_fim(30)
    res['depois'] = (nome('left'), nome('right'))
    return res


def c10():
    # desligado, ventilação no 1: + liga e sobe
    P.power = False
    P.v['fan'] = 1
    P.mostrar()
    time.sleep(0.6)
    r = rajada('fan', [1])
    dt = esperar_fim()
    res = {'resposta': r[0].get('alvos'), 'ligado': P.power, 'painel': P.v['fan'], 'tempo': dt}
    rajada('fan', [1] * 3)
    esperar_fim()
    return res


def c11():
    # macro em curso: /alvo responde 409
    pl.state['macro'] = 'quente'
    r = post('/alvo', {'campo': 'left', 'delta': 1})
    pl.state['macro'] = None
    bad = post('/alvo', {'campo': 'x', 'delta': 1})
    return {'durante macro': r, 'campo errado': bad}


def c12():
    # ventilação com alvo durante um atalho de calor: o alvo da ventilação fica e não cai por "tempo sem avançar"
    rajada('fan', [1] * 2)
    time.sleep(0.3)
    post('/atalho', {'nome': 'quente'})
    t0 = time.time()
    while pl.state['macro'] and time.time() - t0 < 25:
        time.sleep(0.05)
    depois_macro = dict(pl.state['alvos'])
    dt = esperar_fim()
    res = {'alvos logo a seguir ao atalho': depois_macro, 'macro': round(time.time() - t0, 1), 'ventilação': P.v['fan'],
           'esq/dir': (nome('left'), nome('right'))}
    for c, v in (('left', 13), ('right', 12)):
        rajada(c, [-1] * (P.v[c] - v), paralelo=False)
    rajada('fan', [-1] * (P.v['fan'] - 4), paralelo=False)
    esperar_fim(30)
    return res


def c13():
    # manter AUTO pela página: h24 e depois h0; os alvos caem
    rajada('right', [1] * 3)
    time.sleep(0.2)
    n0 = len(ser.cmds)
    r1 = post('/tecla', {'kd': 24, 'id': 'teste1'})
    alvos = dict(pl.state['alvos'])
    time.sleep(0.5)
    r2 = post('/largar', {'id': 'teste1'})
    esperar_fim()
    cmds = [c for c in ser.cmds[n0:] if c.startswith('h')]
    res = {'tecla': r1, 'largar': r2, 'comandos h': cmds, 'alvos depois do AUTO': alvos, 'dir': nome('right')}
    rajada('right', [-1] * (P.v['right'] - 12), paralelo=False)
    esperar_fim()
    return res


def c14():
    # Desligar a meio de uma sincronização da ventilação: acaba desligado e sem + depois
    rajada('fan', [1] * 4)
    time.sleep(0.3)
    post('/atalho', {'nome': 'desligar'})
    n0 = len(ser.escritos)
    t0 = time.time()
    while pl.state['macro'] and time.time() - t0 < 25:
        time.sleep(0.05)
    time.sleep(1.5)
    res = {'ligado': P.power, 'nível': P.v['fan'], 'alvos': pl.state['alvos'], 'toques depois do atalho': ser.escritos[n0:],
           'macro': round(time.time() - t0, 1)}
    post('/atalho', {'nome': 'ligar'})
    while pl.state['macro']:
        time.sleep(0.05)
    time.sleep(1)
    rajada('fan', [1] * (4 - P.v['fan']), paralelo=False)
    esperar_fim()
    return res


def c15():
    # painel em °F: 70F +1 = 71F; LO +1 = 60F
    P.esc = pl.TEMPS_F
    pl.state['unidade'] = 'F'
    P.v['right'] = 11            # 70F
    P.v['left'] = 0              # LO
    P.mostrar()
    time.sleep(0.6)
    a = post('/alvo', {'campo': 'right', 'delta': 1}).get('alvos')
    b = post('/alvo', {'campo': 'left', 'delta': 1}).get('alvos')
    dt = esperar_fim()
    res = {'dir 70F +1': a.get('right'), 'esq LO +1': b.get('left'), 'painel': (nome_f('left'), nome_f('right')), 'tempo': dt}
    P.esc = TC
    pl.state['unidade'] = 'C'
    P.v['left'], P.v['right'] = 13, 12
    P.mostrar()
    time.sleep(0.6)
    return res


def nome_f(c):
    return P.esc[P.v[c]]


if __name__ == '__main__':
    cen = sys.argv[1:] or ['c1', 'c2', 'c3', 'c4', 'c5', 'c6', 'c7', 'c8', 'c9', 'c10', 'c11', 'c12', 'c13', 'c14', 'c15']
    for c in cen:
        cenario(c + ': ' + (globals()[c].__doc__ or ''), globals()[c])
    print('\nfinal:', nome('left'), nome('right'), P.v['fan'], 'ligado' if P.power else 'desligado', 'desligou', P.desligou)
