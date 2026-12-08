import 'dart:math';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../controlo/controlador.dart';
import '../../controlo/regras_ar.dart';
import '../../l10n/textos.dart';
import '../tema.dart';
import 'caminho_svg.dart';

// Peças de "Para onde vai o ar" partilhadas pelos três modos (a especificação visual está em
// work/propostas_ar/index.html: o CSS de .linhas, .seg, .interr, .par e .pv, e os ícones de ICO).

/// Cores da página de propostas que não estão na paleta.
abstract final class CorAr {
  static const rotulo = Color(0xFFC4CCD7);
  static const fundoSeg = Color(0xFF1A222D);
  static const contornoSeg = Color(0xFF3D4A5D);
  static const separador = Color(0xFF2C3746);
  static const interruptor = Color(0xFF3A4656);
  static const escuro = Color(0xFF141B24);
}

String nomeSaida(AppLocalizations t, SaidaAr s) => switch (s) {
      SaidaAr.vidro => t.arSaidaVidro,
      SaidaAr.cara => t.arSaidaCara,
      SaidaAr.pes => t.arSaidaPes,
    };

/// Os ícones da página de propostas (traço de 1,8 numa grelha de 24 × 24).
enum IconeAr {
  fora(['M3 18v-5l3.2-5h11.6L21 13v5', 'M12 2.5v9m-3-3 3 3 3-3']),
  auto(['M3 18v-5l3.2-5h11.6L21 13v5', 'M9.2 17 12 10.6 14.8 17m-4.6-2.2h3.6']),
  recircular(['M3 18v-5l3.2-5h11.6L21 13v5', 'M15.2 13.2a3.2 3.2 0 1 1-1-2.6', 'M14.6 8.6v2.4h-2.4']),
  frente(['M3 19 6.5 6h11L21 19Z', 'M9 16c-1-1.4 1-2.6 0-4m3 4c-1-1.4 1-2.6 0-4m3 4c-1-1.4 1-2.6 0-4']),
  tras(['M6 6h12a2.5 2.5 0 0 1 2.5 2.5v7a2.5 2.5 0 0 1-2.5 2.5H6a2.5 2.5 0 0 1-2.5-2.5v-7A2.5 2.5 0 0 1 6 6Z', 'M8.5 9v6m3.5-6v6m3.5-6v6']),
  floco(['M12 3v18M4.2 7.5l15.6 9M4.2 16.5l15.6-9M9.5 4.5 12 7l2.5-2.5m-5 15L12 17l2.5 2.5']),
  vidro(['M3 19 7 5h10l4 14'], tracejado: 'M8 15c2-3 6-3 8 0'),
  cara(['M9 21v-3.5L7 16l1.2-1.5L7 13c0-4.4 2.6-8 6.5-8C17 5 19 7.6 19 11c0 3-1.6 4.6-2.5 5.4V21']),
  pes(['M5 13.5c0-2 1.2-3 3-3.2l4.5-.6 2.3-3.2h2.5l.6 7.3c.1 1.4-1 2.7-2.4 2.7H7.2C6 16.5 5 15.3 5 13.5Z', 'M5 19.5h14']);

  const IconeAr(this.caminhos, {this.tracejado});
  final List<String> caminhos;
  final String? tracejado;

  static IconeAr daSaida(SaidaAr s) => switch (s) {
        SaidaAr.vidro => vidro,
        SaidaAr.cara => cara,
        SaidaAr.pes => pes,
      };

  static IconeAr daEntrada(EntradaAr e) => switch (e) {
        EntradaAr.fora => fora,
        EntradaAr.auto => auto,
        EntradaAr.recircular => recircular,
      };
}

/// Um [IconeAr] na cor do `IconTheme` (ou [cor]).
class Icone extends StatelessWidget {
  const Icone(this.icone, {super.key, this.tamanho = 22, this.cor});

  final IconeAr icone;
  final double tamanho;
  final Color? cor;

  @override
  Widget build(BuildContext context) => CustomPaint(
        size: Size.square(tamanho),
        painter: _IconePintor(icone, cor ?? IconTheme.of(context).color ?? Cor.tinta),
      );
}

class _IconePintor extends CustomPainter {
  _IconePintor(this.icone, this.cor);

  final IconeAr icone;
  final Color cor;

  static final _cache = <IconeAr, (List<Path>, Path?)>{};

  @override
  void paint(Canvas canvas, Size size) {
    final (cs, tr) = _cache.putIfAbsent(icone, () {
      final t = icone.tracejado;
      return ([for (final d in icone.caminhos) caminhoSvg(d)], t == null ? null : _tracejar(caminhoSvg(t), 2, 2.5));
    });
    canvas.save();
    canvas.scale(size.width / 24);
    final p = Paint()
      ..color = cor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.8
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    for (final c in cs) {
      canvas.drawPath(c, p);
    }
    if (tr != null) canvas.drawPath(tr, p);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_IconePintor o) => o.icone != icone || o.cor != cor;
}

/// Um caminho tracejado (traço [on], intervalo [off]).
Path _tracejar(Path p, double on, double off) {
  final r = Path();
  for (final m in p.computeMetrics()) {
    for (var d = 0.0; d < m.length; d += on + off) {
      r.addPath(m.extractPath(d, min(d + on, m.length)), Offset.zero);
    }
  }
  return r;
}

/// Contorno tracejado à volta de um retângulo arredondado (as saídas do AUTO).
class ContornoTracejado extends CustomPainter {
  ContornoTracejado({required this.cor, required this.raio, this.largura = 1.5, this.traco = 5, this.intervalo = 4});

  final Color cor;
  final double raio;
  final double largura;
  final double traco;
  final double intervalo;

  @override
  void paint(Canvas canvas, Size size) {
    final r = RRect.fromRectAndRadius((Offset.zero & size).deflate(largura / 2), Radius.circular(raio));
    canvas.drawPath(
      _tracejar(Path()..addRRect(r), traco, intervalo),
      Paint()
        ..color = cor
        ..style = PaintingStyle.stroke
        ..strokeWidth = largura,
    );
  }

  @override
  bool shouldRepaint(ContornoTracejado o) =>
      o.cor != cor || o.raio != raio || o.largura != largura || o.traco != traco || o.intervalo != intervalo;
}

/// A etiqueta "auto" das saídas escolhidas pelo AUTO.
class EtiquetaAuto extends StatelessWidget {
  const EtiquetaAuto({super.key});

  @override
  Widget build(BuildContext context) => Container(
        padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
        decoration: BoxDecoration(color: Cor.tinta.withValues(alpha: 0.14), borderRadius: BorderRadius.circular(6)),
        child: Text(AppLocalizations.of(context).arEtiquetaAuto, style: archivo(10, largura: 110, peso: 800, altura: 1.1)),
      );
}

/// Tocar na última saída acesa: vibra e explica (a saída não se apaga).
void avisarUltimaSaida(BuildContext context) {
  HapticFeedback.heavyImpact();
  ScaffoldMessenger.maybeOf(context)
    ?..hideCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(AppLocalizations.of(context).arUltimaSaida), duration: const Duration(seconds: 2)));
}

/// Toca numa saída com as regras todas: manda a tecla, ou avisa que é a última. Devolve se mandou.
bool tocarSaida(BuildContext context, Controlador c, SaidaAr s) {
  if (c.tocarSaida(s)) {
    HapticFeedback.selectionClick();
    return true;
  }
  avisarUltimaSaida(context);
  return false;
}

/// "Para onde vai o ar", com a nota à direita: a desembaciar, escolhido pelo AUTO, ou a [dica] do modo.
class CabecalhoAr extends StatelessWidget {
  const CabecalhoAr({super.key, required this.c, required this.dica});

  final Controlador c;
  final String dica;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final nota = c.aDesembaciar ? t.arNotaDesembaciar : (c.emAuto ? t.arNotaAuto : dica);
    // O título nunca se corta: se a nota não couber ao lado, passa para a linha de baixo.
    return Padding(
      padding: const EdgeInsets.fromLTRB(4, 0, 4, 10),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        crossAxisAlignment: WrapCrossAlignment.end,
        spacing: 8,
        runSpacing: 2,
        children: [
          Text(t.arTitulo, style: archivo(15, largura: 85, peso: 500, cor: Cor.nevoa)),
          Text(nota, style: archivo(13, largura: 90, cor: Cor.nevoa)),
        ],
      ),
    );
  }
}

// ------------------------------------------------------------------ o ar

/// Como se desenha uma partícula de ar: cristal (frio), brasa (quente) ou ponto suave (morno).
enum TipoAr {
  gelo,
  morno,
  brasa;

  /// Pela temperatura do condutor (índice da escala), como `tipoTemp` na página de propostas.
  static TipoAr daTemp(int i) => i <= 10 ? gelo : (i >= 16 ? brasa : morno);
}

final _pTraco = Paint()
  ..style = PaintingStyle.stroke
  ..strokeWidth = 1.1;
final _pCheio = Paint();
const _brasaMiolo = Color(0xFFFFA866); // mix(#FF7A3D, #FFD08A, .55)

/// Uma partícula de ar em ([x], [y]), escala [s], opacidade [a] (sem alocar nada).
void pintarParticula(Canvas canvas, double x, double y, double s, TipoAr tipo, Color cor, double a) {
  if (a <= 0) return;
  a = a.clamp(0.0, 1.0);
  switch (tipo) {
    case TipoAr.gelo:
      final l = 2.6 * s;
      _pTraco.color = cor.withValues(alpha: a);
      for (var k = 0; k < 3; k++) {
        final an = k * pi / 3;
        final dx = cos(an) * l, dy = sin(an) * l;
        canvas.drawLine(Offset(x - dx, y - dy), Offset(x + dx, y + dy), _pTraco);
      }
      _pCheio.color = Colors.white.withValues(alpha: a * 0.7);
      canvas.drawRect(Rect.fromLTWH(x - 0.6, y - 0.6, 1.2, 1.2), _pCheio);
    case TipoAr.brasa:
      _pCheio.color = cor.withValues(alpha: a * 0.18);
      canvas.drawCircle(Offset(x, y), 4.2 * s, _pCheio);
      _pCheio.color = _brasaMiolo.withValues(alpha: a);
      canvas.drawCircle(Offset(x, y), 1.5 * s, _pCheio);
    case TipoAr.morno:
      _pCheio.color = cor.withValues(alpha: a * 0.22);
      canvas.drawCircle(Offset(x, y), 3.4 * s, _pCheio);
      _pCheio.color = cor.withValues(alpha: a * 0.85);
      canvas.drawCircle(Offset(x, y), 1.3 * s, _pCheio);
  }
}

/// Velocidade do ar em px/s pela ventilação (1–12), como `velPx` na página de propostas.
double velocidadeAr(int ventilacao) => 26 + ventilacao * 13.0;

/// Fração das partículas que se vêem pela ventilação, como `densidade` na página de propostas.
double densidadeAr(int ventilacao) => 0.3 + ventilacao / 12 * 0.7;
