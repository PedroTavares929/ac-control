// Revisão final: o simulado depois das correções (ECON reposto).
import 'dart:math';

import 'package:climatronic/controlo/automacoes.dart';
import 'package:climatronic/painel/carro.dart';
import 'package:climatronic/painel/modelo.dart';
import 'package:climatronic/painel/simulado.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';

/// Compressor pausado pela automação (ECON aceso por ela), como em revisao_automacoes_simulado_test.
PainelSimulado _pausado(FakeAsync a) {
  final s = PainelSimulado(random: Random(1), probFalha: 0);
  s.ligar(PainelSimulado.id);
  a.elapse(const Duration(seconds: 2));
  s.guardarAutomacoes(const Automacoes(portaSeg: 5).copyWith(ligadas: {Automacao.compressor}));
  s.desligarMotor();
  a.elapse(const Duration(seconds: 1));
  s.ligarMotor();
  a.elapse(const Duration(seconds: 2));
  s.abrirPorta(true);
  a.elapse(const Duration(seconds: 8));
  expect(s.ultimo!.leds, contains(Led.econ));
  expect(s.ultimoCarro!.aCorrer, contains(ACorrer.compressorPausado));
  return s;
}

void main() {
  test('tecla à mão e logo a seguir o ECON carregado duas vezes à mão: fica como o condutor o deixou (aceso)', () {
    fakeAsync((a) {
      final s = _pausado(a);
      s.carregarFisico(Kd.face); // tecla à mão: o firmware pede a reposição do ECON daqui a 1,5 s
      a.elapse(const Duration(milliseconds: 300));
      s.carregarFisico(Kd.econ); // o condutor toma conta do ECON: no firmware, largar() cancela a reposição
      a.elapse(const Duration(milliseconds: 300));
      s.carregarFisico(Kd.econ); // e volta a acendê-lo
      a.elapse(const Duration(seconds: 10));
      expect(s.ultimo!.leds, contains(Led.econ),
          reason: 'a reposição pedida pela primeira tecla carregou no ECON depois de o condutor tomar conta dele');
    });
  });

  test('comando da app e um ECON da app ainda na fila: o ECON não é carregado duas vezes', () {
    fakeAsync((a) {
      final s = _pausado(a);
      // A pessoa desce 6 passos e carrega no ECON para voltar a ter compressor (o ECON está aceso).
      for (var i = 0; i < 6; i++) {
        s.toque(Kd.esqMenos);
      }
      s.toque(Kd.econ);
      a.elapse(const Duration(seconds: 10));
      expect(s.ultimo!.leds, isNot(contains(Led.econ)),
          reason: 'a reposição (1,5 s) e o ECON da fila carregaram os dois: o ECON voltou a acender');
    });
  });
}
