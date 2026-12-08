import 'dart:math';

import 'package:climatronic/controlo/arranque.dart';
import 'package:climatronic/controlo/automacoes.dart';
import 'package:climatronic/painel/carro.dart';
import 'package:climatronic/painel/modelo.dart';
import 'package:climatronic/painel/simulado.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';

/// Simulador ligado, com as automações [ligadas] gravadas e o motor parado.
PainelSimulado novo(FakeAsync a, Set<Automacao> ligadas, {Automacoes base = const Automacoes()}) {
  final s = PainelSimulado(random: Random(1), probFalha: 0);
  s.ligar(PainelSimulado.id);
  a.elapse(const Duration(seconds: 2));
  s.guardarAutomacoes(base.copyWith(ligadas: ligadas));
  s.desligarMotor();
  a.elapse(const Duration(seconds: 1));
  return s;
}

void main() {
  test('o "carro" chega com os sinais e o B6 a zero sem automações', () {
    fakeAsync((a) {
      final s = novo(a, const {});
      final recebidos = <DadosCarro>[];
      s.carro.listen(recebidos.add);
      s.mudarExterior(3.5);
      a.elapse(const Duration(seconds: 2));
      expect(recebidos.last.exterior, 3.5);
      expect(recebidos.last.temCan, isTrue);
      expect(recebidos.last.aCorrer, isEmpty);
      expect(s.ultimoCarro!.exterior, 3.5);
    });
  });

  test('sem automações ligadas, ligar o motor não carrega em nada', () {
    fakeAsync((a) {
      final s = novo(a, const {});
      s.mudarExterior(-2);
      s.mudarAgua(10);
      final antes = s.ultimo!;
      s.ligarMotor();
      a.elapse(const Duration(minutes: 2));
      expect(s.ultimo!.ventilacao, antes.ventilacao);
      expect(s.ultimo!.leds, antes.leds);
    });
  });

  test('aquecimento: ventilação 2 e pés até a água chegar a 60 °C, depois AUTO', () {
    fakeAsync((a) {
      final s = novo(a, {Automacao.aquecimento});
      s.mudarExterior(2);
      s.mudarAgua(20);
      s.ligarMotor();
      a.elapse(const Duration(seconds: 15));
      expect(s.ultimoCarro!.aCorrer, contains(ACorrer.aquecimento));
      expect(s.ultimo!.ventilacao, 2);
      expect(s.ultimo!.auto, isFalse);
      expect(s.ultimo!.leds, contains(Led.pes));
      a.elapse(const Duration(seconds: 80)); // 0,5 °C/s: de 20 a 60 em 80 s
      expect(s.agua, greaterThanOrEqualTo(60));
      expect(s.ultimo!.auto, isTrue);
      expect(s.ultimoCarro!.aCorrer, isNot(contains(ACorrer.aquecimento)));
    });
  });

  test('aquecimento não começa com 15 °C ou mais lá fora', () {
    fakeAsync((a) {
      final s = novo(a, {Automacao.aquecimento});
      s.mudarExterior(18);
      s.mudarAgua(20);
      s.ligarMotor();
      a.elapse(const Duration(seconds: 15));
      expect(s.ultimoCarro!.aCorrer, isEmpty);
      expect(s.ultimo!.auto, isTrue);
    });
  });

  test('uma tecla à mão pára as automações até o motor voltar a arrancar', () {
    fakeAsync((a) {
      final s = novo(a, {Automacao.aquecimento});
      s.mudarExterior(2);
      s.mudarAgua(20);
      s.ligarMotor();
      a.elapse(const Duration(seconds: 15));
      s.carregarFisico(Kd.face);
      a.elapse(const Duration(minutes: 2));
      expect(s.ultimoCarro!.aCorrer, isEmpty);
      expect(s.ultimo!.auto, isFalse); // não carregou no AUTO
    });
  });

  test('desembaciador: liga o de trás e desliga-o ao fim dos minutos escolhidos', () {
    fakeAsync((a) {
      final s = novo(a, {Automacao.desembaciador}, base: const Automacoes(desembMin: 2));
      s.mudarExterior(1);
      s.ligarMotor();
      a.elapse(const Duration(seconds: 5));
      expect(s.ultimo!.leds, contains(Led.desembTras));
      expect(s.ultimoCarro!.aCorrer, contains(ACorrer.desembaciador));
      a.elapse(const Duration(minutes: 2, seconds: 5));
      expect(s.ultimo!.leds, isNot(contains(Led.desembTras)));
      expect(s.ultimoCarro!.aCorrer, isEmpty);
    });
  });

  test('porta aberta pausa o compressor e fechada volta a ligá-lo', () {
    fakeAsync((a) {
      final s = novo(a, {Automacao.compressor}, base: const Automacoes(portaSeg: 5));
      s.ligarMotor();
      a.elapse(const Duration(seconds: 2));
      s.abrirPorta(true);
      a.elapse(const Duration(seconds: 3));
      expect(s.ultimo!.leds, isNot(contains(Led.econ)));
      a.elapse(const Duration(seconds: 4));
      expect(s.ultimo!.leds, contains(Led.econ));
      expect(s.ultimoCarro!.aCorrer, contains(ACorrer.compressorPausado));
      s.abrirPorta(false);
      a.elapse(const Duration(seconds: 7));
      expect(s.ultimo!.leds, isNot(contains(Led.econ)));
      expect(s.ultimoCarro!.aCorrer, isEmpty);
    });
  });

  test('arejar: ventilação 12, sem recirculação, até andar com os vidros fechados; depois o arranque', () {
    fakeAsync((a) {
      final s = novo(a, {Automacao.arejar, Automacao.favoritoTemp});
      s.guardarArranqueTemp(ArranqueTemp.quente, const Arranque(ativo: true, esq: 5, dir: 5, ventilacao: 0, esperaS: 5));
      s.carregarFisico(Kd.recirc);
      s.mudarInterior(42);
      a.elapse(const Duration(seconds: 1));
      s.ligarMotor();
      a.elapse(const Duration(seconds: 6));
      expect(s.ultimoCarro!.aCorrer, contains(ACorrer.arejar));
      expect(s.ultimo!.ventilacao, 12);
      expect(s.ultimo!.leds, isNot(contains(Led.recirc)));
      s.mudarVelocidade(40);
      a.elapse(const Duration(seconds: 2));
      expect(s.ultimoCarro!.aCorrer, isNot(contains(ACorrer.arejar)));
      a.elapse(const Duration(seconds: 20)); // espera de 5 s e aplica o favorito quente
      expect(s.ultimo!.esq, 5);
      expect(s.ultimo!.auto, isTrue);
    });
  });

  test('favorito pela temperatura: interior frio usa o favorito "frio"', () {
    fakeAsync((a) {
      final s = novo(a, {Automacao.favoritoTemp});
      s.guardarArranque(const Arranque(ativo: true, esq: 12, dir: 12, esperaS: 5));
      s.guardarArranqueTemp(ArranqueTemp.frio, const Arranque(ativo: true, esq: 20, dir: 20, esperaS: 5));
      a.elapse(const Duration(seconds: 1));
      s.mudarInterior(4);
      s.ligarMotor();
      a.elapse(const Duration(seconds: 20));
      expect(s.ultimo!.esq, 20);
    });
  });
}
