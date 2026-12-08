import 'dart:math';

import 'package:climatronic/controlo/arranque.dart';
import 'package:climatronic/controlo/automacoes.dart';
import 'package:climatronic/controlo/controlador.dart';
import 'package:climatronic/controlo/estatisticas.dart';
import 'package:climatronic/controlo/favoritos.dart';
import 'package:climatronic/painel/carro.dart';
import 'package:climatronic/painel/simulado.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';

(Controlador, PainelSimulado) montar(FakeAsync a, {Arquivo? arquivo, PainelSimulado? sim}) {
  final s = sim ?? PainelSimulado(random: Random(1), probFalha: 0);
  final c = Controlador(link: s, arquivo: arquivo ?? ArquivoMemoria());
  c.procurar();
  a.elapse(const Duration(seconds: 2));
  c.ligar(c.dispositivos.first);
  a.elapse(const Duration(seconds: 2));
  return (c, s);
}

/// Um carro que aceita a ordem das portas mas não muda nada (por exemplo, sem resposta do módulo de conforto).
class _SimPortasMudas extends PainelSimulado {
  _SimPortasMudas() : super(random: Random(1), probFalha: 0);

  @override
  Future<bool> trancarPortas() async => true;
}

void main() {
  group('portas: o interruptor e a confirmação pelo estado', () {
    test('desligado por omissão: não envia nada', () {
      fakeAsync((a) {
        final (c, s) = montar(a);
        ResultadoPortas? r;
        c.portas(trancar: true).then((v) => r = v);
        a.flushMicrotasks();
        expect(r, ResultadoPortas.naoEnviado);
        expect(s.portasTrancadas, isFalse);
        expect(c.ligado, isTrue);
      });
    });

    test('ligado: grava o bit 5 no carro; trancar confirma-se (estado ou ligação a cair)', () {
      fakeAsync((a) {
        final (c, s) = montar(a);
        c.permitirPortas(true);
        a.elapse(const Duration(seconds: 1));
        expect(s.automacoesGuardadas.fechoApp, isTrue);
        expect(c.auto.porEnviar, isFalse);
        ResultadoPortas? r;
        c.portas(trancar: false).then((v) => r = v);
        a.elapse(const Duration(milliseconds: 100));
        expect(r, ResultadoPortas.confirmado); // já estavam destrancadas (B5 bit 4 a 0, com CAN)
        r = null;
        c.portas(trancar: true).then((v) => r = v);
        a.elapse(const Duration(milliseconds: 100));
        expect(r, ResultadoPortas.confirmado);
        expect(s.portasTrancadas, isTrue);
      });
    });

    test('a ordem foi escrita mas o estado não mudou: sem confirmação ao fim do tempo', () {
      fakeAsync((a) {
        final (c, s) = montar(a, sim: _SimPortasMudas());
        c.permitirPortas(true);
        a.elapse(const Duration(seconds: 1));
        ResultadoPortas? r;
        c.portas(trancar: true).then((v) => r = v);
        a.elapse(Controlador.confirmacaoPortas - const Duration(milliseconds: 100));
        expect(r, isNull);
        a.elapse(const Duration(milliseconds: 200));
        expect(r, ResultadoPortas.semConfirmacao);
        expect(c.ligado, isTrue);
        s.fechar();
      });
    });
  });

  test('ligar uma automação grava-a no carro e confirma lendo de volta', () {
    fakeAsync((a) {
      final (c, s) = montar(a);
      expect(c.auto.suportadas, isTrue);
      c.auto.ligar(Automacao.aquecimento, true);
      c.auto.mudar(c.auto.config.copyWith(aguaLiberta: 55));
      a.elapse(const Duration(seconds: 1));
      expect(s.automacoesGuardadas.ligadas, {Automacao.aquecimento});
      expect(s.automacoesGuardadas.aguaLiberta, 55);
      expect(c.auto.porEnviar, isFalse);
    });
  });

  test('os dados do carro chegam ao controlador e desaparecem sem ligação', () {
    fakeAsync((a) {
      final (c, s) = montar(a);
      s.mudarExterior(4.5);
      a.elapse(const Duration(milliseconds: 10));
      expect(c.auto.carro!.exterior, 4.5);
      s.trancar();
      a.flushMicrotasks();
      expect(c.auto.carro, isNull);
    });
  });

  test('escolha nova feita durante a leitura ao ligar não é apagada pela leitura antiga', () {
    fakeAsync((a) {
      final s = PainelSimulado(random: Random(1), probFalha: 0);
      final c = Controlador(link: s, arquivo: ArquivoMemoria());
      c.procurar();
      a.elapse(const Duration(seconds: 2));
      c.ligar(c.dispositivos.first);
      a.elapse(const Duration(milliseconds: 1010)); // ligado; as leituras ainda a meio
      c.auto.ligar(Automacao.desembaciador, true);
      c.auto.escolherTemp(ArranqueTemp.frio, 'manha-fria');
      a.elapse(const Duration(seconds: 2));
      expect(c.auto.ligada(Automacao.desembaciador), isTrue);
      expect(s.automacoesGuardadas.ligadas, {Automacao.desembaciador});
      expect(c.auto.temp(ArranqueTemp.frio), 'manha-fria');
      expect(s.arranqueTempGuardado(ArranqueTemp.frio), Arranque.deFavorito(Favorito.exemplos[1]));
      expect(c.auto.porEnviar, isFalse);
    });
  });

  test('com o telemóvel lento a guardar, a escolha nova também não é apagada pela leitura', () {
    // A escolha cai em vários momentos da sincronização ao ligar.
    for (var ms = 1000; ms <= 3000; ms += 25) {
      fakeAsync((a) {
        final s = PainelSimulado(random: Random(1), probFalha: 0);
        final c = Controlador(link: s, arquivo: _ArquivoLento());
        c.procurar();
        a.elapse(const Duration(seconds: 2));
        c.ligar(c.dispositivos.first);
        a.elapse(Duration(milliseconds: ms));
        c.auto.ligar(Automacao.arejar, true);
        c.auto.escolherTemp(ArranqueTemp.quente, 'dia-de-calor');
        a.elapse(const Duration(seconds: 5));
        expect(c.auto.ligada(Automacao.arejar), isTrue, reason: '$ms ms');
        expect(s.automacoesGuardadas.ligadas, {Automacao.arejar}, reason: '$ms ms');
        expect(c.auto.temp(ArranqueTemp.quente), 'dia-de-calor', reason: '$ms ms');
        expect(s.arranqueTempGuardado(ArranqueTemp.quente).ativo, isTrue, reason: '$ms ms');
      });
    }
  });

  test('as viagens com mais de 12 meses não aparecem', () {
    fakeAsync((a) {
      final arq = ArquivoMemoria();
      final (c, _) = montar(a, arquivo: arq);
      final agora = DateTime.now();
      Estatisticas.guardar(arq, 'viagens_sim', [
        Viagem(inicio: agora.subtract(const Duration(days: 400)), duracao: const Duration(minutes: 10)),
        Viagem(inicio: agora.subtract(const Duration(days: 3)), duracao: const Duration(minutes: 10)),
      ]);
      a.flushMicrotasks();
      expect(c.auto.viagens().length, 1);
    });
  });

  test('escolha sem ligação vai na ligação seguinte, só para esse carro', () {
    fakeAsync((a) {
      final arq = ArquivoMemoria();
      final s = PainelSimulado(random: Random(1), probFalha: 0);
      final c = Controlador(link: s, arquivo: arq);
      c.auto.ligar(Automacao.compressor, true);
      a.elapse(const Duration(milliseconds: 100));
      expect(c.auto.porEnviar, isTrue);
      c.procurar();
      a.elapse(const Duration(seconds: 2));
      c.ligar(c.dispositivos.first);
      a.elapse(const Duration(seconds: 2));
      expect(s.automacoesGuardadas.ligadas, {Automacao.compressor});
      expect(c.auto.porEnviar, isFalse);
    });
  });

  test('pendente para outro carro não vai para este; a app mostra o que este tem (como o arranque)', () {
    fakeAsync((a) {
      final arq = ArquivoMemoria()
        ..escrever('automacoes', '31,60,55,10,10,62,78,85')
        ..escrever('automacoes_por_enviar', 'AA:BB:CC:DD:EE:FF');
      final (c, s) = montar(a, arquivo: arq);
      expect(s.automacoesGuardadas.ligadas, isEmpty);
      expect(c.auto.config.ligadas, isEmpty);
      expect(c.auto.porEnviar, isTrue); // continua marcado para o outro carro
    });
  });

  test('ao ligar, sem nada por enviar, mostra o que o carro tem', () {
    fakeAsync((a) {
      final s = PainelSimulado(random: Random(1), probFalha: 0);
      final (c1, _) = montar(a, sim: s);
      c1.auto.mudar(const Automacoes(ligadas: {Automacao.arejar}, arejarAcima: 40));
      c1.auto.escolherTemp(ArranqueTemp.quente, 'dia-de-calor');
      a.elapse(const Duration(seconds: 1));
      s.desligar();
      a.elapse(const Duration(seconds: 1));
      final (c2, _) = montar(a, sim: s);
      expect(c2.auto.ligada(Automacao.arejar), isTrue);
      expect(c2.auto.config.arejarAcima, 40);
      expect(c2.auto.temp(ArranqueTemp.quente), 'dia-de-calor');
    });
  });

  test('editar o favorito quente reenvia; apagá-lo passa a não fazer nada; mudar a espera reenvia', () {
    fakeAsync((a) {
      final (c, s) = montar(a);
      c.auto.escolherTemp(ArranqueTemp.quente, 'dia-de-calor');
      a.elapse(const Duration(seconds: 1));
      c.guardarFavorito(Favorito.exemplos[2].copyWith(nome: 'Calor'));
      a.elapse(const Duration(seconds: 1));
      c.mudarEsperaArranque(20);
      a.elapse(const Duration(seconds: 2));
      expect(s.arranqueTempGuardado(ArranqueTemp.quente).esperaS, 20);
      c.apagarFavorito('dia-de-calor');
      a.elapse(const Duration(seconds: 2));
      expect(c.auto.temp(ArranqueTemp.quente), isNull);
      expect(s.arranqueTempGuardado(ArranqueTemp.quente).ativo, isFalse);
    });
  });

  test('firmware antigo: tudo null, nenhum aviso ao ligar, a app sabe que não há automações', () {
    fakeAsync((a) {
      final s = _SimSemAutomacoes(random: Random(1), probFalha: 0);
      final arq = ArquivoMemoria()..escrever('automacoes_por_enviar', '');
      final c = Controlador(link: s, arquivo: arq);
      final avisos = <String>[];
      c.avisos.listen(avisos.add);
      c.procurar();
      a.elapse(const Duration(seconds: 2));
      c.ligar(c.dispositivos.first);
      a.elapse(const Duration(seconds: 2));
      expect(c.auto.suportadas, isFalse);
      expect(c.auto.carro, isNull);
      expect(avisos, isEmpty);
      c.auto.ligar(Automacao.arejar, true);
      a.elapse(const Duration(seconds: 1));
      expect(avisos.length, 1); // uma escolha feita agora avisa
    });
  });

  test('uma viagem fica guardada nas estatísticas do simulado quando a ligação acaba', () {
    fakeAsync((a) {
      final arq = ArquivoMemoria();
      final frio = PainelSimulado(random: Random(1), probFalha: 0)
        ..desligarMotor()
        ..mudarAgua(20);
      final (c, s) = montar(a, arquivo: arq, sim: frio);
      s.mudarExterior(3);
      a.elapse(const Duration(seconds: 2));
      s.mudarAgua(20);
      s.ligarMotor();
      a.elapse(const Duration(minutes: 5));
      s.trancar();
      a.elapse(const Duration(seconds: 1));
      final vs = Estatisticas.ler(arq, 'viagens_sim');
      expect(vs.length, 1);
      expect(vs.single.extInicio, 9); // o do simulador quando a app ligou
      expect(vs.single.extFim, 3);
      expect(vs.single.minAte60, closeTo(80 / 60, 0.05)); // 0,5 °C/s de 20 a 60
      expect(vs.single.compressor, greaterThan(0.9));
      expect(Estatisticas.ler(arq, 'viagens'), isEmpty);
      expect(c.auto.chaveViagens, 'viagens_sim');
    });
  });

  test('viagens curtas não contam', () {
    fakeAsync((a) {
      final arq = ArquivoMemoria();
      final (_, s) = montar(a, arquivo: arq);
      a.elapse(const Duration(seconds: 30));
      s.trancar();
      a.elapse(const Duration(seconds: 1));
      expect(Estatisticas.ler(arq, 'viagens_sim'), isEmpty);
    });
  });

  test('a app fecha a meio da viagem: a seguinte abertura guarda-a', () {
    fakeAsync((a) {
      final arq = ArquivoMemoria();
      final (c, _) = montar(a, arquivo: arq);
      a.elapse(const Duration(minutes: 4));
      c.dispose();
      a.flushMicrotasks();
      Controlador(link: PainelSimulado(random: Random(1)), arquivo: arq);
      a.elapse(const Duration(milliseconds: 10));
      expect(Estatisticas.ler(arq, 'viagens_sim').length, 1);
      expect(arq.ler('viagem_atual'), isNull);
    });
  });
}

/// Um ESP32 com firmware anterior às automações.
class _SimSemAutomacoes extends PainelSimulado {
  _SimSemAutomacoes({super.random, super.probFalha});

  @override
  Stream<DadosCarro> get carro => const Stream.empty();
  @override
  DadosCarro? get ultimoCarro => null;
  @override
  Future<Automacoes?> lerAutomacoes() async => null;
  @override
  Future<bool> guardarAutomacoes(Automacoes a) async => false;
  @override
  Future<Arranque?> lerArranqueTemp(ArranqueTemp t) async => null;
  @override
  Future<bool> guardarArranqueTemp(ArranqueTemp t, Arranque a) async => false;
}

/// Como o shared_preferences: guardar leva tempo.
class _ArquivoLento extends ArquivoMemoria {
  @override
  Future<void> escrever(String chave, String? valor) async {
    await Future<void>.delayed(const Duration(milliseconds: 100));
    await super.escrever(chave, valor);
  }
}
