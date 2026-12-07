#!/usr/bin/env bash
# Grava o firmware ccb_sniffer no ESP32. Uso: bash work/esp32/gravar_esp32.sh [/dev/ttyUSB0]
set -e
cd "$(dirname "$0")"
# O ESP32 aparece como ttyUSB (CH340/CP210x). O ttyACM é o Teensy de outro projeto: nunca gravar nele.
PORT="${1:-$(ls /dev/ttyUSB* 2>/dev/null | head -1)}"
[ -n "$PORT" ] || { echo "ESP32 não encontrado. Usa um cabo USB de dados."; exit 1; }
case "$PORT" in /dev/ttyUSB*) ;; *) echo "Recusado: $PORT não é um ttyUSB (o ttyACM é o Teensy)."; exit 1;; esac
echo "A gravar em $PORT ..."
arduino-cli compile --fqbn esp32:esp32:esp32 ccb_sniffer
arduino-cli upload -p "$PORT" --fqbn esp32:esp32:esp32 ccb_sniffer
echo "Feito. Para ver/gravar: python3 $(pwd)/capture.py $PORT"
