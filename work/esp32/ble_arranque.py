"""Lê ou grava a configuração do arranque do ESP32 por BLE, a partir do PC (sem o telemóvel).

Uso (o telemóvel não pode estar ligado ao ESP32: só aceita um de cada vez):
  work/esp32/.venv/bin/python -I work/esp32/ble_arranque.py          mostra o que está guardado
  work/esp32/.venv/bin/python -I work/esp32/ble_arranque.py nada     põe "não fazer nada"
"""
import asyncio
import sys

from bleak import BleakClient, BleakScanner

SERVICO = 'ed530001-f1ff-4df1-8bca-b6c42a874431'
ARRANQUE = 'ed530004-f1ff-4df1-8bca-b6c42a874431'
NADA = bytes([0, 255, 255, 255, 0, 0, 0, 10])


async def main(args):
    dev = await BleakScanner.find_device_by_filter(
        lambda d, a: SERVICO in [s.lower() for s in (a.service_uuids or [])], timeout=10)
    if not dev:
        sys.exit('Não encontrei o ESP32 (está ligado a outro telemóvel?)')
    async with BleakClient(dev) as c:
        antes = bytes(await c.read_gatt_char(ARRANQUE))
        print('guardado:', antes.hex(' ').upper(), '(nada)' if antes[0] == 0 else '(aplicar)')
        if args[:1] == ['nada']:
            await c.write_gatt_char(ARRANQUE, NADA, response=True)
            depois = bytes(await c.read_gatt_char(ARRANQUE))
            print('agora:   ', depois.hex(' ').upper(), '(nada)' if depois[0] == 0 else '(aplicar)')


asyncio.run(main(sys.argv[1:]))
