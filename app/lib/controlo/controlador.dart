import 'dart:async';
import 'dart:convert';
import 'dart:math';

import 'package:clock/clock.dart';
import 'dart:ui' show Locale;

import 'package:flutter/foundation.dart';

import '../l10n/textos.dart';
import '../painel/carro.dart';
import '../painel/link.dart';
import '../painel/modelo.dart';
import '../painel/simulado.dart' show PainelSimulado;
import '../textos/automacoes.dart';
import 'arranque.dart';
import 'automacoes.dart';
import 'estatisticas.dart';
import 'favoritos.dart';

part 'controlador_automacoes.dart';

enum EstadoLigacao { semCarro, aProcurar, aLigar, ligado, trancado }

enum TipoRegisto { app, painel, aviso, ligacao }

/// Como se desenha a distribuição de "Para onde vai o ar" no ecrã do clima (escolhido em Mais → Aparência).
/// Só muda a parte de cima (vidro, cara, pés); a de baixo é sempre a mesma (`ControlosArComuns`).
enum ModoAr {
  /// A: o habitáculo visto de lado, com o ar a correr pelos caminhos.
  corte,

  /// B: três faixas (vidro, cara, pés) com o ar a correr na que está aberta.
  correntes,

  /// C: o tablier visto do banco do condutor (para-brisas, saídas, pés).
  condutor,

  /// D: uma barra de três partes e o resto em linhas com nome.
  arrumado;

  /// O modo guardado; qualquer outra coisa (nada, um modo que já não existe) dá o corte.
  static ModoAr ler(String? nome) => values.where((m) => m.name == nome).firstOrNull ?? corte;
}

/// O resultado de trancar ou destrancar: confirmado pelo estado das portas (ou, ao trancar, pela ligação a cair),
/// escrito mas sem confirmação, ou não enviado.
enum ResultadoPortas { confirmado, semConfirmacao, naoEnviado }

class EntradaRegisto {
  const EntradaRegisto(this.hora, this.tipo, this.texto);
  final DateTime hora;
  final TipoRegisto tipo;
  final String texto;
}

/// Um LED pedido pela app: vale até o painel o mostrar, e no máximo 2 s depois de o toque acabar.
class _PedidoLed {
  _PedidoLed(this.aceso, this.ate, this.id);
  final bool aceso;
  DateTime ate;
  final int id;
  bool feito = false;
}

class Progresso {
  const Progresso(this.nome, this.feitos, this.total);
  final String nome;
  final int feitos;
  final int total;
}

/// Seguimento de um alvo (como o `seg` do painel_live.py).
class _Seg {
  _Seg(this.alvo, this.desde, this.inicio);
  int alvo;
  final DateTime desde;
  final int inicio;
  int? melhor;
  late DateTime t = desde;
  int voltas = 0;
  bool ligou = false;
  int toques = 0;
}

/// A lógica da página de controlo, passada para Dart: alvos que o ecrã mostra logo e que o controlador
/// persegue no painel, atalhos, favoritos, temporizadores dos bancos e registo.
class Controlador extends ChangeNotifier {
  Controlador({required this.link, required this.arquivo, this.chaveUltimo = 'ultimo_dispositivo'}) {
    _subs.add(link.ligacao.listen(_naLigacao));
    _subs.add(link.estado.listen(_noEstado));
    ultimoId = arquivo.ler(chaveUltimo);
    final f = arquivo.ler(_kFavoritos);
    favoritos = f == null ? [...Favorito.exemplos] : Favorito.descodificar(f);
    final a = arquivo.ler(_kArranque);
    arranqueId = a == null || a.isEmpty ? null : a;
    arranqueEspera = int.tryParse(arquivo.ler(_kArranqueEspera) ?? '') ?? Arranque.esperaPadrao;
    final i = arquivo.ler(_kIdioma);
    idioma.value = idiomas.contains(i) ? i : null;
    modoAr.value = ModoAr.ler(arquivo.ler(_kModoAr));
    unawaited(arquivo.escrever('favorito_ao_ligar', null)); // substituído pelo arranque no ESP32
    _sArr = _Sinc<Arranque>(
      this,
      'arranque', // as chaves arranque_por_enviar e arranque_carro são as de antes
      ler: link.lerArranque,
      gravar: link.guardarArranque,
      escolhido: _arranqueEscolhido,
      adotar: _adotarArranque,
      bytes: (a) => a.bytes(),
      deBytes: Arranque.deBytes,
      aoFalhar: (s) => _avisar(s ? textos.avisoNaoConfirmou : textos.avisoSemFirmware),
      aoConfirmar: (a) => _log(TipoRegisto.app,
          a.ativo ? textos.regMotorConfig(nomeArranque ?? textos.regMotorConfigOmissao, a.esperaS) : textos.regMotorNada),
    );
    _sArr.migrar();
    auto = Automatismos._(this);
    _subs.add(link.carro.listen(auto._noCarro));
  }

  /// As automações, os sinais do carro e as viagens (controlador_automacoes.dart).
  late final Automatismos auto;

  static const lote = 4;
  static const desiste = Duration(seconds: 5);
  static const validadeLed = Duration(seconds: 2);
  static const intervaloProcura = Duration(seconds: 3);
  static const _kFavoritos = 'favoritos';
  static const _kArranque = 'arranque_favorito';
  static const _kArranqueEspera = 'arranque_espera';
  static const _kIdioma = 'idioma';
  static const _kModoAr = 'modo_ar';

  /// A configuração guardada no carro não é nenhum dos favoritos.
  static const arranqueOutro = '__outro__';

  final PainelLink link;
  final Arquivo arquivo;

  /// Onde se guarda o último carro (o modo simulado guarda o seu à parte).
  final String chaveUltimo;
  final List<StreamSubscription<Object?>> _subs = [];
  bool _fechado = false;

  // ------------------------------------------------------------------ estado público

  EstadoLigacao ligacao = EstadoLigacao.semCarro;
  List<Dispositivo> dispositivos = const [];

  /// Já houve pelo menos uma procura (para o ecrã dizer "não encontrei").
  bool procurou = false;

  /// O que impediu a última procura (Bluetooth desligado, sem autorização…).
  String? erroProcura;
  String? ultimoId;
  EstadoPainel? painel;
  final Map<Campo, int> alvos = {};
  Progresso? progresso;
  final List<EntradaRegisto> registo = [];
  final Map<Lado, DateTime> fimTemporizador = {};
  late List<Favorito> favoritos;

  /// Os textos da língua atual, para o registo e os avisos (a app troca-os quando a língua muda).
  /// As entradas antigas do registo ficam na língua em que foram escritas.
  AppLocalizations textos = lookupAppLocalizations(const Locale('pt'));

  /// A língua escolhida no menu ('pt', 'en' ou 'ru'); null = a do telemóvel.
  final idioma = ValueNotifier<String?>(null);

  Future<void> mudarIdioma(String? codigo) async {
    idioma.value = idiomas.contains(codigo) ? codigo : null;
    await arquivo.escrever(_kIdioma, idioma.value);
  }

  /// Como se desenha "Para onde vai o ar"; guardado no telemóvel, lido ao abrir a app.
  final modoAr = ValueNotifier<ModoAr>(ModoAr.corte);

  Future<void> mudarModoAr(ModoAr m) async {
    modoAr.value = m;
    await arquivo.escrever(_kModoAr, m.name);
  }

  // Configuração ao ligar o motor (guardada no ESP32).
  /// O favorito escolhido; null = não fazer nada; [arranqueOutro] = o carro tem outra coisa.
  String? arranqueId;
  int arranqueEspera = Arranque.esperaPadrao;

  /// A escolha sincronizada com o ESP32 (`arranque_pendentes`, `arranque_carro`), como as automações.
  late final _Sinc<Arranque> _sArr;

  /// Há uma escolha por enviar (para este carro ou para outro): vai na próxima ligação a esse carro.
  bool get arranquePorEnviar => _sArr.porEnviar;

  /// O que o ESP32 tem guardado (null = ainda não se sabe).
  Arranque? get arranqueNoCarro => _sArr.noCarro;

  /// false = o ESP32 ligado não tem esta função (firmware anterior à v10).
  bool get arranqueSuportado => _sArr.suportado ?? true;

  /// O nome do que o carro aplica ao ligar o motor, para o ecrã.
  String? get nomeArranque {
    final a = arranqueNoCarro;
    if (a != null && !a.ativo) return null;
    if (a != null) {
      final f = favoritos.where(a.corresponde).firstOrNull;
      return f == null ? textos.outraConfiguracao : textos.favorito(f);
    }
    final f = favoritos.where((f) => f.id == arranqueId).firstOrNull;
    return f == null ? null : textos.favorito(f);
  }

  final _avisos = StreamController<String>.broadcast();

  /// Mensagens curtas para o ecrã mostrar (o painel não chegou a um valor, ligação perdida…).
  Stream<String> get avisos => _avisos.stream;

  bool get ligado => ligacao == EstadoLigacao.ligado && painel != null;

  int valor(Campo c) => alvos[c] ?? painel?.valor(c) ?? 0;

  bool aCaminho(Campo c) => alvos.containsKey(c);

  /// O LED como o ecrã o deve mostrar: o pedido (até o painel o mostrar, 2 s no máximo) ou o do painel.
  bool led(Led l) {
    final p = _ledsPedidos[l];
    if (p != null) return p.aceso;
    return painel?.leds.contains(l) ?? false;
  }

  bool ledACaminho(Led l) => _ledsPedidos.containsKey(l);

  // ------------------------------------------------------------------ por dentro

  final Map<Led, _PedidoLed> _ledsPedidos = {};
  int _ledSeq = 0;

  /// Muda a cada ligação e a cada perda: o que estava a correr da ligação anterior pára.
  int _sessao = 0;
  int _macroId = 0;

  /// Sinal (+1/−1) dos toques nossos a caminho, por campo.
  final Map<Campo, int> _sinal = {};

  /// Quando o valor do campo mudou no painel pela última vez, e quando acabou o último Vent. −.
  final Map<Campo, DateTime> _mudouEm = {};
  DateTime? _ultimoVentMenos;
  /// Até quando uma ligação pedida no ecrã ainda pode falhar como "manual" (volta à lista em vez de ficar
  /// a tentar). Por hora, não por ordem de eventos: o `perdida` pode chegar antes ou depois de o ligar acabar.
  DateTime? _manualAte;
  final Map<Campo, _Seg> _seg = {};
  final Map<Campo, int> _nossos = {};

  /// Toques nossos já mandados que o visor ainda não mostrou, por campo (no sentido de [_sinal]). Enquanto houver,
  /// não se volta a planear esse campo: o visor pode vir atrasado e um plano feito sobre ele passava do alvo
  /// (e, na ventilação, um Vent. − a mais no 1 desligava o Climatronic).
  final Map<Campo, int> _porVer = {};

  /// O último valor certo do visor, por campo (as leituras incertas ficam de fora).
  final Map<Campo, int> _ultimoCerto = {};

  /// Sem o visor mexer nem toques nossos durante isto, os toques por ver dão-se por perdidos. Os Vent. − esperam
  /// tanto como no firmware: na dúvida, não se carrega em mais nenhum.
  static const esquecerToques = Duration(seconds: 2);
  static const esquecerVentMenos = Duration(seconds: 10);
  final Map<Campo, DateTime> _ultimoNosso = {};
  final Map<Led, DateTime> _ledNosso = {};
  final Map<Lado, Timer> _temporizadores = {};
  bool _aPerseguir = false;
  bool _aProcurarDeNovo = false;
  bool _macroAtiva = false;
  Timer? _timerLeds;

  void _notificar() {
    if (!_fechado) notifyListeners();
  }

  void _log(TipoRegisto tipo, String texto) {
    registo.insert(0, EntradaRegisto(clock.now(), tipo, texto));
    if (registo.length > 300) registo.removeLast();
  }

  void _avisar(String texto) {
    _log(TipoRegisto.aviso, texto);
    if (!_avisos.isClosed) _avisos.add(texto);
  }

  // ------------------------------------------------------------------ ligação

  /// Ao abrir a app: liga sozinha ao último carro; sem carro conhecido, começa logo a procurar.
  Future<void> iniciar() async {
    if (ultimoId != null) {
      ligacao = EstadoLigacao.trancado;
      _notificar();
      unawaited(_procurarDeNovo());
    } else {
      await procurar();
    }
  }

  Future<void> procurar() async {
    if (ligacao == EstadoLigacao.aProcurar) return;
    ligacao = EstadoLigacao.aProcurar;
    dispositivos = const [];
    erroProcura = null;
    _notificar();
    var achados = <Dispositivo>[];
    void parcial(List<Dispositivo> ds) {
      achados = ds;
      if (_fechado || ligacao != EstadoLigacao.aProcurar) return;
      dispositivos = ds;
      _notificar();
    }

    try {
      achados = await link.procurar(aoEncontrar: parcial);
    } catch (e) {
      erroProcura = textos.erro(e); // ficam os que já tinham aparecido (o simulado aparece sempre)
    }
    if (_fechado || ligacao != EstadoLigacao.aProcurar) return;
    dispositivos = achados;
    procurou = true;
    ligacao = EstadoLigacao.semCarro;
    _notificar();
  }

  Future<void> ligar(Dispositivo d) async {
    ultimoId = d.id;
    erroProcura = null;
    _manualAte = clock.now().add(const Duration(seconds: 20));
    ligacao = EstadoLigacao.aLigar;
    _notificar();
    try {
      await link.ligar(d.id);
    } catch (e) {
      _falhouLigar(textos.erro(e));
    }
  }

  /// Uma ligação pedida no ecrã que não chegou a ficar feita: volta à lista, sem ficar a tentar.
  void _falhouLigar(String porque) {
    if (ligacao == EstadoLigacao.ligado) return;
    _limpar();
    ultimoId = arquivo.ler(chaveUltimo); // o último que ligou mesmo (este não chegou a ficar guardado)
    erroProcura = porque;
    ligacao = EstadoLigacao.semCarro;
    _notificar();
  }


  /// Esquece o carro: volta ao ecrã de ligação.
  Future<void> esquecer() async {
    ultimoId = null;
    await arquivo.escrever(chaveUltimo, null);
    await link.desligar();
    _limpar();
    painel = null;
    ligacao = EstadoLigacao.semCarro;
    dispositivos = const [];
    _notificar();
  }

  void _naLigacao(Ligacao l) {
    switch (l) {
      case Ligacao.aLigar:
        ligacao = EstadoLigacao.aLigar;
      case Ligacao.ligado:
        _manualAte = null;
        _sessao++;
        ligacao = EstadoLigacao.ligado;
        erroProcura = null;
        // Só fica guardado como "o meu carro" depois de ligar mesmo.
        if (ultimoId != null) unawaited(arquivo.escrever(chaveUltimo, ultimoId));
        _log(TipoRegisto.ligacao, textos.regLigadoAoCarro);
        _timerLeds ??= Timer.periodic(const Duration(milliseconds: 250), (_) => _expirarLeds());
        _sArr.suportado = null; // pode ser outro carro ou firmware novo
        unawaited(_sArr.sincronizar());
        auto._aoLigar();
      case Ligacao.perdida:
        final estava = ligacao == EstadoLigacao.ligado;
        final manual = _manualAte;
        if (!estava && manual != null && clock.now().isBefore(manual)) {
          _manualAte = null;
          _falhouLigar(textos.avisoNaoLigou);
          return;
        }
        _limpar();
        ligacao = EstadoLigacao.trancado;
        if (estava) _avisar(textos.avisoLigacaoPerdida);
        unawaited(_procurarDeNovo());
      case Ligacao.desligado:
        _limpar();
        ligacao = ultimoId == null ? EstadoLigacao.semCarro : EstadoLigacao.trancado;
    }
    _notificar();
  }

  /// Com o carro trancado: procura de 3 em 3 s e liga logo que ele aparecer.
  Future<void> _procurarDeNovo() async {
    if (_aProcurarDeNovo) return;
    _aProcurarDeNovo = true;
    try {
      while (!_fechado && ligacao == EstadoLigacao.trancado && ultimoId != null) {
        var achados = <Dispositivo>[];
        try {
          // Sem abrir o pedido do sistema para ligar o Bluetooth: recusado, voltava de 3 em 3 s.
          achados = await link.procurar(aoEncontrar: (ds) => achados = ds, pedirBluetooth: false);
          erroProcura = null;
        } catch (e) {
          erroProcura = textos.erro(e); // ficam os que já tinham aparecido (o simulado, por exemplo)
          _notificar();
        }
        if (_fechado || ligacao != EstadoLigacao.trancado) break;
        final d = achados.where((d) => d.id == ultimoId).firstOrNull;
        if (d != null) {
          dispositivos = achados; // o sinal visto agora (o ecrã do clima mostra-o), não o de uma procura antiga
          try {
            await link.ligar(d.id);
          } catch (_) {}
          if (_fechado || ligacao == EstadoLigacao.ligado || ultimoId == null) break;
          ligacao = EstadoLigacao.trancado; // não ligou: continua a tentar
        }
        await Future<void>.delayed(intervaloProcura);
      }
    } finally {
      _aProcurarDeNovo = false;
    }
  }

  void _limpar() {
    _primeiroEstado = true; // o próximo estado (mesmo antes do «ligado») não se compara com o desta ligação
    alvos.clear();
    _seg.clear();
    _nossos.clear();
    _porVer.clear();
    _ultimoCerto.clear();
    _ledsPedidos.clear();
    _sinal.clear();
    _sessao++;
    _macroId++;
    progresso = null;
    _macroAtiva = false;
    for (final l in Lado.values) {
      if (_temporizadores.containsKey(l)) {
        _log(TipoRegisto.ligacao, textos.regTemporizadorSemLigacao(l.name));
      }
    }
    for (final t in _temporizadores.values) {
      t.cancel();
    }
    _temporizadores.clear();
    fimTemporizador.clear();
    auto._aoCair();
  }

  // ------------------------------------------------------------------ arranque (configuração ao ligar o motor)

  /// Uma operação de cada vez com o ESP32 (ler e escrever não se cruzam): o arranque, as automações e os favoritos
  /// frio e quente partilham esta fila.
  Future<void> _arranqueFila = Future.value();

  Future<void> _naFila(Future<void> Function() f) {
    final r = _arranqueFila.then((_) => f()).catchError((Object _) {});
    _arranqueFila = r;
    return r;
  }

  /// O ecrã passa a mostrar a configuração que o carro tem (ou a que lhe vai ser enviada).
  void _adotarArranque(Arranque a) {
    arranqueEspera = a.esperaS;
    final atual = favoritos.where((f) => f.id == arranqueId).firstOrNull;
    // Mantém a escolha se ainda corresponde (dois favoritos podem ter os mesmos valores).
    arranqueId = !a.ativo
        ? null
        : (atual != null && a.corresponde(atual))
            ? atual.id
            : (favoritos.where(a.corresponde).firstOrNull?.id ?? arranqueOutro);
    unawaited(_guardarArranqueLocal());
  }

  /// O que fazer quando o motor arranca: null = nada, ou o id de um favorito.
  Future<void> escolherArranque(String? id) async {
    arranqueId = id;
    final f = favoritos.where((f) => f.id == id).firstOrNull;
    if (f != null && f.bancos.isNotEmpty) _avisar(textos.avisoBancosDeFora(textos.favorito(f)));
    await _marcarPorEnviar();
  }

  Future<void> mudarEsperaArranque(int segundos) async {
    arranqueEspera = segundos;
    auto._esperaMudou();
    await _marcarPorEnviar();
  }

  Future<void> _marcarPorEnviar() async {
    final envio = _sArr.marcar(); // a revisão sobe já: uma leitura a meio não apaga esta escolha
    await _guardarArranqueLocal();
    await envio;
  }

  Future<void> _guardarArranqueLocal() async {
    await arquivo.escrever(_kArranque, arranqueId ?? '');
    await arquivo.escrever(_kArranqueEspera, '$arranqueEspera');
  }

  Arranque _arranqueEscolhido() {
    final id = arranqueId;
    if (id == null) return Arranque.nada.comEspera(arranqueEspera);
    if (id == arranqueOutro) return (arranqueNoCarro ?? Arranque.nada).comEspera(arranqueEspera);
    final f = favoritos.where((f) => f.id == id).firstOrNull;
    return f == null ? Arranque.nada.comEspera(arranqueEspera) : Arranque.deFavorito(f, esperaS: arranqueEspera);
  }

  // ------------------------------------------------------------------ estado do painel

  /// O próximo estado é o primeiro desta ligação: não se compara com o da ligação anterior (o que mudou
  /// entretanto, como o banco a voltar ao comando com o ESP32 sem energia, não foi mão nenhuma).
  bool _primeiroEstado = true;

  void _noEstado(EstadoPainel novo) {
    final antes = _primeiroEstado ? null : painel;
    _primeiroEstado = false;
    painel = novo;
    auto._noEstado(novo);
    if (antes != null) _outraMao(antes, novo);
    _contarVistos(novo);
    _confirmarLeds();
    _bancosMexidos(antes, novo);
    if (antes != null && antes.arranque != novo.arranque) {
      _log(TipoRegisto.painel, novo.arranque ? textos.regVaiAplicar(nomeArranque ?? textos.arranqueOmissao) : textos.regAcabouArranque);
    }
    if (alvos.isNotEmpty) unawaited(_perseguir());
    _notificar();
  }

  /// Um valor que muda sem toque nosso a caminho é outra mão (botão físico, AUTO): ganha o painel.
  void _outraMao(EstadoPainel antes, EstadoPainel novo) {
    final agora = clock.now();
    for (final c in Campo.values) {
      final a = antes.valor(c), n = novo.valor(c);
      if (a == n || novo.incertos.contains(c) || antes.incertos.contains(c)) continue;
      _mudouEm[c] = agora;
      // Ao ligar, o número salta do valor de reserva para o nível guardado no painel: não é mão nenhuma na ventilação
      // (quem ligou fica no registo como "Climatronic ligado").
      if (c == Campo.ventilacao && antes.ligado != novo.ligado) continue;
      // Com toques nossos a caminho, é nosso se andar para o lado desses toques (mesmo que o alvo já tenha mudado).
      final ultimo = _ultimoNosso[c];
      final aCaminho = (_nossos[c] ?? 0) > 0 ||
          (_porVer[c] ?? 0) > 0 ||
          (ultimo != null && agora.difference(ultimo) < const Duration(milliseconds: 400));
      if (aCaminho && (n - a).sign == (_sinal[c] ?? 0)) continue;
      final u = novo.unidade;
      final txt = c == Campo.ventilacao
          ? textos.regMudouNoPainel(c.name, '$a', '$n')
          : textos.regMudouNoPainel(c.name, textos.temp(a, u), textos.temp(n, u));
      _log(TipoRegisto.painel, txt);
      if (alvos.remove(c) != null) _seg.remove(c);
    }
    if (antes.ligado != novo.ligado) {
      _log(TipoRegisto.painel, novo.ligado ? textos.regClimaLigado : textos.regClimaDesligado);
    }
    for (final l in Led.values) {
      final a = antes.leds.contains(l), n = novo.leds.contains(l);
      if (a == n || !novo.ligado || !antes.ligado) continue;
      final t = _ledNosso[l];
      if (_ledsPedidos.containsKey(l) || (t != null && agora.difference(t) < const Duration(seconds: 3))) continue;
      _log(TipoRegisto.painel, textos.regLedNoPainel(textos.led(l), n ? 'sim' : 'nao'));
    }
  }

  /// O visor mostrou toques nossos: saem dos que estão por ver (contados a partir do último valor certo, para
  /// uma leitura incerta pelo meio não os esconder).
  void _contarVistos(EstadoPainel novo) {
    for (final c in Campo.values) {
      if (novo.incertos.contains(c)) continue;
      final v = novo.valor(c), u = _ultimoCerto[c];
      _ultimoCerto[c] = v;
      final n = _porVer[c] ?? 0;
      if (u == null || v == u || n == 0 || (v - u).sign != (_sinal[c] ?? 0)) continue;
      _porVer[c] = max(0, n - (v - u).abs());
    }
  }

  void _confirmarLeds() {
    final p = painel;
    if (p == null) return;
    // Só confirma depois de o toque acabar: um estado antigo não confirma um pedido novo.
    _ledsPedidos.removeWhere((l, v) => v.feito && p.leds.contains(l) == v.aceso);
  }

  void _expirarLeds() {
    final agora = clock.now();
    final n = _ledsPedidos.length;
    final expirados = [for (final e in _ledsPedidos.entries) if (agora.isAfter(e.value.ate)) e];
    for (final e in expirados) {
      _ledsPedidos.remove(e.key);
      if (e.value.feito && ligado && painel!.ligado) _avisar(textos.avisoPainelNaoMudou(textos.led(e.key)));
    }
    if (_ledsPedidos.length != n) _notificar();
    // Temporizadores à vista: o ecrã conta os segundos.
    if (fimTemporizador.isNotEmpty) _notificar();
  }

  void _bancosMexidos(EstadoPainel? antes, EstadoPainel novo) {
    for (final l in Lado.values) {
      final a = antes?.bancos[l], n = novo.bancos[l];
      if (n == null || a == n) continue;
      if (n.dono == Dono.comando && a?.dono == Dono.app) {
        _log(TipoRegisto.painel, textos.regComandoMexido(l.name, n.nivel));
      }
      if (n.dono == Dono.comando && _temporizadores.containsKey(l)) {
        temporizador(l, null);
        _avisar(textos.avisoTemporizadorComando(l.name));
      }
    }
  }

  // ------------------------------------------------------------------ temperatura e ventilação

  static (int, int) _limites(Campo c) =>
      c == Campo.ventilacao ? (Escala.ventMin, Escala.ventMax) : (Escala.lo, Escala.hi);

  void mudar(Campo c, int delta) {
    final p = painel;
    if (c == Campo.ventilacao && p != null && !p.ligado && !alvos.containsKey(c)) {
      // Como no painel: desligado, o Vent. − não faz nada e o Vent. + só o liga, no nível que o painel guardou
      // (o número da app pode ser só um valor de reserva: não se persegue nenhum).
      if (delta > 0 && ligado) {
        _log(TipoRegisto.app, textos.regLigar);
        unawaited(_toque(Kd.ventMais));
      }
      return;
    }
    definir(c, valor(c) + delta);
  }

  /// Pede um valor: o ecrã mostra-o logo e o controlador carrega no painel até ele lá chegar.
  void definir(Campo c, int indice) {
    final p = painel;
    if (!ligado || p == null) return;
    final (lo, hi) = _limites(c);
    final i = indice.clamp(lo, hi);
    final antes = alvos[c];
    if (antes == null && i == p.valor(c) && (c != Campo.ventilacao || p.ligado)) return;
    if (antes == i) return;
    alvos[c] = i;
    _notificar();
    unawaited(_perseguir());
  }

  Future<void> _perseguir() async {
    if (_aPerseguir) return;
    _aPerseguir = true;
    try {
      while (!_fechado && ligado && alvos.isNotEmpty) {
        final plano = _planear();
        _notificar();
        if (plano.isEmpty) {
          if (alvos.isEmpty) break;
          await Future<void>.delayed(const Duration(milliseconds: 150));
          continue;
        }
        final tudoFeito = await _executar(plano);
        // Deixa o visor assentar antes de recalcular; se a fila não confirmou a tempo, espera mais
        // (assim não se mandam toques por cima de toques que ainda podem estar a chegar ao painel).
        await Future<void>.delayed(Duration(milliseconds: tudoFeito ? 60 : 800));
      }
    } finally {
      _aPerseguir = false;
    }
  }

  List<(Campo, int, int)> _planear() {
    final p = painel!;
    final agora = clock.now();
    final plano = <(Campo, int, int)>[];
    for (final c in [...alvos.keys]) {
      final t = alvos[c]!;
      var e = _seg[c];
      if (e == null || e.alvo != t) {
        final ligou = e?.ligou ?? false;
        e = _seg[c] ??= _Seg(t, agora, p.valor(c));
        e
          ..alvo = t
          ..melhor = null
          ..t = agora
          ..voltas = 0
          ..ligou = ligou;
      }
      if (p.incertos.contains(c)) {
        // Leitura incerta (o visor a mudar): espera, mas não para sempre.
        if (agora.difference(e.t) > desiste) {
          alvos.remove(c);
          _seg.remove(c);
          _avisar(textos.avisoVisor);
        }
        continue;
      }
      final r = p.valor(c);
      final foraDeLigado = c == Campo.ventilacao && !p.ligado;
      if ((_porVer[c] ?? 0) > 0) {
        // Toques nossos ainda por aparecer: espera pelo visor (um valor de passagem igual ao alvo não é chegar).
        // Sem ele mexer, dão-se por perdidos.
        final quieto = [_ultimoNosso[c], _mudouEm[c], e.desde].whereType<DateTime>().reduce((a, b) => a.isAfter(b) ? a : b);
        final esquecer = c == Campo.ventilacao && _sinal[c] == -1 ? esquecerVentMenos : esquecerToques;
        if (agora.difference(quieto) < esquecer) continue;
        _porVer[c] = 0;
        e.t = agora; // volta a tentar a partir do que o visor mostra
      }
      if (r == t && !foraDeLigado) {
        alvos.remove(c);
        _seg.remove(c);
        if (e.inicio != t) {
          final s = agora.difference(e.desde).inMilliseconds / 1000;
          _log(TipoRegisto.app,
              textos.regAlvo(c.name, _rotulo(c, e.inicio, p.unidade), _rotulo(c, t, p.unidade), e.toques, textos.dec(s)));
        }
        continue;
      }
      final dist = (t - r).abs();
      if (e.melhor == null || dist < e.melhor!) {
        e
          ..melhor = dist
          ..t = agora
          ..voltas = 0;
      }
      if (e.voltas >= 2 || agora.difference(e.t) > desiste) {
        alvos.remove(c);
        _seg.remove(c);
        _avisar(textos.avisoNaoChegou(_rotulo(c, t, p.unidade), _rotulo(c, r, p.unidade)));
        continue;
      }
      if (foraDeLigado) {
        if (!e.ligou) {
          e
            ..ligou = true
            ..voltas += 1;
          plano.add((c, Kd.ventMais, 1)); // desligado: ventilação + liga; depois recalcula
        }
        continue;
      }
      final s = t > r ? 1 : -1;
      var n = min(dist, lote);
      if (c == Campo.ventilacao && s < 0) {
        // Os Vent. − só se planeiam com nada a caminho, o visor parado há 0,6 s e 1,5 s depois do último Vent. −: um
        // toque à mão a meio conta como nosso no visor atrasado, e um plano feito antes de ele assentar passava do 1.
        final mudou = _mudouEm[c], menos = _ultimoVentMenos;
        if ((_nossos[c] ?? 0) > 0 ||
            (mudou != null && agora.difference(mudou) < const Duration(milliseconds: 600)) ||
            (menos != null && agora.difference(menos) < const Duration(milliseconds: 1500))) {
          continue;
        }
        // O toque que leva a ventilação ao 1 vai sozinho e só com o visor em 2: um − a mais no 1 desligava.
        if (r - n <= 1) n = r > 2 ? r - 2 : 1;
      }
      e.voltas += 1;
      plano.add((c, _tecla(c, s), n));
    }
    return plano;
  }

  static int _tecla(Campo c, int s) => switch (c) {
        Campo.esq => s > 0 ? Kd.esqMais : Kd.esqMenos,
        Campo.dir => s > 0 ? Kd.dirMais : Kd.dirMenos,
        Campo.ventilacao => s > 0 ? Kd.ventMais : Kd.ventMenos,
      };

  /// Manda os toques do plano e espera que acabem. false se algum não foi confirmado.
  Future<bool> _executar(List<(Campo, int, int)> plano) async {
    final sessao = _sessao;
    var tudoFeito = true;
    final futuros = <Future<void>>[];
    for (final (c, kd, n) in plano) {
      _sinal[c] = const {Kd.esqMais, Kd.dirMais, Kd.ventMais}.contains(kd) ? 1 : -1;
      for (var i = 0; i < n; i++) {
        _nossos[c] = (_nossos[c] ?? 0) + 1;
        // Com o Climatronic desligado, o Vent. + só o liga (o número não mexe): não fica nada por ver.
        if (c != Campo.ventilacao || (painel?.ligado ?? true)) _porVer[c] = (_porVer[c] ?? 0) + 1;
        _seg[c]?.toques++;
        futuros.add(_toque(kd).then((feito) {
          if (!feito) tudoFeito = false;
          if (sessao != _sessao) return; // a ligação caiu entretanto
          _nossos[c] = max(0, (_nossos[c] ?? 1) - 1);
          _ultimoNosso[c] = clock.now();
          if (kd == Kd.ventMenos) _ultimoVentMenos = clock.now();
        }));
      }
    }
    await Future.wait(futuros);
    return tudoFeito;
  }

  /// Um toque, contado no progresso se houver um atalho ou favorito a correr.
  Future<bool> _toque(int kd) async {
    final lido = await link.toque(kd);
    if (kd == Kd.ventMenos) _ultimoVentMenos = clock.now();
    final p = progresso;
    if (p != null) {
      progresso = Progresso(p.nome, min(p.feitos + 1, p.total), p.total);
      _notificar();
    }
    return lido;
  }

  // ------------------------------------------------------------------ teclas com LED, AUTO, ligar/desligar

  /// Recirculação, ECON, distribuição, desembaciadores e AUTO: o LED muda logo no ecrã.
  Future<void> tecla(int kd) async {
    if (!ligado) return;
    final l = Led.daTecla(kd) ?? (kd == Kd.autoDir ? Led.auto : null);
    final aceso = l == null ? false : (l == Led.auto ? true : !led(l));
    final id = ++_ledSeq;
    if (l != null) {
      // Enquanto o toque espera na fila, o pedido vale; depois do toque, o painel tem 2 s para o mostrar.
      _ledsPedidos[l] = _PedidoLed(aceso, clock.now().add(const Duration(seconds: 8)), id);
      _ledNosso[l] = clock.now();
    }
    _log(TipoRegisto.app, textos.tecla(kd));
    _notificar();
    final lido = await _toque(kd);
    if (l == null) return;
    final p = _ledsPedidos[l];
    if (p == null || p.id != id) return; // um pedido mais novo tomou conta deste LED
    if (!lido) {
      _ledsPedidos.remove(l);
      _avisar(textos.avisoNaoLeuTecla(textos.tecla(kd)));
    } else {
      p
        ..feito = true
        ..ate = clock.now().add(validadeLed);
      _confirmarLeds();
    }
    _notificar();
  }

  /// Carregar e manter (como no carro: AUTO mantido ~3 s iguala os lados).
  Future<void> manter(int kd) async {
    if (!ligado) return;
    _log(TipoRegisto.app, textos.regTeclaMantida(textos.tecla(kd)));
    final lido = await link.manter(kd);
    if (!lido) _avisar(textos.avisoNaoLeuMantida(textos.tecla(kd)));
  }

  void largar() => link.largar();

  /// Ligado a um ESP32 sem o fecho central (firmware antigo): a app esconde as portas.
  bool get semPortas => ligado && !link.temPortas;

  /// Quanto se espera pelo estado das portas depois de trancar ou destrancar.
  static const confirmacaoPortas = Duration(seconds: 4);

  /// Tranca ou destranca as portas, só com "Permitir trancar e destrancar pela app" ligado (B0 bit 5 das automações:
  /// desligado, o ESP32 ignora a ordem). O resultado confirma-se pelo "carro" (B5 bit 4, a porta do condutor, com CAN)
  /// e não só pela escrita. Trancar corta a energia ao ESP32: a ligação a cair logo a seguir também confirma.
  Future<ResultadoPortas> portas({required bool trancar}) async {
    if (!ligado || !link.temPortas || !auto.config.fechoApp) return ResultadoPortas.naoEnviado;
    _log(TipoRegisto.app, trancar ? textos.regPortasTrancar : textos.regPortasDestrancar);
    final confirmado = Completer<void>();
    void confirmar() {
      if (!confirmado.isCompleted) confirmado.complete();
    }

    // Destrancada só conta com o estado das portas provado nesta ligação (a v12 antiga manda sempre 0);
    // trancada (o bit a 1) já é prova.
    bool confirma(DadosCarro d) => d.temCan && d.trancado == trancar && (trancar || auto.portasConhecidas);
    final subs = [
      link.carro.listen((d) {
        if (confirma(d)) confirmar();
      }),
      link.ligacao.listen((l) {
        if (trancar && l != Ligacao.ligado && l != Ligacao.aLigar) confirmar();
      }),
    ];
    try {
      final escrito = await (trancar ? link.trancarPortas() : link.destrancarPortas());
      if (!escrito) return confirmado.isCompleted ? ResultadoPortas.confirmado : ResultadoPortas.naoEnviado;
      final d = link.ultimoCarro;
      if (d != null && confirma(d)) confirmar(); // já estavam assim
      return await confirmado.future
          .then((_) => ResultadoPortas.confirmado)
          .timeout(confirmacaoPortas, onTimeout: () => ResultadoPortas.semConfirmacao);
    } finally {
      for (final s in subs) {
        unawaited(s.cancel());
      }
    }
  }

  /// "Permitir trancar e destrancar pela app": grava no ESP32 pelo caminho das automações (`ed530006`).
  Future<void> permitirPortas(bool sim) => auto.mudar(auto.config.copyWith(fechoApp: sim));

  Future<void> ligarClima() async {
    if (!ligado) return;
    _log(TipoRegisto.app, textos.regLigar);
    await _toque(Kd.autoEsq);
  }

  /// Desligar = ventilação − até ao 1 e mais um toque (o painel não tem botão de desligar).
  Future<void> desligarClima() => _macro(textos.macroDesligar, (vivo) async {
        for (var tentativa = 0; tentativa < 3 && vivo() && painel!.ligado; tentativa++) {
          if (painel!.ventilacao > 1) {
            definir(Campo.ventilacao, 1);
            await _esperarAlvos(const Duration(seconds: 10), vivo);
          }
          if (!vivo() || !painel!.ligado || painel!.ventilacao != 1) continue;
          await _toque(Kd.ventMenos);
          await _esperar(() => !painel!.ligado, const Duration(milliseconds: 1500), vivo);
        }
      }, total: max(1, (painel?.ventilacao ?? 1)));

  // ------------------------------------------------------------------ atalhos

  void igualar() {
    if (!ligado) return;
    _log(TipoRegisto.app, textos.regIgualar);
    definir(Campo.dir, valor(Campo.esq));
  }

  Future<void> maxCalor() => _maximo(Escala.hi, textos.calorMaximo);

  Future<void> maxFrio() => _maximo(Escala.lo, textos.frioMaximo);

  Future<void> _maximo(int alvo, String nome) {
    final total = (valor(Campo.esq) - alvo).abs() + (valor(Campo.dir) - alvo).abs();
    return _macro(nome, (vivo) async {
      definir(Campo.esq, alvo);
      definir(Campo.dir, alvo);
      await _esperarAlvos(const Duration(seconds: 30), vivo);
    }, total: max(1, total));
  }

  // ------------------------------------------------------------------ bancos

  Future<void> banco(Lado l, int nivel) async {
    if (!ligado || !painel!.temBancos) return;
    final n = nivel.clamp(0, Escala.bancoMax);
    _log(TipoRegisto.app, textos.regBanco(l.name, n == 0 ? textos.desligadoMinusculo : textos.nivelMinusculo(n)));
    if (n == 0 && _temporizadores.containsKey(l)) temporizador(l, null);
    await link.banco(l, n);
  }

  /// Desliga o banco ao fim de [minutos]; null cancela.
  void temporizador(Lado l, int? minutos) {
    _temporizadores.remove(l)?.cancel();
    fimTemporizador.remove(l);
    if (minutos != null && ligado) {
      final d = Duration(minutes: minutos);
      fimTemporizador[l] = clock.now().add(d);
      _temporizadores[l] = Timer(d, () {
        _temporizadores.remove(l);
        fimTemporizador.remove(l);
        _log(TipoRegisto.app, textos.regTemporizadorFim(l.name));
        unawaited(banco(l, 0));
        _notificar();
      });
      _log(TipoRegisto.app, textos.regTemporizador(l.name, minutos));
    }
    _notificar();
  }

  // ------------------------------------------------------------------ favoritos

  Future<void> guardarFavorito(Favorito f) async {
    final i = favoritos.indexWhere((x) => x.id == f.id);
    favoritos = [...favoritos];
    if (i >= 0) {
      favoritos[i] = f;
    } else {
      favoritos.add(f);
    }
    await arquivo.escrever(_kFavoritos, Favorito.codificar(favoritos));
    _notificar();
    auto._favoritoGuardado(f.id);
    if (f.id == arranqueId) await _marcarPorEnviar(); // o carro fica com os valores novos
  }

  Future<void> apagarFavorito(String id) async {
    favoritos = favoritos.where((f) => f.id != id).toList();
    await arquivo.escrever(_kFavoritos, Favorito.codificar(favoritos));
    _notificar();
    auto._favoritoApagado(id);
    if (arranqueId == id) await escolherArranque(null);
  }

  /// O estado atual do painel como favorito (todos os campos marcados).
  Favorito atualComoFavorito(String id, String nome) {
    final p = painel!;
    return Favorito(
      id: id,
      nome: nome,
      esq: p.incertos.contains(Campo.esq) ? null : p.esq,
      dir: p.incertos.contains(Campo.dir) ? null : p.dir,
      ventilacao: p.auto ? Favorito.ventAuto : (p.incertos.contains(Campo.ventilacao) ? null : p.ventilacao),
      leds: {for (final l in Led.values) if (l != Led.auto && !(p.auto && Led.distribuicao.contains(l))) l: p.leds.contains(l)},
      bancos: p.temBancos ? {for (final l in Lado.values) l: p.bancos[l]?.nivel ?? 0} : const {},
    );
  }

  /// Toques que faltam para o painel ficar como o favorito (estimativa para o progresso).
  int toquesPara(Favorito f) {
    final p = painel;
    if (p == null) return 0;
    var n = 0;
    if (!p.ligado) n++;
    if (f.esq != null) n += (f.esq! - p.esq).abs();
    if (f.dir != null) n += (f.dir! - p.dir).abs();
    if (f.auto && !p.auto) n++;
    if (f.ventilacao != null && !f.auto) n += (f.ventilacao! - p.ventilacao).abs();
    for (final e in f.leds.entries) {
      if (p.leds.contains(e.key) != e.value) n++;
    }
    return n;
  }

  Future<void> aplicar(Favorito f) {
    if (ligado && !painel!.temBancos && f.esq == null && f.dir == null && f.ventilacao == null && f.leds.isEmpty) {
      _avisar(textos.avisoSemBancos(textos.favorito(f)));
      return Future.value();
    }
    final total = max(1, toquesPara(f));
    final inicio = clock.now();
    final nome = textos.favorito(f);
    return _macro(nome, (vivo) async {
      // 1. Ligar, se for preciso (AUTO liga; ventilação + liga sem mudar o nível).
      if (!painel!.ligado && (f.ventilacao != null || f.leds.values.any((v) => v))) {
        await _toque(f.auto ? Kd.autoEsq : Kd.ventMais);
        await _esperar(() => painel!.ligado, const Duration(milliseconds: 1500), vivo);
      }
      if (!vivo()) return;
      // 2. AUTO antes da distribuição (a distribuição apaga o AUTO).
      if (f.auto && !painel!.auto) {
        await _toque(Kd.autoEsq);
        await _esperar(() => painel!.auto, const Duration(milliseconds: 1500), vivo);
      }
      // 3. LEDs: primeiro os que acendem, depois os que apagam (o último botão da distribuição aceso não
      //    se apaga); um de cada vez, à espera de o painel o mostrar (os LEDs são reescritos a cada ~1 s).
      final leds = [...f.leds.entries.where((e) => e.value), ...f.leds.entries.where((e) => !e.value)];
      for (final e in leds) {
        if (!vivo()) return;
        if (painel!.leds.contains(e.key) == e.value) continue;
        _ledNosso[e.key] = clock.now();
        await _toque(e.key.kd);
        await _esperar(() => painel!.leds.contains(e.key) == e.value, const Duration(milliseconds: 1500), vivo);
      }
      if (!vivo()) return;
      // 4. Ventilação manual com o painel em AUTO: um passo de ventilação sai do AUTO; o alvo acerta o nível.
      final vent = f.ventilacao;
      if (vent != null && !f.auto && painel!.auto) {
        final v = painel!.ventilacao;
        await _toque(vent > v || v < Escala.ventMax ? Kd.ventMais : Kd.ventMenos);
        await _esperar(() => !painel!.auto, const Duration(milliseconds: 1500), vivo);
        if (!vivo()) return;
      }
      // 5. Temperaturas e ventilação: alvos, como o − / +.
      if (f.esq != null) definir(Campo.esq, f.esq!);
      if (f.dir != null) definir(Campo.dir, f.dir!);
      if (vent != null && !f.auto) definir(Campo.ventilacao, vent);
      // 6. Bancos, pelo mesmo caminho do ecrã (cancela o temporizador quando desliga).
      if (painel!.temBancos) {
        for (final e in f.bancos.entries) {
          if (!vivo()) return;
          final b = painel!.bancos[e.key];
          if (b?.nivel != e.value || b?.dono != Dono.app) await banco(e.key, e.value);
        }
      }
      await _esperarAlvos(const Duration(seconds: 30), vivo);
      if (!vivo()) return;
      final falta = _diferencas(f);
      final s = textos.dec(clock.now().difference(inicio).inMilliseconds / 1000);
      if (falta.isEmpty) {
        _log(TipoRegisto.app, textos.regAplicado(nome, s));
      } else {
        _avisar(textos.avisoFaltou(nome, falta.join(', ')));
      }
    }, total: total);
  }

  List<String> _diferencas(Favorito f) {
    final p = painel!;
    final u = p.unidade;
    return [
      if (f.esq != null && p.incertos.contains(Campo.esq)) textos.faltaSemLeitura(Lado.esq.name)
      else if (f.esq != null && p.esq != f.esq) textos.faltaTemp(Lado.esq.name, textos.temp(p.esq, u)),
      if (f.dir != null && p.incertos.contains(Campo.dir)) textos.faltaSemLeitura(Lado.dir.name)
      else if (f.dir != null && p.dir != f.dir) textos.faltaTemp(Lado.dir.name, textos.temp(p.dir, u)),
      if (f.auto && !p.auto) 'AUTO',
      if (f.ventilacao != null && !f.auto && p.auto) textos.faltaVentManual
      else if (f.ventilacao != null && !f.auto && p.ventilacao != f.ventilacao) textos.faltaVent(p.ventilacao),
      for (final e in f.leds.entries)
        if (p.leds.contains(e.key) != e.value) textos.ledCurto(e.key),
      if (p.temBancos)
        for (final e in f.bancos.entries)
          if (p.bancos[e.key]?.nivel != e.value) textos.faltaBanco(e.key.name),
    ];
  }

  // ------------------------------------------------------------------ utilitários

  /// Corre um atalho ou favorito. [corpo] recebe `vivo()`: falso quando a ligação caiu ou outro atalho
  /// tomou o lugar; o corpo tem de parar logo que `vivo()` seja falso.
  Future<void> _macro(String nome, Future<void> Function(bool Function() vivo) corpo, {required int total}) async {
    if (!ligado || _macroAtiva) return;
    final id = ++_macroId, sessao = _sessao;
    bool vivo() => !_fechado && ligado && _sessao == sessao && _macroId == id;
    _macroAtiva = true;
    progresso = Progresso(nome, 0, total);
    _log(TipoRegisto.app, nome);
    _notificar();
    try {
      await corpo(vivo);
    } finally {
      if (_macroId == id) {
        _macroAtiva = false;
        progresso = null;
        _notificar();
      }
    }
  }

  Future<void> _esperarAlvos(Duration limite, bool Function() vivo) => _esperar(() => alvos.isEmpty, limite, vivo);

  Future<void> _esperar(bool Function() feito, Duration limite, bool Function() vivo) async {
    final fim = clock.now().add(limite);
    while (vivo() && !feito() && clock.now().isBefore(fim)) {
      await Future<void>.delayed(const Duration(milliseconds: 50));
    }
  }

  String _rotulo(Campo c, int i, Unidade u) => c == Campo.ventilacao ? '$i' : textos.tempUnidade(i, u);

  @override
  void dispose() {
    _fechado = true;
    for (final s in _subs) {
      s.cancel();
    }
    _timerLeds?.cancel();
    for (final t in _temporizadores.values) {
      t.cancel();
    }
    auto._fechar();
    _avisos.close();
    idioma.dispose();
    modoAr.dispose();
    super.dispose();
  }
}
