part of 'simulado.dart';

/// Os sinais do carro no simulador: o que o ESP32 ouve na CAN de conforto (exterior, interior, água,
/// velocidade, portas e vidros) e que a app recebe na característica "carro".
extension SimuladorCarro on PainelSimulado {
  double get exterior => _exterior;
  double get interior => _interior;
  int get agua => _agua.round();
  int get velocidade => _velocidade;
  bool get portaAberta => _porta;
  bool get vidroAberto => _vidro;
  bool get bancosNoEsp => _bancosNoEsp;

  void mudarExterior(double c) {
    _exterior = (c * 2).round() / 2;
    _emitirCarro();
  }

  void mudarInterior(double c) {
    _interior = (c * 2).round() / 2;
    _emitirCarro();
  }

  void mudarAgua(int c) {
    _agua = c.toDouble();
    _emitirCarro();
  }

  void mudarVelocidade(int kmh) {
    _velocidade = kmh;
    _emitirCarro();
  }

  void abrirPorta(bool aberta) {
    _porta = aberta;
    _emitirCarro();
  }

  void abrirVidro(bool aberto) {
    _vidro = aberto;
    _emitirCarro();
  }

  void mudarBancosNoEsp(bool tem) {
    _bancosNoEsp = tem;
    _emitir();
  }

  /// A cada segundo: a água aquece com o motor a trabalhar (0,5 °C/s, até 90 °C) e arrefece devagar com
  /// ele parado; o interior anda 0,5 °C a cada 10 s para a temperatura do condutor (Climatronic ligado)
  /// ou para a de fora. O compressor vigia as portas e os vidros.
  void _tickCarro() {
    if (_motor) {
      _agua = min(90, _agua + 0.5);
    } else if (_agua > _exterior) {
      _agua = max(_exterior, _agua - 0.125);
    }
    if (_contadorCarro % 10 == 0) {
      final alvo = _motor && _ligado ? 15.5 + _esq.clamp(1, 25) * 0.5 : _exterior;
      if ((_interior - alvo).abs() >= 0.5) _interior += _interior < alvo ? 0.5 : -0.5;
    }
    _vigiarCompressor();
    _emitirCarro();
  }

  DadosCarro get _dados => DadosCarro(
        exterior: _exterior,
        interior: _interior,
        agua: _agua.round(),
        velocidade: _motor ? _velocidade : 0,
        bancos: {for (final l in Lado.values) l: _comando[l]!},
        motor: _motor,
        porta: _porta,
        vidro: _vidro,
        temCan: true,
        trancado: _portasTrancadas,
        aCorrer: _aCorrer,
        contador: _contadorCarro,
      );

  /// Os mesmos bytes do BLE, para passar pelo mesmo caminho.
  void _emitirCarro() {
    if (!_ligadoApp || _carro.isClosed) return;
    _contadorCarro = (_contadorCarro + 1) & 0xFF;
    final d = DadosCarro.deBytes(_dados.bytes())!;
    _ultimoCarro = d;
    _carro.add(d);
  }
}
