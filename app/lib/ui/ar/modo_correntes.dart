import 'dart:math';
import 'dart:typed_data';

import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';

import '../../controlo/controlador.dart';
import '../../controlo/regras_ar.dart';
import '../../l10n/textos.dart';
import '../../painel/modelo.dart';
import '../tema.dart';
import 'comuns.dart';

// Modo B (Três correntes): três faixas, vidro, cara e pés; o ar corre da esquerda para a direita
// na faixa aberta (work/propostas_ar/index.html: propB e o CSS de .faixas).

/// Modo B (Três correntes): a distribuição (vidro, cara, pés).
class DistribuicaoCorrentes extends StatefulWidget {
  const DistribuicaoCorrentes({super.key, required this.c});

  final Controlador c;

  @override
  State<DistribuicaoCorrentes> createState() => DistribuicaoCorrentesState();
}

class DistribuicaoCorrentesState extends State<DistribuicaoCorrentes> with SingleTickerProviderStateMixin {
  late final Ticker _ticker = createTicker(_tique);
  final _sim = _Correntes();
  Duration _antes = Duration.zero;
  bool _parado = false;

  @visibleForTesting
  bool get animando => _ticker.isActive;

  @override
  void initState() {
    super.initState();
    widget.c.addListener(_rever);
  }

  @override
  void didUpdateWidget(DistribuicaoCorrentes oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.c != widget.c) {
      oldWidget.c.removeListener(_rever);
      widget.c.addListener(_rever);
      _rever();
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _parado = semAnimacoes(context);
    _rever();
  }

  /// Liga o ticker só quando há ar a sair (e as animações não estão reduzidas).
  void _rever() {
    final deve = !_parado && SaidaAr.values.any(widget.c.arSai);
    if (deve && !_ticker.isActive) {
      _antes = Duration.zero;
      _ticker.start();
    } else if (!deve && _ticker.isActive) {
      _ticker.stop();
    }
  }

  void _tique(Duration agora) {
    final dt = ((agora - _antes).inMicroseconds / 1e6).clamp(0.0, 0.05);
    _antes = agora;
    final c = widget.c;
    _sim.passo(dt, velocidadeAr(c.valor(Campo.ventilacao)) * 1.3, c);
  }

  @override
  void dispose() {
    widget.c.removeListener(_rever);
    _ticker.dispose();
    _sim.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.c;
    final t = AppLocalizations.of(context);
    return ListenableBuilder(
      listenable: c,
      builder: (context, _) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          CabecalhoAr(c: c, dica: t.arBDica),
          for (final s in SaidaAr.values) ...[if (s != SaidaAr.vidro) const SizedBox(height: 8), _Faixa(c: c, s: s, sim: _sim)],
        ],
      ),
    );
  }
}

class _Faixa extends StatelessWidget {
  const _Faixa({required this.c, required this.s, required this.sim});

  final Controlador c;
  final SaidaAr s;
  final _Correntes sim;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final e = c.estadoSaida(s);
    final ar = Cor.daTemp(c.tempAr);
    final aberta = e == EstadoSaida.aberta, auto = e == EstadoSaida.auto;
    final estado = switch (e) {
      EstadoSaida.aberta => t.arBAberta,
      EstadoSaida.fechada => t.arBFechada,
      EstadoSaida.auto => t.arBAuto,
    };
    const forma = BorderRadius.all(Radius.circular(20));
    return Semantics(
      button: true,
      toggled: e != EstadoSaida.fechada,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => tocarSaida(context, c, s),
        child: CustomPaint(
          foregroundPainter: auto ? ContornoTracejado(cor: ar.withValues(alpha: 0.55), raio: 20) : null,
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 300),
            height: 72,
            decoration: BoxDecoration(color: aberta ? Color.lerp(Cor.consola, ar, 0.09) : Cor.consola, borderRadius: forma),
            child: ClipRRect(
              borderRadius: forma,
              child: Stack(
                children: [
                  Positioned.fill(
                    child: RepaintBoundary(child: CustomPaint(painter: _PintorFaixa(sim, c, s))),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(18, 0, 10, 0),
                    child: Row(
                      children: [
                        Expanded(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Flexible(
                                    child: Text(
                                      nomeSaida(t, s),
                                      maxLines: 1,
                                      softWrap: false,
                                      overflow: TextOverflow.fade,
                                      style: archivo(
                                        19,
                                        largura: 105,
                                        peso: 700,
                                        altura: 1.15,
                                        cor: aberta || auto ? Cor.tinta : Cor.nevoa,
                                      ),
                                    ),
                                  ),
                                  if (auto) ...[const SizedBox(width: 8), const EtiquetaAuto()],
                                ],
                              ),
                              const SizedBox(height: 1),
                              Text(
                                estado,
                                maxLines: 1,
                                softWrap: false,
                                overflow: TextOverflow.fade,
                                style: archivo(12, cor: Cor.nevoa, altura: 1.2),
                              ),
                            ],
                          ),
                        ),
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 300),
                          width: 52,
                          height: 52,
                          alignment: Alignment.center,
                          decoration: BoxDecoration(
                            color: aberta ? ar : (auto ? Colors.transparent : CorAr.fundoSeg),
                            borderRadius: BorderRadius.circular(16),
                            border: auto ? Border.all(color: ar, width: 1.5) : null,
                          ),
                          child: Icone(IconeAr.daSaida(s), tamanho: 30, cor: aberta ? CorAr.escuro : (auto ? ar : Cor.nevoa)),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A simulação das três faixas (partículas pré-alocadas; avança com [passo]).
class _Correntes extends ChangeNotifier {
  _Correntes() {
    final r = Random(7);
    for (var i = 0; i < _total; i++) {
      f[i] = ((i % n) * 0.6180339 + r.nextDouble() * 0.05) % 1;
      y[i] = 0.18 + r.nextDouble() * 0.64;
      len[i] = 18 + r.nextDouble() * 44;
      s[i] = 0.7 + r.nextDouble() * 0.6;
    }
  }

  /// Partículas por faixa.
  static const n = 30;
  static const _total = n * 3;
  final f = Float32List(_total), y = Float32List(_total), len = Float32List(_total), s = Float32List(_total);

  /// Avanço de cada faixa, em voltas (como `s.p` na página).
  final p = Float64List(3);

  /// [vel] em px/s, numa faixa de 380 de largura (a página divide por W).
  void passo(double dt, double vel, Controlador c) {
    for (final saida in SaidaAr.values) {
      if (c.arSai(saida)) p[saida.index] = (p[saida.index] + vel * dt / 380) % 1;
    }
    notifyListeners();
  }
}

final _pRasto = Paint()..style = PaintingStyle.stroke;

class _PintorFaixa extends CustomPainter {
  _PintorFaixa(this.sim, this.c, this.saida) : super(repaint: sim);

  final _Correntes sim;
  final Controlador c;
  final SaidaAr saida;

  static const _deriva = [-14.0, 0.0, 14.0];
  static const _segmentos = 5;

  @override
  void paint(Canvas canvas, Size size) {
    if (!c.arSai(saida)) return;
    final k = saida.index;
    final w = size.width, h = size.height, e = w / 380;
    final cor = Cor.daTemp(c.tempAr), tipo = TipoAr.daTemp(c.tempAr);
    final vis = _Correntes.n * densidadeAr(c.valor(Campo.ventilacao));
    final aMax = c.emAuto ? 0.55 : 0.8;
    final d = _deriva[k], volta = w + 80 * e;
    for (var j = 0; j < vis; j++) {
      final i = k * _Correntes.n + j;
      final u = (sim.f[i] + sim.p[k]) % 1;
      final x = u * volta - 40 * e, yy = sim.y[i] * h + d * (u - 0.5);
      final fade = ((x - 110 * e) / (110 * e)).clamp(0.0, 1.0) * min(1.0, (w - 8 * e - x) / (60 * e) + 0.4);
      if (fade <= 0) continue;
      final a = fade * aMax, ps = sim.s[i], l = sim.len[i] * e, dy = d * l / volta;
      // O rasto: segmentos com o alfa a crescer até à ponta (em vez de um gradiente por partícula).
      _pRasto.strokeWidth = 1.6 * ps;
      for (var q = 0; q < _segmentos; q++) {
        final t0 = 1 - q / _segmentos, t1 = 1 - (q + 1) / _segmentos;
        _pRasto.color = cor.withValues(alpha: a * 0.7 * (q + 0.5) / _segmentos);
        canvas.drawLine(Offset(x - l * t0, yy - dy * t0), Offset(x - l * t1, yy - dy * t1), _pRasto);
      }
      pintarParticula(canvas, x, yy, ps, tipo, cor, a);
    }
  }

  @override
  bool shouldRepaint(_PintorFaixa o) => true;
}
