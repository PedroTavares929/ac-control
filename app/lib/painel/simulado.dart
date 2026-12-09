import 'dart:async';
import 'dart:math';

import 'package:clock/clock.dart';

import '../controlo/arranque.dart';
import '../controlo/automacoes.dart';
import 'carro.dart';
import 'link.dart';
import 'modelo.dart';

part 'simulado_automacoes.dart';
part 'simulado_carro.dart';

/// Um painel falso que se porta como o verdadeiro, com os tempos medidos no carro.
///
/// Regras confirmadas (README): LO / 16,0–28,0 / HI, ventilação 1–12, ventilação − no nível 1 desliga
/// (o visor fica igual, só os LEDs apagam), ventilação + e AUTO ligam, AUTO mantido ~3 s iguala os lados,
/// ~0,26 s por toque, LEDs reescritos a cada ~1 s.
/// Regras assumidas (a confirmar no carro): o resto do comportamento dos LEDs, ver o spec da app.
class PainelSimulado implements PainelLink {
  PainelSimulado({Random? random, this.probFalha = 0.03}) : _rnd = random ?? Random();

  static const id = 'sim-a4';
  static const tempoProcura = Duration(milliseconds: 1500);
  static const tempoLigacao = Duration(seconds: 1);
  static const pausa = Duration(milliseconds: 200); // firmware v9: ~0,29 s por toque
  static const cicloLeds = Duration(seconds: 1);
  static const tempoIgualar = Duration(seconds: 3);
  static const limiteManter = Duration(seconds: 5);
  static const desembTrasDura = Duration(minutes: 10);
  static const cicloAuto = Duration(seconds: 8);
  static const filaMax = 16;
  static const cicloCarro = Duration(seconds: 1);

  final Random _rnd;

  /// Probabilidade de o painel não ler um toque (estava ocupado a escrever o visor).
  double probFalha;

  // --- O painel por dentro ---
  int _esq = 10; // 20,5 °C
  int _dir = 11; // 21,0 °C
  int _vent = 4;
  bool _ligado = true;
  Set<Led> _leds = {Led.auto};
  Unidade _unidade = Unidade.c;
  final Map<Lado, int> _comando = {Lado.esq: 0, Lado.dir: 0};
  final Map<Lado, Banco> _bancos = {Lado.esq: const Banco(0, Dono.comando), Lado.dir: const Banco(0, Dono.comando)};

  /// O que o desembaciador da frente guardou para repor ao desligar.
  ({Set<Led> leds, int vent})? _antesDesemb;

  // --- Ligação ---
  bool _trancado = false;
  bool _ligadoApp = false;
  Set<Led> _ledsPublicados = {Led.auto};
  EstadoPainel? _ultimo;

  final _estado = StreamController<EstadoPainel>.broadcast();
  final _ligacao = StreamController<Ligacao>.broadcast();

  Timer? _timerLeds;
  Timer? _timerAuto;
  Timer? _timerDesembTras;

  // --- Sinais do carro (CAN de conforto, pelo ESP32): simulado_carro.dart ---
  double _exterior = 9;
  double _interior = 15;
  double _agua = 85;
  int _velocidade = 0;
  bool _porta = false;
  bool _vidro = false;
  int _contadorCarro = 0;
  DadosCarro? _ultimoCarro;
  final _carro = StreamController<DadosCarro>.broadcast();
  Timer? _timerCarro;

  /// false = finge um ESP32 sem o hardware dos bancos (a app mostra o nível da CAN).
  bool _bancosNoEsp = true;

  // --- Automações (como o automacoes.h do ESP32): simulado_automacoes.dart ---
  Automacoes _automacoes = const Automacoes();
  final Map<ArranqueTemp, Arranque> _arranqueTemp = {ArranqueTemp.frio: Arranque.nada, ArranqueTemp.quente: Arranque.nada};
  final Set<ACorrer> _correr = {};
  int _autoId = 0;
  bool _conduzManda = false;
  bool _pausouCompressor = false;

  /// A reposição do ECON marcada ao parar as automações (o ECON carregado entretanto, à mão ou pela app, cancela-a,
  /// como o largar() do firmware).
  Timer? _reporEcon;
  DateTime? _abertoDesde;
  DateTime? _fechadoDesde;

  // --- Fila de toques (como a do firmware v7) ---
  final List<_Pedido> _fila = [];
  bool _aProcessar = false;
  _Pedido? _emManter;

  @override
  Stream<EstadoPainel> get estado => _estado.stream;
  @override
  Stream<Ligacao> get ligacao => _ligacao.stream;
  @override
  EstadoPainel? get ultimo => _ultimo;
  @override
  Stream<DadosCarro> get carro => _carro.stream;
  @override
  DadosCarro? get ultimoCarro => _ligadoApp ? _ultimoCarro : null;

  bool get trancado => _trancado;

  /// As portas, como o fecho central as deixou (só para mostrar).
  bool _portasTrancadas = false;
  bool get portasTrancadas => _portasTrancadas;

  @override
  bool get temPortas => true;

  /// Como no carro: trancar pela app arma o alarme e corta a energia ao painel e ao ESP32. Como no firmware, só
  /// com "permitir trancar e destrancar" (B0 bit 5 das automações): desligado, a escrita resulta mas nada muda.
  @override
  Future<bool> trancarPortas() async {
    if (!_ligadoApp) return false;
    if (!_automacoes.fechoApp) return true;
    _portasTrancadas = true;
    _emitirCarro(); // o 0x381 muda logo; só depois o ESP32 fica sem energia
    trancar();
    return true;
  }

  /// Só com ligação (com o carro trancado, o ESP32 não tem energia).
  @override
  Future<bool> destrancarPortas() async {
    if (!_ligadoApp) return false;
    if (!_automacoes.fechoApp) return true;
    _portasTrancadas = false;
    _emitirCarro();
    return true;
  }

  @override
  Future<List<Dispositivo>> procurar({void Function(List<Dispositivo>)? aoEncontrar, bool pedirBluetooth = true}) async {
    await Future<void>.delayed(tempoProcura);
    if (_trancado) return const [];
    final r = [Dispositivo(id, 'Climatronic A4', -52 - _rnd.nextInt(14))];
    aoEncontrar?.call(r);
    return r;
  }

  /// Muda a cada ligar/desligar/trancar: uma ligação a meio que foi cancelada não chega a ligar.
  int _tentativa = 0;

  @override
  Future<void> ligar(String id) async {
    if (_ligadoApp) return;
    final t = ++_tentativa;
    _ligacao.add(Ligacao.aLigar);
    await Future<void>.delayed(tempoLigacao);
    if (t != _tentativa || _estado.isClosed) return;
    if (_trancado) {
      _ligacao.add(Ligacao.perdida);
      return;
    }
    _ligadoApp = true;
    _ledsPublicados = _ledsEfetivos;
    _timerLeds = Timer.periodic(cicloLeds, (_) => _publicarLeds());
    _timerAuto = Timer.periodic(cicloAuto, (_) => _derivaAuto());
    _timerCarro = Timer.periodic(cicloCarro, (_) => _tickCarro());
    _ligacao.add(Ligacao.ligado);
    _emitir();
    _emitirCarro();
  }

  @override
  Future<void> desligar() async {
    _cair();
    _ligacao.add(Ligacao.desligado);
  }

  @override
  Future<bool> toque(int kd) => _pedir(_Pedido(kd, manter: false));

  @override
  Future<bool> manter(int kd) => _pedir(_Pedido(kd, manter: true));

  @override
  void largar() {
    // Larga o "manter" em curso; se ainda está na fila, larga-o logo que for lido.
    final p = _emManter ?? _fila.where((p) => p.manter && !p.largado.isCompleted).firstOrNull;
    if (p != null && !p.largado.isCompleted) p.largado.complete();
  }

  @override
  Future<void> banco(Lado lado, int nivel) async {
    if (!_ligadoApp) return;
    await Future<void>.delayed(const Duration(milliseconds: 80));
    if (!_ligadoApp) return;
    _bancos[lado] = Banco(nivel.clamp(0, Escala.bancoMax), Dono.app);
    _emitir();
  }

  // ------------------------------------------------------------------ arranque (como o ESP32 v10)

  Arranque _arranque = Arranque.nada;
  int _arranqueId = 0;
  bool _emArranque = false;

  Arranque get arranqueGuardado => _arranque;

  @override
  Future<Arranque?> lerArranque() async {
    if (!_ligadoApp) return null;
    await Future<void>.delayed(const Duration(milliseconds: 60));
    return _ligadoApp ? _arranque : null;
  }

  @override
  Future<bool> guardarArranque(Arranque a) async {
    if (!_ligadoApp) return false;
    await Future<void>.delayed(const Duration(milliseconds: 60));
    if (!_ligadoApp) return false;
    if (_emArranque && a != _arranque) _cancelarArranque(); // como o ESP32: configuração nova cancela o arranque a correr
    _arranque = a;
    return true;
  }

  @override
  Future<Automacoes?> lerAutomacoes() => _lerAutomacoes();

  @override
  Future<bool> guardarAutomacoes(Automacoes a) => _guardarAutomacoes(a);

  @override
  Future<Arranque?> lerArranqueTemp(ArranqueTemp t) => _lerArranqueTemp(t);

  @override
  Future<bool> guardarArranqueTemp(ArranqueTemp t, Arranque a) => _guardarArranqueTemp(t, a);

  void _cancelarArranque() {
    _arranqueId++;
    if (_emArranque) {
      _emArranque = false;
      _emitir();
    }
  }

  /// O visor acordou: espera e aplica, um toque de cada vez, pela ordem do firmware (arranque.h).
  Future<void> _correrArranque([Arranque? escolhido]) async {
    final a = escolhido ?? _arranque;
    if (!a.ativo) return;
    final id = ++_arranqueId;
    _emArranque = true;
    _emitir();
    await Future<void>.delayed(Duration(seconds: a.esperaS));
    final fim = clock.now().add(const Duration(seconds: 40));
    final tent = <String, int>{};
    bool tenta(String k) => (tent[k] = (tent[k] ?? 0) + 1) <= 2;
    while (id == _arranqueId && !_trancado && _motor && clock.now().isBefore(fim)) {
      final kd = _proximaArranque(a, tenta);
      if (kd == 0) break;
      await Future<void>.delayed(Duration(milliseconds: 80 + _rnd.nextInt(41)));
      if (id != _arranqueId) return;
      _aplicar(kd);
      _ledsPublicados = _ledsEfetivos;
      _emitir();
      await Future<void>.delayed(pausa);
    }
    if (id == _arranqueId) {
      _emArranque = false;
      _emitir();
    }
  }

  int _proximaArranque(Arranque a, bool Function(String) tenta) {
    final querAuto = a.ventilacao == 0;
    final manual = (a.ventilacao ?? 0) >= 1;
    final algo = a.esq != null || a.dir != null || a.ventilacao != null || a.leds.isNotEmpty;
    if (!_ligado && algo && tenta('ligar')) return querAuto ? Kd.autoEsq : Kd.ventMais;
    if (querAuto && !_leds.contains(Led.auto) && tenta('auto')) return Kd.autoEsq;
    for (final acender in [true, false]) {
      for (final e in a.leds.entries) {
        if (e.value != acender || _leds.contains(e.key) == e.value || !tenta(e.key.name)) continue;
        return e.key.kd;
      }
    }
    if (manual && _leds.contains(Led.auto) && tenta('sairAuto')) return _vent < Escala.ventMax ? Kd.ventMais : Kd.ventMenos;
    if (a.esq != null && _esq != a.esq) return _esq < a.esq! ? Kd.esqMais : Kd.esqMenos;
    if (a.dir != null && _dir != a.dir) return _dir < a.dir! ? Kd.dirMais : Kd.dirMenos;
    if (manual && _vent != a.ventilacao) {
      if (_vent < a.ventilacao!) return Kd.ventMais;
      if (_vent > 1) return Kd.ventMenos;
    }
    return 0;
  }

  @override
  void fechar() {
    _arranqueId++;
    _reporEcon?.cancel();
    _cair();
    _estado.close();
    _ligacao.close();
    _carro.close();
  }

  // ------------------------------------------------------------------ simulador: eventos fingidos

  /// O carro tranca: o painel fica sem 5 V e o ESP32 com ele.
  void trancar() {
    _trancado = true;
    _cancelarArranque();
    _pararAutomacoes();
    _motor = false;
    if (_ligadoApp) {
      _cair();
      _ligacao.add(Ligacao.perdida);
    }
  }

  void destrancar() {
    _trancado = false;
    _portasTrancadas = false; // a chave destranca as portas
  }

  // Motor (no carro, o ESP32 lê as rotações na CAN 0x353): ligar aplica a configuração de arranque.
  bool _motor = true;
  bool get motor => _motor;

  void ligarMotor() {
    if (_motor || _trancado) return;
    _motor = true;
    unawaited(_aoLigarMotor());
  }

  void desligarMotor() {
    if (!_motor) return;
    _motor = false;
    _cancelarArranque();
    _pararAutomacoes(reporEcon: Duration.zero); // o painel ainda tem energia: repõe-se já o ECON
  }

  /// Alguém carrega num botão do painel com a mão (cancela o arranque, como no ESP32).
  void carregarFisico(int kd) {
    _cancelarArranque();
    _quemConduzManda(kd);
    _aplicar(kd);
    _emitir();
  }

  /// Alguém roda o comando físico de um banco: o ESP32 larga o relé e manda o comando.
  void mexerComando(Lado lado, int nivel) {
    _comando[lado] = nivel.clamp(0, Escala.bancoMax);
    _bancos[lado] = Banco(_comando[lado]!, Dono.comando);
    _emitir();
  }

  void mudarUnidade() {
    _unidade = _unidade == Unidade.c ? Unidade.f : Unidade.c;
    _emitir();
  }

  // ------------------------------------------------------------------ por dentro

  Set<Led> get _ledsEfetivos => _ligado ? Set.unmodifiable(_leds) : const {};

  void _cair() {
    _tentativa++;
    _ligadoApp = false;
    _timerLeds?.cancel();
    _timerAuto?.cancel();
    _timerCarro?.cancel();
    largar();
    for (final p in _fila) {
      p.feito.complete(false);
    }
    _fila.clear();
    // Sem energia o relé larga: os bancos voltam ao comando.
    for (final l in Lado.values) {
      _bancos[l] = Banco(_comando[l]!, Dono.comando);
    }
  }

  Future<bool> _pedir(_Pedido p) {
    if (!_ligadoApp || _fila.length >= filaMax) return Future.value(false);
    _cancelarArranque(); // um comando da app cancela o arranque
    _quemConduzManda(p.kd); // e as automações, até o motor voltar a arrancar
    _fila.add(p);
    _processar();
    return p.feito.future;
  }

  Future<void> _processar() async {
    if (_aProcessar) return;
    _aProcessar = true;
    while (_fila.isNotEmpty && _ligadoApp) {
      final p = _fila.first;
      // O ESP32 mantém a tecla até o painel a ler 4 vezes (80–120 ms na prática).
      final lido = _rnd.nextDouble() >= probFalha;
      await Future<void>.delayed(Duration(milliseconds: 80 + _rnd.nextInt(41)));
      if (!_ligadoApp) break;
      _fila.remove(p);
      if (lido) {
        _aplicar(p.kd);
        _emitir();
      }
      if (p.manter && lido) {
        p.feito.complete(true);
        await _manter(p);
      } else {
        if (!p.largado.isCompleted) p.largado.complete();
        p.feito.complete(lido);
      }
      if (!_ligadoApp) break;
      await Future<void>.delayed(pausa);
    }
    _aProcessar = false;
  }

  Future<void> _manter(_Pedido p) async {
    _emManter = p;
    final igualar = Timer(tempoIgualar, () {
      if (p.kd == Kd.autoEsq) _dir = _esq;
      if (p.kd == Kd.autoDir) _esq = _dir;
      _emitir();
    });
    final limite = Timer(limiteManter, () {
      if (!p.largado.isCompleted) p.largado.complete();
    });
    await p.largado.future;
    igualar.cancel();
    limite.cancel();
    _emManter = null;
  }

  void _aplicar(int kd) {
    if (!_ligado && !const {Kd.autoEsq, Kd.autoDir, Kd.ventMais, Kd.desembFrente, Kd.esqMais, Kd.esqMenos, Kd.dirMais, Kd.dirMenos}
        .contains(kd)) {
      return; // desligado, as outras teclas não fazem nada (assumido)
    }
    switch (kd) {
      case Kd.esqMais:
        _esq = min(_esq + 1, Escala.hi);
      case Kd.esqMenos:
        _esq = max(_esq - 1, Escala.lo);
      case Kd.dirMais:
        _dir = min(_dir + 1, Escala.hi);
      case Kd.dirMenos:
        _dir = max(_dir - 1, Escala.lo);
      case Kd.ventMais:
        if (!_ligado) {
          _ligado = true;
        } else {
          _vent = min(_vent + 1, Escala.ventMax);
          _leds = {..._leds}..remove(Led.auto);
        }
      case Kd.ventMenos:
        if (_vent <= Escala.ventMin) {
          _ligado = false;
        } else {
          _vent--;
          _leds = {..._leds}..remove(Led.auto);
        }
      case Kd.autoEsq || Kd.autoDir:
        _ligado = true;
        _antesDesemb = null;
        _leds = {..._leds}
          ..removeAll(Led.distribuicao)
          ..remove(Led.desembFrente)
          ..add(Led.auto);
        _vent = _ventAuto;
      case Kd.paraBrisas || Kd.face || Kd.pes:
        final led = Led.daTecla(kd)!;
        if (_leds.contains(Led.desembFrente) || _leds.contains(Led.auto)) {
          _antesDesemb = null;
          _leds = {..._leds}
            ..removeAll(Led.distribuicao)
            ..removeAll({Led.desembFrente, Led.auto})
            ..add(led);
        } else if (_leds.contains(led)) {
          // O último botão da distribuição aceso não se apaga (assumido).
          if (_leds.intersection(Led.distribuicao).length > 1) _leds = {..._leds}..remove(led);
        } else {
          _leds = {..._leds}..add(led);
        }
      case Kd.desembFrente:
        if (!_ligado) _ligado = true;
        final antes = _antesDesemb;
        if (_leds.contains(Led.desembFrente)) {
          _leds = {..._leds}..remove(Led.desembFrente);
          if (antes != null) {
            _leds = {..._leds, ...antes.leds};
            _vent = antes.vent;
          } else {
            _leds = {..._leds, Led.auto};
          }
          _antesDesemb = null;
        } else {
          _antesDesemb = (leds: _leds.intersection({...Led.distribuicao, Led.auto}), vent: _vent);
          _leds = {..._leds}
            ..removeAll(Led.distribuicao)
            ..remove(Led.auto)
            ..add(Led.desembFrente);
          _vent = Escala.ventMax;
        }
      case Kd.desembTras:
        _alternar(Led.desembTras);
        _timerDesembTras?.cancel();
        if (_leds.contains(Led.desembTras)) {
          _timerDesembTras = Timer(desembTrasDura, () {
            _leds = {..._leds}..remove(Led.desembTras);
          });
        }
      case Kd.econ:
        _alternar(Led.econ);
      case Kd.recirc:
        _alternar(Led.recirc);
        _leds = {..._leds}..remove(Led.auto); // recirculação manual sai do AUTO (assumido)
        if (_leds.contains(Led.recirc)) _leds = {..._leds}..remove(Led.recircAuto);
      case Kd.recircAuto:
        _alternar(Led.recircAuto);
        if (_leds.contains(Led.recircAuto)) _leds = {..._leds}..remove(Led.recirc);
    }
  }

  void _alternar(Led l) => _leds = _leds.contains(l) ? ({..._leds}..remove(l)) : {..._leds, l};

  /// Em AUTO o painel escolhe a ventilação: mais forte quanto mais longe dos ~21,5 °C (assumido).
  int get _ventAuto => (3 + ((_esq + _dir) / 2 - 12).abs() / 3).round().clamp(2, 8);

  void _derivaAuto() {
    if (!_ligado || !_leds.contains(Led.auto) || _vent == _ventAuto) return;
    _vent += _ventAuto > _vent ? 1 : -1;
    _emitir();
  }

  void _publicarLeds() {
    final agora = _ledsEfetivos;
    if (agora.length == _ledsPublicados.length && agora.containsAll(_ledsPublicados)) return;
    _ledsPublicados = agora;
    _emitir();
  }

  void _emitir() {
    if (!_ligadoApp || _estado.isClosed) return;
    final e = EstadoPainel(
      esq: _esq,
      dir: _dir,
      ventilacao: _vent,
      ligado: _ligado,
      leds: _ledsPublicados,
      unidade: _unidade,
      bancos: _bancosNoEsp ? Map.unmodifiable(_bancos) : const {},
      arranque: _emArranque,
    );
    _ultimo = e;
    _estado.add(e);
  }
}

class _Pedido {
  _Pedido(this.kd, {required this.manter});
  final int kd;
  final bool manter;
  final feito = Completer<bool>();
  final largado = Completer<void>();
}
