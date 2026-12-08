// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get decimal => '.';

  @override
  String get navClima => 'Climate';

  @override
  String get navFavoritos => 'Favourites';

  @override
  String get navAutomacoes => 'Automations';

  @override
  String get navMais => 'More';

  @override
  String get carro => 'Climatronic A4';

  @override
  String get carroSimulado => 'Climatronic A4 (simulated)';

  @override
  String get estadoLigado => 'connected';

  @override
  String get estadoLigadoRepouso => 'connected, panel asleep';

  @override
  String get estadoALigar => 'connecting…';

  @override
  String get estadoAProcurar => 'searching…';

  @override
  String get estadoTrancado => 'car locked';

  @override
  String get estadoSemCarro => 'no car';

  @override
  String get menuSimulador => 'Simulator';

  @override
  String get menuMudarCarro => 'Change car';

  @override
  String get menuIdioma => 'Language';

  @override
  String get idiomaAutomatico => 'Automatic';

  @override
  String get idiomaAutomaticoNota => 'The phone\'s language';

  @override
  String sinal(String nivel) {
    String _temp0 = intl.Intl.selectLogic(nivel, {
      'fraco': 'weak',
      'medio': 'medium',
      'other': 'good',
    });
    return 'Signal $_temp0';
  }

  @override
  String get avisoTrancado =>
      'No connection to the car. When you unlock it, the app connects by itself.';

  @override
  String avisoArranque(String nome) {
    return 'The car is applying “$nome”. Pressing any button cancels it.';
  }

  @override
  String get arranqueOmissao => 'the engine-start setting';

  @override
  String progressoToques(int feitos, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: 'presses',
      one: 'press',
    );
    return '$feitos of $total $_temp0';
  }

  @override
  String get atalhosFavoritos => 'Shortcuts and favourites';

  @override
  String get calorMaximo => 'Max heat';

  @override
  String get calorMaximoResumo => 'HI on both sides';

  @override
  String get frioMaximo => 'Max cool';

  @override
  String get frioMaximoResumo => 'LO on both sides';

  @override
  String get guardarAtual => 'Save current';

  @override
  String get guardarAtualResumo => 'as a new favourite';

  @override
  String get ligarClimatronic => 'Turn the Climatronic on';

  @override
  String get desligarClimatronic => 'Turn the Climatronic off';

  @override
  String get ligarTitulo => 'Climatronic';

  @override
  String get ligarIntroEspera =>
      'Looking for the Climatronic A4. Unlock the car so the ESP32 can connect.';

  @override
  String get ligarIntro =>
      'Pick the car. The simulated one lets you try the app without the car; the real one shows up when the car is unlocked.';

  @override
  String get ligarNaoEncontrei =>
      'Car not found. Unlock it, stay close and search again.';

  @override
  String get ligarAProcurarCarro => 'Searching for the car…';

  @override
  String get ligarALigar => 'Connecting…';

  @override
  String get ligarProcurarOutraVez => 'Search again';

  @override
  String get ligarAProcurar => 'Searching…';

  @override
  String get ligarEsquecer => 'Forget the car';

  @override
  String get ligarSimulado => 'simulated';

  @override
  String get ligarEsp32 => 'panel ESP32';

  @override
  String get ligarBotao => 'Connect';

  @override
  String get registoTitulo => 'Log';

  @override
  String get registoIntro =>
      'What you asked the app to do and what changed on the panel. Useful for tuning the real ESP32.';

  @override
  String get registoVazio => 'Nothing yet. Press a button.';

  @override
  String get registoApp => 'app';

  @override
  String get registoPainel => 'panel';

  @override
  String get registoAviso => 'warning';

  @override
  String get registoLigacao => 'link';

  @override
  String get favoritosTitulo => 'Favourites';

  @override
  String get favoritosIntro =>
      'One tap sets the panel the way you saved it. Only what the favourite has ticked is changed.';

  @override
  String get guardarEstadoAtual => 'Save the current state';

  @override
  String get aplicar => 'Apply';

  @override
  String get aoLigarMotorEtiqueta => 'on engine start';

  @override
  String get motorTitulo => 'When you start the engine';

  @override
  String get motorIntro =>
      'The car applies this by itself, even without the phone, a few seconds after the engine starts. It knows the engine is running from the CAN bus; without it, it does nothing. Pressing any button cancels it.';

  @override
  String get motorNada => 'Do nothing';

  @override
  String get motorOutra => 'Another setting (saved in the car)';

  @override
  String get motorEsperar => 'Wait after the engine starts';

  @override
  String segundos(int s) {
    return '$s s';
  }

  @override
  String get motorSemFirmware =>
      'The connected ESP32 doesn\'t have this feature yet: it needs firmware v11.';

  @override
  String get motorPorEnviar =>
      'Goes to the car the next time the app connects.';

  @override
  String get motorGuardado => 'Saved in the car.';

  @override
  String get motorLigaParaVer => 'Connect to the car to see what it has saved.';

  @override
  String get editorNovo => 'New favourite';

  @override
  String get editorEditar => 'Edit favourite';

  @override
  String get editorNome => 'Name';

  @override
  String get editorNomeExemplo => 'For example: Drive to work';

  @override
  String get editorOQueGuardar => 'What to save';

  @override
  String get editorTemperaturas => 'Temperatures';

  @override
  String get editorVentilacao => 'Fan';

  @override
  String get editorLuzes => 'Air, recirculation and defrost';

  @override
  String get editorBancos => 'Seats';

  @override
  String get editorTrocar => 'Use the current values';

  @override
  String get editorApagar => 'Delete';

  @override
  String get editorGuardar => 'Save';

  @override
  String get editorFicaComoEstiver => 'left as it is';

  @override
  String get editorComoEstaoAgora => 'as they are now';

  @override
  String get editorComoEstaAgora => 'as it is now';

  @override
  String editorTemps(String esq, String dir) {
    return '$esq° and $dir°';
  }

  @override
  String editorNivel(int n) {
    return 'speed $n';
  }

  @override
  String get editorTudoApagado => 'all off';

  @override
  String editorBancosValor(String esq, String dir) {
    return '$esq and $dir';
  }

  @override
  String bancoTitulo(String lado) {
    String _temp0 = intl.Intl.selectLogic(lado, {
      'esq': 'Driver\'s',
      'other': 'Passenger\'s',
    });
    return '$_temp0 seat';
  }

  @override
  String get bancoMandaComando =>
      'The seat\'s own knob is in charge now. Choosing here hands control to the app until someone turns the knob.';

  @override
  String get bancoMandaApp =>
      'The app is in charge. Turning the knob in the car takes control back.';

  @override
  String get bancoDesligarSozinho => 'Turn off automatically';

  @override
  String get bancoNunca => 'Never';

  @override
  String minutos(int m) {
    return '$m min';
  }

  @override
  String bancoDesligaAs(String hora) {
    return 'Turns off at $hora. Only works while the app is connected to the car.';
  }

  @override
  String get bancoDesligado => 'Off';

  @override
  String bancoNivel(int n) {
    return 'Level $n';
  }

  @override
  String get bancoOff => 'Off';

  @override
  String get bancoOffCurto => 'off';

  @override
  String bancoAquecido(String lado, String estado) {
    String _temp0 = intl.Intl.selectLogic(lado, {
      'esq': 'Driver\'s',
      'other': 'Passenger\'s',
    });
    return '$_temp0 heated seat, $estado';
  }

  @override
  String get desligadoMinusculo => 'off';

  @override
  String nivelMinusculo(int n) {
    return 'level $n';
  }

  @override
  String get simTitulo => 'Simulator';

  @override
  String get simIntro =>
      'Fakes what happens in the car. Goes away when the app talks to the real ESP32.';

  @override
  String get simCarro => 'Car';

  @override
  String get simDestrancar => 'Unlock the car';

  @override
  String get simTrancar => 'Lock the car';

  @override
  String get simPassarC => 'Switch to °C';

  @override
  String get simPassarF => 'Switch to °F';

  @override
  String get simLigarMotor => 'Start the engine';

  @override
  String get simDesligarMotor => 'Stop the engine';

  @override
  String simFalhas(int p) {
    return 'Presses the panel misses: $p %';
  }

  @override
  String get simBotaoMao => 'Press a panel button by hand';

  @override
  String simComandoBanco(String lado) {
    String _temp0 = intl.Intl.selectLogic(lado, {
      'esq': 'driver\'s',
      'other': 'passenger\'s',
    });
    return 'Turn the $_temp0 seat knob';
  }

  @override
  String get condutor => 'Driver';

  @override
  String get passageiro => 'Passenger';

  @override
  String igualar(String temp) {
    return 'Match passenger to driver ($temp)';
  }

  @override
  String painelEm(String temp) {
    return 'panel at $temp';
  }

  @override
  String get desligadoCabine => 'off';

  @override
  String get baixar => 'Lower';

  @override
  String get subir => 'Raise';

  @override
  String get arTudoVidro => 'all to the windscreen';

  @override
  String get arAutoEscolhe => 'AUTO decides';

  @override
  String get arTitulo => 'Air distribution';

  @override
  String get arSaidaVidro => 'Windscreen';

  @override
  String get arSaidaCara => 'Face';

  @override
  String get arSaidaPes => 'Feet';

  @override
  String get arADica => 'tap a zone';

  @override
  String get arEtiquetaAuto => 'auto';

  @override
  String get arNotaDesembaciar => 'defrosting';

  @override
  String get arNotaAuto => 'chosen by AUTO';

  @override
  String get arCDica => 'tap the glass, dash or floor';

  @override
  String get arDDica => 'pick several';

  @override
  String get arUltimaSaida => 'One vent always stays open';

  @override
  String get arEntrada => 'Air intake';

  @override
  String get arEntradaFora => 'outside air';

  @override
  String get arEntradaAuto => 'auto';

  @override
  String get arEntradaRecircular => 'recirculate';

  @override
  String get arAC => 'A/C';

  @override
  String get arACLigado => 'on';

  @override
  String get arACDesligado => 'off (ECON)';

  @override
  String get arDesembFrente => 'Front';

  @override
  String get arDesembFrenteNota => 'defrost';

  @override
  String get arDesembTras => 'Rear';

  @override
  String get arDesembTrasNota => 'window';

  @override
  String get arBDica => 'tap a strip';

  @override
  String get arBAberta => 'open';

  @override
  String get arBFechada => 'closed';

  @override
  String get arBAuto => 'opened by AUTO';

  @override
  String get botaoParaBrisas => 'Windscreen';

  @override
  String get botaoCara => 'Face';

  @override
  String get botaoPes => 'Feet';

  @override
  String get botaoRecirc => 'Recirculation';

  @override
  String get botaoRecircAuto => 'Auto recirc.';

  @override
  String get botaoDesembFrente => 'Front defrost';

  @override
  String get botaoDesembTras => 'Rear defrost';

  @override
  String get ventTitulo => 'Fan';

  @override
  String get ventDesligada => 'off';

  @override
  String ventAuto(int v) {
    return 'auto, $v';
  }

  @override
  String ventDe12(int v) {
    return '$v of 12';
  }

  @override
  String get ventMenos => 'Fan down';

  @override
  String get ventMais => 'Fan up';

  @override
  String ventNivel(int n) {
    return 'Fan $n of 12';
  }

  @override
  String get autoCarregado => 'AUTO held. After 3 s both sides match.';

  @override
  String resumoVent(int n) {
    return 'fan $n';
  }

  @override
  String resumoBancos(int n) {
    return 'seats $n';
  }

  @override
  String get ledDesembTras => 'rear defrost';

  @override
  String get ledPes => 'feet';

  @override
  String get ledFace => 'face';

  @override
  String get ledParaBrisas => 'windscreen';

  @override
  String get ledDesembFrente => 'front defrost';

  @override
  String get ledRecircAuto => 'auto recirc.';

  @override
  String get ledRecirc => 'recirc.';

  @override
  String get exemploDesembaciar => 'Defrost';

  @override
  String get exemploManhaFria => 'Cold morning';

  @override
  String get exemploDiaDeCalor => 'Hot day';

  @override
  String get teclaRecirc => 'Recirculation';

  @override
  String get teclaRecircAuto => 'Auto recirculation';

  @override
  String get teclaDesembFrente => 'Front defrost';

  @override
  String get teclaParaBrisas => 'Air to windscreen';

  @override
  String get teclaFace => 'Air to face';

  @override
  String get teclaPes => 'Air to feet';

  @override
  String get teclaDesembTras => 'Rear defrost';

  @override
  String get teclaEsqMais => 'Driver +';

  @override
  String get teclaEsqMenos => 'Driver −';

  @override
  String get teclaVentMenos => 'Fan −';

  @override
  String get teclaAutoEsq => 'AUTO (driver)';

  @override
  String get teclaDirMais => 'Passenger +';

  @override
  String get teclaDirMenos => 'Passenger −';

  @override
  String get teclaVentMais => 'Fan +';

  @override
  String get teclaAutoDir => 'AUTO (passenger)';

  @override
  String get erroSemBluetooth => 'This phone has no Bluetooth.';

  @override
  String erroProcura(String detalhe) {
    return 'Couldn\'t search for the car: $detalhe';
  }

  @override
  String get erroAutorizacao =>
      'The app needs the \"Nearby devices\" permission to find the car.';

  @override
  String get erroBluetoothDesligado =>
      'Turn on the phone\'s Bluetooth to find the car.';

  @override
  String get erroNaoEsp32 => 'This device isn\'t the Climatronic ESP32.';

  @override
  String get outraConfiguracao => 'another setting';

  @override
  String get regLigadoAoCarro => 'Connected to the car';

  @override
  String get avisoNaoLigou =>
      'Couldn\'t connect to the car. Make sure it\'s unlocked and close by, and try again.';

  @override
  String get avisoLigacaoPerdida =>
      'Connection lost. The car was locked or is out of range.';

  @override
  String regTemporizadorSemLigacao(String lado) {
    String _temp0 = intl.Intl.selectLogic(lado, {
      'esq': 'Driver\'s',
      'other': 'Passenger\'s',
    });
    return '$_temp0 seat timer cancelled: no connection';
  }

  @override
  String avisoBancosDeFora(String nome) {
    return 'The seats in \"$nome\" are left out: the ESP32 doesn\'t control them yet.';
  }

  @override
  String get avisoSemFirmware =>
      'The ESP32 doesn\'t have this feature yet: it needs firmware v11.';

  @override
  String regMotorConfig(String nome, int s) {
    return 'On engine start: $nome, after $s s';
  }

  @override
  String get regMotorConfigOmissao => 'setting';

  @override
  String get regMotorNada => 'On engine start: do nothing';

  @override
  String regVaiAplicar(String nome) {
    return 'The car will apply $nome';
  }

  @override
  String get regAcabouArranque => 'The car finished the start-up setting';

  @override
  String regMudouNoPainel(String campo, String de, String para) {
    String _temp0 = intl.Intl.selectLogic(campo, {
      'esq': 'Driver',
      'dir': 'Passenger',
      'other': 'Fan',
    });
    return '$_temp0 changed on the panel: $de → $para';
  }

  @override
  String get regClimaLigado => 'Climatronic on';

  @override
  String get regClimaDesligado => 'Climatronic off';

  @override
  String regLedNoPainel(String led, String aceso) {
    String _temp0 = intl.Intl.selectLogic(aceso, {'sim': 'on', 'other': 'off'});
    return '$led turned $_temp0 on the panel';
  }

  @override
  String avisoPainelNaoMudou(String led) {
    return 'The panel didn\'t change: $led.';
  }

  @override
  String regComandoMexido(String lado, int n) {
    String _temp0 = intl.Intl.selectLogic(lado, {
      'esq': 'Driver\'s',
      'other': 'Passenger\'s',
    });
    return '$_temp0 seat knob turned: the knob is in charge ($n)';
  }

  @override
  String avisoTemporizadorComando(String lado) {
    String _temp0 = intl.Intl.selectLogic(lado, {
      'esq': 'Driver\'s',
      'other': 'Passenger\'s',
    });
    return '$_temp0 seat timer cancelled: the knob was turned.';
  }

  @override
  String get avisoVisor =>
      'The display can\'t be read reliably. Keeping the panel\'s value.';

  @override
  String regAlvo(String campo, String de, String para, int toques, String s) {
    String _temp0 = intl.Intl.selectLogic(campo, {
      'esq': 'Driver',
      'dir': 'Passenger',
      'other': 'Fan',
    });
    String _temp1 = intl.Intl.pluralLogic(
      toques,
      locale: localeName,
      other: 'presses',
      one: 'press',
    );
    return '$_temp0 $de → $para: $toques $_temp1, $s s';
  }

  @override
  String avisoNaoChegou(String alvo, String real) {
    return 'The panel didn\'t reach $alvo. It stayed at $real.';
  }

  @override
  String avisoNaoLeuTecla(String tecla) {
    return 'The panel didn\'t register $tecla. Try again.';
  }

  @override
  String regTeclaMantida(String tecla) {
    return '$tecla held';
  }

  @override
  String avisoNaoLeuMantida(String tecla) {
    return 'The panel didn\'t register $tecla.';
  }

  @override
  String get regLigar => 'Turn on';

  @override
  String get macroDesligar => 'Turn off';

  @override
  String get regIgualar => 'Match passenger to driver';

  @override
  String regBanco(String lado, String estado) {
    String _temp0 = intl.Intl.selectLogic(lado, {
      'esq': 'Driver\'s',
      'other': 'Passenger\'s',
    });
    return '$_temp0 seat: $estado';
  }

  @override
  String regTemporizadorFim(String lado) {
    String _temp0 = intl.Intl.selectLogic(lado, {
      'esq': 'Driver\'s',
      'other': 'Passenger\'s',
    });
    return '$_temp0 seat timer: done';
  }

  @override
  String regTemporizador(String lado, int m) {
    String _temp0 = intl.Intl.selectLogic(lado, {
      'esq': 'Driver\'s',
      'other': 'Passenger\'s',
    });
    return '$_temp0 seat timer: $m min';
  }

  @override
  String avisoSemBancos(String nome) {
    return '$nome: this car\'s seats aren\'t connected to the app yet.';
  }

  @override
  String regAplicado(String nome, String s) {
    return '$nome applied in $s s';
  }

  @override
  String avisoFaltou(String nome, String lista) {
    return '$nome: couldn\'t set $lista.';
  }

  @override
  String faltaSemLeitura(String lado) {
    String _temp0 = intl.Intl.selectLogic(lado, {
      'esq': 'driver',
      'other': 'passenger',
    });
    return '$_temp0 (no reading)';
  }

  @override
  String faltaTemp(String lado, String temp) {
    String _temp0 = intl.Intl.selectLogic(lado, {
      'esq': 'driver',
      'other': 'passenger',
    });
    return '$_temp0 ($temp)';
  }

  @override
  String get faltaVentManual => 'manual fan';

  @override
  String faltaVent(int v) {
    return 'fan ($v)';
  }

  @override
  String faltaBanco(String lado) {
    String _temp0 = intl.Intl.selectLogic(lado, {
      'esq': 'driver\'s',
      'other': 'passenger\'s',
    });
    return '$_temp0 seat';
  }

  @override
  String get avisoNaoConfirmou =>
      'The car didn\'t confirm the choice. It will be sent again on the next connection.';

  @override
  String get autoNaoTem =>
      'The ESP32 has no automations yet: it needs newer firmware.';

  @override
  String get autoNaoConfirmou =>
      'The car didn\'t confirm the automations. They\'ll be sent again next time.';

  @override
  String get autoNaoConfirmouTemp =>
      'The car didn\'t confirm the cold or hot favourite. It\'ll be sent again next time.';

  @override
  String regAutomacoes(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n on',
      zero: 'all off',
    );
    return 'Automations: $_temp0';
  }

  @override
  String regAutoFrio(String nome) {
    return 'Cold favourite: $nome';
  }

  @override
  String regAutoQuente(String nome) {
    return 'Hot favourite: $nome';
  }

  @override
  String regACorrerComecou(String nome) {
    return 'The car started: $nome';
  }

  @override
  String regACorrerAcabou(String nome) {
    return 'The car finished: $nome';
  }

  @override
  String get aCorrerNomeArranque => 'start-up';

  @override
  String get aCorrerNomeAquecimento => 'warm-up wait';

  @override
  String get aCorrerNomeDesemb => 'automatic demister';

  @override
  String get aCorrerNomeCompressor => 'compressor paused';

  @override
  String get aCorrerNomeArejar => 'airing out';

  @override
  String get aCorrerAquecimento =>
      'The car is waiting for the engine to warm up. Touching a button stops it.';

  @override
  String get aCorrerDesemb =>
      'The car is demisting the rear window. Touching a button stops it.';

  @override
  String get aCorrerCompressor =>
      'The car is resting the compressor (door or window open). Touching a button stops it.';

  @override
  String get avisoAbreVidros =>
      'Open the windows for a minute to let the hot air out.';

  @override
  String get carroLaFora => 'outside';

  @override
  String get carroDentro => 'inside';

  @override
  String get carroAgua => 'coolant';

  @override
  String bancoDoCarro(String nivel) {
    return 'Heated seat, level from the car: $nivel';
  }

  @override
  String get bancoDoCarroCurto => 'in car';

  @override
  String get menuEstatisticas => 'Statistics';

  @override
  String get autoTitulo => 'Automations';

  @override
  String get autoIntro =>
      'The car does this on its own, even without the phone, using the CAN bus signals. Without CAN it does nothing. Touching a button or the app stops everything until you start the engine again.';

  @override
  String get autoGuardadas => 'Saved in the car.';

  @override
  String get autoPorEnviar =>
      'They\'ll go to the car the next time the app connects.';

  @override
  String get autoSemLigacao => 'Connect to the car to see what it has saved.';

  @override
  String get autoSemFirmware => 'The ESP32 needs firmware v12 for automations.';

  @override
  String get autoSeccaoAoLigar => 'When the engine starts, in this order';

  @override
  String get autoSeccaoSempre => 'While the engine runs';

  @override
  String get autoNomeArejar => 'Air out a hot car';

  @override
  String get autoNomeFavoritoTemp => 'Favourite by temperature';

  @override
  String get autoNomeAquecimento => 'Wait for a warm engine';

  @override
  String get autoNomeDesemb => 'Automatic demister';

  @override
  String get autoNomeCompressor => 'Door or window open';

  @override
  String autoFraseArejar(String t) {
    return 'On start-up above $t °C inside, sets fan 12, fresh air and compressor on, for up to 90 s or until you drive with the windows closed. Then the start-up setting runs.';
  }

  @override
  String autoFraseFavoritoTemp(String frio, String quente) {
    return 'On start-up, below $frio °C inside it uses the cold favourite, above $quente °C the hot one, and in between the one from “When you start the engine”.';
  }

  @override
  String autoFraseAquecimento(String agua) {
    return 'With a cold engine (coolant below $agua °C) and under 15 °C outside, sets fan 2 and air to the feet. When the coolant reaches $agua °C, presses AUTO. Gives up after 20 min.';
  }

  @override
  String autoFraseDesemb(String t, String min) {
    return 'Below $t °C outside, turns the rear demister on at start-up and off $min min later.';
  }

  @override
  String autoFraseCompressor(String s) {
    return 'With a door or window open for more than $s s, presses ECON. Turns the compressor back on 5 s after everything is closed.';
  }

  @override
  String get autoZonaFrio => 'cold';

  @override
  String get autoZonaNormal => 'normal';

  @override
  String get autoZonaQuente => 'hot';

  @override
  String get autoValArejar => 'Inside above';

  @override
  String get autoValFrio => 'Cold below';

  @override
  String get autoValQuente => 'Hot above';

  @override
  String get autoValAgua => 'Coolant ready at';

  @override
  String get autoValDesembAbaixo => 'Outside below';

  @override
  String get autoValDesembMin => 'Turn off after';

  @override
  String get autoValPortaSeg => 'Open for';

  @override
  String get unidadeMin => 'min';

  @override
  String get unidadeSeg => 's';

  @override
  String autoBaixar(String nome) {
    return 'Lower: $nome';
  }

  @override
  String autoSubir(String nome) {
    return 'Raise: $nome';
  }

  @override
  String get autoFavFrio => 'Cold favourite';

  @override
  String get autoFavQuente => 'Hot favourite';

  @override
  String autoEntreOsDois(String nome) {
    return 'In between: $nome (in Favourites).';
  }

  @override
  String get autoNada => 'do nothing';

  @override
  String get estTitulo => 'Statistics';

  @override
  String get estIntro =>
      'A trip is the time the app was connected to the car. Kept only on this phone: the last 300 trips, up to 12 months.';

  @override
  String get estSemViagens =>
      'No trips yet. They count from 2 minutes with the app connected to the car.';

  @override
  String estViagens(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'trips',
      one: 'trip',
    );
    return '$_temp0';
  }

  @override
  String get estTempoTotal => 'driving';

  @override
  String get estCompressor => 'compressor on';

  @override
  String get estRecirculacao => 'recirculation';

  @override
  String get estPorFaixa => 'By outside temperature';

  @override
  String get estUltimas => 'Recent trips';

  @override
  String get estApagar => 'Delete statistics';

  @override
  String get estApagarPergunta => 'Delete all trips for this car?';

  @override
  String get estApagarSim => 'Delete';

  @override
  String get estCancelar => 'Cancel';

  @override
  String estFaixaAbaixo(String ate) {
    return 'below $ate °C';
  }

  @override
  String estFaixaAcima(String de) {
    return '$de °C or more';
  }

  @override
  String estFaixaEntre(String de, String ate) {
    return '$de to $ate °C';
  }

  @override
  String estNViagens(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n trips',
      one: '1 trip',
    );
    return '$_temp0';
  }

  @override
  String estAquecer(String m) {
    return '$m min to warm up';
  }

  @override
  String get estMotorQuente => 'engine already warm';

  @override
  String estDentro(String de, String ate) {
    return 'inside $de → $ate';
  }

  @override
  String estCompressorDe(String p) {
    return '$p compressor';
  }

  @override
  String estPercent(String p) {
    return '$p%';
  }

  @override
  String estMinutos(String m) {
    return '$m min';
  }

  @override
  String estHoras(String h, String m) {
    return '$h h $m';
  }

  @override
  String simExterior(String t) {
    return 'Outside: $t °C';
  }

  @override
  String simInterior(String t) {
    return 'Inside: $t °C';
  }

  @override
  String simAgua(String t) {
    return 'Coolant: $t °C';
  }

  @override
  String get simPorta => 'Door open';

  @override
  String get simVidro => 'Window open';

  @override
  String get simAndar => 'Driving at 50 km/h';

  @override
  String get simBancosEsp => 'ESP32 with seat control';

  @override
  String get simViagens => 'Make up 40 trips (statistics)';

  @override
  String get simSinais => 'Car signals (CAN)';

  @override
  String get maisEstatisticasNota =>
      'Your trips, the compressor and recirculation.';

  @override
  String get maisRegistoNota =>
      'What the app asked for and what the panel did.';

  @override
  String get maisCarro => 'Car';

  @override
  String get maisSimuladorNota => 'Pretend things happen in the car.';

  @override
  String get maisSobre => 'About';

  @override
  String get carroMudarNota => 'The app forgets this car and searches again.';

  @override
  String sobreVersao(String versao) {
    return 'Version $versao';
  }

  @override
  String get sobreFrase =>
      'Control the Audi A4 Climatronic from your phone, through an ESP32 in the car.';

  @override
  String get sobreFontesTitulo => 'Fonts';

  @override
  String get sobreFontes =>
      'Archivo and Golos Text, under the SIL Open Font License 1.1.';

  @override
  String get portasTitulo => 'Doors';

  @override
  String get portasTrancar => 'Lock';

  @override
  String get portasDestrancar => 'Unlock';

  @override
  String get portasConfirmarTrancar => 'Lock the doors?';

  @override
  String get portasConfirmarDestrancar => 'Unlock the doors?';

  @override
  String get portasCancelar => 'Cancel';

  @override
  String get portasTrancadas => 'Doors locked.';

  @override
  String get portasDestrancadas => 'Doors unlocked.';

  @override
  String get portasFalhou =>
      'Didn\'t work: the command didn\'t reach the ESP32.';

  @override
  String get portasNota =>
      'Locking from the app arms the alarm. Unlocking from the app doesn\'t disarm it: with the alarm armed, opening a door sets it off. With the car locked the ESP32 has no power, so this only works with the car unlocked.';

  @override
  String get portasPermitir => 'Allow locking and unlocking from the app';

  @override
  String get portasDesligado =>
      'To lock or unlock from here, first turn on “Allow locking and unlocking from the app”. It\'s saved in the car.';

  @override
  String get portasSemConfirmacao =>
      'The command was sent, but the car didn\'t confirm the state of the doors.';

  @override
  String get regPortasTrancar => 'Lock the doors';

  @override
  String get regPortasDestrancar => 'Unlock the doors';

  @override
  String get simPortasTrancadas => 'Doors locked from the app (alarm armed).';

  @override
  String get simPortasDestrancadas => 'Doors unlocked.';

  @override
  String get aparenciaTitulo => 'Appearance';

  @override
  String aparenciaNota(String modo) {
    return 'Where the air goes: $modo';
  }

  @override
  String get aparenciaSeccaoAr => 'Air distribution';

  @override
  String get aparenciaSeccaoArNota =>
      'Only changes the drawing at the top; air intake, A/C and defrost stay the same.';

  @override
  String get aparenciaModoCorte => 'Side view';

  @override
  String get aparenciaModoCorteNota =>
      'The cabin seen from the side, with air flowing to the glass, face and feet.';

  @override
  String get aparenciaModoCorrentes => 'Three streams';

  @override
  String get aparenciaModoCorrentesNota =>
      'Three wide bands, top to bottom: glass, face, feet.';

  @override
  String get aparenciaModoCondutor => 'Driver\'s seat';

  @override
  String get aparenciaModoCondutorNota =>
      'The dashboard seen from the seat, with air blowing towards you.';

  @override
  String get aparenciaModoArrumado => 'Tidy';

  @override
  String get aparenciaModoArrumadoNota =>
      'A single three-part bar. Compact, little illustration.';

  @override
  String get aparenciaEscolhido => 'Selected';
}
