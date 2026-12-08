// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Russian (`ru`).
class AppLocalizationsRu extends AppLocalizations {
  AppLocalizationsRu([String locale = 'ru']) : super(locale);

  @override
  String get decimal => ',';

  @override
  String get navClima => 'Климат';

  @override
  String get navFavoritos => 'Избранное';

  @override
  String get navRegisto => 'Журнал';

  @override
  String get carro => 'Climatronic A4';

  @override
  String get carroSimulado => 'Climatronic A4 (симулятор)';

  @override
  String get estadoLigado => 'подключено';

  @override
  String get estadoLigadoRepouso => 'подключено, панель спит';

  @override
  String get estadoALigar => 'подключение…';

  @override
  String get estadoAProcurar => 'поиск…';

  @override
  String get estadoTrancado => 'машина закрыта';

  @override
  String get estadoSemCarro => 'нет машины';

  @override
  String get menuSimulador => 'Симулятор';

  @override
  String get menuMudarCarro => 'Сменить машину';

  @override
  String get menuIdioma => 'Язык';

  @override
  String get idiomaAutomatico => 'Автоматически';

  @override
  String get idiomaAutomaticoNota => 'Язык телефона';

  @override
  String sinal(String nivel) {
    String _temp0 = intl.Intl.selectLogic(nivel, {
      'fraco': 'слабый',
      'medio': 'средний',
      'other': 'хороший',
    });
    return 'Сигнал $_temp0';
  }

  @override
  String get avisoTrancado =>
      'Нет связи с машиной. Когда откроешь её, приложение подключится само.';

  @override
  String avisoArranque(String nome) {
    return 'Машина применяет настройку «$nome». Нажатие любой кнопки её отменяет.';
  }

  @override
  String get arranqueOmissao => 'при запуске двигателя';

  @override
  String progressoToques(int feitos, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: 'нажатия',
      many: 'нажатий',
      few: 'нажатий',
      one: 'нажатия',
    );
    return '$feitos из $total $_temp0';
  }

  @override
  String get atalhosFavoritos => 'Быстрые действия и избранное';

  @override
  String get calorMaximo => 'Макс. обогрев';

  @override
  String get calorMaximoResumo => 'HI с обеих сторон';

  @override
  String get frioMaximo => 'Макс. охлаждение';

  @override
  String get frioMaximoResumo => 'LO с обеих сторон';

  @override
  String get guardarAtual => 'Сохранить текущее';

  @override
  String get guardarAtualResumo => 'в избранное';

  @override
  String get ligarClimatronic => 'Включить Climatronic';

  @override
  String get desligarClimatronic => 'Выключить Climatronic';

  @override
  String get ligarTitulo => 'Climatronic';

  @override
  String get ligarIntroEspera =>
      'Ищу Climatronic A4. Открой машину, чтобы ESP32 подключился.';

  @override
  String get ligarIntro =>
      'Выбери машину. Симулятор — чтобы попробовать без машины; настоящая появится, когда машина открыта.';

  @override
  String get ligarNaoEncontrei =>
      'Машина не найдена. Открой её, подойди ближе и поищи ещё раз.';

  @override
  String get ligarAProcurarCarro => 'Поиск машины…';

  @override
  String get ligarALigar => 'Подключение…';

  @override
  String get ligarProcurarOutraVez => 'Искать ещё раз';

  @override
  String get ligarAProcurar => 'Поиск…';

  @override
  String get ligarEsquecer => 'Забыть машину';

  @override
  String get ligarSimulado => 'симулятор';

  @override
  String get ligarEsp32 => 'ESP32 в панели';

  @override
  String get ligarBotao => 'Подключить';

  @override
  String get registoTitulo => 'Журнал';

  @override
  String get registoIntro =>
      'Что ты просил у приложения и что изменилось на панели. Помогает настроить настоящий ESP32.';

  @override
  String get registoVazio => 'Пока пусто. Нажми любую кнопку.';

  @override
  String get registoApp => 'приложение';

  @override
  String get registoPainel => 'панель';

  @override
  String get registoAviso => 'внимание';

  @override
  String get registoLigacao => 'связь';

  @override
  String get favoritosTitulo => 'Избранное';

  @override
  String get favoritosIntro =>
      'Одно касание — и панель выставлена как сохранено. Меняется только то, что отмечено в избранном.';

  @override
  String get guardarEstadoAtual => 'Сохранить текущее состояние';

  @override
  String get aplicar => 'Применить';

  @override
  String get aoLigarMotorEtiqueta => 'при запуске двигателя';

  @override
  String get motorTitulo => 'При запуске двигателя';

  @override
  String get motorIntro =>
      'Машина применяет это сама, даже без телефона, через несколько секунд после запуска двигателя. О запуске она узнаёт по шине CAN; без неё ничего не делает. Нажатие любой кнопки отменяет.';

  @override
  String get motorNada => 'Ничего не делать';

  @override
  String get motorOutra => 'Другая настройка (сохранена в машине)';

  @override
  String get motorEsperar => 'Ждать после запуска двигателя';

  @override
  String segundos(int s) {
    return '$s с';
  }

  @override
  String get motorSemFirmware =>
      'В подключённом ESP32 этой функции ещё нет: нужна прошивка v11.';

  @override
  String get motorPorEnviar => 'Уйдёт в машину при следующем подключении.';

  @override
  String get motorGuardado => 'Сохранено в машине.';

  @override
  String get motorLigaParaVer =>
      'Подключись к машине, чтобы увидеть, что в ней сохранено.';

  @override
  String get editorNovo => 'Новое избранное';

  @override
  String get editorEditar => 'Изменить избранное';

  @override
  String get editorNome => 'Название';

  @override
  String get editorNomeExemplo => 'Например: Дорога на работу';

  @override
  String get editorOQueGuardar => 'Что сохранить';

  @override
  String get editorTemperaturas => 'Температура';

  @override
  String get editorVentilacao => 'Вентилятор';

  @override
  String get editorLuzes => 'Обдув, рециркуляция и обогрев стёкол';

  @override
  String get editorBancos => 'Подогрев сидений';

  @override
  String get editorTrocar => 'Взять текущие значения';

  @override
  String get editorApagar => 'Удалить';

  @override
  String get editorGuardar => 'Сохранить';

  @override
  String get editorFicaComoEstiver => 'останется как есть';

  @override
  String get editorComoEstaoAgora => 'как сейчас';

  @override
  String get editorComoEstaAgora => 'как сейчас';

  @override
  String editorTemps(String esq, String dir) {
    return '$esq° и $dir°';
  }

  @override
  String editorNivel(int n) {
    return 'скорость $n';
  }

  @override
  String get editorTudoApagado => 'всё выключено';

  @override
  String editorBancosValor(String esq, String dir) {
    return '$esq и $dir';
  }

  @override
  String bancoTitulo(String lado) {
    String _temp0 = intl.Intl.selectLogic(lado, {
      'esq': 'водителя',
      'other': 'пассажира',
    });
    return 'Подогрев сиденья $_temp0';
  }

  @override
  String get bancoMandaComando =>
      'Сейчас управляет штатный регулятор. Выбор здесь передаёт управление приложению, пока кто-нибудь не повернёт регулятор.';

  @override
  String get bancoMandaApp =>
      'Управляет приложение. Поворот регулятора в машине возвращает управление ему.';

  @override
  String get bancoDesligarSozinho => 'Автовыключение';

  @override
  String get bancoNunca => 'Никогда';

  @override
  String minutos(int m) {
    return '$m мин';
  }

  @override
  String bancoDesligaAs(String hora) {
    return 'Выключится в $hora. Работает, только пока приложение подключено к машине.';
  }

  @override
  String get bancoDesligado => 'Выключен';

  @override
  String bancoNivel(int n) {
    return 'Уровень $n';
  }

  @override
  String get bancoOff => 'Выкл';

  @override
  String get bancoOffCurto => 'выкл';

  @override
  String bancoAquecido(String lado, String estado) {
    String _temp0 = intl.Intl.selectLogic(lado, {
      'esq': 'водителя',
      'other': 'пассажира',
    });
    return 'Подогрев сиденья $_temp0, $estado';
  }

  @override
  String get desligadoMinusculo => 'выключен';

  @override
  String nivelMinusculo(int n) {
    return 'уровень $n';
  }

  @override
  String get simTitulo => 'Симулятор';

  @override
  String get simIntro =>
      'Имитирует то, что происходит в машине. Исчезает, когда приложение работает с настоящим ESP32.';

  @override
  String get simCarro => 'Машина';

  @override
  String get simDestrancar => 'Открыть машину';

  @override
  String get simTrancar => 'Закрыть машину';

  @override
  String get simPassarC => 'Перейти на °C';

  @override
  String get simPassarF => 'Перейти на °F';

  @override
  String get simLigarMotor => 'Завести двигатель';

  @override
  String get simDesligarMotor => 'Заглушить двигатель';

  @override
  String simFalhas(int p) {
    return 'Нажатия, которые панель не видит: $p %';
  }

  @override
  String get simBotaoMao => 'Нажать кнопку на панели вручную';

  @override
  String simComandoBanco(String lado) {
    String _temp0 = intl.Intl.selectLogic(lado, {
      'esq': 'водителя',
      'other': 'пассажира',
    });
    return 'Повернуть регулятор подогрева $_temp0';
  }

  @override
  String get condutor => 'Водитель';

  @override
  String get passageiro => 'Пассажир';

  @override
  String igualar(String temp) {
    return 'Пассажиру как водителю ($temp)';
  }

  @override
  String painelEm(String temp) {
    return 'на панели $temp';
  }

  @override
  String get desligadoCabine => 'выкл.';

  @override
  String get baixar => 'Ниже';

  @override
  String get subir => 'Выше';

  @override
  String get arTudoVidro => 'всё на стекло';

  @override
  String get arAutoEscolhe => 'выбирает AUTO';

  @override
  String get arTitulo => 'Распределение воздуха';

  @override
  String get botaoParaBrisas => 'На стекло';

  @override
  String get botaoCara => 'В лицо';

  @override
  String get botaoPes => 'В ноги';

  @override
  String get botaoRecirc => 'Рециркуляция';

  @override
  String get botaoRecircAuto => 'Авторецирк.';

  @override
  String get botaoDesembFrente => 'Обдув лобового стекла';

  @override
  String get botaoDesembTras => 'Обогрев заднего стекла';

  @override
  String get ventTitulo => 'Вентилятор';

  @override
  String get ventDesligada => 'выключен';

  @override
  String ventAuto(int v) {
    return 'авто, $v';
  }

  @override
  String ventDe12(int v) {
    return '$v из 12';
  }

  @override
  String get ventMenos => 'Вентилятор слабее';

  @override
  String get ventMais => 'Вентилятор сильнее';

  @override
  String ventNivel(int n) {
    return 'Вентилятор: $n из 12';
  }

  @override
  String get autoCarregado =>
      'AUTO удерживается. Через 3 с обе стороны выровняются.';

  @override
  String resumoVent(int n) {
    return 'вент. $n';
  }

  @override
  String resumoBancos(int n) {
    return 'подогрев $n';
  }

  @override
  String get ledDesembTras => 'заднее стекло';

  @override
  String get ledPes => 'в ноги';

  @override
  String get ledFace => 'в лицо';

  @override
  String get ledParaBrisas => 'на стекло';

  @override
  String get ledDesembFrente => 'обдув стекла';

  @override
  String get ledRecircAuto => 'авторецирк.';

  @override
  String get ledRecirc => 'рецирк.';

  @override
  String get exemploDesembaciar => 'Обдув стёкол';

  @override
  String get exemploManhaFria => 'Холодное утро';

  @override
  String get exemploDiaDeCalor => 'Жаркий день';

  @override
  String get teclaRecirc => 'Рециркуляция';

  @override
  String get teclaRecircAuto => 'Авторециркуляция';

  @override
  String get teclaDesembFrente => 'Обдув лобового стекла';

  @override
  String get teclaParaBrisas => 'Воздух на стекло';

  @override
  String get teclaFace => 'Воздух в лицо';

  @override
  String get teclaPes => 'Воздух в ноги';

  @override
  String get teclaDesembTras => 'Обогрев заднего стекла';

  @override
  String get teclaEsqMais => 'Водитель +';

  @override
  String get teclaEsqMenos => 'Водитель −';

  @override
  String get teclaVentMenos => 'Вентилятор −';

  @override
  String get teclaAutoEsq => 'AUTO (водитель)';

  @override
  String get teclaDirMais => 'Пассажир +';

  @override
  String get teclaDirMenos => 'Пассажир −';

  @override
  String get teclaVentMais => 'Вентилятор +';

  @override
  String get teclaAutoDir => 'AUTO (пассажир)';

  @override
  String get erroSemBluetooth => 'В этом телефоне нет Bluetooth.';

  @override
  String erroProcura(String detalhe) {
    return 'Не удалось выполнить поиск машины: $detalhe';
  }

  @override
  String get erroAutorizacao =>
      'Приложению нужно разрешение «Устройства поблизости», чтобы найти машину.';

  @override
  String get erroBluetoothDesligado =>
      'Включи Bluetooth на телефоне, чтобы найти машину.';

  @override
  String get erroNaoEsp32 => 'Это устройство — не ESP32 от Climatronic.';

  @override
  String get outraConfiguracao => 'другая настройка';

  @override
  String get regLigadoAoCarro => 'Подключено к машине';

  @override
  String get avisoNaoLigou =>
      'Не удалось подключиться к машине. Проверь, что она открыта и рядом, и попробуй ещё раз.';

  @override
  String get avisoLigacaoPerdida =>
      'Связь потеряна. Машину закрыли, или она слишком далеко.';

  @override
  String regTemporizadorSemLigacao(String lado) {
    String _temp0 = intl.Intl.selectLogic(lado, {
      'esq': 'водителя',
      'other': 'пассажира',
    });
    return 'Таймер подогрева сиденья $_temp0 отменён: нет связи';
  }

  @override
  String avisoBancosDeFora(String nome) {
    return 'Сиденья из «$nome» не применяются: ESP32 пока ими не управляет.';
  }

  @override
  String get avisoSemFirmware =>
      'В ESP32 ещё нет этой функции: нужна прошивка v11.';

  @override
  String regMotorConfig(String nome, int s) {
    return 'При запуске двигателя: $nome, через $s с';
  }

  @override
  String get regMotorConfigOmissao => 'настройка';

  @override
  String get regMotorNada => 'При запуске двигателя: ничего не делать';

  @override
  String regVaiAplicar(String nome) {
    return 'Машина применит настройку «$nome»';
  }

  @override
  String get regAcabouArranque => 'Машина закончила настройку при запуске';

  @override
  String regMudouNoPainel(String campo, String de, String para) {
    String _temp0 = intl.Intl.selectLogic(campo, {
      'esq': 'Водитель',
      'dir': 'Пассажир',
      'other': 'Вентилятор',
    });
    return '$_temp0: изменено на панели, $de → $para';
  }

  @override
  String get regClimaLigado => 'Climatronic включён';

  @override
  String get regClimaDesligado => 'Climatronic выключен';

  @override
  String regLedNoPainel(String led, String aceso) {
    String _temp0 = intl.Intl.selectLogic(aceso, {
      'sim': 'включено',
      'other': 'выключено',
    });
    return '$led: $_temp0 на панели';
  }

  @override
  String avisoPainelNaoMudou(String led) {
    return 'Панель не изменилась: $led.';
  }

  @override
  String regComandoMexido(String lado, int n) {
    String _temp0 = intl.Intl.selectLogic(lado, {
      'esq': 'водителя',
      'other': 'пассажира',
    });
    return 'Регулятор подогрева сиденья $_temp0 повёрнут: управляет регулятор ($n)';
  }

  @override
  String avisoTemporizadorComando(String lado) {
    String _temp0 = intl.Intl.selectLogic(lado, {
      'esq': 'водителя',
      'other': 'пассажира',
    });
    return 'Таймер подогрева сиденья $_temp0 отменён: повернули регулятор.';
  }

  @override
  String get avisoVisor => 'Дисплей плохо читается. Остаётся значение панели.';

  @override
  String regAlvo(String campo, String de, String para, int toques, String s) {
    String _temp0 = intl.Intl.selectLogic(campo, {
      'esq': 'Водитель',
      'dir': 'Пассажир',
      'other': 'Вентилятор',
    });
    String _temp1 = intl.Intl.pluralLogic(
      toques,
      locale: localeName,
      other: 'нажатия',
      many: 'нажатий',
      few: 'нажатия',
      one: 'нажатие',
    );
    return '$_temp0 $de → $para: $toques $_temp1, $s с';
  }

  @override
  String avisoNaoChegou(String alvo, String real) {
    return 'Панель не дошла до $alvo. Осталось $real.';
  }

  @override
  String avisoNaoLeuTecla(String tecla) {
    return 'Панель не приняла «$tecla». Попробуй ещё раз.';
  }

  @override
  String regTeclaMantida(String tecla) {
    return '$tecla: удержание';
  }

  @override
  String avisoNaoLeuMantida(String tecla) {
    return 'Панель не приняла «$tecla».';
  }

  @override
  String get regLigar => 'Включить';

  @override
  String get macroDesligar => 'Выключить';

  @override
  String get regIgualar => 'Пассажиру как водителю';

  @override
  String regBanco(String lado, String estado) {
    String _temp0 = intl.Intl.selectLogic(lado, {
      'esq': 'водителя',
      'other': 'пассажира',
    });
    return 'Подогрев сиденья $_temp0: $estado';
  }

  @override
  String regTemporizadorFim(String lado) {
    String _temp0 = intl.Intl.selectLogic(lado, {
      'esq': 'водителя',
      'other': 'пассажира',
    });
    return 'Таймер подогрева сиденья $_temp0: сработал';
  }

  @override
  String regTemporizador(String lado, int m) {
    String _temp0 = intl.Intl.selectLogic(lado, {
      'esq': 'водителя',
      'other': 'пассажира',
    });
    return 'Таймер подогрева сиденья $_temp0: $m мин';
  }

  @override
  String avisoSemBancos(String nome) {
    return '$nome: в этой машине подогрев сидений ещё не подключён к приложению.';
  }

  @override
  String regAplicado(String nome, String s) {
    return '$nome: применено за $s с';
  }

  @override
  String avisoFaltou(String nome, String lista) {
    return '$nome: не удалось выставить $lista.';
  }

  @override
  String faltaSemLeitura(String lado) {
    String _temp0 = intl.Intl.selectLogic(lado, {
      'esq': 'водитель',
      'other': 'пассажир',
    });
    return '$_temp0 (нет показаний)';
  }

  @override
  String faltaTemp(String lado, String temp) {
    String _temp0 = intl.Intl.selectLogic(lado, {
      'esq': 'водитель',
      'other': 'пассажир',
    });
    return '$_temp0 ($temp)';
  }

  @override
  String get faltaVentManual => 'ручной режим вентилятора';

  @override
  String faltaVent(int v) {
    return 'вентилятор ($v)';
  }

  @override
  String faltaBanco(String lado) {
    String _temp0 = intl.Intl.selectLogic(lado, {
      'esq': 'водителя',
      'other': 'пассажира',
    });
    return 'подогрев сиденья $_temp0';
  }

  @override
  String get avisoNaoConfirmou =>
      'Машина не подтвердила выбор. Повторная отправка — при следующем подключении.';

  @override
  String get definicoes => 'Настройки';
}
