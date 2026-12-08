import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../controlo/automacoes.dart';
import '../controlo/controlador.dart';
import '../l10n/textos.dart';
import '../painel/carro.dart';
import '../textos/automacoes.dart';
import 'tema.dart';

Future<void> abrirAutomacoes(BuildContext context, Controlador c) =>
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => EcraAutomacoes(c: c)));

/// As automações pela ordem em que correm: ao ligar o motor (arejar, arranque, aquecimento e
/// desembaciador) e depois, com o motor a trabalhar, a porta ou o vidro aberto.
class EcraAutomacoes extends StatelessWidget {
  const EcraAutomacoes({super.key, required this.c});

  final Controlador c;

  static const aoLigar = [Automacao.arejar, Automacao.favoritoTemp, Automacao.aquecimento, Automacao.desembaciador];

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: ListenableBuilder(
        listenable: c,
        builder: (context, _) {
          final semFirmware = c.ligado && c.auto.suportadas == false;
          return ListView(
            padding: const EdgeInsets.fromLTRB(8, 4, 20, 32),
            children: [
              Align(
                alignment: Alignment.centerLeft,
                child: IconButton(
                  icon: const Icon(Icons.arrow_back, color: Cor.tinta),
                  tooltip: MaterialLocalizations.of(context).backButtonTooltip,
                  onPressed: () => Navigator.of(context).maybePop(),
                ),
              ),
              Padding(
                padding: const EdgeInsets.only(left: 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(AppLocalizations.of(context).autoTitulo, style: archivo(28, largura: 115, peso: 700)),
                    const SizedBox(height: 6),
                    Text(AppLocalizations.of(context).autoIntro, style: archivo(15, largura: 95, cor: Cor.nevoa, altura: 1.35)),
                    const SizedBox(height: 10),
                    _Estado(c: c),
                    if (!semFirmware) ...[
                      const SizedBox(height: 22),
                      _Seccao(AppLocalizations.of(context).autoSeccaoAoLigar),
                      for (final (i, a) in aoLigar.indexed) _Cartao(c: c, a: a, passo: i + 1),
                      const SizedBox(height: 14),
                      _Seccao(AppLocalizations.of(context).autoSeccaoSempre),
                      _Cartao(c: c, a: Automacao.compressor),
                    ],
                  ],
                ),
              ),
            ],
          );
        },
      ),
    ),
  );
}

class _Estado extends StatelessWidget {
  const _Estado({required this.c});

  final Controlador c;

  @override
  Widget build(BuildContext context) {
    final (texto, cor) = c.ligado && c.auto.suportadas == false
        ? (AppLocalizations.of(context).autoSemFirmware, Cor.brasa)
        : c.auto.porEnviar
        ? (AppLocalizations.of(context).autoPorEnviar, Cor.nevoa)
        : c.auto.noCarro
        ? (AppLocalizations.of(context).autoGuardadas, Cor.gelo)
        : (AppLocalizations.of(context).autoSemLigacao, Cor.nevoa);
    return Text(texto, style: archivo(13.5, largura: 92, cor: cor, altura: 1.35));
  }
}

class _Seccao extends StatelessWidget {
  const _Seccao(this.texto);

  final String texto;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(left: 4, bottom: 10),
    child: Text(texto, style: archivo(15, largura: 85, peso: 500, cor: Cor.nevoa)),
  );
}

/// Que cor tem cada automação: quente (brasa), frio (gelo) ou as duas.
Color _marca(Automacao a) => switch (a) {
  Automacao.arejar || Automacao.aquecimento => Cor.brasa,
  Automacao.desembaciador || Automacao.compressor => Cor.gelo,
  Automacao.favoritoTemp => Cor.morno,
};

ACorrer? _correr(Automacao a) => switch (a) {
  Automacao.arejar => ACorrer.arejar,
  Automacao.aquecimento => ACorrer.aquecimento,
  Automacao.desembaciador => ACorrer.desembaciador,
  Automacao.compressor => ACorrer.compressorPausado,
  Automacao.favoritoTemp => null,
};

class _Cartao extends StatelessWidget {
  const _Cartao({required this.c, required this.a, this.passo});

  final Controlador c;
  final Automacao a;
  final int? passo;

  @override
  Widget build(BuildContext context) {
    final cfg = c.auto.config;
    final ligada = cfg.ligada(a);
    final aCorrer = _correr(a) != null && c.auto.aCorrer.contains(_correr(a));
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: Cor.consola,
        borderRadius: BorderRadius.circular(22),
        clipBehavior: Clip.antiAlias,
        child: AnimatedContainer(
          duration: semAnimacoes(context) ? Duration.zero : const Duration(milliseconds: 250),
          decoration: BoxDecoration(
            border: Border(left: BorderSide(color: ligada ? _marca(a) : Cor.tinta.withValues(alpha: 0.08), width: 4)),
          ),
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 8, 16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    if (passo != null) ...[
                      Text('$passo', style: archivo(15, largura: 120, peso: 700, cor: ligada ? _marca(a) : Cor.nevoa)),
                      const SizedBox(width: 10),
                    ],
                    Expanded(child: Text(AppLocalizations.of(context).nomeAutomacao(a), style: archivo(17, peso: 650))),
                    if (aCorrer) ...[const PontoACaminho(cor: Cor.gelo, tamanho: 8), const SizedBox(width: 6)],
                    Switch(
                      value: ligada,
                      activeThumbColor: Cor.cabine,
                      activeTrackColor: Cor.tinta,
                      onChanged: (v) {
                        HapticFeedback.selectionClick();
                        c.auto.ligar(a, v);
                      },
                    ),
                  ],
                ),
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: Text(
                    AppLocalizations.of(context).fraseAutomacao(a, cfg),
                    style: archivo(14, largura: 94, cor: ligada ? Cor.tinta.withValues(alpha: 0.82) : Cor.nevoa, altura: 1.38),
                  ),
                ),
                AnimatedSize(
                  duration: semAnimacoes(context) ? Duration.zero : const Duration(milliseconds: 220),
                  curve: Curves.easeOutCubic,
                  child: ligada ? _Valores(c: c, a: a) : const SizedBox(width: double.infinity),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Os valores de cada automação, com − e + (temperaturas em °C, minutos e segundos).
class _Valores extends StatelessWidget {
  const _Valores({required this.c, required this.a});

  final Controlador c;
  final Automacao a;

  @override
  Widget build(BuildContext context) {
    final cfg = c.auto.config;
    void mudar(Automacoes n) => c.auto.mudar(n);
    final filhos = switch (a) {
      Automacao.arejar => [
        _Valor(
          rotulo: AppLocalizations.of(context).autoValArejar,
          valor: cfg.arejarAcima,
          unidade: '°C',
          faixa: Automacoes.fArejar,
          aoMudar: (v) => mudar(cfg.copyWith(arejarAcima: v)),
        ),
      ],
      Automacao.favoritoTemp => [
        _Termometro(frio: cfg.frioAbaixo, quente: cfg.quenteAcima),
        _Valor(
          rotulo: AppLocalizations.of(context).autoValFrio,
          valor: cfg.frioAbaixo,
          unidade: '°C',
          faixa: Automacoes.fFrio,
          teto: cfg.quenteAcima - 1,
          aoMudar: (v) => mudar(cfg.copyWith(frioAbaixo: v)),
        ),
        _Valor(
          rotulo: AppLocalizations.of(context).autoValQuente,
          valor: cfg.quenteAcima,
          unidade: '°C',
          faixa: Automacoes.fQuente,
          chao: cfg.frioAbaixo + 1,
          aoMudar: (v) => mudar(cfg.copyWith(quenteAcima: v)),
        ),
        const SizedBox(height: 6),
        for (final t in ArranqueTemp.values) _EscolhaTemp(c: c, t: t),
        Padding(
          padding: const EdgeInsets.only(top: 6, right: 8),
          child: Text(
            AppLocalizations.of(context).autoEntreOsDois(c.nomeArranque ?? AppLocalizations.of(context).autoNada),
            style: archivo(13, largura: 92, cor: Cor.nevoa, altura: 1.35),
          ),
        ),
      ],
      Automacao.aquecimento => [
        _Valor(
          rotulo: AppLocalizations.of(context).autoValAgua,
          valor: cfg.aguaLiberta,
          unidade: '°C',
          faixa: Automacoes.fAgua,
          passo: 5,
          aoMudar: (v) => mudar(cfg.copyWith(aguaLiberta: v)),
        ),
      ],
      Automacao.desembaciador => [
        _Valor(
          rotulo: AppLocalizations.of(context).autoValDesembAbaixo,
          valor: cfg.desembAbaixo,
          unidade: '°C',
          faixa: Automacoes.fDesembAbaixo,
          aoMudar: (v) => mudar(cfg.copyWith(desembAbaixo: v)),
        ),
        _Valor(
          rotulo: AppLocalizations.of(context).autoValDesembMin,
          valor: cfg.desembMin,
          unidade: AppLocalizations.of(context).unidadeMin,
          faixa: Automacoes.fDesembMin,
          aoMudar: (v) => mudar(cfg.copyWith(desembMin: v)),
        ),
      ],
      Automacao.compressor => [
        _Valor(
          rotulo: AppLocalizations.of(context).autoValPortaSeg,
          valor: cfg.portaSeg,
          unidade: AppLocalizations.of(context).unidadeSeg,
          faixa: Automacoes.fPortaSeg,
          aoMudar: (v) => mudar(cfg.copyWith(portaSeg: v)),
        ),
      ],
    };
    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: filhos),
    );
  }
}

class _Valor extends StatelessWidget {
  const _Valor({
    required this.rotulo,
    required this.valor,
    required this.unidade,
    required this.faixa,
    required this.aoMudar,
    this.passo = 1,
    this.chao,
    this.teto,
  });

  final String rotulo;
  final int valor;
  final String unidade;
  final Faixa faixa;
  final void Function(int) aoMudar;
  final int passo;

  /// Limites extra (o frio fica sempre abaixo do quente).
  final int? chao;
  final int? teto;

  @override
  Widget build(BuildContext context) {
    final lo = chao == null ? faixa.min : (chao! > faixa.min ? chao! : faixa.min);
    final hi = teto == null ? faixa.max : (teto! < faixa.max ? teto! : faixa.max);
    final texto = '$valor $unidade';
    Widget botao(IconData i, String dica, int? novo) => IconButton(
      icon: Icon(i, size: 20),
      tooltip: dica,
      color: Cor.tinta,
      disabledColor: Cor.tinta.withValues(alpha: 0.2),
      style: IconButton.styleFrom(backgroundColor: Cor.tinta.withValues(alpha: 0.08)),
      onPressed: novo == null
          ? null
          : () {
              HapticFeedback.selectionClick();
              aoMudar(novo);
            },
    );
    return SizedBox(
      height: 50,
      child: Row(
        children: [
          Expanded(
            child: Text(rotulo, style: archivo(14.5, largura: 92, cor: Cor.nevoa)),
          ),
          botao(
            Icons.remove,
            AppLocalizations.of(context).autoBaixar(rotulo),
            valor - passo >= lo ? valor - passo : (valor > lo ? lo : null),
          ),
          SizedBox(
            width: 70,
            child: Text(texto, textAlign: TextAlign.center, style: archivo(17, largura: 105, peso: 650)),
          ),
          botao(
            Icons.add,
            AppLocalizations.of(context).autoSubir(rotulo),
            valor + passo <= hi ? valor + passo : (valor < hi ? hi : null),
          ),
        ],
      ),
    );
  }
}

/// Uma régua de 0 a 40 °C com as três zonas: frio, normal e quente.
class _Termometro extends StatelessWidget {
  const _Termometro({required this.frio, required this.quente});

  final int frio;
  final int quente;

  static const _lo = 0.0, _hi = 40.0;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(right: 8, bottom: 4),
    child: LayoutBuilder(
      builder: (context, cons) {
        final w = cons.maxWidth;
        double x(int c) => ((c - _lo) / (_hi - _lo)).clamp(0.0, 1.0) * w;
        return SizedBox(
          height: 40,
          child: Stack(
            children: [
              Positioned(
                top: 6,
                left: 0,
                right: 0,
                height: 8,
                child: Row(
                  children: [
                    Container(width: x(frio), decoration: _zona(Cor.gelo, esq: true)),
                    Container(width: x(quente) - x(frio), color: Cor.morno.withValues(alpha: 0.25)),
                    Expanded(child: Container(decoration: _zona(Cor.brasa, dir: true))),
                  ],
                ),
              ),
              for (final c in [frio, quente])
                Positioned(
                  top: 0,
                  left: (x(c) - 1).clamp(0, w - 2),
                  child: Container(width: 2, height: 20, color: Cor.tinta),
                ),
              Positioned(
                top: 22,
                left: 0,
                child: Text(AppLocalizations.of(context).autoZonaFrio, style: archivo(12, largura: 85, cor: Cor.gelo)),
              ),
              Positioned(
                top: 22,
                left: (x(frio) + x(quente)) / 2 - 30,
                width: 60,
                child: Text(
                  AppLocalizations.of(context).autoZonaNormal,
                  textAlign: TextAlign.center,
                  style: archivo(12, largura: 85, cor: Cor.nevoa),
                ),
              ),
              Positioned(
                top: 22,
                right: 0,
                child: Text(AppLocalizations.of(context).autoZonaQuente, style: archivo(12, largura: 85, cor: Cor.brasa)),
              ),
            ],
          ),
        );
      },
    ),
  );

  static BoxDecoration _zona(Color cor, {bool esq = false, bool dir = false}) => BoxDecoration(
    color: cor.withValues(alpha: 0.75),
    borderRadius: BorderRadius.horizontal(
      left: esq ? const Radius.circular(4) : Radius.zero,
      right: dir ? const Radius.circular(4) : Radius.zero,
    ),
  );
}

/// O favorito frio ou quente: um dos favoritos, ou não fazer nada.
class _EscolhaTemp extends StatelessWidget {
  const _EscolhaTemp({required this.c, required this.t});

  final Controlador c;
  final ArranqueTemp t;

  @override
  Widget build(BuildContext context) {
    final atual = c.auto.temp(t);
    final opcoes = <(String?, String)>[
      (null, AppLocalizations.of(context).motorNada),
      for (final f in c.favoritos) (f.id, AppLocalizations.of(context).favorito(f)),
      if (atual == Controlador.arranqueOutro) (Controlador.arranqueOutro, AppLocalizations.of(context).motorOutra),
    ];
    final nome = opcoes.where((o) => o.$1 == atual).firstOrNull?.$2 ?? AppLocalizations.of(context).motorNada;
    final cor = t == ArranqueTemp.frio ? Cor.gelo : Cor.brasa;
    return SizedBox(
      height: 50,
      child: Row(
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(color: cor, shape: BoxShape.circle),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(AppLocalizations.of(context).favTemp(t),
                maxLines: 1, overflow: TextOverflow.ellipsis, style: archivo(14.5, largura: 92, cor: Cor.nevoa)),
          ),
          const SizedBox(width: 8),
          // Do mesmo tamanho que o − valor + das linhas de cima, para alinhar.
          SizedBox(
            width: 166,
            child: PopupMenuButton<String>(
              color: Cor.consolaAlta,
              tooltip: AppLocalizations.of(context).favTemp(t),
              onSelected: (v) => c.auto.escolherTemp(t, v.isEmpty ? null : v),
              itemBuilder: (_) => [
                for (final (id, n) in opcoes)
                  PopupMenuItem(
                    value: id ?? '',
                    child: Text(n, style: archivo(15)),
                  ),
              ],
              child: Container(
                height: 40,
                padding: const EdgeInsets.only(left: 12, right: 6),
                decoration: BoxDecoration(
                  border: Border.all(color: Cor.linha),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(nome, maxLines: 1, overflow: TextOverflow.ellipsis, style: archivo(15, peso: 600)),
                    ),
                    const Icon(Icons.expand_more, color: Cor.nevoa, size: 20),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Usado pelo ecrã do clima para dizer se as automações existem neste carro.
bool automacoesVisiveis(Controlador c) => !(c.ligado && c.auto.suportadas == false);
