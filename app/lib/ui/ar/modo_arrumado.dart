import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';

import '../../controlo/controlador.dart';
import '../../controlo/regras_ar.dart';
import '../../painel/modelo.dart';
import '../../l10n/textos.dart';
import '../tema.dart';
import 'caminho_svg.dart';
import 'comuns.dart';

// Modo D (Arrumado): uma barra de três partes (vidro, cara, pés), cada uma com a pessoa sentada de lado
// e a seta da saída (a `propD` e o CSS de .trio e .tz em work/propostas_ar/index.html).

const _figFechada = Color(0xFF5A6778);
const _figAberta = Color(0xFF9AA6B6);
const _setaApagada = Color(0xFF4A5666);

/// Modo D (Arrumado): a distribuição (vidro, cara, pés).
class DistribuicaoArrumado extends StatefulWidget {
  const DistribuicaoArrumado({super.key, required this.c});

  final Controlador c;

  @override
  State<DistribuicaoArrumado> createState() => DistribuicaoArrumadoState();
}

class DistribuicaoArrumadoState extends State<DistribuicaoArrumado> with SingleTickerProviderStateMixin {
  late final Ticker _ticker = createTicker(_tique);
  final _fase = ValueNotifier<double>(0); // em ciclos (cada ciclo anda 16 ao longo da seta)
  Duration _antes = Duration.zero;

  @visibleForTesting
  bool get animando => _ticker.isActive;

  Controlador get c => widget.c;

  @override
  void initState() {
    super.initState();
    c.addListener(_mudou);
  }

  @override
  void didUpdateWidget(DistribuicaoArrumado oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.c != c) {
      oldWidget.c.removeListener(_mudou);
      c.addListener(_mudou);
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _acertarTicker();
  }

  void _mudou() {
    if (!mounted) return;
    setState(() {});
    _acertarTicker();
  }

  bool get _corre => !semAnimacoes(context) && c.arLigado && SaidaAr.values.any(c.arSai);

  void _acertarTicker() {
    if (_corre && !_ticker.isActive) {
      _antes = Duration.zero;
      _ticker.start();
    } else if (!_corre && _ticker.isActive) {
      _ticker.stop();
    }
  }

  void _tique(Duration t) {
    final dt = (t - _antes).inMicroseconds / 1e6;
    _antes = t;
    final ciclo = 1.9 - c.valor(Campo.ventilacao) * 0.12;
    _fase.value = (_fase.value + dt / ciclo) % 1;
  }

  @override
  void dispose() {
    c.removeListener(_mudou);
    _ticker.dispose();
    _fase.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final cor = Cor.daTemp(c.tempAr);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        CabecalhoAr(c: c, dica: t.arDDica),
        Container(
          padding: const EdgeInsets.all(4),
          decoration: BoxDecoration(color: CorAr.escuro, borderRadius: BorderRadius.circular(22)),
          child: Row(children: [
            for (final s in SaidaAr.values) ...[
              if (s != SaidaAr.vidro) const SizedBox(width: 3),
              Expanded(child: _parte(t, s, c.estadoSaida(s), cor)),
            ],
          ]),
        ),
      ],
    );
  }

  Widget _parte(AppLocalizations t, SaidaAr s, EstadoSaida e, Color cor) {
    final aberta = e == EstadoSaida.aberta, auto = e == EstadoSaida.auto;
    final raio = BorderRadius.circular(18);
    return Semantics(
      button: true,
      selected: e != EstadoSaida.fechada,
      child: Material(
        color: aberta ? Color.lerp(Cor.consola, cor, 0.16) : Cor.consola,
        borderRadius: raio,
        child: InkWell(
          borderRadius: raio,
          onTap: () => tocarSaida(context, c, s),
          child: CustomPaint(
            foregroundPainter: auto ? ContornoTracejado(cor: cor.withValues(alpha: 0.6), raio: 18) : null,
            child: SizedBox(
              height: 104,
              child: Stack(children: [
                Center(
                  child: Column(mainAxisSize: MainAxisSize.min, children: [
                    RepaintBoundary(
                      child: CustomPaint(
                        size: const Size(76, 56),
                        painter: _Pictograma(s, e, cor, aberta ? _figAberta : _figFechada, _fase),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 6),
                      child: Text(nomeSaida(t, s),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: archivo(15, peso: 650, cor: e == EstadoSaida.fechada ? Cor.nevoa : Cor.tinta, altura: 1.1)),
                    ),
                  ]),
                ),
                if (auto) const Positioned(top: 8, right: 9, child: EtiquetaAuto()),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}

/// A pessoa sentada de lado e a seta da saída, no SVG 66 × 56 da `propD` (centrado em 76 × 56).
class _Pictograma extends CustomPainter {
  _Pictograma(this.s, this.e, this.cor, this.corFig, this.fase) : super(repaint: fase);

  final SaidaAr s;
  final EstadoSaida e;
  final Color cor, corFig;
  final ValueNotifier<double> fase;

  static final _encosto = caminhoSvg('M6 30 18 6');
  static final _corpo = caminhoSvg('M55 20 56 38M56 40 40 39M40 40 35 50M53 24 44 32 36 28');
  static const _passos = 32; // deslocamentos do tracejado pré-calculados num período (8)
  static final _setas = {
    for (final (s, d) in [
      (SaidaAr.vidro, 'M24 34C20 26 18 20 20 12'),
      (SaidaAr.cara, 'M22 22C32 18 40 15 47 13'),
      (SaidaAr.pes, 'M20 38C24 44 28 48 33 50'),
    ])
      s: [for (var k = 0; k < _passos; k++) _tracejar(caminhoSvg(d), k * 8 / _passos)],
  };

  /// Tracejado 4 4 com `stroke-dashoffset` = −[desl].
  static Path _tracejar(Path p, double desl) {
    final r = Path();
    for (final m in p.computeMetrics()) {
      for (var d = desl - 8; d < m.length; d += 8) {
        if (d + 4 > 0) r.addPath(m.extractPath(d < 0 ? 0 : d, d + 4), Offset.zero);
      }
    }
    return r;
  }

  static final _p = Paint()
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.translate((size.width - 66) / 2, (size.height - 56) / 2);
    _p
      ..color = corFig
      ..strokeWidth = 2;
    canvas.drawPath(_encosto, _p);
    _p.strokeWidth = 2.5;
    canvas.drawCircle(const Offset(54, 12), 5.5, _p);
    _p.strokeWidth = 3;
    canvas.drawPath(_corpo, _p);
    final fechada = e == EstadoSaida.fechada;
    // 16 por ciclo = 2 períodos de 8.
    final k = fechada ? 0 : ((fase.value * 2 % 1) * _passos).floor() % _passos;
    _p
      ..color = fechada ? _setaApagada : cor
      ..strokeWidth = 2.6;
    canvas.drawPath(_setas[s]![k], _p);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_Pictograma o) => o.s != s || o.e != e || o.cor != cor || o.corFig != corFig || o.fase != fase;
}
