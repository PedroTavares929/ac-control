import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show GlobalMaterialLocalizations;
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_pt.dart';
import 'app_localizations_ru.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegates.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        ...GlobalMaterialLocalizations.delegates,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('en'),
    Locale('pt'),
    Locale('ru'),
  ];

  /// Separador decimal (vírgula em pt e ru, ponto em en).
  ///
  /// In pt, this message translates to:
  /// **','**
  String get decimal;

  /// No description provided for @navClima.
  ///
  /// In pt, this message translates to:
  /// **'Clima'**
  String get navClima;

  /// No description provided for @navFavoritos.
  ///
  /// In pt, this message translates to:
  /// **'Favoritos'**
  String get navFavoritos;

  /// No description provided for @navRegisto.
  ///
  /// In pt, this message translates to:
  /// **'Registo'**
  String get navRegisto;

  /// No description provided for @carro.
  ///
  /// In pt, this message translates to:
  /// **'Climatronic A4'**
  String get carro;

  /// No description provided for @carroSimulado.
  ///
  /// In pt, this message translates to:
  /// **'Climatronic A4 (simulado)'**
  String get carroSimulado;

  /// No description provided for @estadoLigado.
  ///
  /// In pt, this message translates to:
  /// **'ligado'**
  String get estadoLigado;

  /// No description provided for @estadoLigadoRepouso.
  ///
  /// In pt, this message translates to:
  /// **'ligado, painel a dormir'**
  String get estadoLigadoRepouso;

  /// No description provided for @estadoALigar.
  ///
  /// In pt, this message translates to:
  /// **'a ligar…'**
  String get estadoALigar;

  /// No description provided for @estadoAProcurar.
  ///
  /// In pt, this message translates to:
  /// **'a procurar…'**
  String get estadoAProcurar;

  /// No description provided for @estadoTrancado.
  ///
  /// In pt, this message translates to:
  /// **'carro trancado'**
  String get estadoTrancado;

  /// No description provided for @estadoSemCarro.
  ///
  /// In pt, this message translates to:
  /// **'sem carro'**
  String get estadoSemCarro;

  /// No description provided for @menuSimulador.
  ///
  /// In pt, this message translates to:
  /// **'Simulador'**
  String get menuSimulador;

  /// No description provided for @menuMudarCarro.
  ///
  /// In pt, this message translates to:
  /// **'Mudar de carro'**
  String get menuMudarCarro;

  /// No description provided for @menuIdioma.
  ///
  /// In pt, this message translates to:
  /// **'Idioma'**
  String get menuIdioma;

  /// No description provided for @idiomaAutomatico.
  ///
  /// In pt, this message translates to:
  /// **'Automático'**
  String get idiomaAutomatico;

  /// No description provided for @idiomaAutomaticoNota.
  ///
  /// In pt, this message translates to:
  /// **'A língua do telemóvel'**
  String get idiomaAutomaticoNota;

  /// No description provided for @sinal.
  ///
  /// In pt, this message translates to:
  /// **'Sinal {nivel, select, fraco{fraco} medio{médio} other{bom}}'**
  String sinal(String nivel);

  /// No description provided for @avisoTrancado.
  ///
  /// In pt, this message translates to:
  /// **'Sem ligação ao carro. Quando o destrancares, a app liga-se sozinha.'**
  String get avisoTrancado;

  /// No description provided for @avisoArranque.
  ///
  /// In pt, this message translates to:
  /// **'O carro está a aplicar «{nome}». Mexer num botão cancela.'**
  String avisoArranque(String nome);

  /// No description provided for @arranqueOmissao.
  ///
  /// In pt, this message translates to:
  /// **'a configuração ao ligar o motor'**
  String get arranqueOmissao;

  /// No description provided for @progressoToques.
  ///
  /// In pt, this message translates to:
  /// **'{feitos} de {total} {total, plural, =1{toque} other{toques}}'**
  String progressoToques(int feitos, int total);

  /// No description provided for @atalhosFavoritos.
  ///
  /// In pt, this message translates to:
  /// **'Atalhos e favoritos'**
  String get atalhosFavoritos;

  /// No description provided for @calorMaximo.
  ///
  /// In pt, this message translates to:
  /// **'Calor máximo'**
  String get calorMaximo;

  /// No description provided for @calorMaximoResumo.
  ///
  /// In pt, this message translates to:
  /// **'HI dos dois lados'**
  String get calorMaximoResumo;

  /// No description provided for @frioMaximo.
  ///
  /// In pt, this message translates to:
  /// **'Frio máximo'**
  String get frioMaximo;

  /// No description provided for @frioMaximoResumo.
  ///
  /// In pt, this message translates to:
  /// **'LO dos dois lados'**
  String get frioMaximoResumo;

  /// No description provided for @guardarAtual.
  ///
  /// In pt, this message translates to:
  /// **'Guardar o atual'**
  String get guardarAtual;

  /// No description provided for @guardarAtualResumo.
  ///
  /// In pt, this message translates to:
  /// **'como novo favorito'**
  String get guardarAtualResumo;

  /// No description provided for @ligarClimatronic.
  ///
  /// In pt, this message translates to:
  /// **'Ligar o Climatronic'**
  String get ligarClimatronic;

  /// No description provided for @desligarClimatronic.
  ///
  /// In pt, this message translates to:
  /// **'Desligar o Climatronic'**
  String get desligarClimatronic;

  /// No description provided for @ligarTitulo.
  ///
  /// In pt, this message translates to:
  /// **'Climatronic'**
  String get ligarTitulo;

  /// No description provided for @ligarIntroEspera.
  ///
  /// In pt, this message translates to:
  /// **'À procura do Climatronic A4. Destranca o carro para o ESP32 ligar.'**
  String get ligarIntroEspera;

  /// No description provided for @ligarIntro.
  ///
  /// In pt, this message translates to:
  /// **'Escolhe o carro. O simulado serve para experimentar sem o carro; o verdadeiro aparece com o carro destrancado.'**
  String get ligarIntro;

  /// No description provided for @ligarNaoEncontrei.
  ///
  /// In pt, this message translates to:
  /// **'Não encontrei o carro. Destranca-o, fica perto e procura outra vez.'**
  String get ligarNaoEncontrei;

  /// No description provided for @ligarAProcurarCarro.
  ///
  /// In pt, this message translates to:
  /// **'A procurar o carro…'**
  String get ligarAProcurarCarro;

  /// No description provided for @ligarALigar.
  ///
  /// In pt, this message translates to:
  /// **'A ligar…'**
  String get ligarALigar;

  /// No description provided for @ligarProcurarOutraVez.
  ///
  /// In pt, this message translates to:
  /// **'Procurar outra vez'**
  String get ligarProcurarOutraVez;

  /// No description provided for @ligarAProcurar.
  ///
  /// In pt, this message translates to:
  /// **'A procurar…'**
  String get ligarAProcurar;

  /// No description provided for @ligarEsquecer.
  ///
  /// In pt, this message translates to:
  /// **'Esquecer o carro'**
  String get ligarEsquecer;

  /// No description provided for @ligarSimulado.
  ///
  /// In pt, this message translates to:
  /// **'simulado'**
  String get ligarSimulado;

  /// No description provided for @ligarEsp32.
  ///
  /// In pt, this message translates to:
  /// **'ESP32 do painel'**
  String get ligarEsp32;

  /// No description provided for @ligarBotao.
  ///
  /// In pt, this message translates to:
  /// **'Ligar'**
  String get ligarBotao;

  /// No description provided for @registoTitulo.
  ///
  /// In pt, this message translates to:
  /// **'Registo'**
  String get registoTitulo;

  /// No description provided for @registoIntro.
  ///
  /// In pt, this message translates to:
  /// **'O que pediste à app e o que mudou no painel. Útil para afinar o ESP32 verdadeiro.'**
  String get registoIntro;

  /// No description provided for @registoVazio.
  ///
  /// In pt, this message translates to:
  /// **'Ainda não há nada. Mexe num botão.'**
  String get registoVazio;

  /// No description provided for @registoApp.
  ///
  /// In pt, this message translates to:
  /// **'app'**
  String get registoApp;

  /// No description provided for @registoPainel.
  ///
  /// In pt, this message translates to:
  /// **'painel'**
  String get registoPainel;

  /// No description provided for @registoAviso.
  ///
  /// In pt, this message translates to:
  /// **'aviso'**
  String get registoAviso;

  /// No description provided for @registoLigacao.
  ///
  /// In pt, this message translates to:
  /// **'ligação'**
  String get registoLigacao;

  /// No description provided for @favoritosTitulo.
  ///
  /// In pt, this message translates to:
  /// **'Favoritos'**
  String get favoritosTitulo;

  /// No description provided for @favoritosIntro.
  ///
  /// In pt, this message translates to:
  /// **'Um toque deixa o painel como guardaste. Só mexe no que o favorito tem marcado.'**
  String get favoritosIntro;

  /// No description provided for @guardarEstadoAtual.
  ///
  /// In pt, this message translates to:
  /// **'Guardar o estado atual'**
  String get guardarEstadoAtual;

  /// No description provided for @aplicar.
  ///
  /// In pt, this message translates to:
  /// **'Aplicar'**
  String get aplicar;

  /// No description provided for @aoLigarMotorEtiqueta.
  ///
  /// In pt, this message translates to:
  /// **'ao ligar o motor'**
  String get aoLigarMotorEtiqueta;

  /// No description provided for @motorTitulo.
  ///
  /// In pt, this message translates to:
  /// **'Quando ligas o motor'**
  String get motorTitulo;

  /// No description provided for @motorIntro.
  ///
  /// In pt, this message translates to:
  /// **'O próprio carro aplica isto sozinho, mesmo sem o telemóvel, uns segundos depois de o motor arrancar. Sabe que o motor arrancou pela rede CAN; sem ela, não faz nada. Mexer num botão cancela.'**
  String get motorIntro;

  /// No description provided for @motorNada.
  ///
  /// In pt, this message translates to:
  /// **'Não fazer nada'**
  String get motorNada;

  /// No description provided for @motorOutra.
  ///
  /// In pt, this message translates to:
  /// **'Outra configuração (guardada no carro)'**
  String get motorOutra;

  /// No description provided for @motorEsperar.
  ///
  /// In pt, this message translates to:
  /// **'Esperar depois de o motor arrancar'**
  String get motorEsperar;

  /// No description provided for @segundos.
  ///
  /// In pt, this message translates to:
  /// **'{s} s'**
  String segundos(int s);

  /// No description provided for @motorSemFirmware.
  ///
  /// In pt, this message translates to:
  /// **'O ESP32 ligado ainda não tem esta função: precisa do firmware v11.'**
  String get motorSemFirmware;

  /// No description provided for @motorPorEnviar.
  ///
  /// In pt, this message translates to:
  /// **'Vai para o carro na próxima vez que a app ligar.'**
  String get motorPorEnviar;

  /// No description provided for @motorGuardado.
  ///
  /// In pt, this message translates to:
  /// **'Guardado no carro.'**
  String get motorGuardado;

  /// No description provided for @motorLigaParaVer.
  ///
  /// In pt, this message translates to:
  /// **'Liga ao carro para ver o que ele tem guardado.'**
  String get motorLigaParaVer;

  /// No description provided for @editorNovo.
  ///
  /// In pt, this message translates to:
  /// **'Novo favorito'**
  String get editorNovo;

  /// No description provided for @editorEditar.
  ///
  /// In pt, this message translates to:
  /// **'Editar favorito'**
  String get editorEditar;

  /// No description provided for @editorNome.
  ///
  /// In pt, this message translates to:
  /// **'Nome'**
  String get editorNome;

  /// No description provided for @editorNomeExemplo.
  ///
  /// In pt, this message translates to:
  /// **'Por exemplo: Ida para o trabalho'**
  String get editorNomeExemplo;

  /// No description provided for @editorOQueGuardar.
  ///
  /// In pt, this message translates to:
  /// **'O que guardar'**
  String get editorOQueGuardar;

  /// No description provided for @editorTemperaturas.
  ///
  /// In pt, this message translates to:
  /// **'Temperaturas'**
  String get editorTemperaturas;

  /// No description provided for @editorVentilacao.
  ///
  /// In pt, this message translates to:
  /// **'Ventilação'**
  String get editorVentilacao;

  /// No description provided for @editorLuzes.
  ///
  /// In pt, this message translates to:
  /// **'Ar, recirculação e desembaciadores'**
  String get editorLuzes;

  /// No description provided for @editorBancos.
  ///
  /// In pt, this message translates to:
  /// **'Bancos'**
  String get editorBancos;

  /// No description provided for @editorTrocar.
  ///
  /// In pt, this message translates to:
  /// **'Trocar pelos valores de agora'**
  String get editorTrocar;

  /// No description provided for @editorApagar.
  ///
  /// In pt, this message translates to:
  /// **'Apagar'**
  String get editorApagar;

  /// No description provided for @editorGuardar.
  ///
  /// In pt, this message translates to:
  /// **'Guardar'**
  String get editorGuardar;

  /// No description provided for @editorFicaComoEstiver.
  ///
  /// In pt, this message translates to:
  /// **'fica como estiver'**
  String get editorFicaComoEstiver;

  /// No description provided for @editorComoEstaoAgora.
  ///
  /// In pt, this message translates to:
  /// **'como estão agora'**
  String get editorComoEstaoAgora;

  /// No description provided for @editorComoEstaAgora.
  ///
  /// In pt, this message translates to:
  /// **'como está agora'**
  String get editorComoEstaAgora;

  /// No description provided for @editorTemps.
  ///
  /// In pt, this message translates to:
  /// **'{esq}° e {dir}°'**
  String editorTemps(String esq, String dir);

  /// No description provided for @editorNivel.
  ///
  /// In pt, this message translates to:
  /// **'nível {n}'**
  String editorNivel(int n);

  /// No description provided for @editorTudoApagado.
  ///
  /// In pt, this message translates to:
  /// **'tudo apagado'**
  String get editorTudoApagado;

  /// No description provided for @editorBancosValor.
  ///
  /// In pt, this message translates to:
  /// **'{esq} e {dir}'**
  String editorBancosValor(String esq, String dir);

  /// No description provided for @bancoTitulo.
  ///
  /// In pt, this message translates to:
  /// **'Banco do {lado, select, esq{condutor} other{passageiro}}'**
  String bancoTitulo(String lado);

  /// No description provided for @bancoMandaComando.
  ///
  /// In pt, this message translates to:
  /// **'Agora manda o comando do banco. Escolher aqui passa a mandar a app, até alguém rodar o comando.'**
  String get bancoMandaComando;

  /// No description provided for @bancoMandaApp.
  ///
  /// In pt, this message translates to:
  /// **'Manda a app. Rodar o comando no carro devolve-lhe o controlo.'**
  String get bancoMandaApp;

  /// No description provided for @bancoDesligarSozinho.
  ///
  /// In pt, this message translates to:
  /// **'Desligar sozinho'**
  String get bancoDesligarSozinho;

  /// No description provided for @bancoNunca.
  ///
  /// In pt, this message translates to:
  /// **'Nunca'**
  String get bancoNunca;

  /// No description provided for @minutos.
  ///
  /// In pt, this message translates to:
  /// **'{m} min'**
  String minutos(int m);

  /// No description provided for @bancoDesligaAs.
  ///
  /// In pt, this message translates to:
  /// **'Desliga às {hora}. Só conta com a app ligada ao carro.'**
  String bancoDesligaAs(String hora);

  /// No description provided for @bancoDesligado.
  ///
  /// In pt, this message translates to:
  /// **'Desligado'**
  String get bancoDesligado;

  /// No description provided for @bancoNivel.
  ///
  /// In pt, this message translates to:
  /// **'Nível {n}'**
  String bancoNivel(int n);

  /// No description provided for @bancoOff.
  ///
  /// In pt, this message translates to:
  /// **'Off'**
  String get bancoOff;

  /// No description provided for @bancoOffCurto.
  ///
  /// In pt, this message translates to:
  /// **'off'**
  String get bancoOffCurto;

  /// No description provided for @bancoAquecido.
  ///
  /// In pt, this message translates to:
  /// **'Banco aquecido {lado, select, esq{do condutor} other{do passageiro}}, {estado}'**
  String bancoAquecido(String lado, String estado);

  /// No description provided for @desligadoMinusculo.
  ///
  /// In pt, this message translates to:
  /// **'desligado'**
  String get desligadoMinusculo;

  /// No description provided for @nivelMinusculo.
  ///
  /// In pt, this message translates to:
  /// **'nível {n}'**
  String nivelMinusculo(int n);

  /// No description provided for @simTitulo.
  ///
  /// In pt, this message translates to:
  /// **'Simulador'**
  String get simTitulo;

  /// No description provided for @simIntro.
  ///
  /// In pt, this message translates to:
  /// **'Finge o que acontece no carro. Desaparece quando a app falar com o ESP32 verdadeiro.'**
  String get simIntro;

  /// No description provided for @simCarro.
  ///
  /// In pt, this message translates to:
  /// **'Carro'**
  String get simCarro;

  /// No description provided for @simDestrancar.
  ///
  /// In pt, this message translates to:
  /// **'Destrancar o carro'**
  String get simDestrancar;

  /// No description provided for @simTrancar.
  ///
  /// In pt, this message translates to:
  /// **'Trancar o carro'**
  String get simTrancar;

  /// No description provided for @simPassarC.
  ///
  /// In pt, this message translates to:
  /// **'Passar a °C'**
  String get simPassarC;

  /// No description provided for @simPassarF.
  ///
  /// In pt, this message translates to:
  /// **'Passar a °F'**
  String get simPassarF;

  /// No description provided for @simLigarMotor.
  ///
  /// In pt, this message translates to:
  /// **'Ligar o motor'**
  String get simLigarMotor;

  /// No description provided for @simDesligarMotor.
  ///
  /// In pt, this message translates to:
  /// **'Desligar o motor'**
  String get simDesligarMotor;

  /// No description provided for @simFalhas.
  ///
  /// In pt, this message translates to:
  /// **'Toques que o painel não lê: {p} %'**
  String simFalhas(int p);

  /// No description provided for @simBotaoMao.
  ///
  /// In pt, this message translates to:
  /// **'Carregar num botão do painel, à mão'**
  String get simBotaoMao;

  /// No description provided for @simComandoBanco.
  ///
  /// In pt, this message translates to:
  /// **'Rodar o comando do banco {lado, select, esq{do condutor} other{do passageiro}}'**
  String simComandoBanco(String lado);

  /// No description provided for @condutor.
  ///
  /// In pt, this message translates to:
  /// **'Condutor'**
  String get condutor;

  /// No description provided for @passageiro.
  ///
  /// In pt, this message translates to:
  /// **'Passageiro'**
  String get passageiro;

  /// No description provided for @igualar.
  ///
  /// In pt, this message translates to:
  /// **'Igualar o passageiro ao condutor ({temp})'**
  String igualar(String temp);

  /// No description provided for @painelEm.
  ///
  /// In pt, this message translates to:
  /// **'painel em {temp}'**
  String painelEm(String temp);

  /// No description provided for @desligadoCabine.
  ///
  /// In pt, this message translates to:
  /// **'desligado'**
  String get desligadoCabine;

  /// No description provided for @baixar.
  ///
  /// In pt, this message translates to:
  /// **'Baixar'**
  String get baixar;

  /// No description provided for @subir.
  ///
  /// In pt, this message translates to:
  /// **'Subir'**
  String get subir;

  /// No description provided for @arTudoVidro.
  ///
  /// In pt, this message translates to:
  /// **'tudo para o vidro'**
  String get arTudoVidro;

  /// No description provided for @arAutoEscolhe.
  ///
  /// In pt, this message translates to:
  /// **'o AUTO escolhe'**
  String get arAutoEscolhe;

  /// No description provided for @arTitulo.
  ///
  /// In pt, this message translates to:
  /// **'Para onde vai o ar'**
  String get arTitulo;

  /// No description provided for @botaoParaBrisas.
  ///
  /// In pt, this message translates to:
  /// **'Para-brisas'**
  String get botaoParaBrisas;

  /// No description provided for @botaoCara.
  ///
  /// In pt, this message translates to:
  /// **'Cara'**
  String get botaoCara;

  /// No description provided for @botaoPes.
  ///
  /// In pt, this message translates to:
  /// **'Pés'**
  String get botaoPes;

  /// No description provided for @botaoRecirc.
  ///
  /// In pt, this message translates to:
  /// **'Recirculação'**
  String get botaoRecirc;

  /// No description provided for @botaoRecircAuto.
  ///
  /// In pt, this message translates to:
  /// **'Recirc. auto'**
  String get botaoRecircAuto;

  /// No description provided for @botaoDesembFrente.
  ///
  /// In pt, this message translates to:
  /// **'Desembaciar frente'**
  String get botaoDesembFrente;

  /// No description provided for @botaoDesembTras.
  ///
  /// In pt, this message translates to:
  /// **'Desembaciar trás'**
  String get botaoDesembTras;

  /// No description provided for @ventTitulo.
  ///
  /// In pt, this message translates to:
  /// **'Ventilação'**
  String get ventTitulo;

  /// No description provided for @ventDesligada.
  ///
  /// In pt, this message translates to:
  /// **'desligada'**
  String get ventDesligada;

  /// No description provided for @ventAuto.
  ///
  /// In pt, this message translates to:
  /// **'automática, {v}'**
  String ventAuto(int v);

  /// No description provided for @ventDe12.
  ///
  /// In pt, this message translates to:
  /// **'{v} de 12'**
  String ventDe12(int v);

  /// No description provided for @ventMenos.
  ///
  /// In pt, this message translates to:
  /// **'Menos ventilação'**
  String get ventMenos;

  /// No description provided for @ventMais.
  ///
  /// In pt, this message translates to:
  /// **'Mais ventilação'**
  String get ventMais;

  /// No description provided for @ventNivel.
  ///
  /// In pt, this message translates to:
  /// **'Ventilação {n} de 12'**
  String ventNivel(int n);

  /// No description provided for @autoCarregado.
  ///
  /// In pt, this message translates to:
  /// **'AUTO carregado. Ao fim de 3 s os dois lados ficam iguais.'**
  String get autoCarregado;

  /// No description provided for @resumoVent.
  ///
  /// In pt, this message translates to:
  /// **'vent. {n}'**
  String resumoVent(int n);

  /// No description provided for @resumoBancos.
  ///
  /// In pt, this message translates to:
  /// **'bancos {n}'**
  String resumoBancos(int n);

  /// No description provided for @ledDesembTras.
  ///
  /// In pt, this message translates to:
  /// **'desemb. trás'**
  String get ledDesembTras;

  /// No description provided for @ledPes.
  ///
  /// In pt, this message translates to:
  /// **'pés'**
  String get ledPes;

  /// No description provided for @ledFace.
  ///
  /// In pt, this message translates to:
  /// **'cara'**
  String get ledFace;

  /// No description provided for @ledParaBrisas.
  ///
  /// In pt, this message translates to:
  /// **'para-brisas'**
  String get ledParaBrisas;

  /// No description provided for @ledDesembFrente.
  ///
  /// In pt, this message translates to:
  /// **'desemb. frente'**
  String get ledDesembFrente;

  /// No description provided for @ledRecircAuto.
  ///
  /// In pt, this message translates to:
  /// **'recirc. auto'**
  String get ledRecircAuto;

  /// No description provided for @ledRecirc.
  ///
  /// In pt, this message translates to:
  /// **'recirc.'**
  String get ledRecirc;

  /// No description provided for @exemploDesembaciar.
  ///
  /// In pt, this message translates to:
  /// **'Desembaciar'**
  String get exemploDesembaciar;

  /// No description provided for @exemploManhaFria.
  ///
  /// In pt, this message translates to:
  /// **'Manhã fria'**
  String get exemploManhaFria;

  /// No description provided for @exemploDiaDeCalor.
  ///
  /// In pt, this message translates to:
  /// **'Dia de calor'**
  String get exemploDiaDeCalor;

  /// No description provided for @teclaRecirc.
  ///
  /// In pt, this message translates to:
  /// **'Recirculação'**
  String get teclaRecirc;

  /// No description provided for @teclaRecircAuto.
  ///
  /// In pt, this message translates to:
  /// **'Recirculação automática'**
  String get teclaRecircAuto;

  /// No description provided for @teclaDesembFrente.
  ///
  /// In pt, this message translates to:
  /// **'Desembaciador da frente'**
  String get teclaDesembFrente;

  /// No description provided for @teclaParaBrisas.
  ///
  /// In pt, this message translates to:
  /// **'Ar ao para-brisas'**
  String get teclaParaBrisas;

  /// No description provided for @teclaFace.
  ///
  /// In pt, this message translates to:
  /// **'Ar à cara'**
  String get teclaFace;

  /// No description provided for @teclaPes.
  ///
  /// In pt, this message translates to:
  /// **'Ar aos pés'**
  String get teclaPes;

  /// No description provided for @teclaDesembTras.
  ///
  /// In pt, this message translates to:
  /// **'Desembaciador de trás'**
  String get teclaDesembTras;

  /// No description provided for @teclaEsqMais.
  ///
  /// In pt, this message translates to:
  /// **'Condutor +'**
  String get teclaEsqMais;

  /// No description provided for @teclaEsqMenos.
  ///
  /// In pt, this message translates to:
  /// **'Condutor −'**
  String get teclaEsqMenos;

  /// No description provided for @teclaVentMenos.
  ///
  /// In pt, this message translates to:
  /// **'Ventilação −'**
  String get teclaVentMenos;

  /// No description provided for @teclaAutoEsq.
  ///
  /// In pt, this message translates to:
  /// **'AUTO (condutor)'**
  String get teclaAutoEsq;

  /// No description provided for @teclaDirMais.
  ///
  /// In pt, this message translates to:
  /// **'Passageiro +'**
  String get teclaDirMais;

  /// No description provided for @teclaDirMenos.
  ///
  /// In pt, this message translates to:
  /// **'Passageiro −'**
  String get teclaDirMenos;

  /// No description provided for @teclaVentMais.
  ///
  /// In pt, this message translates to:
  /// **'Ventilação +'**
  String get teclaVentMais;

  /// No description provided for @teclaAutoDir.
  ///
  /// In pt, this message translates to:
  /// **'AUTO (passageiro)'**
  String get teclaAutoDir;

  /// No description provided for @erroSemBluetooth.
  ///
  /// In pt, this message translates to:
  /// **'Este telemóvel não tem Bluetooth.'**
  String get erroSemBluetooth;

  /// No description provided for @erroProcura.
  ///
  /// In pt, this message translates to:
  /// **'Não consegui procurar o carro: {detalhe}'**
  String erroProcura(String detalhe);

  /// No description provided for @erroAutorizacao.
  ///
  /// In pt, this message translates to:
  /// **'A app precisa da autorização \"Dispositivos próximos\" para encontrar o carro.'**
  String get erroAutorizacao;

  /// No description provided for @erroBluetoothDesligado.
  ///
  /// In pt, this message translates to:
  /// **'Liga o Bluetooth do telemóvel para encontrar o carro.'**
  String get erroBluetoothDesligado;

  /// No description provided for @erroNaoEsp32.
  ///
  /// In pt, this message translates to:
  /// **'Este dispositivo não é o ESP32 do Climatronic.'**
  String get erroNaoEsp32;

  /// No description provided for @outraConfiguracao.
  ///
  /// In pt, this message translates to:
  /// **'outra configuração'**
  String get outraConfiguracao;

  /// No description provided for @regLigadoAoCarro.
  ///
  /// In pt, this message translates to:
  /// **'Ligado ao carro'**
  String get regLigadoAoCarro;

  /// No description provided for @avisoNaoLigou.
  ///
  /// In pt, this message translates to:
  /// **'Não consegui ligar ao carro. Confirma que está destrancado e perto, e tenta outra vez.'**
  String get avisoNaoLigou;

  /// No description provided for @avisoLigacaoPerdida.
  ///
  /// In pt, this message translates to:
  /// **'Ligação perdida. O carro foi trancado ou está longe.'**
  String get avisoLigacaoPerdida;

  /// No description provided for @regTemporizadorSemLigacao.
  ///
  /// In pt, this message translates to:
  /// **'Temporizador do banco {lado, select, esq{do condutor} other{do passageiro}} cancelado: sem ligação'**
  String regTemporizadorSemLigacao(String lado);

  /// No description provided for @avisoBancosDeFora.
  ///
  /// In pt, this message translates to:
  /// **'Os bancos de \"{nome}\" ficam de fora: o ESP32 ainda não os comanda.'**
  String avisoBancosDeFora(String nome);

  /// No description provided for @avisoSemFirmware.
  ///
  /// In pt, this message translates to:
  /// **'O ESP32 ainda não tem esta função: precisa do firmware v11.'**
  String get avisoSemFirmware;

  /// No description provided for @regMotorConfig.
  ///
  /// In pt, this message translates to:
  /// **'Ao ligar o motor: {nome}, {s} s depois'**
  String regMotorConfig(String nome, int s);

  /// No description provided for @regMotorConfigOmissao.
  ///
  /// In pt, this message translates to:
  /// **'configuração'**
  String get regMotorConfigOmissao;

  /// No description provided for @regMotorNada.
  ///
  /// In pt, this message translates to:
  /// **'Ao ligar o motor: não fazer nada'**
  String get regMotorNada;

  /// No description provided for @regVaiAplicar.
  ///
  /// In pt, this message translates to:
  /// **'O carro vai aplicar {nome}'**
  String regVaiAplicar(String nome);

  /// No description provided for @regAcabouArranque.
  ///
  /// In pt, this message translates to:
  /// **'O carro acabou o arranque'**
  String get regAcabouArranque;

  /// No description provided for @regMudouNoPainel.
  ///
  /// In pt, this message translates to:
  /// **'{campo, select, esq{Condutor mudado} dir{Passageiro mudado} other{Ventilação mudada}} no painel: {de} → {para}'**
  String regMudouNoPainel(String campo, String de, String para);

  /// No description provided for @regClimaLigado.
  ///
  /// In pt, this message translates to:
  /// **'Climatronic ligado'**
  String get regClimaLigado;

  /// No description provided for @regClimaDesligado.
  ///
  /// In pt, this message translates to:
  /// **'Climatronic desligado'**
  String get regClimaDesligado;

  /// No description provided for @regLedNoPainel.
  ///
  /// In pt, this message translates to:
  /// **'{led} {aceso, select, sim{aceso} other{apagado}} no painel'**
  String regLedNoPainel(String led, String aceso);

  /// No description provided for @avisoPainelNaoMudou.
  ///
  /// In pt, this message translates to:
  /// **'O painel não mudou: {led}.'**
  String avisoPainelNaoMudou(String led);

  /// No description provided for @regComandoMexido.
  ///
  /// In pt, this message translates to:
  /// **'Comando do banco {lado, select, esq{do condutor} other{do passageiro}} mexido: manda o comando ({n})'**
  String regComandoMexido(String lado, int n);

  /// No description provided for @avisoTemporizadorComando.
  ///
  /// In pt, this message translates to:
  /// **'Temporizador do banco {lado, select, esq{do condutor} other{do passageiro}} cancelado: mexeram no comando.'**
  String avisoTemporizadorComando(String lado);

  /// No description provided for @avisoVisor.
  ///
  /// In pt, this message translates to:
  /// **'O visor não se lê bem. Fica o valor do painel.'**
  String get avisoVisor;

  /// No description provided for @regAlvo.
  ///
  /// In pt, this message translates to:
  /// **'{campo, select, esq{Condutor} dir{Passageiro} other{Ventilação}} {de} → {para}: {toques} {toques, plural, =1{toque} other{toques}}, {s} s'**
  String regAlvo(String campo, String de, String para, int toques, String s);

  /// No description provided for @avisoNaoChegou.
  ///
  /// In pt, this message translates to:
  /// **'O painel não chegou a {alvo}. Ficou em {real}.'**
  String avisoNaoChegou(String alvo, String real);

  /// No description provided for @avisoNaoLeuTecla.
  ///
  /// In pt, this message translates to:
  /// **'O painel não leu {tecla}. Tenta outra vez.'**
  String avisoNaoLeuTecla(String tecla);

  /// No description provided for @regTeclaMantida.
  ///
  /// In pt, this message translates to:
  /// **'{tecla} mantido'**
  String regTeclaMantida(String tecla);

  /// No description provided for @avisoNaoLeuMantida.
  ///
  /// In pt, this message translates to:
  /// **'O painel não leu {tecla}.'**
  String avisoNaoLeuMantida(String tecla);

  /// No description provided for @regLigar.
  ///
  /// In pt, this message translates to:
  /// **'Ligar'**
  String get regLigar;

  /// No description provided for @macroDesligar.
  ///
  /// In pt, this message translates to:
  /// **'Desligar'**
  String get macroDesligar;

  /// No description provided for @regIgualar.
  ///
  /// In pt, this message translates to:
  /// **'Igualar o passageiro ao condutor'**
  String get regIgualar;

  /// No description provided for @regBanco.
  ///
  /// In pt, this message translates to:
  /// **'Banco {lado, select, esq{do condutor} other{do passageiro}}: {estado}'**
  String regBanco(String lado, String estado);

  /// No description provided for @regTemporizadorFim.
  ///
  /// In pt, this message translates to:
  /// **'Temporizador do banco {lado, select, esq{do condutor} other{do passageiro}}: fim'**
  String regTemporizadorFim(String lado);

  /// No description provided for @regTemporizador.
  ///
  /// In pt, this message translates to:
  /// **'Temporizador do banco {lado, select, esq{do condutor} other{do passageiro}}: {m} min'**
  String regTemporizador(String lado, int m);

  /// No description provided for @avisoSemBancos.
  ///
  /// In pt, this message translates to:
  /// **'{nome}: este carro ainda não tem os bancos ligados à app.'**
  String avisoSemBancos(String nome);

  /// No description provided for @regAplicado.
  ///
  /// In pt, this message translates to:
  /// **'{nome} aplicado em {s} s'**
  String regAplicado(String nome, String s);

  /// No description provided for @avisoFaltou.
  ///
  /// In pt, this message translates to:
  /// **'{nome}: ficou por acertar {lista}.'**
  String avisoFaltou(String nome, String lista);

  /// No description provided for @faltaSemLeitura.
  ///
  /// In pt, this message translates to:
  /// **'{lado, select, esq{condutor} other{passageiro}} (sem leitura)'**
  String faltaSemLeitura(String lado);

  /// No description provided for @faltaTemp.
  ///
  /// In pt, this message translates to:
  /// **'{lado, select, esq{condutor} other{passageiro}} ({temp})'**
  String faltaTemp(String lado, String temp);

  /// No description provided for @faltaVentManual.
  ///
  /// In pt, this message translates to:
  /// **'ventilação manual'**
  String get faltaVentManual;

  /// No description provided for @faltaVent.
  ///
  /// In pt, this message translates to:
  /// **'ventilação ({v})'**
  String faltaVent(int v);

  /// No description provided for @faltaBanco.
  ///
  /// In pt, this message translates to:
  /// **'banco {lado, select, esq{do condutor} other{do passageiro}}'**
  String faltaBanco(String lado);

  /// No description provided for @avisoNaoConfirmou.
  ///
  /// In pt, this message translates to:
  /// **'O carro não confirmou a escolha. Vai outra vez na próxima ligação.'**
  String get avisoNaoConfirmou;

  /// No description provided for @definicoes.
  ///
  /// In pt, this message translates to:
  /// **'Definições'**
  String get definicoes;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['en', 'pt', 'ru'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'pt':
      return AppLocalizationsPt();
    case 'ru':
      return AppLocalizationsRu();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
