// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Portuguese (`pt`).
class AppLocalizationsPt extends AppLocalizations {
  AppLocalizationsPt([String locale = 'pt']) : super(locale);

  @override
  String get decimal => ',';

  @override
  String get navClima => 'Clima';

  @override
  String get navFavoritos => 'Favoritos';

  @override
  String get navAutomacoes => 'Automações';

  @override
  String get navMais => 'Mais';

  @override
  String get carro => 'Climatronic A4';

  @override
  String get carroSimulado => 'Climatronic A4 (simulado)';

  @override
  String get estadoLigado => 'ligado';

  @override
  String get estadoLigadoRepouso => 'ligado, painel a dormir';

  @override
  String get estadoALigar => 'a ligar…';

  @override
  String get estadoAProcurar => 'a procurar…';

  @override
  String get estadoTrancado => 'carro trancado';

  @override
  String get estadoSemCarro => 'sem carro';

  @override
  String get menuSimulador => 'Simulador';

  @override
  String get menuMudarCarro => 'Mudar de carro';

  @override
  String get menuIdioma => 'Idioma';

  @override
  String get idiomaAutomatico => 'Automático';

  @override
  String get idiomaAutomaticoNota => 'A língua do telemóvel';

  @override
  String sinal(String nivel) {
    String _temp0 = intl.Intl.selectLogic(nivel, {
      'fraco': 'fraco',
      'medio': 'médio',
      'other': 'bom',
    });
    return 'Sinal $_temp0';
  }

  @override
  String get avisoTrancado =>
      'Sem ligação ao carro. Quando o destrancares, a app liga-se sozinha.';

  @override
  String avisoArranque(String nome) {
    return 'O carro está a aplicar «$nome». Mexer num botão cancela.';
  }

  @override
  String get arranqueOmissao => 'a configuração ao ligar o motor';

  @override
  String progressoToques(int feitos, int total) {
    String _temp0 = intl.Intl.pluralLogic(
      total,
      locale: localeName,
      other: 'toques',
      one: 'toque',
    );
    return '$feitos de $total $_temp0';
  }

  @override
  String get atalhosFavoritos => 'Atalhos e favoritos';

  @override
  String get calorMaximo => 'Calor máximo';

  @override
  String get calorMaximoResumo => 'HI dos dois lados';

  @override
  String get frioMaximo => 'Frio máximo';

  @override
  String get frioMaximoResumo => 'LO dos dois lados';

  @override
  String get guardarAtual => 'Guardar o atual';

  @override
  String get guardarAtualResumo => 'como novo favorito';

  @override
  String get ligarClimatronic => 'Ligar o Climatronic';

  @override
  String get desligarClimatronic => 'Desligar o Climatronic';

  @override
  String get ligarTitulo => 'Climatronic';

  @override
  String get ligarIntroEspera =>
      'À procura do Climatronic A4. Destranca o carro para o ESP32 ligar.';

  @override
  String get ligarIntro =>
      'Escolhe o carro. O simulado serve para experimentar sem o carro; o verdadeiro aparece com o carro destrancado.';

  @override
  String get ligarNaoEncontrei =>
      'Não encontrei o carro. Destranca-o, fica perto e procura outra vez.';

  @override
  String get ligarAProcurarCarro => 'A procurar o carro…';

  @override
  String get ligarALigar => 'A ligar…';

  @override
  String get ligarProcurarOutraVez => 'Procurar outra vez';

  @override
  String get ligarAProcurar => 'A procurar…';

  @override
  String get ligarEsquecer => 'Esquecer o carro';

  @override
  String get ligarSimulado => 'simulado';

  @override
  String get ligarEsp32 => 'ESP32 do painel';

  @override
  String get ligarBotao => 'Ligar';

  @override
  String get registoTitulo => 'Registo';

  @override
  String get registoIntro =>
      'O que pediste à app e o que mudou no painel. Útil para afinar o ESP32 verdadeiro.';

  @override
  String get registoVazio => 'Ainda não há nada. Mexe num botão.';

  @override
  String get registoApp => 'app';

  @override
  String get registoPainel => 'painel';

  @override
  String get registoAviso => 'aviso';

  @override
  String get registoLigacao => 'ligação';

  @override
  String get favoritosTitulo => 'Favoritos';

  @override
  String get favoritosIntro =>
      'Um toque deixa o painel como guardaste. Só mexe no que o favorito tem marcado.';

  @override
  String get guardarEstadoAtual => 'Guardar o estado atual';

  @override
  String get aplicar => 'Aplicar';

  @override
  String get aoLigarMotorEtiqueta => 'ao ligar o motor';

  @override
  String get motorTitulo => 'Quando ligas o motor';

  @override
  String get motorIntro =>
      'O próprio carro aplica isto sozinho, mesmo sem o telemóvel, uns segundos depois de o motor arrancar. Sabe que o motor arrancou pela rede CAN; sem ela, não faz nada. Mexer num botão cancela.';

  @override
  String get motorNada => 'Não fazer nada';

  @override
  String get motorOutra => 'Outra configuração (guardada no carro)';

  @override
  String get motorEsperar => 'Esperar depois de o motor arrancar';

  @override
  String segundos(int s) {
    return '$s s';
  }

  @override
  String get motorSemFirmware =>
      'O ESP32 ligado ainda não tem esta função: precisa do firmware v11.';

  @override
  String get motorPorEnviar =>
      'Vai para o carro na próxima vez que a app ligar.';

  @override
  String get motorGuardado => 'Guardado no carro.';

  @override
  String get motorLigaParaVer =>
      'Liga ao carro para ver o que ele tem guardado.';

  @override
  String get editorNovo => 'Novo favorito';

  @override
  String get editorEditar => 'Editar favorito';

  @override
  String get editorNome => 'Nome';

  @override
  String get editorNomeExemplo => 'Por exemplo: Ida para o trabalho';

  @override
  String get editorOQueGuardar => 'O que guardar';

  @override
  String get editorTemperaturas => 'Temperaturas';

  @override
  String get editorVentilacao => 'Ventilação';

  @override
  String get editorLuzes => 'Ar, recirculação e desembaciadores';

  @override
  String get editorBancos => 'Bancos';

  @override
  String get editorTrocar => 'Trocar pelos valores de agora';

  @override
  String get editorApagar => 'Apagar';

  @override
  String get editorGuardar => 'Guardar';

  @override
  String get editorFicaComoEstiver => 'fica como estiver';

  @override
  String get editorComoEstaoAgora => 'como estão agora';

  @override
  String get editorComoEstaAgora => 'como está agora';

  @override
  String editorTemps(String esq, String dir) {
    return '$esq° e $dir°';
  }

  @override
  String editorNivel(int n) {
    return 'nível $n';
  }

  @override
  String get editorTudoApagado => 'tudo apagado';

  @override
  String editorBancosValor(String esq, String dir) {
    return '$esq e $dir';
  }

  @override
  String bancoTitulo(String lado) {
    String _temp0 = intl.Intl.selectLogic(lado, {
      'esq': 'condutor',
      'other': 'passageiro',
    });
    return 'Banco do $_temp0';
  }

  @override
  String get bancoMandaComando =>
      'Agora manda o comando do banco. Escolher aqui passa a mandar a app, até alguém rodar o comando.';

  @override
  String get bancoMandaApp =>
      'Manda a app. Rodar o comando no carro devolve-lhe o controlo.';

  @override
  String get bancoDesligarSozinho => 'Desligar sozinho';

  @override
  String get bancoNunca => 'Nunca';

  @override
  String minutos(int m) {
    return '$m min';
  }

  @override
  String bancoDesligaAs(String hora) {
    return 'Desliga às $hora. Só conta com a app ligada ao carro.';
  }

  @override
  String get bancoDesligado => 'Desligado';

  @override
  String bancoNivel(int n) {
    return 'Nível $n';
  }

  @override
  String get bancoOff => 'Off';

  @override
  String get bancoOffCurto => 'off';

  @override
  String bancoAquecido(String lado, String estado) {
    String _temp0 = intl.Intl.selectLogic(lado, {
      'esq': 'do condutor',
      'other': 'do passageiro',
    });
    return 'Banco aquecido $_temp0, $estado';
  }

  @override
  String get desligadoMinusculo => 'desligado';

  @override
  String nivelMinusculo(int n) {
    return 'nível $n';
  }

  @override
  String get simTitulo => 'Simulador';

  @override
  String get simIntro =>
      'Finge o que acontece no carro. Desaparece quando a app falar com o ESP32 verdadeiro.';

  @override
  String get simCarro => 'Carro';

  @override
  String get simDestrancar => 'Destrancar o carro';

  @override
  String get simTrancar => 'Trancar o carro';

  @override
  String get simPassarC => 'Passar a °C';

  @override
  String get simPassarF => 'Passar a °F';

  @override
  String get simLigarMotor => 'Ligar o motor';

  @override
  String get simDesligarMotor => 'Desligar o motor';

  @override
  String simFalhas(int p) {
    return 'Toques que o painel não lê: $p %';
  }

  @override
  String get simBotaoMao => 'Carregar num botão do painel, à mão';

  @override
  String simComandoBanco(String lado) {
    String _temp0 = intl.Intl.selectLogic(lado, {
      'esq': 'do condutor',
      'other': 'do passageiro',
    });
    return 'Rodar o comando do banco $_temp0';
  }

  @override
  String get condutor => 'Condutor';

  @override
  String get passageiro => 'Passageiro';

  @override
  String igualar(String temp) {
    return 'Igualar o passageiro ao condutor ($temp)';
  }

  @override
  String painelEm(String temp) {
    return 'painel em $temp';
  }

  @override
  String get desligadoCabine => 'desligado';

  @override
  String get baixar => 'Baixar';

  @override
  String get subir => 'Subir';

  @override
  String get arTudoVidro => 'tudo para o vidro';

  @override
  String get arAutoEscolhe => 'o AUTO escolhe';

  @override
  String get arTitulo => 'Para onde vai o ar';

  @override
  String get arSaidaVidro => 'Vidro';

  @override
  String get arSaidaCara => 'Cara';

  @override
  String get arSaidaPes => 'Pés';

  @override
  String get arADica => 'toca numa zona';

  @override
  String get arEtiquetaAuto => 'auto';

  @override
  String get arNotaDesembaciar => 'a desembaciar';

  @override
  String get arNotaAuto => 'escolhido pelo AUTO';

  @override
  String get arCDica => 'toca no vidro, no tablier ou nos pés';

  @override
  String get arDDica => 'podes juntar várias';

  @override
  String get arUltimaSaida => 'Fica sempre uma saída aberta';

  @override
  String get arEntrada => 'Entrada de ar';

  @override
  String get arEntradaFora => 'ar de fora';

  @override
  String get arEntradaAuto => 'auto';

  @override
  String get arEntradaRecircular => 'recircular';

  @override
  String get arAC => 'A/C';

  @override
  String get arACLigado => 'ligado';

  @override
  String get arACDesligado => 'desligado (ECON)';

  @override
  String get arDesembFrente => 'Frente';

  @override
  String get arDesembFrenteNota => 'desembaciar';

  @override
  String get arDesembTras => 'Trás';

  @override
  String get arDesembTrasNota => 'óculo';

  @override
  String get arBDica => 'toca numa faixa';

  @override
  String get arBAberta => 'aberto';

  @override
  String get arBFechada => 'fechado';

  @override
  String get arBAuto => 'aberto pelo AUTO';

  @override
  String get botaoParaBrisas => 'Para-brisas';

  @override
  String get botaoCara => 'Cara';

  @override
  String get botaoPes => 'Pés';

  @override
  String get botaoRecirc => 'Recirculação';

  @override
  String get botaoRecircAuto => 'Recirc. auto';

  @override
  String get botaoDesembFrente => 'Desembaciar frente';

  @override
  String get botaoDesembTras => 'Desembaciar trás';

  @override
  String get ventTitulo => 'Ventilação';

  @override
  String get ventDesligada => 'desligada';

  @override
  String ventAuto(int v) {
    return 'automática, $v';
  }

  @override
  String ventDe12(int v) {
    return '$v de 12';
  }

  @override
  String get ventMenos => 'Menos ventilação';

  @override
  String get ventMais => 'Mais ventilação';

  @override
  String ventNivel(int n) {
    return 'Ventilação $n de 12';
  }

  @override
  String get autoCarregado =>
      'AUTO carregado. Ao fim de 3 s os dois lados ficam iguais.';

  @override
  String resumoVent(int n) {
    return 'vent. $n';
  }

  @override
  String resumoBancos(int n) {
    return 'bancos $n';
  }

  @override
  String get ledDesembTras => 'desemb. trás';

  @override
  String get ledPes => 'pés';

  @override
  String get ledFace => 'cara';

  @override
  String get ledParaBrisas => 'para-brisas';

  @override
  String get ledDesembFrente => 'desemb. frente';

  @override
  String get ledRecircAuto => 'recirc. auto';

  @override
  String get ledRecirc => 'recirc.';

  @override
  String get exemploDesembaciar => 'Desembaciar';

  @override
  String get exemploManhaFria => 'Manhã fria';

  @override
  String get exemploDiaDeCalor => 'Dia de calor';

  @override
  String get teclaRecirc => 'Recirculação';

  @override
  String get teclaRecircAuto => 'Recirculação automática';

  @override
  String get teclaDesembFrente => 'Desembaciador da frente';

  @override
  String get teclaParaBrisas => 'Ar ao para-brisas';

  @override
  String get teclaFace => 'Ar à cara';

  @override
  String get teclaPes => 'Ar aos pés';

  @override
  String get teclaDesembTras => 'Desembaciador de trás';

  @override
  String get teclaEsqMais => 'Condutor +';

  @override
  String get teclaEsqMenos => 'Condutor −';

  @override
  String get teclaVentMenos => 'Ventilação −';

  @override
  String get teclaAutoEsq => 'AUTO (condutor)';

  @override
  String get teclaDirMais => 'Passageiro +';

  @override
  String get teclaDirMenos => 'Passageiro −';

  @override
  String get teclaVentMais => 'Ventilação +';

  @override
  String get teclaAutoDir => 'AUTO (passageiro)';

  @override
  String get erroSemBluetooth => 'Este telemóvel não tem Bluetooth.';

  @override
  String erroProcura(String detalhe) {
    return 'Não consegui procurar o carro: $detalhe';
  }

  @override
  String get erroAutorizacao =>
      'A app precisa da autorização \"Dispositivos próximos\" para encontrar o carro.';

  @override
  String get erroBluetoothDesligado =>
      'Liga o Bluetooth do telemóvel para encontrar o carro.';

  @override
  String get erroNaoEsp32 => 'Este dispositivo não é o ESP32 do Climatronic.';

  @override
  String get outraConfiguracao => 'outra configuração';

  @override
  String get regLigadoAoCarro => 'Ligado ao carro';

  @override
  String get avisoNaoLigou =>
      'Não consegui ligar ao carro. Confirma que está destrancado e perto, e tenta outra vez.';

  @override
  String get avisoLigacaoPerdida =>
      'Ligação perdida. O carro foi trancado ou está longe.';

  @override
  String regTemporizadorSemLigacao(String lado) {
    String _temp0 = intl.Intl.selectLogic(lado, {
      'esq': 'do condutor',
      'other': 'do passageiro',
    });
    return 'Temporizador do banco $_temp0 cancelado: sem ligação';
  }

  @override
  String avisoBancosDeFora(String nome) {
    return 'Os bancos de \"$nome\" ficam de fora: o ESP32 ainda não os comanda.';
  }

  @override
  String get avisoSemFirmware =>
      'O ESP32 ainda não tem esta função: precisa do firmware v11.';

  @override
  String regMotorConfig(String nome, int s) {
    return 'Ao ligar o motor: $nome, $s s depois';
  }

  @override
  String get regMotorConfigOmissao => 'configuração';

  @override
  String get regMotorNada => 'Ao ligar o motor: não fazer nada';

  @override
  String regVaiAplicar(String nome) {
    return 'O carro vai aplicar $nome';
  }

  @override
  String get regAcabouArranque => 'O carro acabou o arranque';

  @override
  String regMudouNoPainel(String campo, String de, String para) {
    String _temp0 = intl.Intl.selectLogic(campo, {
      'esq': 'Condutor mudado',
      'dir': 'Passageiro mudado',
      'other': 'Ventilação mudada',
    });
    return '$_temp0 no painel: $de → $para';
  }

  @override
  String get regClimaLigado => 'Climatronic ligado';

  @override
  String get regClimaDesligado => 'Climatronic desligado';

  @override
  String regLedNoPainel(String led, String aceso) {
    String _temp0 = intl.Intl.selectLogic(aceso, {
      'sim': 'aceso',
      'other': 'apagado',
    });
    return '$led $_temp0 no painel';
  }

  @override
  String avisoPainelNaoMudou(String led) {
    return 'O painel não mudou: $led.';
  }

  @override
  String regComandoMexido(String lado, int n) {
    String _temp0 = intl.Intl.selectLogic(lado, {
      'esq': 'do condutor',
      'other': 'do passageiro',
    });
    return 'Comando do banco $_temp0 mexido: manda o comando ($n)';
  }

  @override
  String avisoTemporizadorComando(String lado) {
    String _temp0 = intl.Intl.selectLogic(lado, {
      'esq': 'do condutor',
      'other': 'do passageiro',
    });
    return 'Temporizador do banco $_temp0 cancelado: mexeram no comando.';
  }

  @override
  String get avisoVisor => 'O visor não se lê bem. Fica o valor do painel.';

  @override
  String regAlvo(String campo, String de, String para, int toques, String s) {
    String _temp0 = intl.Intl.selectLogic(campo, {
      'esq': 'Condutor',
      'dir': 'Passageiro',
      'other': 'Ventilação',
    });
    String _temp1 = intl.Intl.pluralLogic(
      toques,
      locale: localeName,
      other: 'toques',
      one: 'toque',
    );
    return '$_temp0 $de → $para: $toques $_temp1, $s s';
  }

  @override
  String avisoNaoChegou(String alvo, String real) {
    return 'O painel não chegou a $alvo. Ficou em $real.';
  }

  @override
  String avisoNaoLeuTecla(String tecla) {
    return 'O painel não leu $tecla. Tenta outra vez.';
  }

  @override
  String regTeclaMantida(String tecla) {
    return '$tecla mantido';
  }

  @override
  String avisoNaoLeuMantida(String tecla) {
    return 'O painel não leu $tecla.';
  }

  @override
  String get regLigar => 'Ligar';

  @override
  String get macroDesligar => 'Desligar';

  @override
  String get regIgualar => 'Igualar o passageiro ao condutor';

  @override
  String regBanco(String lado, String estado) {
    String _temp0 = intl.Intl.selectLogic(lado, {
      'esq': 'do condutor',
      'other': 'do passageiro',
    });
    return 'Banco $_temp0: $estado';
  }

  @override
  String regTemporizadorFim(String lado) {
    String _temp0 = intl.Intl.selectLogic(lado, {
      'esq': 'do condutor',
      'other': 'do passageiro',
    });
    return 'Temporizador do banco $_temp0: fim';
  }

  @override
  String regTemporizador(String lado, int m) {
    String _temp0 = intl.Intl.selectLogic(lado, {
      'esq': 'do condutor',
      'other': 'do passageiro',
    });
    return 'Temporizador do banco $_temp0: $m min';
  }

  @override
  String avisoSemBancos(String nome) {
    return '$nome: este carro ainda não tem os bancos ligados à app.';
  }

  @override
  String regAplicado(String nome, String s) {
    return '$nome aplicado em $s s';
  }

  @override
  String avisoFaltou(String nome, String lista) {
    return '$nome: ficou por acertar $lista.';
  }

  @override
  String faltaSemLeitura(String lado) {
    String _temp0 = intl.Intl.selectLogic(lado, {
      'esq': 'condutor',
      'other': 'passageiro',
    });
    return '$_temp0 (sem leitura)';
  }

  @override
  String faltaTemp(String lado, String temp) {
    String _temp0 = intl.Intl.selectLogic(lado, {
      'esq': 'condutor',
      'other': 'passageiro',
    });
    return '$_temp0 ($temp)';
  }

  @override
  String get faltaVentManual => 'ventilação manual';

  @override
  String faltaVent(int v) {
    return 'ventilação ($v)';
  }

  @override
  String faltaBanco(String lado) {
    String _temp0 = intl.Intl.selectLogic(lado, {
      'esq': 'do condutor',
      'other': 'do passageiro',
    });
    return 'banco $_temp0';
  }

  @override
  String get avisoNaoConfirmou =>
      'O carro não confirmou a escolha. Vai outra vez na próxima ligação.';

  @override
  String get autoNaoTem =>
      'O ESP32 ainda não tem as automações: precisa de firmware novo.';

  @override
  String get autoNaoConfirmou =>
      'O carro não confirmou as automações. Vão outra vez na próxima ligação.';

  @override
  String get autoNaoConfirmouTemp =>
      'O carro não confirmou o favorito frio ou quente. Vai outra vez na próxima ligação.';

  @override
  String regAutomacoes(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n ligadas',
      one: '1 ligada',
      zero: 'todas desligadas',
    );
    return 'Automações: $_temp0';
  }

  @override
  String regAutoFrio(String nome) {
    return 'Favorito frio: $nome';
  }

  @override
  String regAutoQuente(String nome) {
    return 'Favorito quente: $nome';
  }

  @override
  String regACorrerComecou(String nome) {
    return 'O carro começou: $nome';
  }

  @override
  String regACorrerAcabou(String nome) {
    return 'O carro acabou: $nome';
  }

  @override
  String get aCorrerNomeArranque => 'arranque';

  @override
  String get aCorrerNomeAquecimento => 'aquecimento à espera do motor';

  @override
  String get aCorrerNomeDesemb => 'desembaciador automático';

  @override
  String get aCorrerNomeCompressor => 'compressor pausado';

  @override
  String get aCorrerNomeArejar => 'arejar';

  @override
  String get aCorrerAquecimento =>
      'O carro está a aquecer à espera do motor. Mexer num botão pára.';

  @override
  String get aCorrerDesemb =>
      'O carro está a desembaciar o vidro de trás. Mexer num botão pára.';

  @override
  String get aCorrerCompressor =>
      'O carro está a poupar o compressor (porta ou vidro aberto). Mexer num botão pára.';

  @override
  String get avisoAbreVidros =>
      'Abre os vidros um minuto para sair o ar quente.';

  @override
  String get carroLaFora => 'lá fora';

  @override
  String get carroDentro => 'dentro';

  @override
  String get carroAgua => 'água';

  @override
  String bancoDoCarro(String nivel) {
    return 'Banco aquecido, nível que vem do carro: $nivel';
  }

  @override
  String get bancoDoCarroCurto => 'no carro';

  @override
  String get menuEstatisticas => 'Estatísticas';

  @override
  String get autoTitulo => 'Automações';

  @override
  String get autoIntro =>
      'O carro faz isto sozinho, mesmo sem o telemóvel, com os sinais da rede CAN. Sem CAN, não faz nada. Mexer num botão ou na app pára tudo até voltares a ligar o motor.';

  @override
  String get autoGuardadas => 'Guardadas no carro.';

  @override
  String get autoPorEnviar =>
      'Vão para o carro na próxima vez que a app ligar.';

  @override
  String get autoSemLigacao => 'Liga ao carro para ver o que ele tem guardado.';

  @override
  String get autoSemFirmware =>
      'O ESP32 precisa do firmware v12 para as automações.';

  @override
  String get autoSeccaoAoLigar => 'Ao ligar o motor, por esta ordem';

  @override
  String get autoSeccaoSempre => 'Com o motor a trabalhar';

  @override
  String get autoNomeArejar => 'Arejar o carro quente';

  @override
  String get autoNomeFavoritoTemp => 'Favorito pela temperatura';

  @override
  String get autoNomeAquecimento => 'Aquecimento à espera do motor';

  @override
  String get autoNomeDesemb => 'Desembaciador automático';

  @override
  String get autoNomeCompressor => 'Porta ou vidro aberto';

  @override
  String autoFraseArejar(String t) {
    return 'Ao ligar o motor com mais de $t °C dentro, põe a ventilação no 12, sem recirculação e com o compressor, até 90 s ou até andares com os vidros fechados. Depois segue o arranque.';
  }

  @override
  String autoFraseFavoritoTemp(String frio, String quente) {
    return 'Ao ligar o motor, com menos de $frio °C dentro usa o favorito frio, com mais de $quente °C o quente, e entre os dois o de «Quando ligas o motor».';
  }

  @override
  String autoFraseAquecimento(String agua) {
    return 'Com o motor frio (água abaixo de $agua °C) e menos de 15 °C lá fora, põe a ventilação no 2 e o ar aos pés. Quando a água chega aos $agua °C, carrega no AUTO. Desiste aos 20 min.';
  }

  @override
  String autoFraseDesemb(String t, String min) {
    return 'Com menos de $t °C lá fora, liga o desembaciador de trás ao ligar o motor e desliga-o $min min depois.';
  }

  @override
  String autoFraseCompressor(String s) {
    return 'Com uma porta ou um vidro aberto mais de $s s, carrega no ECON. Volta a ligar o compressor 5 s depois de fechares tudo.';
  }

  @override
  String get autoZonaFrio => 'frio';

  @override
  String get autoZonaNormal => 'normal';

  @override
  String get autoZonaQuente => 'quente';

  @override
  String get autoValArejar => 'Dentro acima de';

  @override
  String get autoValFrio => 'Frio abaixo de';

  @override
  String get autoValQuente => 'Quente acima de';

  @override
  String get autoValAgua => 'Água liberta aos';

  @override
  String get autoValDesembAbaixo => 'Lá fora abaixo de';

  @override
  String get autoValDesembMin => 'Desligar ao fim de';

  @override
  String get autoValPortaSeg => 'Aberta durante';

  @override
  String get unidadeMin => 'min';

  @override
  String get unidadeSeg => 's';

  @override
  String autoBaixar(String nome) {
    return 'Baixar: $nome';
  }

  @override
  String autoSubir(String nome) {
    return 'Subir: $nome';
  }

  @override
  String get autoFavFrio => 'Favorito frio';

  @override
  String get autoFavQuente => 'Favorito quente';

  @override
  String autoEntreOsDois(String nome) {
    return 'Entre os dois: $nome (em Favoritos).';
  }

  @override
  String get autoNada => 'não fazer nada';

  @override
  String get estTitulo => 'Estatísticas';

  @override
  String get estIntro =>
      'Cada viagem é o tempo em que a app esteve ligada ao carro. Fica só neste telemóvel: as últimas 300 viagens, no máximo de 12 meses.';

  @override
  String get estSemViagens =>
      'Ainda não há viagens. Contam a partir de 2 minutos com a app ligada ao carro.';

  @override
  String estViagens(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: 'viagens',
      one: 'viagem',
    );
    return '$_temp0';
  }

  @override
  String get estTempoTotal => 'ao volante';

  @override
  String get estCompressor => 'com o compressor';

  @override
  String get estRecirculacao => 'com recirculação';

  @override
  String get estPorFaixa => 'Pela temperatura lá fora';

  @override
  String get estUltimas => 'Últimas viagens';

  @override
  String get estApagar => 'Apagar as estatísticas';

  @override
  String get estApagarPergunta => 'Apagar todas as viagens deste carro?';

  @override
  String get estApagarSim => 'Apagar';

  @override
  String get estCancelar => 'Cancelar';

  @override
  String estFaixaAbaixo(String ate) {
    return 'abaixo de $ate °C';
  }

  @override
  String estFaixaAcima(String de) {
    return '$de °C ou mais';
  }

  @override
  String estFaixaEntre(String de, String ate) {
    return '$de a $ate °C';
  }

  @override
  String estNViagens(int n) {
    String _temp0 = intl.Intl.pluralLogic(
      n,
      locale: localeName,
      other: '$n viagens',
      one: '1 viagem',
    );
    return '$_temp0';
  }

  @override
  String estAquecer(String m) {
    return '$m min a aquecer';
  }

  @override
  String get estMotorQuente => 'motor já quente';

  @override
  String estDentro(String de, String ate) {
    return 'dentro $de → $ate';
  }

  @override
  String estCompressorDe(String p) {
    return '$p compressor';
  }

  @override
  String estPercent(String p) {
    return '$p %';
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
    return 'Lá fora: $t °C';
  }

  @override
  String simInterior(String t) {
    return 'Dentro: $t °C';
  }

  @override
  String simAgua(String t) {
    return 'Água do motor: $t °C';
  }

  @override
  String get simPorta => 'Porta aberta';

  @override
  String get simVidro => 'Vidro aberto';

  @override
  String get simAndar => 'A andar a 50 km/h';

  @override
  String get simBancosEsp => 'ESP32 com os bancos';

  @override
  String get simViagens => 'Inventar 40 viagens (estatísticas)';

  @override
  String get simSinais => 'Sinais do carro (CAN)';

  @override
  String get maisEstatisticasNota =>
      'As tuas viagens, o compressor e a recirculação.';

  @override
  String get maisRegistoNota => 'O que a app pediu e o que o painel fez.';

  @override
  String get maisCarro => 'Carro';

  @override
  String get maisSimuladorNota => 'Finge o que acontece no carro.';

  @override
  String get maisSobre => 'Sobre';

  @override
  String get carroMudarNota => 'A app esquece este carro e volta a procurar.';

  @override
  String sobreVersao(String versao) {
    return 'Versão $versao';
  }

  @override
  String get sobreFrase =>
      'Comanda o Climatronic do Audi A4 a partir do telemóvel, através de um ESP32 no carro.';

  @override
  String get sobreFontesTitulo => 'Fontes';

  @override
  String get sobreFontes =>
      'Archivo e Golos Text, com a licença SIL Open Font License 1.1.';

  @override
  String get portasTitulo => 'Portas';

  @override
  String get portasTrancar => 'Trancar';

  @override
  String get portasDestrancar => 'Destrancar';

  @override
  String get portasConfirmarTrancar => 'Trancar as portas?';

  @override
  String get portasConfirmarDestrancar => 'Destrancar as portas?';

  @override
  String get portasCancelar => 'Cancelar';

  @override
  String get portasTrancadas => 'Portas trancadas.';

  @override
  String get portasDestrancadas => 'Portas destrancadas.';

  @override
  String get portasFalhou => 'Não deu: a ordem não chegou ao ESP32.';

  @override
  String get portasNota =>
      'Trancar pela app arma o alarme. Destrancar pela app não o desarma: com o alarme armado, abrir uma porta dispara-o. Com o carro trancado o ESP32 não tem energia, por isso só funciona com o carro aberto.';

  @override
  String get portasPermitir => 'Permitir trancar e destrancar pela app';

  @override
  String get portasDesligado =>
      'Para trancar ou destrancar daqui, liga primeiro «Permitir trancar e destrancar pela app». Fica guardado no carro.';

  @override
  String get portasSemConfirmacao =>
      'A ordem foi enviada, mas o carro não confirmou o estado das portas.';

  @override
  String get regPortasTrancar => 'Trancar as portas';

  @override
  String get regPortasDestrancar => 'Destrancar as portas';

  @override
  String get simPortasTrancadas => 'Portas trancadas pela app (alarme armado).';

  @override
  String get simPortasDestrancadas => 'Portas destrancadas.';

  @override
  String get aparenciaTitulo => 'Aparência';

  @override
  String aparenciaNota(String modo) {
    return 'Para onde vai o ar: $modo';
  }

  @override
  String get aparenciaSeccaoAr => 'Para onde vai o ar';

  @override
  String get aparenciaSeccaoArNota =>
      'Só muda o desenho de cima; a entrada de ar, o A/C e o desembaciar ficam iguais.';

  @override
  String get aparenciaModoCorte => 'Corte lateral';

  @override
  String get aparenciaModoCorteNota =>
      'O habitáculo visto de lado, com o ar a correr até ao vidro, à cara e aos pés.';

  @override
  String get aparenciaModoCorrentes => 'Três correntes';

  @override
  String get aparenciaModoCorrentesNota =>
      'Três faixas largas, de cima para baixo: vidro, cara, pés.';

  @override
  String get aparenciaModoCondutor => 'Do lugar do condutor';

  @override
  String get aparenciaModoCondutorNota =>
      'O tablier visto do banco, com o ar a soprar na tua direção.';

  @override
  String get aparenciaModoArrumado => 'Arrumado';

  @override
  String get aparenciaModoArrumadoNota =>
      'Uma só barra de três partes. Compacto, pouca ilustração.';

  @override
  String get aparenciaEscolhido => 'Escolhido';
}
