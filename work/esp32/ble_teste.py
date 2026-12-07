#!/usr/bin/env python3
# Teste do Bluetooth (BLE) do ESP32 a partir do PC. O protocolo é o mesmo do CAN: ver docs/protocolo-ble.md.
# Instalar uma vez: python3 -m venv work/esp32/.venv && work/esp32/.venv/bin/pip install bleak
# Uso (a partir da raiz do projeto):
#   work/esp32/.venv/bin/python -I work/esp32/ble_teste.py estado [segundos]   mostra o estado e fica a ouvir
#   work/esp32/.venv/bin/python -I work/esp32/ble_teste.py toque 28           um toque (28 = ventilação +)
#   work/esp32/.venv/bin/python -I work/esp32/ble_teste.py rajada 28 17       17 toques seguidos (a fila tem 16)
#   work/esp32/.venv/bin/python -I work/esp32/ble_teste.py manter 24 3        manter AUTO esq. 3 s e largar
#   work/esp32/.venv/bin/python -I work/esp32/ble_teste.py manter-e-sair 24   manter e desligar logo o BLE
import asyncio
import sys
import time

from bleak import BleakClient, BleakScanner

SERVICO = 'ed530001-f1ff-4df1-8bca-b6c42a874431'
ESTADO = 'ed530002-f1ff-4df1-8bca-b6c42a874431'
COMANDO = 'ed530003-f1ff-4df1-8bca-b6c42a874431'
NOME = 'Climatronic A4'
MODOS = ['AUTO', 'desemb. trás', 'pés', 'face', 'para-brisas', 'desemb. frente', 'recirc. auto', 'ECON']
T0 = time.time()


def temp(b, fahr):
    if b == 0:
        return 'LO'
    if b == 254:
        return 'HI'
    if b == 255:
        return '—'
    return f'{b // 2} °F' if fahr else f'{b / 2:.1f} °C'.replace('.', ',')


def mostrar(d):
    d = bytes(d)
    if len(d) < 8:
        return f'estado com {len(d)} bytes: {d.hex()}'
    f = d[4]
    fahr = bool(f & 8)
    modos = [m for i, m in enumerate(MODOS) if d[3] >> i & 1] + (['recirculação'] if f & 1 else [])
    return (f'[{time.time() - T0:6.2f} s] esq {temp(d[0], fahr)} | dir {temp(d[1], fahr)} | '
            f'ventilação {d[2] or "desligado"} | {"ligado" if f & 2 else "desligado"}'
            f'{" | visor em repouso" if f & 4 else ""}{" | teclas a caminho" if f & 16 else ""}'
            f' | {", ".join(modos) or "sem modos"} | n.º {d[5]}   ({d[:8].hex(" ")})')


async def main(args):
    print(f'A procurar "{NOME}"…')
    dev = await BleakScanner.find_device_by_filter(
        lambda d, ad: SERVICO in [u.lower() for u in ad.service_uuids] or d.name == NOME, timeout=15)
    if not dev:
        sys.exit('Não encontrado. O ESP32 está ligado e com o firmware v9?')
    async with BleakClient(dev) as c:
        print(f'Ligado a {dev.address}')
        print(mostrar(await c.read_gatt_char(ESTADO)))
        await c.start_notify(ESTADO, lambda _, d: print(mostrar(d)))
        cmd = args[0] if args else 'estado'
        if cmd == 'estado':
            await asyncio.sleep(float(args[1]) if len(args) > 1 else 3600)
        elif cmd == 'toque':
            await c.write_gatt_char(COMANDO, bytes([int(args[1]), 0]), response=True)
            await asyncio.sleep(3)
        elif cmd == 'rajada':
            n = int(args[2])
            for _ in range(n):
                await c.write_gatt_char(COMANDO, bytes([int(args[1]), 0]), response=False)
            await asyncio.sleep(n * 0.3 + 2)
        elif cmd == 'manter':
            await c.write_gatt_char(COMANDO, bytes([int(args[1]), 1]), response=True)
            await asyncio.sleep(float(args[2]) if len(args) > 2 else 1)
            await c.write_gatt_char(COMANDO, bytes([0, 2]), response=True)
            await asyncio.sleep(1.5)
        elif cmd == 'manter-e-sair':
            await c.write_gatt_char(COMANDO, bytes([int(args[1]), 1]), response=True)
            await asyncio.sleep(0.3)
            print('A desligar o BLE com a tecla mantida: o ESP32 tem de a largar logo (ver a série).')
        else:
            sys.exit(f'comando desconhecido: {cmd}')


if __name__ == '__main__':
    asyncio.run(main(sys.argv[1:]))
