part of 'simulado.dart';

/// As automações no simulador, simples mas pela ordem e com as regras do design
/// (docs/superpowers/specs/2026-12-08-automacoes-design.md): ao ligar o motor, primeiro arejar,
/// depois o arranque (com o favorito pela temperatura) e depois o aquecimento e o desembaciador.
/// O compressor vigia as portas e os vidros a cada segundo. Uma tecla à mão ou um comando da app
/// param tudo até o motor voltar a arrancar.
extension SimuladorAutomacoes on PainelSimulado {
  Automacoes get automacoesGuardadas => _automacoes;
  Arranque arranqueTempGuardado(ArranqueTemp t) => _arranqueTemp[t]!;

  /// O B6 do "carro".
  Set<ACorrer> get _aCorrer => {if (_emArranque) ACorrer.arranque, ..._correr};

  Future<Automacoes?> _lerAutomacoes() async {
    if (!_ligadoApp) return null;
    await Future<void>.delayed(const Duration(milliseconds: 60));
    return _ligadoApp ? _automacoes : null;
  }

  Future<bool> _guardarAutomacoes(Automacoes a) async {
    if (!_ligadoApp) return false;
    await Future<void>.delayed(const Duration(milliseconds: 60));
    if (!_ligadoApp) return false;
    _automacoes = a.normalizada;
    return true;
  }

  Future<Arranque?> _lerArranqueTemp(ArranqueTemp t) async {
    if (!_ligadoApp) return null;
    await Future<void>.delayed(const Duration(milliseconds: 60));
    return _ligadoApp ? _arranqueTemp[t] : null;
  }

  Future<bool> _guardarArranqueTemp(ArranqueTemp t, Arranque a) async {
    if (!_ligadoApp) return false;
    await Future<void>.delayed(const Duration(milliseconds: 60));
    if (!_ligadoApp) return false;
    _arranqueTemp[t] = a;
    return true;
  }

  // ------------------------------------------------------------------ ao ligar o motor

  Future<void> _aoLigarMotor() async {
    _pararAutomacoes();
    _conduzManda = false;
    final id = _autoId;
    final cfg = _automacoes;
    bool vivo() => id == _autoId && _motor && !_trancado;

    if (cfg.ligada(Automacao.arejar) && _interior > cfg.arejarAcima) {
      await _arejar(vivo);
      if (!vivo()) return;
    }

    var a = _arranque;
    if (cfg.ligada(Automacao.favoritoTemp)) {
      if (_interior < cfg.frioAbaixo) a = _arranqueTemp[ArranqueTemp.frio]!;
      if (_interior > cfg.quenteAcima) a = _arranqueTemp[ArranqueTemp.quente]!;
    }
    await _correrArranque(a);
    if (!vivo()) return;

    // Como no decidir() do firmware: com o Climatronic desligado, nem o desembaciador nem o aquecimento começam.
    final ligado = _ligado;
    if (cfg.ligada(Automacao.desembaciador) && _exterior < cfg.desembAbaixo && ligado) {
      unawaited(_desembaciar(vivo, cfg.desembMin));
    }
    if (cfg.ligada(Automacao.aquecimento) && _agua < cfg.aguaLiberta && _exterior < 15 && ligado) {
      await _aquecer(vivo, cfg.aguaLiberta);
    }
  }

  /// Ventilação 12 manual, sem recirculação e com o compressor, até 90 s ou até andar a mais de
  /// 20 km/h com os vidros fechados.
  Future<void> _arejar(bool Function() vivo) async {
    _marcar(ACorrer.arejar, true);
    if (!_ligado) await _carregar(Kd.ventMais, vivo);
    while (vivo() && (_vent < Escala.ventMax || _leds.contains(Led.auto))) {
      if (!await _carregar(Kd.ventMais, vivo)) break;
    }
    if (_leds.contains(Led.recirc)) await _carregar(Kd.recirc, vivo);
    if (_leds.contains(Led.econ)) await _carregar(Kd.econ, vivo);
    final fim = clock.now().add(const Duration(seconds: 90));
    while (vivo() && clock.now().isBefore(fim) && !(_velocidade > 20 && !_vidro)) {
      await Future<void>.delayed(const Duration(milliseconds: 500));
    }
    if (vivo()) _marcar(ACorrer.arejar, false);
  }

  /// Liga o desembaciador de trás e desliga-o ao fim de [minutos], se ainda estiver ligado e tiver sido ele.
  Future<void> _desembaciar(bool Function() vivo, int minutos) async {
    if (_leds.contains(Led.desembTras)) return; // já estava ligado: não é dele
    _marcar(ACorrer.desembaciador, true);
    if (!await _carregar(Kd.desembTras, vivo)) return;
    final fim = clock.now().add(Duration(minutes: minutos));
    while (vivo() && clock.now().isBefore(fim)) {
      await Future<void>.delayed(const Duration(seconds: 1));
    }
    if (!vivo()) return;
    if (_leds.contains(Led.desembTras)) await _carregar(Kd.desembTras, vivo);
    _marcar(ACorrer.desembaciador, false);
  }

  /// Ventilação 2 manual e ar aos pés até a água chegar a [agua]; depois AUTO. Desiste aos 20 min.
  Future<void> _aquecer(bool Function() vivo, int agua) async {
    _marcar(ACorrer.aquecimento, true);
    // Sair do AUTO e acertar no 2, sem nunca carregar no Vent. − no nível 1.
    while (vivo() && (_vent != 2 || _leds.contains(Led.auto))) {
      final kd = _vent < 2 || (_vent == 2 && _leds.contains(Led.auto)) ? Kd.ventMais : Kd.ventMenos;
      if (!await _carregar(kd, vivo)) return;
    }
    if (vivo() && !_leds.contains(Led.pes)) await _carregar(Kd.pes, vivo);
    final fim = clock.now().add(const Duration(minutes: 20));
    while (vivo() && _agua < agua && clock.now().isBefore(fim)) {
      await Future<void>.delayed(const Duration(seconds: 1));
    }
    if (!vivo()) return;
    if (_agua >= agua) await _carregar(Kd.autoEsq, vivo);
    _marcar(ACorrer.aquecimento, false);
  }

  /// Uma tecla carregada pelo ESP32 (não passa pela fila da app, que cancelava as automações).
  Future<bool> _carregar(int kd, bool Function() vivo) async {
    if (!vivo()) return false;
    await Future<void>.delayed(const Duration(milliseconds: 100));
    if (!vivo()) return false;
    _aplicar(kd);
    _ledsPublicados = _ledsEfetivos;
    _emitir();
    await Future<void>.delayed(PainelSimulado.pausa);
    return vivo();
  }

  // ------------------------------------------------------------------ compressor (a cada segundo)

  void _vigiarCompressor() {
    final cfg = _automacoes;
    final agora = clock.now();
    final aberto = _porta || _vidro;
    if (aberto) {
      _abertoDesde ??= agora;
      _fechadoDesde = null;
    } else {
      _fechadoDesde ??= agora;
      _abertoDesde = null;
    }
    if (!cfg.ligada(Automacao.compressor) || !_motor || _conduzManda || _trancado) return;
    final abertoS = _abertoDesde == null ? 0 : agora.difference(_abertoDesde!).inSeconds;
    final fechadoS = _fechadoDesde == null ? 0 : agora.difference(_fechadoDesde!).inSeconds;
    if (!_pausouCompressor && aberto && abertoS >= cfg.portaSeg && _ligado && !_leds.contains(Led.econ)) {
      _apertarEcon();
      _pausouCompressor = true;
      _marcar(ACorrer.compressorPausado, true);
    } else if (_pausouCompressor && !aberto && fechadoS >= 5) {
      if (_leds.contains(Led.econ)) _apertarEcon();
      _pausouCompressor = false;
      _marcar(ACorrer.compressorPausado, false);
    }
  }

  void _apertarEcon() {
    _aplicar(Kd.econ);
    _ledsPublicados = _ledsEfetivos;
    _emitir();
  }

  // ------------------------------------------------------------------ parar

  /// Uma tecla à mão ou um comando da app ([kd] = a tecla, 0 = outra coisa): as automações param até o motor
  /// voltar a arrancar. Com o compressor pausado pela automação, se não foi o ECON, repõe-se o ECON uma vez.
  void _quemConduzManda([int kd = 0]) {
    if (kd == Kd.econ) {
      // Quem conduz tomou conta do ECON: a reposição marcada por uma tecla anterior já não se faz.
      _reporEcon?.cancel();
      _reporEcon = null;
    }
    if (!_motor) return;
    _conduzManda = true;
    _pararAutomacoes(reporEcon: kd == Kd.econ ? null : const Duration(milliseconds: 1500));
  }

  /// Pára tudo. Com o compressor pausado pela automação e [reporEcon], carrega no ECON depois dessa espera, só se
  /// ele continuar aceso e o Climatronic ligado (a reposição nunca liga o Climatronic).
  void _pararAutomacoes({Duration? reporEcon}) {
    _autoId++;
    if (_pausouCompressor && reporEcon != null) {
      _reporEcon?.cancel();
      _reporEcon = Timer(reporEcon, () {
        _reporEcon = null;
        if (_ligado && !_trancado && _leds.contains(Led.econ)) _apertarEcon();
      });
    }
    _pausouCompressor = false;
    if (_correr.isEmpty) return;
    _correr.clear();
    _emitirCarro();
  }

  void _marcar(ACorrer a, bool sim) {
    final mudou = sim ? _correr.add(a) : _correr.remove(a);
    if (mudou) _emitirCarro();
  }
}
