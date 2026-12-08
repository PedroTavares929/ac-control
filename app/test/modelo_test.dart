import 'package:climatronic/painel/modelo.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('rotuloTemp em °C', () {
    expect(rotuloTemp(0, Unidade.c), 'LO');
    expect(rotuloTemp(1, Unidade.c), '16,0');
    expect(rotuloTemp(12, Unidade.c), '21,5');
    expect(rotuloTemp(25, Unidade.c), '28,0');
    expect(rotuloTemp(26, Unidade.c), 'HI');
  });

  test('rotuloTemp em °F', () {
    expect(rotuloTemp(1, Unidade.f), '60');
    expect(rotuloTemp(25, Unidade.f), '84');
    expect(rotuloTemp(0, Unidade.f), 'LO');
  });

  test('Led.daTecla', () {
    expect(Led.daTecla(Kd.recirc), Led.recirc);
    expect(Led.daTecla(Kd.esqMais), isNull);
  });
}
