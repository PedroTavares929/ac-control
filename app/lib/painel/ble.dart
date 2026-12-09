import 'dart:async';

import 'package:clock/clock.dart';
import 'package:flutter_blue_plus/flutter_blue_plus.dart';

import '../controlo/arranque.dart';
import '../controlo/automacoes.dart';
import 'carro.dart';
import 'link.dart';
import 'modelo.dart';

/// O ESP32 do painel por BLE (docs/protocolo-ble.md, firmware v9).
/// Estado: 8 bytes iguais à trama CAN 0x6E1. Comando: 2 bytes `[KD, ação]` iguais à 0x6E2.
class PainelBle implements PainelLink {
  static final servico = Guid('ed530001-f1ff-4df1-8bca-b6c42a874431');
  static final caracEstado = Guid('ed530002-f1ff-4df1-8bca-b6c42a874431');
  static final caracComando = Guid('ed530003-f1ff-4df1-8bca-b6c42a874431');
  static final caracArranque = Guid('ed530004-f1ff-4df1-8bca-b6c42a874431');   // firmware v10
  static final caracCarro = Guid('ed530005-f1ff-4df1-8bca-b6c42a874431');      // automações
  static final caracAutomacoes = Guid('ed530006-f1ff-4df1-8bca-b6c42a874431');
  static final caracArranqueFrio = Guid('ed530007-f1ff-4df1-8bca-b6c42a874431');
  static final caracArranqueQuente = Guid('ed530008-f1ff-4df1-8bca-b6c42a874431');

  static const acaoToque = 0;
  static const acaoManter = 1;
  static const acaoLargar = 2;
  static const acaoTrancar = 3; // firmware v12
  static const acaoDestrancar = 4;

  /// O que vai para o comando para trancar ou destrancar as portas.
  static List<int> comandoPortas({required bool trancar}) => [0, trancar ? acaoTrancar : acaoDestrancar];

  /// ~0,29 s por toque no carro (17 toques em 4,9 s); com folga para o limite da fila.
  static const porToque = Duration(milliseconds: 350);
  static const folgaFila = Duration(milliseconds: 1500);

  final _estado = StreamController<EstadoPainel>.broadcast();
  final _ligacao = StreamController<Ligacao>.broadcast();
  EstadoPainel? _ultimo;

  BluetoothDevice? _dev;
  BluetoothCharacteristic? _cmd;
  BluetoothCharacteristic? _arr;
  BluetoothCharacteristic? _auto;
  final Map<ArranqueTemp, BluetoothCharacteristic> _arrTemp = {};
  final _carro = StreamController<DadosCarro>.broadcast();
  DadosCarro? _ultimoCarro;
  final List<StreamSubscription<Object?>> _subs = [];
  bool _ligado = false;
  bool _porNos = false;
  bool _temCarro = false;

  /// Muda a cada ligar/desligar: uma ligação a meio que foi cancelada larga o dispositivo e não publica nada.
  int _tentativa = 0;

  /// Uma procura de cada vez (o scan do Android é global).
  Future<List<Dispositivo>>? _procura;

  // Toques a caminho: o ESP32 não diz "lido" por tecla; diz só se a fila dele tem teclas (B4 bit 4).
  final List<Completer<bool>> _aCaminho = [];
  bool _viuOcupado = false;
  DateTime _ultimaEscrita = DateTime(2000);
  DateTime? _limite;
  Timer? _timerLimite;

  // Últimos valores certos desta ligação, para as leituras "sem leitura" (255) e para a ventilação desligada.
  int? _esq;
  int? _dir;
  int? _vent;

  @override
  Stream<EstadoPainel> get estado => _estado.stream;
  @override
  Stream<Ligacao> get ligacao => _ligacao.stream;
  @override
  EstadoPainel? get ultimo => _ultimo;
  @override
  Stream<DadosCarro> get carro => _carro.stream;
  @override
  DadosCarro? get ultimoCarro => _ultimoCarro;

  // ------------------------------------------------------------------ procurar

  @override
  Future<List<Dispositivo>> procurar({void Function(List<Dispositivo>)? aoEncontrar, bool pedirBluetooth = true}) {
    final emCurso = _procura;
    if (emCurso != null) return emCurso;
    final f = _procurar(aoEncontrar, pedirBluetooth).whenComplete(() => _procura = null);
    _procura = f;
    return f;
  }

  Future<List<Dispositivo>> _procurar(void Function(List<Dispositivo>)? aoEncontrar, bool pedirBluetooth) async {
    if (!await FlutterBluePlus.isSupported) throw const ErroBluetooth(TipoErroBluetooth.semBluetooth);
    await _bluetoothLigado(pedirBluetooth);
    final achados = <String, Dispositivo>{};
    final primeiro = Completer<void>();
    Object? erro;
    final sub = FlutterBluePlus.onScanResults.listen(
      (rs) {
        for (final r in rs) {
          final nome = r.advertisementData.advName.isNotEmpty
              ? r.advertisementData.advName
              : (r.device.platformName.isNotEmpty ? r.device.platformName : 'Climatronic A4');
          achados[r.device.remoteId.str] = Dispositivo(r.device.remoteId.str, nome, r.rssi);
        }
        if (achados.isNotEmpty) aoEncontrar?.call(achados.values.toList());
        if (achados.isNotEmpty && !primeiro.isCompleted) primeiro.complete();
      },
      onError: (Object e) {
        erro = e;
        if (!primeiro.isCompleted) primeiro.complete();
      },
    );
    try {
      await FlutterBluePlus.startScan(
        withServices: [servico],
        timeout: const Duration(seconds: 4),
        androidCheckLocationServices: false,
      );
      // Pára 1 s depois do primeiro resultado (o nome chega na resposta ao scan), ou no fim do tempo.
      await Future.any([
        primeiro.future.then((_) => erro == null ? Future<void>.delayed(const Duration(seconds: 1)) : null),
        FlutterBluePlus.isScanning.where((a) => !a).first,
      ]);
    } on ErroBluetooth {
      rethrow;
    } catch (e) {
      throw ErroBluetooth(TipoErroBluetooth.procura, '$e');
    } finally {
      try {
        await FlutterBluePlus.stopScan();
      } catch (_) {}
      await sub.cancel();
    }
    if (erro != null && achados.isEmpty) throw ErroBluetooth(TipoErroBluetooth.procura, '$erro');
    return achados.values.toList();
  }

  Future<void> _bluetoothLigado(bool pedir) async {
    var s = FlutterBluePlus.adapterStateNow;
    if (s == BluetoothAdapterState.unknown) {
      s = await FlutterBluePlus.adapterState
          .firstWhere((a) => a != BluetoothAdapterState.unknown)
          .timeout(const Duration(seconds: 3), onTimeout: () => BluetoothAdapterState.unknown);
    }
    if (s == BluetoothAdapterState.on) return;
    if (s == BluetoothAdapterState.unauthorized) {
      throw const ErroBluetooth(TipoErroBluetooth.autorizacao);
    }
    if (!pedir) throw const ErroBluetooth(TipoErroBluetooth.desligado);
    try {
      await FlutterBluePlus.turnOn();
      await FlutterBluePlus.adapterState.firstWhere((a) => a == BluetoothAdapterState.on).timeout(const Duration(seconds: 8));
    } catch (_) {
      throw const ErroBluetooth(TipoErroBluetooth.desligado);
    }
  }

  // ------------------------------------------------------------------ ligar

  /// Liga e prepara. Se a ligação falhar emite `perdida`; se o dispositivo não for o ESP32 do
  /// Climatronic, emite `desligado` e lança [ErroBluetooth].
  @override
  Future<void> ligar(String id) async {
    if (_ligado) return;
    final t = ++_tentativa;
    _ligacao.add(Ligacao.aLigar);
    final dev = BluetoothDevice.fromId(id);
    _porNos = false;
    _esq = _dir = _vent = null; // nada da ligação anterior vale como leitura certa
    bool cancelada() => t != _tentativa || _estado.isClosed;
    try {
      await dev.connect(license: License.nonprofit, timeout: const Duration(seconds: 10), mtu: null);
      if (cancelada()) {
        await dev.disconnect();
        return;
      }
      final servicos = await dev.discoverServices();
      if (cancelada()) {
        await dev.disconnect();
        return;
      }
      final s = servicos.where((x) => x.uuid == servico).firstOrNull;
      final est = s?.characteristics.where((c) => c.uuid == caracEstado).firstOrNull;
      final cmd = s?.characteristics.where((c) => c.uuid == caracComando).firstOrNull;
      if (est == null || cmd == null) {
        await dev.disconnect();
        _ligacao.add(Ligacao.desligado);
        throw const ErroBluetooth(TipoErroBluetooth.naoEsp32);
      }
      _dev = dev;
      _cmd = cmd;
      BluetoothCharacteristic? carac(Guid g) => s?.characteristics.where((c) => c.uuid == g).firstOrNull;
      _arr = carac(caracArranque);
      _auto = carac(caracAutomacoes);
      for (final (t, g) in [(ArranqueTemp.frio, caracArranqueFrio), (ArranqueTemp.quente, caracArranqueQuente)]) {
        if (carac(g) case final c?) _arrTemp[t] = c;
      }
      final carroC = carac(caracCarro);
      _temCarro = carroC != null;
      _subs.add(dev.connectionState.listen((c) {
        if (c == BluetoothConnectionState.disconnected && _ligado && identical(_dev, dev)) {
          _cair();
          _ligacao.add(_porNos ? Ligacao.desligado : Ligacao.perdida);
        }
      }));
      _subs.add(est.onValueReceived.listen(_recebido));
      await est.setNotifyValue(true);
      if (carroC != null) {
        _subs.add(carroC.onValueReceived.listen(_recebidoCarro));
        try {
          await carroC.setNotifyValue(true);
        } catch (_) {} // sem os sinais do carro, o resto funciona na mesma
      }
      if (cancelada()) {
        _cair();
        await dev.disconnect();
        return;
      }
      _ligado = true;
      _ligacao.add(Ligacao.ligado);
      await est.read(); // a resposta chega pelo onValueReceived
      if (carroC != null) unawaited(carroC.read().then((_) {}, onError: (Object _) {}));
    } on ErroBluetooth {
      rethrow;
    } catch (_) {
      if (cancelada()) return;
      _cair();
      await dev.disconnect().catchError((_) {});
      _ligacao.add(Ligacao.perdida);
    }
  }

  @override
  Future<void> desligar() async {
    _porNos = true;
    final dev = _dev;
    _tentativa++;
    _cair();
    await dev?.disconnect();
    _ligacao.add(Ligacao.desligado);
  }

  void _cair() {
    _ligado = false;
    for (final s in _subs) {
      s.cancel();
    }
    _subs.clear();
    _cmd = null;
    _arr = null;
    _auto = null;
    _arrTemp.clear();
    _temCarro = false;
    _ultimoCarro = null;
    _dev = null;
    _completarFila(false);
  }

  // ------------------------------------------------------------------ estado

  void _recebido(List<int> b) {
    final e = descodificar(b);
    if (e == null) return;
    _ultimo = e;
    if (!_estado.isClosed) _estado.add(e);
    // A fila do ESP32 esvaziou: os toques pedidos acabaram.
    final ocupado = b[4] & 0x10 != 0;
    if (ocupado) {
      _viuOcupado = true;
    } else if (_aCaminho.isNotEmpty &&
        (_viuOcupado || clock.now().difference(_ultimaEscrita) > const Duration(milliseconds: 450))) {
      _completarFila(true);
    }
  }

  /// Os 8 bytes do estado (0x6E1) em [EstadoPainel]. Público para os testes.
  EstadoPainel? descodificar(List<int> b) {
    if (b.length < 8) return null;
    final f = b[4] & 0x08 != 0;
    int? indice(int v) {
      if (v == 255) return null;
      if (v == 0) return Escala.lo;
      if (v == 254) return Escala.hi;
      return (f ? v ~/ 2 - 59 : v - 31).clamp(Escala.lo, Escala.hi);
    }

    final ligado = b[4] & 0x02 != 0;
    final esq = indice(b[0]), dir = indice(b[1]);
    if (esq != null) _esq = esq;
    if (dir != null) _dir = dir;
    if (b[2] > 0) _vent = b[2].clamp(Escala.ventMin, Escala.ventMax);
    // B2 = 0 quer dizer desligado; se vier com o "ligado" aceso, a ventilação não é de confiança.
    final ventIncerta = b[2] == 0 && ligado;
    const bitsB3 = [Led.auto, Led.desembTras, Led.pes, Led.face, Led.paraBrisas, Led.desembFrente, Led.recircAuto, Led.econ];
    return EstadoPainel(
      esq: _esq ?? Escala.hi ~/ 2,
      dir: _dir ?? Escala.hi ~/ 2,
      ventilacao: _vent ?? Escala.ventMin,
      ligado: ligado,
      leds: {
        for (var i = 0; i < 8; i++)
          if (b[3] & (1 << i) != 0) bitsB3[i],
        if (b[4] & 0x01 != 0) Led.recirc,
      },
      unidade: f ? Unidade.f : Unidade.c,
      bancos: const {}, // ainda sem hardware: B6/B7 reservados
      repouso: b[4] & 0x04 != 0,
      arranque: b[4] & 0x20 != 0,
      incertos: {if (esq == null) Campo.esq, if (dir == null) Campo.dir, if (ventIncerta) Campo.ventilacao},
      semLeitura: {if (_esq == null) Campo.esq, if (_dir == null) Campo.dir},
    );
  }

  void _recebidoCarro(List<int> b) {
    final d = DadosCarro.deBytes(b);
    if (d == null || !_ligado) return;
    _ultimoCarro = d;
    if (!_carro.isClosed) _carro.add(d);
  }

  // ------------------------------------------------------------------ comandos

  /// Escreve `[kd, 0]` e acaba quando a fila do ESP32 esvaziar (true), ou false se não deu para escrever
  /// ou se a fila não esvaziou a tempo. O ESP32 não diz se o painel leu: confirma-se pelo valor no estado.
  @override
  Future<bool> toque(int kd) {
    if (_cmd == null || !_ligado) return Future.value(false);
    // Regista antes de escrever: o aviso "fila ocupada" pode chegar antes de a escrita acabar.
    final c = Completer<bool>();
    if (_aCaminho.isEmpty) _viuOcupado = false;
    _aCaminho.add(c);
    final agora = clock.now();
    final limite = agora.add(folgaFila + porToque * _aCaminho.length);
    if (_limite == null || limite.isAfter(_limite!)) {
      _limite = limite;
      _timerLimite?.cancel();
      _timerLimite = Timer(limite.difference(agora), () => _completarFila(false));
    }
    _escrever([kd, acaoToque]).then((ok) {
      if (!ok && !c.isCompleted) {
        _aCaminho.remove(c);
        c.complete(false);
      }
    });
    return c.future;
  }

  @override
  Future<bool> manter(int kd) => _escrever([kd, acaoManter]);

  @override
  bool get temPortas => _ligado && _temCarro;

  @override
  Future<bool> trancarPortas() => temPortas ? _escrever(comandoPortas(trancar: true)) : Future.value(false);

  @override
  Future<bool> destrancarPortas() => temPortas ? _escrever(comandoPortas(trancar: false)) : Future.value(false);

  @override
  void largar() => _escrever([0, acaoLargar]);

  /// Os bancos ainda não têm hardware: não faz nada.
  @override
  Future<void> banco(Lado lado, int nivel) async {}

  @override
  Future<Arranque?> lerArranque() async {
    final c = _arr;
    if (c == null || !_ligado) return null;
    try {
      return Arranque.deBytes(await c.read());
    } catch (_) {
      return null;
    }
  }

  @override
  Future<bool> guardarArranque(Arranque a) async {
    final c = _arr;
    if (c == null || !_ligado) return false;
    try {
      await c.write(a.bytes());
      return true;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<Automacoes?> lerAutomacoes() async {
    final b = await _ler(_auto);
    return b == null ? null : Automacoes.deBytes(b);
  }

  @override
  Future<bool> guardarAutomacoes(Automacoes a) => _gravar(_auto, a.bytes());

  @override
  Future<Arranque?> lerArranqueTemp(ArranqueTemp t) async {
    final b = await _ler(_arrTemp[t]);
    return b == null ? null : Arranque.deBytes(b);
  }

  @override
  Future<bool> guardarArranqueTemp(ArranqueTemp t, Arranque a) => _gravar(_arrTemp[t], a.bytes());

  Future<List<int>?> _ler(BluetoothCharacteristic? c) async {
    if (c == null || !_ligado) return null;
    try {
      return await c.read();
    } catch (_) {
      return null;
    }
  }

  Future<bool> _gravar(BluetoothCharacteristic? c, List<int> bytes) async {
    if (c == null || !_ligado) return false;
    try {
      await c.write(bytes);
      return true;
    } catch (_) {
      return false;
    }
  }

  Future<bool> _escrever(List<int> bytes) async {
    final cmd = _cmd;
    if (cmd == null || !_ligado) return false;
    try {
      _ultimaEscrita = clock.now();
      await cmd.write(bytes);
      return true;
    } catch (_) {
      return false;
    }
  }

  void _completarFila(bool v) {
    _timerLimite?.cancel();
    _limite = null;
    for (final c in _aCaminho) {
      if (!c.isCompleted) c.complete(v);
    }
    _aCaminho.clear();
    _viuOcupado = false;
  }

  @override
  void fechar() {
    final dev = _dev;
    _porNos = true;
    _tentativa++;
    _cair();
    dev?.disconnect();
    _estado.close();
    _ligacao.close();
    _carro.close();
  }
}
