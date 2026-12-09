import 'dart:async';
import 'dart:math';

import 'package:climatronic/controlo/arranque.dart';
import 'package:climatronic/controlo/automacoes.dart';
import 'package:climatronic/controlo/controlador.dart';
import 'package:climatronic/controlo/favoritos.dart';
import 'package:climatronic/painel/link.dart';
import 'package:climatronic/painel/misto.dart';
import 'package:climatronic/painel/modelo.dart';
import 'package:climatronic/painel/simulado.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';

(Controlador, PainelSimulado) montar(FakeAsync a) {
  final s = PainelSimulado(random: Random(1), probFalha: 0);
  final c = Controlador(link: s, arquivo: ArquivoMemoria());
  c.procurar();
  a.elapse(const Duration(seconds: 2));
  c.ligar(c.dispositivos.first);
  a.elapse(const Duration(seconds: 2));
  return (c, s);
}

void main() {
  group('visor atrasado (como o _LinkRoteiro dos testes do dono, mas com a fila do ESP32 a ~0,29 s por toque)', () {
    for (final atraso in const [50, 400, 700]) { // 50 ms: controlo (passa)
      test('ventilação 6 → 1 com o visor $atraso ms atrasado: nunca desliga', () {
        fakeAsync((a) {
          final l = _LinkFila(_estado(vent: 6), Duration(milliseconds: atraso));
          final c = Controlador(link: l, arquivo: ArquivoMemoria());
          c.ligar(const Dispositivo('r', 'Fila', -50));
          a.elapse(const Duration(milliseconds: 100));
          c.definir(Campo.ventilacao, 1);
          a.elapse(const Duration(seconds: 15));
          expect(l.desligou, isFalse, reason: 'Vent. − enviados: ${l.enviados.where((k) => k == Kd.ventMenos).length}');
          expect(l.real.ventilacao, 1);
        });
      });

      test('condutor 10 → 14 com o visor $atraso ms atrasado: fica em 14', () {
        fakeAsync((a) {
          final l = _LinkFila(_estado(vent: 4), Duration(milliseconds: atraso));
          final c = Controlador(link: l, arquivo: ArquivoMemoria());
          c.ligar(const Dispositivo('r', 'Fila', -50));
          a.elapse(const Duration(milliseconds: 100));
          c.definir(Campo.esq, 14);
          a.elapse(const Duration(seconds: 15));
          expect(l.real.esq, 14, reason: 'toques: ${l.enviados.length}; registo: ${c.registo.map((e) => e.texto).toList()}');
        });
      });
    }
  });

  group('toques perdidos e visor muito atrasado', () {
    test('temperatura: um toque perdido não deixa a perseguição parada', () {
      fakeAsync((a) {
        final l = _LinkFila(_estado(vent: 4), const Duration(milliseconds: 400), perder: {1});
        final c = Controlador(link: l, arquivo: ArquivoMemoria());
        c.ligar(const Dispositivo('r', 'Fila', -50));
        a.elapse(const Duration(milliseconds: 100));
        c.definir(Campo.esq, 14);
        a.elapse(const Duration(seconds: 15));
        expect(l.real.esq, 14);
        expect(c.alvos, isEmpty);
      });
    });

    test('ventilação 6 → 1 com um Vent. − perdido: chega ao 1 sem desligar', () {
      fakeAsync((a) {
        final l = _LinkFila(_estado(vent: 6), const Duration(milliseconds: 400), perder: {2});
        final c = Controlador(link: l, arquivo: ArquivoMemoria());
        c.ligar(const Dispositivo('r', 'Fila', -50));
        a.elapse(const Duration(milliseconds: 100));
        c.definir(Campo.ventilacao, 1);
        a.elapse(const Duration(seconds: 40));
        expect(l.desligou, isFalse);
        expect(l.real.ventilacao, 1);
        expect(c.alvos, isEmpty);
      });
    });

    test('ventilação 6 → 1 com o visor 400 ms atrasado: os toques vistos não fazem esperar', () {
      fakeAsync((a) {
        final l = _LinkFila(_estado(vent: 6), const Duration(milliseconds: 400));
        final c = Controlador(link: l, arquivo: ArquivoMemoria());
        c.ligar(const Dispositivo('r', 'Fila', -50));
        a.elapse(const Duration(milliseconds: 100));
        c.definir(Campo.ventilacao, 1);
        a.elapse(const Duration(seconds: 6));
        expect(l.real.ventilacao, 1);
        expect(c.alvos, isEmpty);
      });
    });

    test('ventilação 6 → 1 com o visor 3 s atrasado: nunca desliga', () {
      fakeAsync((a) {
        final l = _LinkFila(_estado(vent: 6), const Duration(seconds: 3));
        final c = Controlador(link: l, arquivo: ArquivoMemoria());
        c.ligar(const Dispositivo('r', 'Fila', -50));
        a.elapse(const Duration(milliseconds: 100));
        c.definir(Campo.ventilacao, 1);
        a.elapse(const Duration(seconds: 40));
        expect(l.desligou, isFalse);
        expect(l.real.ventilacao, 1);
      });
    });
  });

  group('pendente para o carro A, entretanto ligado ao simulado', () {
    const idA = 'AA:BB:CC:DD:EE:FF';

    (Controlador, PainelSimulado, _OutroCarro) preparar(FakeAsync a, void Function(Controlador) escolher) {
      final arq = ArquivoMemoria()..escrever('ultimo_dispositivo', idA); // o carro A é o "meu carro"
      final sim = PainelSimulado(random: Random(1), probFalha: 0);
      final carroA = _OutroCarro();
      final c = Controlador(link: PainelMisto(simulado: sim, real: carroA), arquivo: arq);
      escolher(c); // o carro A está trancado: a escolha fica por enviar para o A
      a.elapse(const Duration(milliseconds: 200));
      // Experimenta o simulado...
      c.esquecer();
      a.elapse(const Duration(milliseconds: 200));
      c.procurar();
      a.elapse(const Duration(seconds: 2));
      c.ligar(c.dispositivos.firstWhere((d) => d.id == PainelSimulado.id));
      a.elapse(const Duration(seconds: 3));
      // ... e volta ao carro A.
      c.esquecer();
      a.elapse(const Duration(milliseconds: 200));
      c.procurar();
      a.elapse(const Duration(seconds: 2));
      c.ligar(c.dispositivos.firstWhere((d) => d.id == idA));
      a.elapse(const Duration(seconds: 3));
      expect(c.ligacao, EstadoLigacao.ligado);
      return (c, sim, carroA);
    }

    test('arranque: o carro A recebe a escolha do utilizador, não a do simulado', () {
      fakeAsync((a) {
        final (c, sim, carroA) = preparar(a, (c) => c.escolherArranque('dia-de-calor'));
        expect(sim.arranqueGuardado.ativo, isFalse); // o simulado não recebeu nada (certo)
        expect(c.arranqueId, 'dia-de-calor', reason: 'a escolha do utilizador foi trocada pela do simulado');
        expect(carroA.arranqueGuardado, Arranque.deFavorito(Favorito.exemplos[2]),
            reason: 'o carro A ficou com ativo=${carroA.arranqueGuardado.ativo}');
      });
    });

    test('automações: o carro A recebe a escolha do utilizador, não a do simulado', () {
      fakeAsync((a) {
        final (c, sim, carroA) = preparar(a, (c) => c.auto.ligar(Automacao.compressor, true));
        expect(sim.automacoesGuardadas.ligadas, isEmpty); // o simulado não recebeu nada (certo)
        expect(carroA.automacoesGuardadas.ligadas, {Automacao.compressor});
      });
    });
  });

  test('ventilação − com o Climatronic desligado não o liga (como no painel)', () {
    fakeAsync((a) {
      final (c, _) = montar(a);
      c.desligarClima();
      a.elapse(const Duration(seconds: 10));
      expect(c.painel!.ligado, isFalse);
      c.mudar(Campo.ventilacao, -1);
      a.elapse(const Duration(seconds: 5));
      expect(c.painel!.ligado, isFalse);
    });
  });

  test('ventilação + com o Climatronic desligado só o liga, no nível do painel (não persegue o número da app)', () {
    fakeAsync((a) {
      final (c, _) = montar(a);
      c.desligarClima();
      a.elapse(const Duration(seconds: 10));
      expect(c.painel!.ligado, isFalse);
      c.mudar(Campo.ventilacao, 1);
      expect(c.alvos, isEmpty);
      a.elapse(const Duration(seconds: 3));
      expect(c.painel!.ligado, isTrue);
      expect(c.alvos, isEmpty);
    });
  });

  test('voltar a ligar não regista "comando mexido" sem ninguém mexer', () {
    fakeAsync((a) {
      final (c, s) = montar(a);
      c.banco(Lado.esq, 3);
      a.elapse(const Duration(seconds: 1));
      s.trancar();
      a.elapse(const Duration(seconds: 1));
      s.destrancar();
      a.elapse(const Duration(seconds: 8));
      expect(c.ligacao, EstadoLigacao.ligado);
      expect(c.registo.where((e) => e.texto.contains('mexido')).map((e) => e.texto), isEmpty);
    });
  });
}

EstadoPainel _estado({required int vent}) => EstadoPainel(
      esq: 10,
      dir: 10,
      ventilacao: vent,
      ligado: true,
      leds: const {},
      unidade: Unidade.c,
      bancos: const {},
    );

/// Outro "ESP32" (o carro A) com um id que não é o do simulado.
class _OutroCarro extends PainelSimulado {
  _OutroCarro() : super(random: Random(2), probFalha: 0);

  @override
  Future<List<Dispositivo>> procurar({void Function(List<Dispositivo>)? aoEncontrar, bool pedirBluetooth = true}) async {
    await Future<void>.delayed(const Duration(milliseconds: 500));
    final r = [const Dispositivo('AA:BB:CC:DD:EE:FF', 'Climatronic A4', -60)];
    aoEncontrar?.call(r);
    return r;
  }
}

/// Como o PainelBle: os toques vão para a fila do ESP32 (~0,29 s cada) e acabam todos quando a fila esvazia;
/// o visor mostra cada tecla [atrasoVisor] depois de o painel a ler.
class _LinkFila with SemCarro implements PainelLink {
  _LinkFila(this.real, this.atrasoVisor, {this.perder = const {}}) : visor = real;

  /// Os toques (pela ordem, a contar de 0) que o painel não lê.
  final Set<int> perder;
  int _n = 0;

  static const porToque = Duration(milliseconds: 290);
  final Duration atrasoVisor;
  EstadoPainel real;
  EstadoPainel visor;
  bool desligou = false;
  final List<int> enviados = [];
  final List<int> _fila = [];
  final List<Completer<bool>> _aCaminho = [];
  bool _aProcessar = false;
  final _estado = StreamController<EstadoPainel>.broadcast();
  final _ligacao = StreamController<Ligacao>.broadcast();

  @override
  Future<List<Dispositivo>> procurar({void Function(List<Dispositivo>)? aoEncontrar, bool pedirBluetooth = true}) async => const [];
  @override
  Future<void> ligar(String id) async {
    _ligacao.add(Ligacao.ligado);
    _estado.add(visor);
  }

  @override
  Future<void> desligar() async {}

  @override
  Future<bool> toque(int kd) {
    enviados.add(kd);
    _fila.add(kd);
    final c = Completer<bool>();
    _aCaminho.add(c);
    unawaited(_processar());
    return c.future;
  }

  Future<void> _processar() async {
    if (_aProcessar) return;
    _aProcessar = true;
    while (_fila.isNotEmpty) {
      await Future<void>.delayed(porToque);
      final kd = _fila.removeAt(0);
      if (!perder.contains(_n++)) real = _aplicar(real, kd);
      if (!real.ligado) desligou = true;
      final mostrar = real;
      Timer(atrasoVisor, () {
        visor = mostrar;
        _estado.add(mostrar);
      });
    }
    _aProcessar = false;
    for (final c in _aCaminho) {
      c.complete(true);
    }
    _aCaminho.clear();
  }

  static EstadoPainel _aplicar(EstadoPainel p, int kd) => switch (kd) {
        Kd.esqMais => p.copyWith(esq: min(p.esq + 1, Escala.hi)),
        Kd.esqMenos => p.copyWith(esq: max(p.esq - 1, Escala.lo)),
        Kd.dirMais => p.copyWith(dir: min(p.dir + 1, Escala.hi)),
        Kd.dirMenos => p.copyWith(dir: max(p.dir - 1, Escala.lo)),
        Kd.ventMais => p.ligado ? p.copyWith(ventilacao: min(p.ventilacao + 1, Escala.ventMax)) : p.copyWith(ligado: true),
        Kd.ventMenos => !p.ligado
            ? p
            : p.ventilacao <= Escala.ventMin
                ? p.copyWith(ligado: false)
                : p.copyWith(ventilacao: p.ventilacao - 1),
        _ => p,
      };

  @override
  Future<bool> manter(int kd) async => true;
  @override
  void largar() {}
  @override
  Future<void> banco(Lado lado, int nivel) async {}
  @override
  Future<Arranque?> lerArranque() async => null;
  @override
  Future<bool> guardarArranque(Arranque a) async => false;
  @override
  Stream<EstadoPainel> get estado => _estado.stream;
  @override
  Stream<Ligacao> get ligacao => _ligacao.stream;
  @override
  EstadoPainel? get ultimo => visor;
  @override
  void fechar() {}
}
