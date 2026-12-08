part of 'controlador.dart';

/// Uma configuração guardada no ESP32 e escolhida na app, sincronizada com o mesmo cuidado do arranque:
/// fila única com o arranque, revisão por escolha (uma leitura antiga não apaga uma escolha nova),
/// confirmação lendo de volta e o pendente preso ao carro a que se destina.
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
  }) {
    para = c.arquivo.ler('${k}_por_enviar');
    porEnviar = para != null;
    final b = c.arquivo.ler('${k}_carro');
    if (b != null) noCarro = deBytes([for (final x in b.split(',')) int.tryParse(x) ?? 0]);
  }

  final Controlador c;
  final String k;
  final Future<T?> Function() ler;
  final Future<bool> Function(T) gravar;

  /// O que a app quer no carro (já normalizado como o ESP32 o devolve).
  final T Function() escolhido;

  /// Ao ligar, sem nada por enviar: a app passa a mostrar o que o carro tem.
  final void Function(T) adotar;
  final List<int> Function(T) bytes;
  final T? Function(List<int>) deBytes;
  final void Function(bool suportado) aoFalhar;
  final void Function(T) aoConfirmar;

  int rev = 0;
  bool porEnviar = false;
  String? para;
  T? noCarro;

  /// null = ainda não se sabe; false = o ESP32 ligado não tem esta característica.
  bool? suportado;

  bool get _paraEste => para == null || para!.isEmpty || para == c.ultimoId;

  bool _igual(T a, T b) {
    final x = bytes(a), y = bytes(b);
    if (x.length != y.length) return false;
    for (var i = 0; i < x.length; i++) {
      if (x[i] != y[i]) return false;
    }
    return true;
  }

  /// Ao ligar: envia o que ficou por enviar para este carro, ou lê o que o carro tem.
  Future<void> sincronizar({bool Function()? saltar}) => c._naFila(() async {
        if (saltar?.call() ?? false) return;
        final sessao = c._sessao, r = rev;
        if (porEnviar && _paraEste) return _enviar(sessao, avisar: false);
        final v = await ler();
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
    porEnviar = true;
    para = c.ultimoId;
    await guardar();
    c._notificar();
    await c._naFila(() => _enviar(c._sessao, avisar: true));
  }

  Future<void> guardar() async {
    await c.arquivo.escrever('${k}_por_enviar', porEnviar ? (para ?? '') : null);
    await c.arquivo.escrever('${k}_carro', noCarro == null ? null : bytes(noCarro as T).join(','));
  }

  Future<void> _enviar(int sessao, {required bool avisar}) async {
    if (!porEnviar) return; // um envio anterior já levou a escolha mais recente
    if (c.ligacao != EstadoLigacao.ligado || sessao != c._sessao || !_paraEste) return; // fica por enviar
    final r = rev;
    final a = escolhido();
    final escrito = await gravar(a);
    final lido = await ler();
    if (sessao != c._sessao) return;
    suportado = lido != null;
    if (lido != null) noCarro = lido;
    if (!escrito || lido == null || !_igual(lido, a)) {
      if (avisar || suportado!) aoFalhar(suportado!); // ao ligar, firmware antigo não é motivo de aviso
      await guardar();
      c._notificar();
      return;
    }
    if (r == rev) porEnviar = false; // uma escolha mais nova continua por enviar
    await guardar();
    aoConfirmar(a);
    c._notificar();
    if (r != rev) await _enviar(sessao, avisar: avisar);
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
      ler: _c.link.lerAutomacoes,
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
    _recuperarViagem();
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
