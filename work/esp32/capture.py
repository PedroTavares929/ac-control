#!/usr/bin/env python3
"""Grava o que o ESP32 (ccb_sniffer) envia e deixa-te marcar o que estás a fazer.

Uso:  python3 work/esp32/capture.py            (procura /dev/ttyUSB* ou /dev/ttyACM*)
      python3 work/esp32/capture.py /dev/ttyUSB0

Enquanto corre:
  - escreve uma marca e carrega Enter (ex.: "temp esq +") -> fica no ficheiro antes do que vier a seguir
  - "!r" liga/desliga as linhas RAW no ESP32, "!s" mostra os contadores
  - Ctrl+C para terminar
Ficheiro: analysis/captures/captura_AAAAMMDD_HHMMSS.log (tudo, incluindo RAW).
No ecrã aparecem só as linhas descodificadas.
"""
import datetime
import glob
import os
import sys
import threading

import serial

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))


def find_port():
    ports = sorted(glob.glob('/dev/ttyUSB*') + glob.glob('/dev/ttyACM*'))
    return ports[0] if ports else None


def main():
    port = sys.argv[1] if len(sys.argv) > 1 else find_port()
    if not port:
        sys.exit('Não encontrei o ESP32 (/dev/ttyUSB* ou /dev/ttyACM*). Liga-o com um cabo USB de dados.')
    os.makedirs(os.path.join(ROOT, 'analysis', 'captures'), exist_ok=True)
    name = datetime.datetime.now().strftime('captura_%Y%m%d_%H%M%S.log')
    path = os.path.join(ROOT, 'analysis', 'captures', name)
    ser = serial.Serial(port, 921600, timeout=0.2)
    log = open(path, 'a', encoding='utf-8', buffering=1)
    lock = threading.Lock()
    stop = threading.Event()
    print(f'A gravar {port} em {path}\nEscreve uma marca e Enter (ex.: "temp esq +"). Ctrl+C para sair.\n')

    def reader():
        buf = b''
        while not stop.is_set():
            data = ser.read(4096)
            if not data:
                continue
            buf += data
            while b'\n' in buf:
                raw, buf = buf.split(b'\n', 1)
                text = raw.decode('utf-8', 'replace').rstrip('\r')
                stamp = datetime.datetime.now().strftime('%H:%M:%S.%f')[:-3]
                with lock:
                    log.write(f'{stamp} {text}\n')
                if not text.startswith('RAW '):
                    print(f'{stamp} {text}', flush=True)

    t = threading.Thread(target=reader, daemon=True)
    t.start()
    try:
        for entry in sys.stdin:
            entry = entry.strip()
            if not entry:
                continue
            if entry.startswith('!'):
                ser.write(entry[1:].encode())
                continue
            stamp = datetime.datetime.now().strftime('%H:%M:%S.%f')[:-3]
            with lock:
                log.write(f'{stamp} ### MARCA: {entry}\n')
            print(f'{stamp} ### MARCA: {entry}', flush=True)
    except KeyboardInterrupt:
        pass
    finally:
        stop.set()
        t.join(timeout=1)
        ser.close()
        log.close()
        print(f'\nGuardado em {path}')


if __name__ == '__main__':
    main()
