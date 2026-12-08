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
  String get navRegisto => 'Registo';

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
  String get definicoes => 'Definições';
}
