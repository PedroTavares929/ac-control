import 'package:climatronic/painel/ble.dart';
import 'package:climatronic/painel/modelo.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('exemplo do protocolo: 2B FE 05 05 03 07 00 00', () {
    final e = PainelBle().descodificar([0x2B, 0xFE, 0x05, 0x05, 0x03, 0x07, 0, 0])!;
    expect(rotuloTemp(e.esq, e.unidade), '21,5');
    expect(e.dir, Escala.hi);
    expect(e.ventilacao, 5);
    expect(e.leds, {Led.auto, Led.pes, Led.recirc});
    expect(e.ligado, isTrue);
    expect(e.unidade, Unidade.c);
    expect(e.temBancos, isFalse);
    expect(e.incertos, isEmpty);
  });

  test('°F: índice = B/2 − 59', () {
    final e = PainelBle().descodificar([140, 120, 3, 0, 0x02 | 0x08, 0, 0, 0])!; // 70 °F e 60 °F
    expect(e.unidade, Unidade.f);
    expect(e.esq, 11);
    expect(e.dir, 1);
    expect(rotuloTemp(e.esq, e.unidade), '70');
  });

  test('LO, HI e 255 = sem leitura (fica o último valor certo)', () {
    final b = PainelBle();
    b.descodificar([0x2B, 0, 4, 0, 0x02, 0, 0, 0]);
    final e = b.descodificar([255, 254, 4, 0, 0x02 | 0x04, 1, 0, 0])!;
    expect(e.esq, 12);
    expect(e.incertos, {Campo.esq});
    expect(e.dir, Escala.hi);
    expect(e.repouso, isTrue);
  });

  test('ventilação 0 = desligado; fica o último nível', () {
    final b = PainelBle();
    b.descodificar([0x2B, 0x2B, 6, 0, 0x02, 0, 0, 0]);
    final e = b.descodificar([0x2B, 0x2B, 0, 0, 0, 0, 0, 0])!;
    expect(e.ligado, isFalse);
    expect(e.ventilacao, 6);
  });

  test('todos os bits dos LEDs', () {
    final e = PainelBle().descodificar([0x2B, 0x2B, 1, 0xFF, 0x03, 0, 0, 0])!;
    expect(e.leds, Led.values.toSet());
  });

  test('tramas com menos de 8 bytes são ignoradas', () {
    for (final n in [3, 5, 6, 7]) {
      expect(PainelBle().descodificar(List.filled(n, 0x2B)), isNull, reason: '$n bytes');
    }
  });

  test('primeira leitura 255: ainda sem leitura (o ecrã mostra —)', () {
    final e = PainelBle().descodificar([255, 0x2B, 4, 0, 0x02, 0, 0, 0])!;
    expect(e.semLeitura, {Campo.esq});
    expect(e.incertos, {Campo.esq});
  });

  test('ventilação 0 com o bit "ligado" aceso: ventilação incerta', () {
    final e = PainelBle().descodificar([0x2B, 0x2B, 0, 0, 0x02, 0, 0, 0])!;
    expect(e.ligado, isTrue);
    expect(e.incertos, contains(Campo.ventilacao));
  });
}
