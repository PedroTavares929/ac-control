import 'dart:async';
import 'dart:math';

import 'package:climatronic/controlo/arranque.dart';
import 'package:climatronic/controlo/automacoes.dart';
import 'package:climatronic/controlo/controlador.dart';
import 'package:climatronic/controlo/favoritos.dart';
import 'package:climatronic/painel/link.dart';
import 'package:climatronic/painel/modelo.dart';
import 'package:climatronic/painel/simulado.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('perseguição', () {
    test('mudar de alvo a meio (10 → 14, depois 12): fica em 12', () {
      fakeAsync((a) {
        final l = _LinkFila(_estado(vent: 4), const Duration(milliseconds: 700));
        final c = Controlador(link: l, arquivo: ArquivoMemoria());
        c.ligar(const Dispositivo('r', 'Fila', -50));
        a.elapse(const Duration(milliseconds: 100));
        c.definir(Campo.esq, 14); // 4 toques +
        a.elapse(const Duration(milliseconds: 700));
        c.definir(Campo.esq, 12); // o utilizador volta atrás dois passos (− − no ecrã)
        a.elapse(const Duration(seconds: 15));
        expect(c.alvos, isEmpty);
        expect(l.real.esq, 12, reason: 'toques: ${l.enviados}; registo: ${c.registo.map((e) => e.texto).toList()}');
      });
    });

    for (final maos in const [1, 2]) {
      test('ventilação 7 → 1 com o visor 700 ms atrasado e $maos Vent. − à mão a meio: nunca desliga', () {
        fakeAsync((a) {
          final l = _LinkFila(_estado(vent: 7), const Duration(milliseconds: 700));
          final c = Controlador(link: l, arquivo: ArquivoMemoria());
          c.ligar(const Dispositivo('r', 'Fila', -50));
          a.elapse(const Duration(milliseconds: 100));
          c.definir(Campo.ventilacao, 1);
          for (var i = 0; i < maos; i++) {
            a.elapse(const Duration(milliseconds: 100));
            l.mao(Kd.ventMenos);
          }
          a.elapse(const Duration(seconds: 30));
          expect(l.desligou, isFalse,
              reason: 'Vent. − da app: ${l.enviados.where((k) => k == Kd.ventMenos).length}; registo: ${c.registo.map((e) => e.texto).toList()}');
        });
      });
    }

    for (final atraso in const [50, 700]) { // 50 ms: controlo
      test('Climatronic desligado ao ligar a app (visor com a reserva 1), barras no 3, visor $atraso ms: fica no 3', () {
        fakeAsync((a) {
          final l = _LinkFila(_estado(vent: 1).copyWith(ligado: false), Duration(milliseconds: atraso))..nivelGuardado = 5;
          final c = Controlador(link: l, arquivo: ArquivoMemoria());
          c.ligar(const Dispositivo('r', 'Fila', -50));
          a.elapse(const Duration(milliseconds: 100));
          c.definir(Campo.ventilacao, 3); // tocar nas barras
          a.elapse(const Duration(seconds: 15));
          expect(l.real.ligado, isTrue);
          expect(l.real.ventilacao, 3, reason: 'toques: ${l.enviados}; registo: ${c.registo.map((e) => e.texto).toList()}');
        });
      });
    }
  });

  group('_Sinc', () {
    for (final pendente in const [false, true]) { // sem pendente: controlo (a leitura repete-se)
      test('ligar com o GATT ocupado (uma escrita e uma leitura falham uma vez), pendente=$pendente: não passa a «firmware sem automações»', () {
        fakeAsync((a) {
          final s = _SimFalha();
          final c = Controlador(link: s, arquivo: ArquivoMemoria());
          c.procurar();
          a.elapse(const Duration(seconds: 2));
          c.ligar(c.dispositivos.first);
          a.elapse(const Duration(seconds: 3));
          s.trancar();
          a.elapse(const Duration(seconds: 1));
          if (pendente) c.auto.ligar(Automacao.compressor, true); // por enviar para este carro
          a.elapse(const Duration(seconds: 1));
          s.falhas = 1; // a primeira escrita e a primeira leitura das automações depois de voltar a ligar
          s.destrancar();
          a.elapse(const Duration(seconds: 10));
          expect(c.ligacao, EstadoLigacao.ligado);
          expect(c.auto.suportadas, isNot(false), reason: 'avisos: ${c.registo.where((e) => e.tipo == TipoRegisto.aviso).map((e) => e.texto).toList()}');
          c.dispose();
          s.fechar();
        });
      });
    }

    test('arranque escolhido enquanto a leitura de ligar está a caminho: a escolha não se perde', () {
      fakeAsync((a) {
        final arq = _ArquivoLento(); // o shared_preferences demora uns ms a escrever
        final s = PainelSimulado(random: Random(1), probFalha: 0);
        final c = Controlador(link: s, arquivo: arq);
        c.procurar();
        a.elapse(const Duration(seconds: 2));
        c.ligar(c.dispositivos.first);
        a.elapse(const Duration(milliseconds: 1020)); // ligado há 20 ms: a leitura do arranque (60 ms) vai a caminho
        expect(c.ligacao, EstadoLigacao.ligado);
        c.escolherArranque('dia-de-calor');
        a.elapse(const Duration(seconds: 3));
        expect(c.arranqueId, 'dia-de-calor', reason: 'a leitura antiga trocou a escolha no ecrã');
        expect(s.arranqueGuardado, Arranque.deFavorito(Favorito.exemplos[2]), reason: 'o carro ficou com ativo=${s.arranqueGuardado.ativo}');
        c.dispose();
        s.fechar();
      });
    });

    test('automações: a mesma escolha a meio da leitura não se perde (controlo: aqui a revisão sobe antes de esperar)', () {
      fakeAsync((a) {
        final arq = _ArquivoLento();
        final s = PainelSimulado(random: Random(1), probFalha: 0);
        final c = Controlador(link: s, arquivo: arq);
        c.procurar();
        a.elapse(const Duration(seconds: 2));
        c.ligar(c.dispositivos.first);
        a.elapse(const Duration(milliseconds: 1020));
        c.auto.ligar(Automacao.compressor, true);
        a.elapse(const Duration(seconds: 3));
        expect(s.automacoesGuardadas.ligadas, {Automacao.compressor});
        c.dispose();
        s.fechar();
      });
    });

    test('escolha feita depois de esquecer o carro vai para ele antes da escolha antiga', () {
      fakeAsync((a) {
        final arq = ArquivoMemoria();
        final s = PainelSimulado(random: Random(1), probFalha: 0);
        final c = Controlador(link: s, arquivo: arq);
        c.procurar();
        a.elapse(const Duration(seconds: 2));
        c.ligar(c.dispositivos.first);
        a.elapse(const Duration(seconds: 3));
        s.trancar(); // o carro fica sem energia
        a.elapse(const Duration(seconds: 1));
        c.auto.mudar(c.auto.config.copyWith(desembMin: 15)); // A: por enviar para este carro
        a.elapse(const Duration(seconds: 1));
        c.esquecer();
        a.elapse(const Duration(seconds: 1));
        c.auto.mudar(c.auto.config.copyWith(desembMin: 20)); // B: a mais recente (sem carro: o primeiro que ligar)
        a.elapse(const Duration(seconds: 1));
        s.destrancar();
        c.procurar();
        a.elapse(const Duration(seconds: 2));
        c.ligar(c.dispositivos.first);
        a.elapse(const Duration(seconds: 3));
        expect(c.ligacao, EstadoLigacao.ligado);
        expect(c.auto.config.desembMin, 20, reason: 'o ecrã mostra a escolha antiga');
        expect(s.automacoesGuardadas.desembMin, 20, reason: 'o carro recebeu a escolha antiga');
        expect(c.auto.porEnviar, isFalse, reason: 'ligado e sincronizado, mas continua «por enviar»');
        c.dispose();
        s.fechar();
      });
    });
  });

  test('um aviso do estado antes do «ligado» (como no PainelBle) não regista «comando mexido» ao voltar a ligar', () {
    fakeAsync((a) {
      final l = _LinkOrdem(_estado(vent: 4).copyWith(bancos: {Lado.esq: const Banco(3, Dono.app), Lado.dir: const Banco(0, Dono.comando)}));
      final c = Controlador(link: l, arquivo: ArquivoMemoria());
      c.ligar(const Dispositivo('r', 'Ordem', -50));
      a.elapse(const Duration(seconds: 1));
      expect(c.ligacao, EstadoLigacao.ligado);
      // O ESP32 fica sem energia: o banco volta ao comando. Ao voltar, o aviso chega antes do «ligado».
      l.visor = l.visor.copyWith(bancos: {Lado.esq: const Banco(0, Dono.comando), Lado.dir: const Banco(0, Dono.comando)});
      l.cair();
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

/// Cópia do _LinkFila de revisao_controlador_bugs_test.dart: fila do ESP32 a ~0,29 s por toque e visor atrasado.
class _LinkFila with SemCarro implements PainelLink {
  _LinkFila(this.real, this.atrasoVisor) : visor = real;

  static const porToque = Duration(milliseconds: 290);
  final Duration atrasoVisor;
  EstadoPainel real;
  EstadoPainel visor;
  bool desligou = false;

  /// O nível que o painel guarda com o Climatronic desligado (o visor, como o PainelBle ligado com ele desligado,
  /// mostra o valor de reserva 1 até o voltar a ver).
  int? nivelGuardado;
  final List<int> enviados = [];
  final List<int> _fila = [];
  final List<Completer<bool>> _aCaminho = [];
  bool _aProcessar = false;
  final _estado = StreamController<EstadoPainel>.broadcast();
  final _ligacao = StreamController<Ligacao>.broadcast();

  /// Uma tecla carregada à mão no painel (aparece no visor com o mesmo atraso).
  void mao(int kd) {
    real = _aplicar(real, kd);
    if (!real.ligado) desligou = true;
    final mostrar = real;
    Timer(atrasoVisor, () {
      visor = mostrar;
      _estado.add(mostrar);
    });
  }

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
      real = _aplicar(real, kd);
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

  EstadoPainel _aplicar(EstadoPainel p, int kd) => switch (kd) {
        Kd.esqMais => p.copyWith(esq: min(p.esq + 1, Escala.hi)),
        Kd.esqMenos => p.copyWith(esq: max(p.esq - 1, Escala.lo)),
        Kd.dirMais => p.copyWith(dir: min(p.dir + 1, Escala.hi)),
        Kd.dirMenos => p.copyWith(dir: max(p.dir - 1, Escala.lo)),
        Kd.ventMais => p.ligado
            ? p.copyWith(ventilacao: min(p.ventilacao + 1, Escala.ventMax))
            : p.copyWith(ligado: true, ventilacao: nivelGuardado ?? p.ventilacao),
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

class _ArquivoLento extends ArquivoMemoria {
  @override
  Future<void> escrever(String chave, String? valor) async {
    await Future<void>.delayed(const Duration(milliseconds: 30));
    await super.escrever(chave, valor);
  }
}

/// Como o PainelBle: as notificações do estado ligam-se antes de o «ligado» ser emitido; um aviso que chegue nesse
/// bocado sai antes do «ligado».
class _LinkOrdem with SemCarro implements PainelLink {
  _LinkOrdem(this.visor);
  EstadoPainel visor;
  final _estado = StreamController<EstadoPainel>.broadcast();
  final _ligacao = StreamController<Ligacao>.broadcast();

  void cair() => _ligacao.add(Ligacao.perdida);

  @override
  Future<List<Dispositivo>> procurar({void Function(List<Dispositivo>)? aoEncontrar, bool pedirBluetooth = true}) async {
    final r = [const Dispositivo('r', 'Ordem', -50)];
    aoEncontrar?.call(r);
    return r;
  }

  @override
  Future<void> ligar(String id) async {
    _ligacao.add(Ligacao.aLigar);
    await Future<void>.delayed(const Duration(milliseconds: 100));
    _estado.add(visor); // aviso a meio do setNotifyValue do "carro"
    await Future<void>.delayed(const Duration(milliseconds: 50));
    _ligacao.add(Ligacao.ligado);
    _estado.add(visor); // a leitura depois do «ligado»
  }

  @override
  Future<void> desligar() async {}
  @override
  Future<bool> toque(int kd) async => true;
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

/// O simulado com o GATT ocupado: as próximas [falhas] leituras e escritas das automações falham (como o _ler e o
/// _gravar do PainelBle, que devolvem null/false).
class _SimFalha extends PainelSimulado {
  _SimFalha() : super(random: Random(1), probFalha: 0);
  int falhas = 0;
  int _l = 0, _g = 0;

  @override
  Future<Automacoes?> lerAutomacoes() async {
    if (_l < falhas) {
      _l++;
      return null;
    }
    return super.lerAutomacoes();
  }

  @override
  Future<bool> guardarAutomacoes(Automacoes a) async {
    if (_g < falhas) {
      _g++;
      return false;
    }
    return super.guardarAutomacoes(a);
  }
}
