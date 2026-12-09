part of 'controlador.dart';

/// Uma configuração guardada no ESP32 e escolhida na app: fila única com o arranque, revisão por escolha (uma
/// leitura antiga não apaga uma escolha nova) e confirmação lendo de volta.
///
/// Uma escolha que ainda não chegou ao carro fica guardada com os seus valores e o carro a que se destina
/// (`''` = o primeiro que ligar). Ligar a outro carro (o simulado, por exemplo) mostra o que esse tem e não mexe
/// na escolha que espera pelo outro; quando ele volta, recebe exatamente o que se escolheu para ele.
class _Sinc<T extends Object> {
  _Sinc(
    this.c,
    this.k, {
    required this.ler,
    required this.gravar,
    required this.escolhido,
    required this.adotar,
    required this.bytes,
    required this.deBytes,
    required this.aoFalhar,
    required this.aoConfirmar,
    this.confere,
  }) {
    final b = c.arquivo.ler('${k}_carro');
    if (b != null) noCarro = deBytes(_numeros(b));
    final s = c.arquivo.ler('${k}_pendentes');
    if (s == null) return;
    for (final e in s.split(';')) {
      final i = e.indexOf('=');
      final v = i < 0 ? null : deBytes(_numeros(e.substring(i + 1)));
      if (v != null) _pend[e.substring(0, i)] = v;
    }
  }

  /// Uma escolha por enviar guardada por uma versão anterior da app (só o carro; os valores eram os do ecrã).
  /// À parte do construtor: [escolhido] pode precisar deste [_Sinc] já criado.
  void migrar() {
    final para = c.arquivo.ler('${k}_por_enviar');
    if (para == null || c.arquivo.ler('${k}_pendentes') != null) return;
    _pend[para] = escolhido();
    unawaited(guardar());
  }

  /// Espera antes de ler outra vez quando a primeira leitura não deu nada.
  static const releitura = Duration(milliseconds: 500);

  static List<int> _numeros(String s) => [for (final x in s.split(',')) int.tryParse(x) ?? 0];

  final Controlador c;
  final String k;
  final Future<T?> Function() ler;
  final Future<bool> Function(T) gravar;

  /// O que o ecrã mostra agora (já normalizado como o ESP32 o devolve): é isto que uma escolha nova guarda.
  final T Function() escolhido;

  /// O ecrã passa a mostrar isto: o que o carro ligado tem, ou o que se lhe vai enviar.
  final void Function(T) adotar;
  final List<int> Function(T) bytes;
  final T? Function(List<int>) deBytes;
  final void Function(bool suportado) aoFalhar;
  final void Function(T) aoConfirmar;

  /// O que o carro devolveu confirma o que se escreveu? Por omissão, os mesmos bytes.
  final bool Function(T escrito, T lido)? confere;

  int rev = 0;
  T? noCarro;

  /// As escolhas por enviar, por carro.
  final Map<String, T> _pend = {};

  /// null = ainda não se sabe; false = o ESP32 ligado não tem esta característica.
  bool? suportado;

  /// Há uma escolha à espera de chegar a um carro (a este ou a outro).
  bool get porEnviar => _pend.isNotEmpty;

  /// A escolha que vai para o carro ligado: a feita sem carro conhecido (se houver, é a mais recente: uma escolha
  /// com carro apaga-a) ou a feita para ele.
  String? get _chaveEste {
    if (_pend.containsKey('')) return '';
    final id = c.ultimoId;
    return id != null && _pend.containsKey(id) ? id : null;
  }

  bool _igual(T a, T b) {
    final x = bytes(a), y = bytes(b);
    if (x.length != y.length) return false;
    for (var i = 0; i < x.length; i++) {
      if (x[i] != y[i]) return false;
    }
    return true;
  }

  /// Lê; se não der nada, lê outra vez (no Android, o GATT ocupado faz falhar uma leitura de vez em quando).
  Future<T?> _lerDuasVezes(int sessao) async {
    final v = await ler();
    if (v != null || sessao != c._sessao) return v;
    await Future<void>.delayed(releitura);
    return sessao == c._sessao ? ler() : null;
  }

  /// Ao ligar: envia o que ficou por enviar para este carro, ou lê o que o carro tem.
  Future<void> sincronizar({bool Function()? saltar}) => c._naFila(() async {
        if (saltar?.call() ?? false) return;
        final sessao = c._sessao, r = rev;
        final chave = _chaveEste;
        if (chave != null) {
          adotar(_pend[chave]!); // o ecrã mostra o que se escolheu para este carro, não o do último
          c._notificar();
          return _enviar(sessao, avisar: false);
        }
        final v = await _lerDuasVezes(sessao); // só à segunda se dá a característica por ausente
        if (sessao != c._sessao || r != rev) return; // ligação nova ou escolha nova entretanto
        suportado = v != null;
        if (v != null) {
          noCarro = v;
          adotar(v);
          await guardar();
        }
        c._notificar();
      });

  /// Uma escolha nova: fica guardada no telemóvel e vai para o carro (agora ou na próxima ligação).
  Future<void> marcar() async {
    rev++;
    final id = c.ultimoId;
    if (id != null) _pend.remove(''); // este é o carro que a escolha sem carro esperava
    _pend[id ?? ''] = escolhido();
    await guardar();
    c._notificar();
    await c._naFila(() => _enviar(c._sessao, avisar: true));
  }

  Future<void> guardar() async {
    final p = [for (final e in _pend.entries) '${e.key}=${bytes(e.value).join(',')}'];
    await c.arquivo.escrever('${k}_pendentes', p.isEmpty ? null : p.join(';'));
    await c.arquivo.escrever('${k}_por_enviar', null); // o formato antigo
    await c.arquivo.escrever('${k}_carro', noCarro == null ? null : bytes(noCarro as T).join(','));
  }

  Future<void> _enviar(int sessao, {required bool avisar}) async {
    final chave = _chaveEste;
    if (chave == null) return; // nada para este carro (um envio anterior já levou a escolha mais recente)
    if (c.ligacao != EstadoLigacao.ligado || sessao != c._sessao) return; // fica por enviar
    final a = _pend[chave]!, r = rev;
    final escrito = await gravar(a);
    final lido = await _lerDuasVezes(sessao);
    if (sessao != c._sessao) return;
    suportado = lido != null || escrito; // escreveu-se: a característica existe, só a leitura falhou
    if (lido != null) noCarro = lido;
    if (!escrito || lido == null || !(confere?.call(a, lido) ?? _igual(lido, a))) {
      if (avisar || suportado!) aoFalhar(suportado!); // ao ligar, firmware antigo não é motivo de aviso
      await guardar();
      c._notificar();
      return;
    }
    final atual = _pend[chave];
    final maisNova = atual != null && !_igual(atual, a); // escolhida enquanto esta ia a caminho
    if (!maisNova) {
      _pend.remove(chave);
      // A deste carro era mais antiga que a feita sem carro; uma feita entretanto (rev mudou) é mais nova: fica.
      if (chave == '' && r == rev) _pend.remove(c.ultimoId);
    }
    await guardar();
    aoConfirmar(a);
    c._notificar();
    if (maisNova) await _enviar(sessao, avisar: avisar);
  }
}

/// As automações do ESP32, os favoritos frio e quente, os sinais do carro e as viagens.
class Automatismos {
  Automatismos._(this._c) {
    final b = _c.arquivo.ler(_kConfig);
    if (b != null) config = Automacoes.deBytes([for (final x in b.split(',')) int.tryParse(x) ?? 0]) ?? config;
    for (final t in ArranqueTemp.values) {
      final id = _c.arquivo.ler(_kTemp(t));
      _temp[t] = id == null || id.isEmpty ? null : id;
    }
    _sAuto = _Sinc<Automacoes>(
      _c,
      'automacoes',
      ler: () async {
        final sessao = _c._sessao;
        final v = await _c.link.lerAutomacoes();
        if (v != null && v.fechoApp && sessao == _c._sessao) _fechoProvado = true;
        return v;
      },
      gravar: _c.link.guardarAutomacoes,
      escolhido: () => config.normalizada,
      adotar: (a) {
        config = a;
        unawaited(_c.arquivo.escrever(_kConfig, a.bytes().join(',')));
      },
      bytes: (a) => a.bytes(),
      deBytes: Automacoes.deBytes,
      aoFalhar: (s) => _c._avisar(s ? _c.textos.autoNaoConfirmou : _c.textos.autoNaoTem),
      aoConfirmar: (a) => _c._log(TipoRegisto.app, _c.textos.regAutomacoes(a.ligadas.length)),
      // A v12 antiga não tem o interruptor do fecho (B0 bit 5): devolve-o a 0 e grava o resto. Não é falha; o
      // interruptor vale nesta ligação e esse firmware tranca e destranca sem olhar para ele.
      confere: (escrito, lido) =>
          _mesmos(escrito, lido) || (escrito.fechoApp && !lido.fechoApp && _mesmos(escrito.copyWith(fechoApp: false), lido)),
    );
    for (final t in ArranqueTemp.values) {
      _sTemp[t] = _Sinc<Arranque>(
        _c,
        'arranque_${t.name}',
        ler: () => _c.link.lerArranqueTemp(t),
        gravar: (a) => _c.link.guardarArranqueTemp(t, a),
        escolhido: () => _arranqueDe(t),
        adotar: (a) => _adotarTemp(t, a),
        bytes: (a) => a.bytes(),
        deBytes: Arranque.deBytes,
        aoFalhar: (s) {
          if (s) _c._avisar(_c.textos.autoNaoConfirmouTemp); // sem a característica, o aviso das automações chega
        },
        aoConfirmar: (a) => _c._log(TipoRegisto.app, _c.textos.regAutoTemp(t, a.ativo ? nomeTemp(t) : null)),
      );
    }
    _sAuto.migrar();
    for (final s in _sTemp.values) {
      s.migrar();
    }
    _recuperarViagem();
  }

  static bool _mesmos(Automacoes a, Automacoes b) {
    final x = a.bytes(), y = b.bytes();
    return x.length == y.length && [for (var i = 0; i < x.length; i++) x[i] == y[i]].every((v) => v);
  }

  static const _kConfig = 'automacoes';
  static String _kTemp(ArranqueTemp t) => 'arranque_${t.name}_favorito';
  static const _kViagemAtual = 'viagem_atual';
  static const _checkpoint = Duration(minutes: 1);

  final Controlador _c;
  late final _Sinc<Automacoes> _sAuto;
  final Map<ArranqueTemp, _Sinc<Arranque>> _sTemp = {};
  final Map<ArranqueTemp, String?> _temp = {};

  /// A configuração escolhida (a do carro, depois de ligar, se não houver nada por enviar).
  Automacoes config = const Automacoes();

  /// Os últimos sinais do carro desta ligação (null = sem dados ou firmware sem eles).
  DadosCarro? carro;

  /// Esta ligação já mostrou que o ESP32 dá o estado das portas (B5 bit 4 do "carro"): leu-se das automações o
  /// interruptor do fecho ligado (só o firmware que o tem o guarda) ou viu-se "trancada". Um 0 sozinho não prova
  /// nada: a v12 antiga não tem o bit e manda sempre 0.
  bool _fechoProvado = false;

  /// O estado das portas pode mostrar-se (null nos sinais = não se sabe).
  bool get portasConhecidas => _fechoProvado && (carro?.temCan ?? false);

  /// false = o ESP32 ligado não tem automações (a app esconde-as); null = ainda não se sabe.
  bool? get suportadas => _sAuto.suportado;

  bool get porEnviar => _sAuto.porEnviar || _sTemp.values.any((s) => s.porEnviar);
  bool get noCarro => _sAuto.noCarro != null;

  /// O que o carro está a fazer sozinho agora.
  Set<ACorrer> get aCorrer => carro?.aCorrer ?? const {};

  bool ligada(Automacao a) => config.ligada(a);

  Future<void> ligar(Automacao a, bool sim) => mudar(config.com(a, sim));

  Future<void> mudar(Automacoes a) async {
    config = a.normalizada;
    final envio = _sAuto.marcar(); // a revisão sobe já: uma leitura a meio não apaga esta escolha
    await _c.arquivo.escrever(_kConfig, config.bytes().join(','));
    await envio;
  }

  // ------------------------------------------------------------------ favoritos frio e quente

  /// O favorito escolhido: null = não fazer nada; [Controlador.arranqueOutro] = o carro tem outra coisa.
  String? temp(ArranqueTemp t) => _temp[t];

  String? nomeTemp(ArranqueTemp t) {
    final id = _temp[t];
    if (id == Controlador.arranqueOutro) return _c.textos.motorOutra;
    final f = _c.favoritos.where((f) => f.id == id).firstOrNull;
    return f == null ? null : _c.textos.favorito(f);
  }

  Future<void> escolherTemp(ArranqueTemp t, String? id) async {
    _temp[t] = id;
    final envio = _sTemp[t]!.marcar();
    await _c.arquivo.escrever(_kTemp(t), id ?? '');
    await envio;
  }

  Arranque _arranqueDe(ArranqueTemp t) {
    final id = _temp[t], espera = _c.arranqueEspera;
    if (id == null) return Arranque.nada.comEspera(espera);
    if (id == Controlador.arranqueOutro) return (_sTemp[t]!.noCarro ?? Arranque.nada).comEspera(espera);
    final f = _c.favoritos.where((f) => f.id == id).firstOrNull;
    return f == null ? Arranque.nada.comEspera(espera) : Arranque.deFavorito(f, esperaS: espera);
  }

  void _adotarTemp(ArranqueTemp t, Arranque a) {
    final atual = _c.favoritos.where((f) => f.id == _temp[t]).firstOrNull;
    _temp[t] = !a.ativo
        ? null
        : (atual != null && a.corresponde(atual))
            ? atual.id
            : (_c.favoritos.where(a.corresponde).firstOrNull?.id ?? Controlador.arranqueOutro);
    unawaited(_c.arquivo.escrever(_kTemp(t), _temp[t] ?? ''));
  }

  // ------------------------------------------------------------------ ganchos do controlador

  void _aoLigar() {
    _fechoProvado = false;
    _sAuto.suportado = null; // pode ser outro carro ou firmware novo
    for (final s in _sTemp.values) {
      s.suportado = null;
    }
    unawaited(_sAuto.sincronizar());
    for (final s in _sTemp.values) {
      unawaited(s.sincronizar(saltar: () => _sAuto.suportado == false)); // o mesmo firmware: não vale a pena
    }
    _comecarViagem();
  }

  void _aoCair() {
    _fechoProvado = false;
    carro = null;
    unawaited(_acabarViagem());
  }

  /// Um favorito foi editado: se for o frio ou o quente, o carro fica com os valores novos.
  void _favoritoGuardado(String id) {
    for (final t in ArranqueTemp.values) {
      if (_temp[t] == id) unawaited(_sTemp[t]!.marcar());
    }
  }

  void _favoritoApagado(String id) {
    for (final t in ArranqueTemp.values) {
      if (_temp[t] == id) unawaited(escolherTemp(t, null));
    }
  }

  /// A espera do arranque vale também para o frio e o quente.
  void _esperaMudou() {
    for (final t in ArranqueTemp.values) {
      if (_temp[t] != null) unawaited(_sTemp[t]!.marcar());
    }
  }

  void _noCarro(DadosCarro d) {
    if (_c.ligacao != EstadoLigacao.ligado) return;
    final antes = carro?.aCorrer ?? const <ACorrer>{};
    carro = d;
    if (d.temCan && d.trancado) _fechoProvado = true;
    for (final a in ACorrer.values) {
      if (a == ACorrer.arranque || antes.contains(a) == d.aCorrer.contains(a)) continue; // o arranque já vai no registo
      _c._log(TipoRegisto.painel, _c.textos.regACorrer(a, d.aCorrer.contains(a)));
    }
    _viagem?.amostra(clock.now(), carro: d);
    _c._notificar();
  }

  void _noEstado(EstadoPainel p) => _viagem?.amostra(clock.now(), painel: p);

  void _fechar() {
    _timerViagem?.cancel();
    final v = _viagem;
    if (v != null) unawaited(_c.arquivo.escrever(_kViagemAtual, jsonEncode(_rascunho(v, clock.now()))));
  }

  // ------------------------------------------------------------------ viagens (estatísticas, só no telemóvel)

  GravadorViagem? _viagem;
  String? _chaveViagem;
  Timer? _timerViagem;

  /// As viagens do carro simulado ficam à parte, para não estragarem as do carro verdadeiro.
  String get chaveViagens => _c.ultimoId == PainelSimulado.id ? 'viagens_sim' : 'viagens';

  /// As viagens guardadas, já sem as de há mais de 12 meses.
  List<Viagem> viagens() => Estatisticas.podar(Estatisticas.ler(_c.arquivo, chaveViagens), clock.now());

  Future<void> apagarViagens() async {
    await _c.arquivo.escrever(chaveViagens, null);
    _c._notificar();
  }

  /// Para o simulador: viagens inventadas, para se ver o ecrã das estatísticas.
  Future<void> inventarViagens(List<Viagem> vs) async {
    final todas = Estatisticas.podar([...viagens(), ...vs], clock.now());
    await Estatisticas.guardar(_c.arquivo, chaveViagens, todas);
    _c._notificar();
  }

  void _comecarViagem() {
    unawaited(_acabarViagem());
    final agora = clock.now();
    _viagem = GravadorViagem(agora);
    _chaveViagem = chaveViagens;
    _viagem!.amostra(agora, painel: _c.painel);
    _timerViagem = Timer.periodic(_checkpoint, (_) {
      final v = _viagem;
      if (v != null) unawaited(_c.arquivo.escrever(_kViagemAtual, jsonEncode(_rascunho(v, clock.now()))));
    });
  }

  Map<String, Object?> _rascunho(GravadorViagem v, DateTime t) => {'k': _chaveViagem, 'v': v.fechar(t).toJson()};

  Future<void> _acabarViagem() async {
    _timerViagem?.cancel();
    _timerViagem = null;
    final v = _viagem, k = _chaveViagem;
    _viagem = null;
    if (v == null || k == null) return;
    final agora = clock.now();
    await _c.arquivo.escrever(_kViagemAtual, null);
    await Estatisticas.juntar(_c.arquivo, k, v.fechar(agora), agora);
  }

  /// A app fechou a meio de uma viagem: fica com o que foi guardado no último minuto.
  void _recuperarViagem() {
    final s = _c.arquivo.ler(_kViagemAtual);
    if (s == null) return;
    unawaited(() async {
      try {
        final j = (jsonDecode(s) as Map).cast<String, Object?>();
        final v = Viagem.fromJson((j['v']! as Map).cast<String, Object?>());
        await Estatisticas.juntar(_c.arquivo, j['k']! as String, v, clock.now());
      } catch (_) {}
      await _c.arquivo.escrever(_kViagemAtual, null);
    }());
  }
}
