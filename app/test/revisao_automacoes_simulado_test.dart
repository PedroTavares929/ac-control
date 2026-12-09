import 'dart:math';

import 'package:climatronic/controlo/automacoes.dart';
import 'package:climatronic/painel/carro.dart';
import 'package:climatronic/painel/modelo.dart';
import 'package:climatronic/painel/simulado.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';

/// Simulador ligado, com as automações [ligadas] gravadas e o motor parado (como em simulado_automacoes_test).
PainelSimulado _novo(FakeAsync a, Set<Automacao> ligadas, {Automacoes base = const Automacoes()}) {
  final s = PainelSimulado(random: Random(1), probFalha: 0);
  s.ligar(PainelSimulado.id);
  a.elapse(const Duration(seconds: 2));
  s.guardarAutomacoes(base.copyWith(ligadas: ligadas));
  s.desligarMotor();
  a.elapse(const Duration(seconds: 1));
  return s;
}

/// Compressor pausado pela automação (ECON aceso por ela).
PainelSimulado _pausado(FakeAsync a) {
  final s = _novo(a, {Automacao.compressor}, base: const Automacoes(portaSeg: 5));
  s.ligarMotor();
  a.elapse(const Duration(seconds: 2));
  s.abrirPorta(true);
  a.elapse(const Duration(seconds: 8));
  expect(s.ultimo!.leds, contains(Led.econ));
  expect(s.ultimoCarro!.aCorrer, contains(ACorrer.compressorPausado));
  return s;
}

/// Desliga o Climatronic à mão, com o motor parado (Vent. − até ao 1 e mais um).
void _desligarClima(FakeAsync a, PainelSimulado s) {
  for (var i = 0; i < 13 && s.ultimo!.ligado; i++) {
    s.carregarFisico(Kd.ventMenos);
    a.elapse(const Duration(milliseconds: 300));
  }
  expect(s.ultimo!.ligado, isFalse);
}

void main() {
  test('compressor pausado e uma tecla à mão (não o ECON): o firmware repõe o ECON uma vez', () {
    fakeAsync((a) {
      final s = _pausado(a);
      s.carregarFisico(Kd.face);
      a.elapse(const Duration(seconds: 10));
      expect(s.ultimo!.leds, isNot(contains(Led.econ)), reason: 'o ECON aceso pela automação ficou aceso');
    });
  });

  test('compressor pausado e o motor desliga: o firmware repõe o ECON', () {
    fakeAsync((a) {
      final s = _pausado(a);
      s.desligarMotor();
      s.abrirPorta(false);
      a.elapse(const Duration(seconds: 10));
      // Mesmo que o painel ficasse sem energia, a marca repunha-o no arranque seguinte.
      s.ligarMotor();
      a.elapse(const Duration(seconds: 10));
      expect(s.ultimo!.leds, isNot(contains(Led.econ)), reason: 'o ECON aceso pela automação ficou aceso');
    });
  });

  test('Climatronic desligado: o aquecimento não começa no firmware (o simulado liga o Climatronic)', () {
    fakeAsync((a) {
      final s = _novo(a, {Automacao.aquecimento});
      s.mudarExterior(2);
      s.mudarAgua(20);
      _desligarClima(a, s);
      s.ligarMotor();
      a.elapse(const Duration(seconds: 15));
      expect(s.ultimo!.ligado, isFalse, reason: 'a automação ligou o Climatronic');
      expect(s.ultimoCarro!.aCorrer, isNot(contains(ACorrer.aquecimento)));
    });
  });

  test('Climatronic desligado: o desembaciador não começa no firmware (o simulado diz que está a correr)', () {
    fakeAsync((a) {
      final s = _novo(a, {Automacao.desembaciador});
      s.mudarExterior(1);
      _desligarClima(a, s);
      s.ligarMotor();
      a.elapse(const Duration(seconds: 5));
      expect(s.ultimo!.leds, isNot(contains(Led.desembTras)));
      expect(s.ultimoCarro!.aCorrer, isNot(contains(ACorrer.desembaciador)),
          reason: 'a app mostra o desembaciador a correr sem ele estar ligado');
    });
  });

  test('compressor pausado e um comando da app (não o ECON): repõe o ECON uma vez', () {
    fakeAsync((a) {
      final s = _pausado(a);
      s.toque(Kd.face);
      a.elapse(const Duration(seconds: 10));
      expect(s.ultimo!.leds, isNot(contains(Led.econ)));
      expect(s.ultimoCarro!.aCorrer, isNot(contains(ACorrer.compressorPausado)));
    });
  });

  test('compressor pausado e o ECON carregado à mão: quem conduz manda, não se mexe mais nele', () {
    fakeAsync((a) {
      final s = _pausado(a);
      s.carregarFisico(Kd.econ); // apaga
      s.carregarFisico(Kd.econ); // e volta a acender: fica como o deixou
      a.elapse(const Duration(seconds: 10));
      expect(s.ultimo!.leds, contains(Led.econ));
    });
  });
}
