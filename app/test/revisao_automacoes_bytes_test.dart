import 'dart:math';

import 'package:climatronic/controlo/arranque.dart';
import 'package:climatronic/controlo/automacoes.dart';
import 'package:flutter_test/flutter_test.dart';

// Cópias à letra de ConfigArranque::normalizar e ConfigAutomacoes::normalizar (work/esp32/ccb_sniffer).
List<int> _fwArranque(List<int> i) {
  final b4 = i[4] & 0xFE;
  final s = i[7] == 0 ? 10 : i[7];
  return [
    i[0] == 1 ? 1 : 0,
    i[1] <= 26 ? i[1] : 255,
    i[2] <= 26 ? i[2] : 255,
    i[3] <= 12 ? i[3] : 255,
    b4,
    i[5] & b4,
    (i[6] & 1) != 0 ? (i[6] & 3) : 0,
    s < 5 ? 5 : (s > 60 ? 60 : s),
  ];
}

List<int> _fwAuto(List<int> i) {
  int lim(int v, int a, int z) => v < a ? a : (v > z ? z : v);
  final b5 = lim(i[5], 0, 100);
  return [i[0] & 0x3F, lim(i[1], 20, 110), lim(i[2], 0, 100), lim(i[3], 1, 30), lim(i[4], 3, 60), b5, lim(i[6], b5, 100), lim(i[7], 0, 100)];
}

void main() {
  test('o que a app lê e volta a escrever é o que o firmware guarda (bytes ao acaso)', () {
    final r = Random(7);
    for (var k = 0; k < 200000; k++) {
      final b = [for (var i = 0; i < 8; i++) r.nextInt(256)];
      expect(Arranque.deBytes(b)!.bytes(), _fwArranque(b), reason: '$b');
      expect(Automacoes.deBytes(b)!.bytes(), _fwAuto(b), reason: '$b');
      expect(_fwArranque(Arranque.deBytes(b)!.bytes()), Arranque.deBytes(b)!.bytes());
    }
    expect(Arranque.deBytes([1, 2, 3]), isNull);
    expect(Automacoes.deBytes(List.filled(9, 0)), isNull);
    expect(const Automacoes().bytes(), [0, 60, 55, 10, 10, 62, 78, 85]); // = ConfigAutomacoes por omissão
  });
}
