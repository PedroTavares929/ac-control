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

  /// No description provided for @navAutomacoes.
  ///
  /// In pt, this message translates to:
  /// **'Automações'**
  String get navAutomacoes;

  /// No description provided for @navMais.
  ///
  /// In pt, this message translates to:
  /// **'Mais'**
  String get navMais;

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

  /// No description provided for @arSaidaVidro.
  ///
  /// In pt, this message translates to:
  /// **'Vidro'**
  String get arSaidaVidro;

  /// No description provided for @arSaidaCara.
  ///
  /// In pt, this message translates to:
  /// **'Cara'**
  String get arSaidaCara;

  /// No description provided for @arSaidaPes.
  ///
  /// In pt, this message translates to:
  /// **'Pés'**
  String get arSaidaPes;

  /// No description provided for @arADica.
  ///
  /// In pt, this message translates to:
  /// **'toca numa zona'**
  String get arADica;

  /// No description provided for @arEtiquetaAuto.
  ///
  /// In pt, this message translates to:
  /// **'auto'**
  String get arEtiquetaAuto;

  /// No description provided for @arNotaDesembaciar.
  ///
  /// In pt, this message translates to:
  /// **'a desembaciar'**
  String get arNotaDesembaciar;

  /// No description provided for @arNotaAuto.
  ///
  /// In pt, this message translates to:
  /// **'escolhido pelo AUTO'**
  String get arNotaAuto;

  /// No description provided for @arCDica.
  ///
  /// In pt, this message translates to:
  /// **'toca no vidro, no tablier ou nos pés'**
  String get arCDica;

  /// No description provided for @arDDica.
  ///
  /// In pt, this message translates to:
  /// **'podes juntar várias'**
  String get arDDica;

  /// No description provided for @arUltimaSaida.
  ///
  /// In pt, this message translates to:
  /// **'Fica sempre uma saída aberta'**
  String get arUltimaSaida;

  /// No description provided for @arEntrada.
  ///
  /// In pt, this message translates to:
  /// **'Entrada de ar'**
  String get arEntrada;

  /// No description provided for @arEntradaFora.
  ///
  /// In pt, this message translates to:
  /// **'ar de fora'**
  String get arEntradaFora;

  /// No description provided for @arEntradaAuto.
  ///
  /// In pt, this message translates to:
  /// **'auto'**
  String get arEntradaAuto;

  /// No description provided for @arEntradaRecircular.
  ///
  /// In pt, this message translates to:
  /// **'recircular'**
  String get arEntradaRecircular;

  /// No description provided for @arAC.
  ///
  /// In pt, this message translates to:
  /// **'A/C'**
  String get arAC;

  /// No description provided for @arACLigado.
  ///
  /// In pt, this message translates to:
  /// **'ligado'**
  String get arACLigado;

  /// No description provided for @arACDesligado.
  ///
  /// In pt, this message translates to:
  /// **'desligado (ECON)'**
  String get arACDesligado;

  /// No description provided for @arDesembFrente.
  ///
  /// In pt, this message translates to:
  /// **'Frente'**
  String get arDesembFrente;

  /// No description provided for @arDesembFrenteNota.
  ///
  /// In pt, this message translates to:
  /// **'desembaciar'**
  String get arDesembFrenteNota;

  /// No description provided for @arDesembTras.
  ///
  /// In pt, this message translates to:
  /// **'Trás'**
  String get arDesembTras;

  /// No description provided for @arDesembTrasNota.
  ///
  /// In pt, this message translates to:
  /// **'óculo'**
  String get arDesembTrasNota;

  /// No description provided for @arBDica.
  ///
  /// In pt, this message translates to:
  /// **'toca numa faixa'**
  String get arBDica;

  /// No description provided for @arBAberta.
  ///
  /// In pt, this message translates to:
  /// **'aberto'**
  String get arBAberta;

  /// No description provided for @arBFechada.
  ///
  /// In pt, this message translates to:
  /// **'fechado'**
  String get arBFechada;

  /// No description provided for @arBAuto.
  ///
  /// In pt, this message translates to:
  /// **'aberto pelo AUTO'**
  String get arBAuto;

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

  /// No description provided for @autoNaoTem.
  ///
  /// In pt, this message translates to:
  /// **'O ESP32 ainda não tem as automações: precisa de firmware novo.'**
  String get autoNaoTem;

  /// No description provided for @autoNaoConfirmou.
  ///
  /// In pt, this message translates to:
  /// **'O carro não confirmou as automações. Vão outra vez na próxima ligação.'**
  String get autoNaoConfirmou;

  /// No description provided for @autoNaoConfirmouTemp.
  ///
  /// In pt, this message translates to:
  /// **'O carro não confirmou o favorito frio ou quente. Vai outra vez na próxima ligação.'**
  String get autoNaoConfirmouTemp;

  /// No description provided for @regAutomacoes.
  ///
  /// In pt, this message translates to:
  /// **'Automações: {n, plural, =0{todas desligadas} =1{1 ligada} other{{n} ligadas}}'**
  String regAutomacoes(int n);

  /// No description provided for @regAutoFrio.
  ///
  /// In pt, this message translates to:
  /// **'Favorito frio: {nome}'**
  String regAutoFrio(String nome);

  /// No description provided for @regAutoQuente.
  ///
  /// In pt, this message translates to:
  /// **'Favorito quente: {nome}'**
  String regAutoQuente(String nome);

  /// No description provided for @regACorrerComecou.
  ///
  /// In pt, this message translates to:
  /// **'O carro começou: {nome}'**
  String regACorrerComecou(String nome);

  /// No description provided for @regACorrerAcabou.
  ///
  /// In pt, this message translates to:
  /// **'O carro acabou: {nome}'**
  String regACorrerAcabou(String nome);

  /// No description provided for @aCorrerNomeArranque.
  ///
  /// In pt, this message translates to:
  /// **'arranque'**
  String get aCorrerNomeArranque;

  /// No description provided for @aCorrerNomeAquecimento.
  ///
  /// In pt, this message translates to:
  /// **'aquecimento à espera do motor'**
  String get aCorrerNomeAquecimento;

  /// No description provided for @aCorrerNomeDesemb.
  ///
  /// In pt, this message translates to:
  /// **'desembaciador automático'**
  String get aCorrerNomeDesemb;

  /// No description provided for @aCorrerNomeCompressor.
  ///
  /// In pt, this message translates to:
  /// **'compressor pausado'**
  String get aCorrerNomeCompressor;

  /// No description provided for @aCorrerNomeArejar.
  ///
  /// In pt, this message translates to:
  /// **'arejar'**
  String get aCorrerNomeArejar;

  /// No description provided for @aCorrerAquecimento.
  ///
  /// In pt, this message translates to:
  /// **'O carro está a aquecer à espera do motor. Mexer num botão pára.'**
  String get aCorrerAquecimento;

  /// No description provided for @aCorrerDesemb.
  ///
  /// In pt, this message translates to:
  /// **'O carro está a desembaciar o vidro de trás. Mexer num botão pára.'**
  String get aCorrerDesemb;

  /// No description provided for @aCorrerCompressor.
  ///
  /// In pt, this message translates to:
  /// **'O carro está a poupar o compressor (porta ou vidro aberto). Mexer num botão pára.'**
  String get aCorrerCompressor;

  /// No description provided for @avisoAbreVidros.
  ///
  /// In pt, this message translates to:
  /// **'Abre os vidros um minuto para sair o ar quente.'**
  String get avisoAbreVidros;

  /// No description provided for @carroLaFora.
  ///
  /// In pt, this message translates to:
  /// **'lá fora'**
  String get carroLaFora;

  /// No description provided for @carroDentro.
  ///
  /// In pt, this message translates to:
  /// **'dentro'**
  String get carroDentro;

  /// No description provided for @carroAgua.
  ///
  /// In pt, this message translates to:
  /// **'água'**
  String get carroAgua;

  /// No description provided for @bancoDoCarro.
  ///
  /// In pt, this message translates to:
  /// **'Banco aquecido, nível que vem do carro: {nivel}'**
  String bancoDoCarro(String nivel);

  /// No description provided for @bancoDoCarroCurto.
  ///
  /// In pt, this message translates to:
  /// **'no carro'**
  String get bancoDoCarroCurto;

  /// No description provided for @menuEstatisticas.
  ///
  /// In pt, this message translates to:
  /// **'Estatísticas'**
  String get menuEstatisticas;

  /// No description provided for @autoTitulo.
  ///
  /// In pt, this message translates to:
  /// **'Automações'**
  String get autoTitulo;

  /// No description provided for @autoIntro.
  ///
  /// In pt, this message translates to:
  /// **'O carro faz isto sozinho, mesmo sem o telemóvel, com os sinais da rede CAN. Sem CAN, não faz nada. Mexer num botão ou na app pára tudo até voltares a ligar o motor.'**
  String get autoIntro;

  /// No description provided for @autoGuardadas.
  ///
  /// In pt, this message translates to:
  /// **'Guardadas no carro.'**
  String get autoGuardadas;

  /// No description provided for @autoPorEnviar.
  ///
  /// In pt, this message translates to:
  /// **'Vão para o carro na próxima vez que a app ligar.'**
  String get autoPorEnviar;

  /// No description provided for @autoSemLigacao.
  ///
  /// In pt, this message translates to:
  /// **'Liga ao carro para ver o que ele tem guardado.'**
  String get autoSemLigacao;

  /// No description provided for @autoSemFirmware.
  ///
  /// In pt, this message translates to:
  /// **'O ESP32 precisa do firmware v12 para as automações.'**
  String get autoSemFirmware;

  /// No description provided for @autoSeccaoAoLigar.
  ///
  /// In pt, this message translates to:
  /// **'Ao ligar o motor, por esta ordem'**
  String get autoSeccaoAoLigar;

  /// No description provided for @autoSeccaoSempre.
  ///
  /// In pt, this message translates to:
  /// **'Com o motor a trabalhar'**
  String get autoSeccaoSempre;

  /// No description provided for @autoNomeArejar.
  ///
  /// In pt, this message translates to:
  /// **'Arejar o carro quente'**
  String get autoNomeArejar;

  /// No description provided for @autoNomeFavoritoTemp.
  ///
  /// In pt, this message translates to:
  /// **'Favorito pela temperatura'**
  String get autoNomeFavoritoTemp;

  /// No description provided for @autoNomeAquecimento.
  ///
  /// In pt, this message translates to:
  /// **'Aquecimento à espera do motor'**
  String get autoNomeAquecimento;

  /// No description provided for @autoNomeDesemb.
  ///
  /// In pt, this message translates to:
  /// **'Desembaciador automático'**
  String get autoNomeDesemb;

  /// No description provided for @autoNomeCompressor.
  ///
  /// In pt, this message translates to:
  /// **'Porta ou vidro aberto'**
  String get autoNomeCompressor;

  /// No description provided for @autoFraseArejar.
  ///
  /// In pt, this message translates to:
  /// **'Ao ligar o motor com mais de {t} °C dentro, põe a ventilação no 12, sem recirculação e com o compressor, até 90 s ou até andares com os vidros fechados. Depois segue o arranque.'**
  String autoFraseArejar(String t);

  /// No description provided for @autoFraseFavoritoTemp.
  ///
  /// In pt, this message translates to:
  /// **'Ao ligar o motor, com menos de {frio} °C dentro usa o favorito frio, com mais de {quente} °C o quente, e entre os dois o de «Quando ligas o motor».'**
  String autoFraseFavoritoTemp(String frio, String quente);

  /// No description provided for @autoFraseAquecimento.
  ///
  /// In pt, this message translates to:
  /// **'Com o motor frio (água abaixo de {agua} °C) e menos de 15 °C lá fora, põe a ventilação no 2 e o ar aos pés. Quando a água chega aos {agua} °C, carrega no AUTO. Desiste aos 20 min.'**
  String autoFraseAquecimento(String agua);

  /// No description provided for @autoFraseDesemb.
  ///
  /// In pt, this message translates to:
  /// **'Com menos de {t} °C lá fora, liga o desembaciador de trás ao ligar o motor e desliga-o {min} min depois.'**
  String autoFraseDesemb(String t, String min);

  /// No description provided for @autoFraseCompressor.
  ///
  /// In pt, this message translates to:
  /// **'Com uma porta ou um vidro aberto mais de {s} s, carrega no ECON. Volta a ligar o compressor 5 s depois de fechares tudo.'**
  String autoFraseCompressor(String s);

  /// No description provided for @autoZonaFrio.
  ///
  /// In pt, this message translates to:
  /// **'frio'**
  String get autoZonaFrio;

  /// No description provided for @autoZonaNormal.
  ///
  /// In pt, this message translates to:
  /// **'normal'**
  String get autoZonaNormal;

  /// No description provided for @autoZonaQuente.
  ///
  /// In pt, this message translates to:
  /// **'quente'**
  String get autoZonaQuente;

  /// No description provided for @autoValArejar.
  ///
  /// In pt, this message translates to:
  /// **'Dentro acima de'**
  String get autoValArejar;

  /// No description provided for @autoValFrio.
  ///
  /// In pt, this message translates to:
  /// **'Frio abaixo de'**
  String get autoValFrio;

  /// No description provided for @autoValQuente.
  ///
  /// In pt, this message translates to:
  /// **'Quente acima de'**
  String get autoValQuente;

  /// No description provided for @autoValAgua.
  ///
  /// In pt, this message translates to:
  /// **'Água liberta aos'**
  String get autoValAgua;

  /// No description provided for @autoValDesembAbaixo.
  ///
  /// In pt, this message translates to:
  /// **'Lá fora abaixo de'**
  String get autoValDesembAbaixo;

  /// No description provided for @autoValDesembMin.
  ///
  /// In pt, this message translates to:
  /// **'Desligar ao fim de'**
  String get autoValDesembMin;

  /// No description provided for @autoValPortaSeg.
  ///
  /// In pt, this message translates to:
  /// **'Aberta durante'**
  String get autoValPortaSeg;

  /// No description provided for @unidadeMin.
  ///
  /// In pt, this message translates to:
  /// **'min'**
  String get unidadeMin;

  /// No description provided for @unidadeSeg.
  ///
  /// In pt, this message translates to:
  /// **'s'**
  String get unidadeSeg;

  /// No description provided for @autoBaixar.
  ///
  /// In pt, this message translates to:
  /// **'Baixar: {nome}'**
  String autoBaixar(String nome);

  /// No description provided for @autoSubir.
  ///
  /// In pt, this message translates to:
  /// **'Subir: {nome}'**
  String autoSubir(String nome);

  /// No description provided for @autoFavFrio.
  ///
  /// In pt, this message translates to:
  /// **'Favorito frio'**
  String get autoFavFrio;

  /// No description provided for @autoFavQuente.
  ///
  /// In pt, this message translates to:
  /// **'Favorito quente'**
  String get autoFavQuente;

  /// No description provided for @autoEntreOsDois.
  ///
  /// In pt, this message translates to:
  /// **'Entre os dois: {nome} (em Favoritos).'**
  String autoEntreOsDois(String nome);

  /// No description provided for @autoNada.
  ///
  /// In pt, this message translates to:
  /// **'não fazer nada'**
  String get autoNada;

  /// No description provided for @estTitulo.
  ///
  /// In pt, this message translates to:
  /// **'Estatísticas'**
  String get estTitulo;

  /// No description provided for @estIntro.
  ///
  /// In pt, this message translates to:
  /// **'Cada viagem é o tempo em que a app esteve ligada ao carro. Fica só neste telemóvel: as últimas 300 viagens, no máximo de 12 meses.'**
  String get estIntro;

  /// No description provided for @estSemViagens.
  ///
  /// In pt, this message translates to:
  /// **'Ainda não há viagens. Contam a partir de 2 minutos com a app ligada ao carro.'**
  String get estSemViagens;

  /// No description provided for @estViagens.
  ///
  /// In pt, this message translates to:
  /// **'{n, plural, =1{viagem} other{viagens}}'**
  String estViagens(int n);

  /// No description provided for @estTempoTotal.
  ///
  /// In pt, this message translates to:
  /// **'ao volante'**
  String get estTempoTotal;

  /// No description provided for @estCompressor.
  ///
  /// In pt, this message translates to:
  /// **'com o compressor'**
  String get estCompressor;

  /// No description provided for @estRecirculacao.
  ///
  /// In pt, this message translates to:
  /// **'com recirculação'**
  String get estRecirculacao;

  /// No description provided for @estPorFaixa.
  ///
  /// In pt, this message translates to:
  /// **'Pela temperatura lá fora'**
  String get estPorFaixa;

  /// No description provided for @estUltimas.
  ///
  /// In pt, this message translates to:
  /// **'Últimas viagens'**
  String get estUltimas;

  /// No description provided for @estApagar.
  ///
  /// In pt, this message translates to:
  /// **'Apagar as estatísticas'**
  String get estApagar;

  /// No description provided for @estApagarPergunta.
  ///
  /// In pt, this message translates to:
  /// **'Apagar todas as viagens deste carro?'**
  String get estApagarPergunta;

  /// No description provided for @estApagarSim.
  ///
  /// In pt, this message translates to:
  /// **'Apagar'**
  String get estApagarSim;

  /// No description provided for @estCancelar.
  ///
  /// In pt, this message translates to:
  /// **'Cancelar'**
  String get estCancelar;

  /// No description provided for @estFaixaAbaixo.
  ///
  /// In pt, this message translates to:
  /// **'abaixo de {ate} °C'**
  String estFaixaAbaixo(String ate);

  /// No description provided for @estFaixaAcima.
  ///
  /// In pt, this message translates to:
  /// **'{de} °C ou mais'**
  String estFaixaAcima(String de);

  /// No description provided for @estFaixaEntre.
  ///
  /// In pt, this message translates to:
  /// **'{de} a {ate} °C'**
  String estFaixaEntre(String de, String ate);

  /// No description provided for @estNViagens.
  ///
  /// In pt, this message translates to:
  /// **'{n, plural, =1{1 viagem} other{{n} viagens}}'**
  String estNViagens(int n);

  /// No description provided for @estAquecer.
  ///
  /// In pt, this message translates to:
  /// **'{m} min a aquecer'**
  String estAquecer(String m);

  /// No description provided for @estMotorQuente.
  ///
  /// In pt, this message translates to:
  /// **'motor já quente'**
  String get estMotorQuente;

  /// No description provided for @estDentro.
  ///
  /// In pt, this message translates to:
  /// **'dentro {de} → {ate}'**
  String estDentro(String de, String ate);

  /// No description provided for @estCompressorDe.
  ///
  /// In pt, this message translates to:
  /// **'{p} compressor'**
  String estCompressorDe(String p);

  /// No description provided for @estPercent.
  ///
  /// In pt, this message translates to:
  /// **'{p} %'**
  String estPercent(String p);

  /// No description provided for @estMinutos.
  ///
  /// In pt, this message translates to:
  /// **'{m} min'**
  String estMinutos(String m);

  /// No description provided for @estHoras.
  ///
  /// In pt, this message translates to:
  /// **'{h} h {m}'**
  String estHoras(String h, String m);

  /// No description provided for @simExterior.
  ///
  /// In pt, this message translates to:
  /// **'Lá fora: {t} °C'**
  String simExterior(String t);

  /// No description provided for @simInterior.
  ///
  /// In pt, this message translates to:
  /// **'Dentro: {t} °C'**
  String simInterior(String t);

  /// No description provided for @simAgua.
  ///
  /// In pt, this message translates to:
  /// **'Água do motor: {t} °C'**
  String simAgua(String t);

  /// No description provided for @simPorta.
  ///
  /// In pt, this message translates to:
  /// **'Porta aberta'**
  String get simPorta;

  /// No description provided for @simVidro.
  ///
  /// In pt, this message translates to:
  /// **'Vidro aberto'**
  String get simVidro;

  /// No description provided for @simAndar.
  ///
  /// In pt, this message translates to:
  /// **'A andar a 50 km/h'**
  String get simAndar;

  /// No description provided for @simBancosEsp.
  ///
  /// In pt, this message translates to:
  /// **'ESP32 com os bancos'**
  String get simBancosEsp;

  /// No description provided for @simViagens.
  ///
  /// In pt, this message translates to:
  /// **'Inventar 40 viagens (estatísticas)'**
  String get simViagens;

  /// No description provided for @simSinais.
  ///
  /// In pt, this message translates to:
  /// **'Sinais do carro (CAN)'**
  String get simSinais;

  /// No description provided for @maisEstatisticasNota.
  ///
  /// In pt, this message translates to:
  /// **'As tuas viagens, o compressor e a recirculação.'**
  String get maisEstatisticasNota;

  /// No description provided for @maisRegistoNota.
  ///
  /// In pt, this message translates to:
  /// **'O que a app pediu e o que o painel fez.'**
  String get maisRegistoNota;

  /// No description provided for @maisCarro.
  ///
  /// In pt, this message translates to:
  /// **'Carro'**
  String get maisCarro;

  /// No description provided for @maisSimuladorNota.
  ///
  /// In pt, this message translates to:
  /// **'Finge o que acontece no carro.'**
  String get maisSimuladorNota;

  /// No description provided for @maisSobre.
  ///
  /// In pt, this message translates to:
  /// **'Sobre'**
  String get maisSobre;

  /// No description provided for @carroMudarNota.
  ///
  /// In pt, this message translates to:
  /// **'A app esquece este carro e volta a procurar.'**
  String get carroMudarNota;

  /// No description provided for @sobreVersao.
  ///
  /// In pt, this message translates to:
  /// **'Versão {versao}'**
  String sobreVersao(String versao);

  /// No description provided for @sobreFrase.
  ///
  /// In pt, this message translates to:
  /// **'Comanda o Climatronic do Audi A4 a partir do telemóvel, através de um ESP32 no carro.'**
  String get sobreFrase;

  /// No description provided for @sobreFontesTitulo.
  ///
  /// In pt, this message translates to:
  /// **'Fontes'**
  String get sobreFontesTitulo;

  /// No description provided for @sobreFontes.
  ///
  /// In pt, this message translates to:
  /// **'Archivo e Golos Text, com a licença SIL Open Font License 1.1.'**
  String get sobreFontes;

  /// No description provided for @portasTitulo.
  ///
  /// In pt, this message translates to:
  /// **'Portas'**
  String get portasTitulo;

  /// No description provided for @portasTrancar.
  ///
  /// In pt, this message translates to:
  /// **'Trancar'**
  String get portasTrancar;

  /// No description provided for @portasDestrancar.
  ///
  /// In pt, this message translates to:
  /// **'Destrancar'**
  String get portasDestrancar;

  /// No description provided for @portasConfirmarTrancar.
  ///
  /// In pt, this message translates to:
  /// **'Trancar as portas?'**
  String get portasConfirmarTrancar;

  /// No description provided for @portasConfirmarDestrancar.
  ///
  /// In pt, this message translates to:
  /// **'Destrancar as portas?'**
  String get portasConfirmarDestrancar;

  /// No description provided for @portasCancelar.
  ///
  /// In pt, this message translates to:
  /// **'Cancelar'**
  String get portasCancelar;

  /// No description provided for @portasTrancadas.
  ///
  /// In pt, this message translates to:
  /// **'Portas trancadas.'**
  String get portasTrancadas;

  /// No description provided for @portasDestrancadas.
  ///
  /// In pt, this message translates to:
  /// **'Portas destrancadas.'**
  String get portasDestrancadas;

  /// No description provided for @portasFalhou.
  ///
  /// In pt, this message translates to:
  /// **'Não deu: a ordem não chegou ao ESP32.'**
  String get portasFalhou;

  /// No description provided for @portasNota.
  ///
  /// In pt, this message translates to:
  /// **'Trancar pela app arma o alarme. Destrancar pela app não o desarma: com o alarme armado, abrir uma porta dispara-o. Com o carro trancado o ESP32 não tem energia, por isso só funciona com o carro aberto.'**
  String get portasNota;

  /// No description provided for @portasPermitir.
  ///
  /// In pt, this message translates to:
  /// **'Permitir trancar e destrancar pela app'**
  String get portasPermitir;

  /// No description provided for @portasDesligado.
  ///
  /// In pt, this message translates to:
  /// **'Para trancar ou destrancar daqui, liga primeiro «Permitir trancar e destrancar pela app». Fica guardado no carro.'**
  String get portasDesligado;

  /// No description provided for @portasSemConfirmacao.
  ///
  /// In pt, this message translates to:
  /// **'A ordem foi enviada, mas o carro não confirmou o estado das portas.'**
  String get portasSemConfirmacao;

  /// No description provided for @regPortasTrancar.
  ///
  /// In pt, this message translates to:
  /// **'Trancar as portas'**
  String get regPortasTrancar;

  /// No description provided for @regPortasDestrancar.
  ///
  /// In pt, this message translates to:
  /// **'Destrancar as portas'**
  String get regPortasDestrancar;

  /// No description provided for @simPortasTrancadas.
  ///
  /// In pt, this message translates to:
  /// **'Portas trancadas pela app (alarme armado).'**
  String get simPortasTrancadas;

  /// No description provided for @simPortasDestrancadas.
  ///
  /// In pt, this message translates to:
  /// **'Portas destrancadas.'**
  String get simPortasDestrancadas;

  /// No description provided for @aparenciaTitulo.
  ///
  /// In pt, this message translates to:
  /// **'Aparência'**
  String get aparenciaTitulo;

  /// No description provided for @aparenciaNota.
  ///
  /// In pt, this message translates to:
  /// **'Para onde vai o ar: {modo}'**
  String aparenciaNota(String modo);

  /// No description provided for @aparenciaSeccaoAr.
  ///
  /// In pt, this message translates to:
  /// **'Para onde vai o ar'**
  String get aparenciaSeccaoAr;

  /// No description provided for @aparenciaSeccaoArNota.
  ///
  /// In pt, this message translates to:
  /// **'Só muda o desenho de cima; a entrada de ar, o A/C e o desembaciar ficam iguais.'**
  String get aparenciaSeccaoArNota;

  /// No description provided for @aparenciaModoCorte.
  ///
  /// In pt, this message translates to:
  /// **'Corte lateral'**
  String get aparenciaModoCorte;

  /// No description provided for @aparenciaModoCorteNota.
  ///
  /// In pt, this message translates to:
  /// **'O habitáculo visto de lado, com o ar a correr até ao vidro, à cara e aos pés.'**
  String get aparenciaModoCorteNota;

  /// No description provided for @aparenciaModoCorrentes.
  ///
  /// In pt, this message translates to:
  /// **'Três correntes'**
  String get aparenciaModoCorrentes;

  /// No description provided for @aparenciaModoCorrentesNota.
  ///
  /// In pt, this message translates to:
  /// **'Três faixas largas, de cima para baixo: vidro, cara, pés.'**
  String get aparenciaModoCorrentesNota;

  /// No description provided for @aparenciaModoCondutor.
  ///
  /// In pt, this message translates to:
  /// **'Do lugar do condutor'**
  String get aparenciaModoCondutor;

  /// No description provided for @aparenciaModoCondutorNota.
  ///
  /// In pt, this message translates to:
  /// **'O tablier visto do banco, com o ar a soprar na tua direção.'**
  String get aparenciaModoCondutorNota;

  /// No description provided for @aparenciaModoArrumado.
  ///
  /// In pt, this message translates to:
  /// **'Arrumado'**
  String get aparenciaModoArrumado;

  /// No description provided for @aparenciaModoArrumadoNota.
  ///
  /// In pt, this message translates to:
  /// **'Uma só barra de três partes. Compacto, pouca ilustração.'**
  String get aparenciaModoArrumadoNota;

  /// No description provided for @aparenciaEscolhido.
  ///
  /// In pt, this message translates to:
  /// **'Escolhido'**
  String get aparenciaEscolhido;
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
