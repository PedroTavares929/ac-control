import 'package:climatronic/controlo/arranque.dart';
import 'package:climatronic/controlo/favoritos.dart';
import 'package:climatronic/painel/modelo.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('Manhã fria em bytes: 23,0 dos dois lados, AUTO, desemb. trás; bancos de fora', () {
    final a = Arranque.deFavorito(Favorito.exemplos[1]);
    expect(a.bytes(), [1, 15, 15, 0, 1 << 1, 1 << 1, 0, 10]);
  });

  test('Dia de calor: ventilação 8 e recirculação no B6', () {
    final a = Arranque.deFavorito(Favorito.exemplos[2], esperaS: 20);
    expect(a.bytes(), [1, 5, 5, 8, 0, 0, 3, 20]);
  });

  test('Desembaciar: frente e trás acesos, recirculações apagadas', () {
    final b = Arranque.deFavorito(Favorito.exemplos[0]).bytes();
    expect(b[1], 255);
    expect(b[2], 255);
    expect(b[3], 255);
    expect(b[4], (1 << 5) | (1 << 1) | (1 << 6));
    expect(b[5], (1 << 5) | (1 << 1));
    expect(b[6], 1);
  });

  test('nada: B0 = 0', () {
    expect(Arranque.nada.bytes(), [0, 255, 255, 255, 0, 0, 0, 10]);
  });

  test('bytes → Arranque → bytes dá o mesmo, e reconhece o favorito', () {
    for (final f in Favorito.exemplos) {
      final a = Arranque.deFavorito(f, esperaS: 30);
      final b = Arranque.deBytes(a.bytes())!;
      expect(b.bytes(), a.bytes(), reason: f.nome);
      expect(b.corresponde(f), isTrue, reason: f.nome);
    }
    final calor = Arranque.deFavorito(Favorito.exemplos[2]);
    expect(calor.corresponde(Favorito.exemplos[1]), isFalse);
  });

  test('bytes errados', () {
    expect(Arranque.deBytes([1, 2, 3]), isNull);
    final a = Arranque.deBytes([1, 40, 255, 13, 0, 0, 0, 0])!;
    expect(a.esq, isNull);
    expect(a.ventilacao, isNull);
    expect(a.esperaS, 10);
  });

  test('o AUTO dos LEDs não vai (vai na ventilação)', () {
    const f = Favorito(id: 'x', nome: 'X', leds: {Led.auto: true, Led.econ: true});
    expect(Arranque.deFavorito(f).bytes()[4], 1 << 7);
  });
}
