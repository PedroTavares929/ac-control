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
  String get navRegisto => 'Log';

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
  String get definicoes => 'Settings';
}
