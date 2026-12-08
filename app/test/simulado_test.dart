import 'dart:math';

import 'package:climatronic/painel/link.dart';
import 'package:climatronic/painel/modelo.dart';
import 'package:climatronic/painel/simulado.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';

PainelSimulado novo(FakeAsync a, {double falha = 0}) {
  final s = PainelSimulado(random: Random(1), probFalha: falha);
  s.ligar(PainelSimulado.id);
  a.elapse(const Duration(seconds: 2));
  return s;
}

/// Toca n vezes e espera que acabe e que os LEDs sejam publicados.
void tocar(FakeAsync a, PainelSimulado s, int kd, [int n = 1]) {
  for (var i = 0; i < n; i++) {
    s.toque(kd);
  }
  a.elapse(Duration(milliseconds: 300 * n + 1100));
}

void main() {
  test('temperatura fica entre LO e HI', () {
    fakeAsync((a) {
      final s = novo(a);
      tocar(a, s, Kd.esqMenos, 12);
      expect(s.ultimo!.esq, Escala.lo);
      tocar(a, s, Kd.esqMenos);
      expect(s.ultimo!.esq, Escala.lo);
      tocar(a, s, Kd.dirMais, 16);
      expect(s.ultimo!.dir, Escala.hi);
    });
  });

  test('ventilação − no nível 1 desliga; o visor fica igual e os LEDs apagam', () {
    fakeAsync((a) {
      final s = novo(a);
      tocar(a, s, Kd.econ);
      tocar(a, s, Kd.ventMenos, 3);
      expect(s.ultimo!.ventilacao, 1);
      expect(s.ultimo!.ligado, isTrue);
      tocar(a, s, Kd.ventMenos);
      expect(s.ultimo!.ligado, isFalse);
      expect(s.ultimo!.ventilacao, 1);
      expect(s.ultimo!.leds, isEmpty);
      tocar(a, s, Kd.ventMais);
      expect(s.ultimo!.ligado, isTrue);
      expect(s.ultimo!.leds, contains(Led.econ));
    });
  });

  test('desligado, só AUTO, ventilação +, desembaciador da frente e temperatura fazem alguma coisa', () {
    fakeAsync((a) {
      final s = novo(a);
      tocar(a, s, Kd.ventMenos, 4); // 4 → 1 e desliga
      expect(s.ultimo!.ligado, isFalse);
      tocar(a, s, Kd.econ);
      expect(s.ultimo!.ligado, isFalse);
      tocar(a, s, Kd.autoDir);
      expect(s.ultimo!.ligado, isTrue);
      expect(s.ultimo!.leds, isNot(contains(Led.econ)));
    });
  });

  test('AUTO acende o LED e apaga a distribuição; distribuição e ventilação apagam o AUTO', () {
    fakeAsync((a) {
      final s = novo(a);
      expect(s.ultimo!.leds, contains(Led.auto));
      tocar(a, s, Kd.pes);
      expect(s.ultimo!.leds, {Led.pes});
      tocar(a, s, Kd.face);
      expect(s.ultimo!.leds, {Led.pes, Led.face});
      tocar(a, s, Kd.autoDir);
      expect(s.ultimo!.leds, {Led.auto});
      tocar(a, s, Kd.ventMais);
      expect(s.ultimo!.leds, isNot(contains(Led.auto)));
    });
  });

  test('o último botão da distribuição aceso não se apaga', () {
    fakeAsync((a) {
      final s = novo(a);
      tocar(a, s, Kd.pes);
      tocar(a, s, Kd.pes);
      expect(s.ultimo!.leds, {Led.pes});
    });
  });

  test('desembaciador da frente guarda e repõe o que estava', () {
    fakeAsync((a) {
      final s = novo(a);
      tocar(a, s, Kd.face);
      final vent = s.ultimo!.ventilacao;
      tocar(a, s, Kd.desembFrente);
      expect(s.ultimo!.leds, {Led.desembFrente});
      expect(s.ultimo!.ventilacao, Escala.ventMax);
      tocar(a, s, Kd.desembFrente);
      expect(s.ultimo!.leds, {Led.face});
      expect(s.ultimo!.ventilacao, vent);
    });
  });

  test('recirculação e recirculação automática apagam-se uma à outra', () {
    fakeAsync((a) {
      final s = novo(a);
      tocar(a, s, Kd.recirc);
      expect(s.ultimo!.leds, contains(Led.recirc));
      tocar(a, s, Kd.recircAuto);
      expect(s.ultimo!.leds, contains(Led.recircAuto));
      expect(s.ultimo!.leds, isNot(contains(Led.recirc)));
    });
  });

  test('AUTO mantido 3 s iguala o outro lado', () {
    fakeAsync((a) {
      final s = novo(a);
      tocar(a, s, Kd.esqMais, 2);
      expect(s.ultimo!.esq, 12);
      expect(s.ultimo!.dir, 11);
      s.manter(Kd.autoEsq);
      a.elapse(const Duration(milliseconds: 3500));
      s.largar();
      a.elapse(const Duration(milliseconds: 500));
      expect(s.ultimo!.dir, 12);
    });
  });

  test('AUTO largado antes dos 3 s não iguala', () {
    fakeAsync((a) {
      final s = novo(a);
      tocar(a, s, Kd.esqMais, 2);
      s.manter(Kd.autoEsq);
      a.elapse(const Duration(seconds: 1));
      s.largar();
      a.elapse(const Duration(seconds: 3));
      expect(s.ultimo!.dir, 11);
    });
  });

  test('o LED só aparece no ciclo de 1 s', () {
    fakeAsync((a) {
      final s = novo(a);
      s.toque(Kd.econ);
      a.elapse(const Duration(milliseconds: 500));
      expect(s.ultimo!.leds, isNot(contains(Led.econ)));
      a.elapse(const Duration(milliseconds: 600));
      expect(s.ultimo!.leds, contains(Led.econ));
    });
  });

  test('cada toque leva 80–120 ms e há 200 ms de pausa; a fila tem 16', () {
    fakeAsync((a) {
      final s = novo(a);
      final t0 = a.elapsed;
      final feitos = <Duration>[];
      s.toque(Kd.esqMais).then((_) => feitos.add(a.elapsed - t0));
      s.toque(Kd.esqMais).then((_) => feitos.add(a.elapsed - t0));
      a.elapse(const Duration(seconds: 1));
      expect(feitos[0].inMilliseconds, inInclusiveRange(80, 120));
      expect(feitos[1].inMilliseconds, inInclusiveRange(360, 440));

      bool? ultimo;
      for (var i = 0; i < 16; i++) {
        s.toque(Kd.esqMenos);
      }
      s.toque(Kd.esqMenos).then((v) => ultimo = v);
      a.flushMicrotasks();
      expect(ultimo, isFalse);
      a.elapse(const Duration(seconds: 6));
    });
  });

  test('toque não lido devolve false e não muda nada', () {
    fakeAsync((a) {
      final s = novo(a, falha: 1);
      bool? lido;
      s.toque(Kd.esqMais).then((v) => lido = v);
      a.elapse(const Duration(seconds: 1));
      expect(lido, isFalse);
      expect(s.ultimo!.esq, 10);
    });
  });

  test('trancar corta a ligação e os bancos voltam ao comando', () {
    fakeAsync((a) {
      final s = novo(a);
      final eventos = <Ligacao>[];
      s.ligacao.listen(eventos.add);
      s.banco(Lado.esq, 4);
      a.elapse(const Duration(milliseconds: 200));
      expect(s.ultimo!.bancos[Lado.esq], const Banco(4, Dono.app));
      s.trancar();
      a.flushMicrotasks();
      expect(eventos, [Ligacao.perdida]);
      List<Dispositivo>? achados;
      s.procurar().then((d) => achados = d);
      a.elapse(const Duration(seconds: 2));
      expect(achados, isEmpty);
      s.destrancar();
      s.ligar(PainelSimulado.id);
      a.elapse(const Duration(seconds: 2));
      expect(s.ultimo!.bancos[Lado.esq], const Banco(0, Dono.comando));
    });
  });

  test('mexer no comando físico do banco passa-o para o comando', () {
    fakeAsync((a) {
      final s = novo(a);
      s.banco(Lado.dir, 5);
      a.elapse(const Duration(milliseconds: 200));
      s.mexerComando(Lado.dir, 2);
      expect(s.ultimo!.bancos[Lado.dir], const Banco(2, Dono.comando));
    });
  });

  test('recirculação manual sai do AUTO', () {
    fakeAsync((a) {
      final s = novo(a);
      expect(s.ultimo!.leds, contains(Led.auto));
      tocar(a, s, Kd.recirc);
      expect(s.ultimo!.leds, contains(Led.recirc));
      expect(s.ultimo!.leds, isNot(contains(Led.auto)));
    });
  });

  test('desligar a meio do ligar cancela a ligação', () {
    fakeAsync((a) {
      final s = PainelSimulado(random: Random(1), probFalha: 0);
      final eventos = <Ligacao>[];
      s.ligacao.listen(eventos.add);
      s.ligar(PainelSimulado.id);
      a.elapse(const Duration(milliseconds: 300));
      s.desligar();
      a.elapse(const Duration(seconds: 2));
      expect(eventos.last, Ligacao.desligado);
      expect(s.ultimo, isNull);
    });
  });
}
