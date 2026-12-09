import 'dart:async';

import '../controlo/arranque.dart';
import '../controlo/automacoes.dart';
import 'carro.dart';
import 'link.dart';
import 'modelo.dart';
import 'simulado.dart';

/// Junta o painel simulado e o ESP32 verdadeiro numa só lista: o simulado aparece logo e os reais
/// aparecem quando a procura os encontra. Ligar escolhe qual dos dois passa a falar.
class PainelMisto implements PainelLink {
  PainelMisto({required this.simulado, required this.real}) {
    for (final l in [simulado, real]) {
      _subs.add(l.estado.listen((e) {
        if (identical(l, _ativo)) _estado.add(e);
      }));
      _subs.add(l.ligacao.listen((e) {
        if (identical(l, _ativo)) _ligacao.add(e);
      }));
      _subs.add(l.carro.listen((e) {
        if (identical(l, _ativo)) _carro.add(e);
      }));
    }
  }

  final PainelSimulado simulado;
  final PainelLink real;
  late PainelLink _ativo = real;
  final List<StreamSubscription<Object?>> _subs = [];
  final _estado = StreamController<EstadoPainel>.broadcast();
  final _ligacao = StreamController<Ligacao>.broadcast();
  final _carro = StreamController<DadosCarro>.broadcast();

  bool get usaSimulado => identical(_ativo, simulado);

  @override
  Stream<EstadoPainel> get estado => _estado.stream;
  @override
  Stream<Ligacao> get ligacao => _ligacao.stream;
  @override
  EstadoPainel? get ultimo => _ativo.ultimo;
  @override
  Stream<DadosCarro> get carro => _carro.stream;
  @override
  DadosCarro? get ultimoCarro => _ativo.ultimoCarro;

  @override
  Future<List<Dispositivo>> procurar({void Function(List<Dispositivo>)? aoEncontrar, bool pedirBluetooth = true}) async {
    final sim = simulado.trancado ? const <Dispositivo>[] : [const Dispositivo(PainelSimulado.id, 'Climatronic A4 (simulado)', -50)];
    aoEncontrar?.call(sim);
    final reais = await real.procurar(aoEncontrar: (r) => aoEncontrar?.call([...sim, ...r]), pedirBluetooth: pedirBluetooth);
    return [...sim, ...reais];
  }

  @override
  Future<void> ligar(String id) async {
    final novo = id == PainelSimulado.id ? simulado : real;
    final antigo = _ativo;
    _ativo = novo; // os eventos do antigo deixam de passar antes de o desligar
    if (!identical(antigo, novo)) await antigo.desligar();
    await novo.ligar(id);
  }

  @override
  Future<void> desligar() => _ativo.desligar();

  @override
  Future<bool> toque(int kd) => _ativo.toque(kd);

  @override
  bool get temPortas => _ativo.temPortas;

  @override
  Future<bool> trancarPortas() => _ativo.trancarPortas();

  @override
  Future<bool> destrancarPortas() => _ativo.destrancarPortas();

  @override
  Future<bool> manter(int kd) => _ativo.manter(kd);

  @override
  void largar() => _ativo.largar();

  @override
  Future<void> banco(Lado lado, int nivel) => _ativo.banco(lado, nivel);

  @override
  Future<Arranque?> lerArranque() => _ativo.lerArranque();

  @override
  Future<bool> guardarArranque(Arranque a) => _ativo.guardarArranque(a);

  @override
  Future<Automacoes?> lerAutomacoes() => _ativo.lerAutomacoes();

  @override
  Future<bool> guardarAutomacoes(Automacoes a) => _ativo.guardarAutomacoes(a);

  @override
  Future<Arranque?> lerArranqueTemp(ArranqueTemp t) => _ativo.lerArranqueTemp(t);

  @override
  Future<bool> guardarArranqueTemp(ArranqueTemp t, Arranque a) => _ativo.guardarArranqueTemp(t, a);

  @override
  void fechar() {
    for (final s in _subs) {
      s.cancel();
    }
    simulado.fechar();
    real.fechar();
    _estado.close();
    _ligacao.close();
    _carro.close();
  }
}
