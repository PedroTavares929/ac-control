import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../../controlo/controlador.dart';
import '../../controlo/regras_ar.dart';
import '../../l10n/textos.dart';
import '../../painel/modelo.dart';
import '../tema.dart';
import 'caminho_svg.dart';
import 'comuns.dart';

// Modo A (Corte lateral): o habitáculo visto de lado, com o ar a correr das saídas até ao vidro, à cara e aos pés.
// A especificação é a `propA` de work/propostas_ar/index.html (SVG de 380 × 258, aqui desenhado à escala da largura).

const _larguraRef = 380.0;
const _alturaRef = 258.0;

/// Os caminhos do ar (`A-p-vidro`, `A-p-cara`, `A-p-pes`).
const _caminhos = {
  SaidaAr.vidro: 'M50 104C60 88 78 64 112 24',
  SaidaAr.cara: 'M165 128C200 118 238 66 277 54',
  SaidaAr.pes: 'M103 162C114 186 140 203 166 205',
};

/// Partículas por caminho e espalhamento, como `criarParts`.
const _nParts = {SaidaAr.vidro: 46, SaidaAr.cara: 60, SaidaAr.pes: 42};
const _espalhamento = {SaidaAr.vidro: 6.0, SaidaAr.cara: 9.0, SaidaAr.pes: 7.0};

/// As pastilhas: posição do alvo (x, y) e largura mínima, na escala de referência.
const _pastilhas = {SaidaAr.vidro: (2.0, 4.0, 92.0), SaidaAr.cara: (184.0, 2.0, 96.0), SaidaAr.pes: (112.0, 210.0, 96.0)};

/// Modo A (Corte lateral): a distribuição (vidro, cara, pés).
class DistribuicaoCorte extends StatefulWidget {
  const DistribuicaoCorte({super.key, required this.c});

  final Controlador c;

  @override
  State<DistribuicaoCorte> createState() => DistribuicaoCorteState();
}

@visibleForTesting
class DistribuicaoCorteState extends State<DistribuicaoCorte> with SingleTickerProviderStateMixin {
  late final _ticker = createTicker(_tique);
  final _sim = _SimAr();
  Duration _antes = Duration.zero;

  @visibleForTesting
  bool get animando => _ticker.isActive;

  void _sincronizar() {
    final c = widget.c;
    _sim.atualizar(
      estados: [for (final s in SaidaAr.values) c.estadoSaida(s)],
      ligado: c.arLigado,
      cor: Cor.daTemp(c.tempAr),
      tipo: TipoAr.daTemp(c.tempAr),
      ventilacao: c.valor(Campo.ventilacao),
      auto: c.emAuto,
    );
    final correr = !semAnimacoes(context) && _sim.haAr;
    if (correr && !_ticker.isActive) {
      _antes = Duration.zero;
      _ticker.start();
    } else if (!correr && _ticker.isActive) {
      _ticker.stop();
    }
  }

  void _tique(Duration agora) {
    final dt = (agora - _antes).inMicroseconds / 1e6;
    _antes = agora;
    _sim.passo(dt.clamp(0.0, 0.05));
  }

  @override
  void dispose() {
    _ticker.dispose();
    _sim.dispose();
    super.dispose();
  }

  void _tocarFigura(Offset p, double k) {
    final r = p / k;
    for (final s in SaidaAr.values) {
      if (_zonaToque(s, r)) {
        tocarSaida(context, widget.c, s);
        return;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return ListenableBuilder(
      listenable: widget.c,
      builder: (context, _) {
        _sincronizar();
        final c = widget.c;
        final cor = Cor.daTemp(c.tempAr);
        final estados = [for (final s in SaidaAr.values) c.estadoSaida(s)];
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            CabecalhoAr(c: c, dica: t.arADica),
            LayoutBuilder(builder: (context, caixa) {
              final k = caixa.maxWidth / _larguraRef;
              return SizedBox(
                height: _alturaRef * k,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(22 * k),
                  child: Stack(
                    children: [
                      Positioned.fill(
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTapUp: (d) => _tocarFigura(d.localPosition, k),
                          child: RepaintBoundary(child: CustomPaint(painter: _Figura(estados, cor))),
                        ),
                      ),
                      Positioned.fill(
                        child: IgnorePointer(
                          child: RepaintBoundary(child: CustomPaint(painter: _PintorAr(_sim))),
                        ),
                      ),
                      for (final s in SaidaAr.values)
                        Positioned.fill(
                          child: CustomSingleChildLayout(
                            // O centro do alvo de 48 escala com a figura; o alvo não. Nunca sai pela direita.
                            delegate: _Posicao(Offset(_pastilhas[s]!.$1 * k, (_pastilhas[s]!.$2 + 24) * k - 24)),
                            child: _Pastilha(
                              nome: nomeSaida(t, s),
                              estado: c.estadoSaida(s),
                              cor: cor,
                              largura: _pastilhas[s]!.$3 * k,
                              aoTocar: () => tocarSaida(context, c, s),
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              );
            }),
          ],
        );
      },
    );
  }
}

/// Põe a pastilha em [canto], encostada à direita se não couber.
class _Posicao extends SingleChildLayoutDelegate {
  _Posicao(this.canto);

  final Offset canto;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints c) => BoxConstraints(maxWidth: c.maxWidth, minHeight: 48, maxHeight: 48);

  @override
  Offset getPositionForChild(Size size, Size filho) => Offset(min(canto.dx, max(0.0, size.width - filho.width)), canto.dy);

  @override
  bool shouldRelayout(_Posicao o) => o.canto != canto;
}

// ------------------------------------------------------------------ zonas de toque (data-hit)

final _poligonoVidro = Path()
  ..addPolygon(const [Offset(0, 0), Offset(136, 0), Offset(136, 30), Offset(52, 118), Offset(0, 118)], true);

bool _zonaToque(SaidaAr s, Offset p) => switch (s) {
      SaidaAr.vidro => _poligonoVidro.contains(p),
      SaidaAr.cara => (p - const Offset(290, 56)).distance <= 44,
      SaidaAr.pes => const Rect.fromLTWH(120, 172, 112, 46).contains(p),
    };

// ------------------------------------------------------------------ a pastilha (.pill / .pv)

class _Pastilha extends StatelessWidget {
  const _Pastilha({required this.nome, required this.estado, required this.cor, required this.largura, required this.aoTocar});

  final String nome;
  final EstadoSaida estado;
  final Color cor;
  final double largura;
  final VoidCallback aoTocar;

  @override
  Widget build(BuildContext context) {
    final aberta = estado == EstadoSaida.aberta, auto = estado == EstadoSaida.auto;
    final fechada = estado == EstadoSaida.fechada;
    final corTexto = fechada ? Cor.nevoa : Cor.tinta;
    final fundo = aberta
        ? Color.lerp(const Color(0xE618202B), cor, 0.24)!
        : (auto ? const Color(0xDB18202B) : const Color(0xD118202B));
    Widget visual = Container(
      height: 34,
      padding: const EdgeInsets.fromLTRB(10, 0, 13, 0),
      decoration: BoxDecoration(
        color: fundo,
        borderRadius: BorderRadius.circular(17),
        border: auto ? null : Border.all(color: aberta ? cor : const Color(0xFF3B4859), width: 1.5),
      ),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        Container(
          width: 9,
          height: 9,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: fechada ? null : cor,
            border: Border.all(color: fechada ? corTexto : cor, width: 1.5),
          ),
        ),
        const SizedBox(width: 7),
        Text(nome, maxLines: 1, style: archivo(14, peso: 650, cor: corTexto, altura: 1.1)),
        if (auto) ...[const SizedBox(width: 7), const EtiquetaAuto()],
      ]),
    );
    if (auto) {
      visual = CustomPaint(foregroundPainter: ContornoTracejado(cor: cor.withValues(alpha: 0.8), raio: 17), child: visual);
    }
    return Semantics(
      button: true,
      toggled: !fechada,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: aoTocar,
        child: ConstrainedBox(
          constraints: BoxConstraints(minWidth: max(48, largura), minHeight: 48),
          child: Padding(padding: const EdgeInsets.symmetric(horizontal: 2), child: Center(widthFactor: 1, child: visual)),
        ),
      ),
    );
  }
}

// ------------------------------------------------------------------ a figura (o SVG da propA)

Path _tracejar(Path p, double on, double off) {
  final r = Path();
  for (final m in p.computeMetrics()) {
    for (var d = 0.0; d < m.length; d += on + off) {
      r.addPath(m.extractPath(d, min(d + on, m.length)), Offset.zero);
    }
  }
  return r;
}

/// A geometria fixa, criada uma vez.
abstract final class _G {
  static final fora = caminhoSvg('M0 0H122L16 116H0Z');
  static final riscosFora = caminhoSvg('M8 26 40 10M4 56 64 22');
  static final tejadilho = caminhoSvg('M114 0H380V12H126Z');
  static final chao = caminhoSvg('M36 214H380V258H30Z');
  static final chaoBorda = caminhoSvg('M36 214H380');
  static final tablier = caminhoSvg('M12 116 126 104Q151 101 158 119L163 139Q165 153 151 155L102 158Q74 161 64 181L50 214H0V116Z');
  static final tablierBorda = caminhoSvg('M14 115 126 104Q151 101 158 119');
  static final saidaVidro = caminhoSvg('M38 111 68 108');
  static final saidaPes = caminhoSvg('M94 160H112');
  static final coluna = caminhoSvg('M152 131 197 117');
  static final pesBanco = caminhoSvg('M232 214 238 204M318 214 312 204');
  static final assento = caminhoSvg('M226 192Q226 182 236 182L320 184Q333 186 333 198V202Q333 208 326 208H232Q226 208 226 200Z');
  static final encosto = caminhoSvg('M318 194 332 92Q334 82 344 84L349 85Q356 88 355 98L340 200Z');
  static final apoioCabeca = caminhoSvg('M334 84 337 60Q339 50 348 52L352 53Q359 56 357 66L354 88Z');
  static final pe = caminhoSvg('M184 209 162 211');
  static final nariz = caminhoSvg('M280 47Q276 52 280 55');
  static final cabelo = caminhoSvg('M287 36Q299 26 313 36Q319 44 317 54L312 44Q300 36 287 36Z');
  static final volante = Path()..addOval(Rect.fromCenter(center: Offset.zero, width: 14, height: 66));
  static final ar = {for (final e in _caminhos.entries) e.key: caminhoSvg(e.value)};
  static final guias = {for (final e in ar.entries) e.key: _tracejar(e.value, 1, 6)};

  /// Os membros da pessoa: (x1, y1, x2, y2, espessura).
  static const membros = [
    (306.0, 92.0, 303.0, 176.0, 38.0),
    (300.0, 186.0, 214.0, 178.0, 27.0),
    (214.0, 180.0, 187.0, 207.0, 19.0),
    (303.0, 66.0, 306.0, 84.0, 13.0),
    (296.0, 98.0, 262.0, 132.0, 16.0),
    (262.0, 132.0, 214.0, 114.0, 13.0),
  ];
}

class _Figura extends CustomPainter {
  _Figura(this.estados, this.cor);

  final List<EstadoSaida> estados;
  final Color cor;

  static final _cheio = Paint();
  static final _traco = Paint()..style = PaintingStyle.stroke;
  static final _gradFora = ui.Gradient.linear(Offset.zero, const Offset(85.4, 116), const [Color(0xFF33465D), Color(0xFF1B2430)]);
  static final _gradPessoa = ui.Gradient.linear(const Offset(162, 0), const Offset(306, 0), const [Color(0xFF5A6A80), Color(0xFF46556A)]);

  static double _brilho(EstadoSaida e) => switch (e) {
        EstadoSaida.fechada => 0,
        EstadoSaida.auto => 0.28,
        EstadoSaida.aberta => 0.42,
      };

  static void _linha(Canvas cv, Path p, Color c, double w, {StrokeCap cap = StrokeCap.butt}) {
    _traco
      ..shader = null
      ..color = c
      ..strokeWidth = w
      ..strokeCap = cap;
    cv.drawPath(p, _traco);
  }

  static void _encher(Canvas cv, Path p, Color c) => cv.drawPath(p, _cheio..color = c);

  /// O `A-glow` (radial, da cor do ar a 0,55 até transparente), elíptico na caixa [r], com a opacidade [a].
  void _brilhoRadial(Canvas cv, Rect r, double a) {
    if (a <= 0) return;
    final raio = r.width / 2;
    cv.save();
    cv.translate(r.center.dx, r.center.dy);
    cv.scale(1, r.height / r.width);
    _cheio.shader = ui.Gradient.radial(Offset.zero, raio, [cor.withValues(alpha: 0.55 * a), cor.withValues(alpha: 0)]);
    cv.drawCircle(Offset.zero, raio, _cheio);
    _cheio.shader = null;
    cv.restore();
  }

  @override
  void paint(Canvas canvas, Size size) {
    final eV = estados[SaidaAr.vidro.index], eC = estados[SaidaAr.cara.index], eP = estados[SaidaAr.pes.index];
    canvas.save();
    canvas.scale(size.width / _larguraRef);
    canvas.drawRect(
      const Rect.fromLTWH(0, 0, _larguraRef, _alturaRef),
      _cheio..shader = ui.Gradient.linear(Offset.zero, const Offset(0, _alturaRef), const [Color(0xFF1B2430), Color(0xFF1A222C)]),
    );
    canvas.drawPath(_G.fora, _cheio..shader = _gradFora);
    _cheio.shader = null;
    _linha(canvas, _G.riscosFora, const Color(0xFF4A6078).withValues(alpha: 0.5), 1);
    _encher(canvas, _G.tejadilho, const Color(0xFF26303D));
    const vidroA = Offset(122, 6), vidroB = Offset(14, 116);
    final bV = _brilho(eV);
    _traco
      ..shader = null
      ..strokeCap = StrokeCap.round;
    if (bV > 0) canvas.drawLine(vidroA, vidroB, _traco..color = cor.withValues(alpha: bV)..strokeWidth = 16);
    canvas.drawLine(vidroA, vidroB, _traco..color = Cor.gelo.withValues(alpha: 0.45)..strokeWidth = 4);
    _encher(canvas, _G.chao, const Color(0xFF202A36));
    _linha(canvas, _G.chaoBorda, const Color(0xFF33404F), 2);
    _encher(canvas, _G.tablier, Cor.consolaAlta);
    _linha(canvas, _G.tablierBorda, const Color(0xFF3F4D61), 2);
    _linha(canvas, _G.saidaVidro, const Color(0xFF0D1218), 5, cap: StrokeCap.round);
    canvas.drawRRect(RRect.fromLTRBR(157, 121, 164, 138, const Radius.circular(2.5)), _cheio..color = const Color(0xFF0D1218));
    _linha(canvas, _G.saidaPes, const Color(0xFF0D1218), 5, cap: StrokeCap.round);
    _linha(canvas, _G.coluna, const Color(0xFF3A4859), 8, cap: StrokeCap.round);
    _brilhoRadial(canvas, Rect.fromCircle(center: const Offset(286, 54), radius: 48), _brilho(eC));
    _brilhoRadial(canvas, Rect.fromCenter(center: const Offset(176, 208), width: 92, height: 52), _brilho(eP));
    _linha(canvas, _G.pesBanco, const Color(0xFF1D2631), 7);
    for (final p in [_G.assento, _G.encosto, _G.apoioCabeca]) {
      _encher(canvas, p, const Color(0xFF26313F));
    }
    // A pessoa: traços redondos com o gradiente da página.
    _traco
      ..shader = _gradPessoa
      ..strokeCap = StrokeCap.round;
    for (final (x1, y1, x2, y2, w) in _G.membros) {
      canvas.drawLine(Offset(x1, y1), Offset(x2, y2), _traco..strokeWidth = w);
    }
    canvas.drawPath(_G.pe, _traco..strokeWidth = 11);
    _traco.shader = null;
    canvas.drawCircle(const Offset(299, 50), 20, _cheio..color = const Color(0xFF5A6A80));
    canvas.drawPath(_G.nariz, _cheio);
    _linha(canvas, _G.nariz, const Color(0xFF5A6A80), 5, cap: StrokeCap.round);
    _encher(canvas, _G.cabelo, const Color(0xFF46556A));
    // O volante.
    canvas.save();
    canvas.translate(203, 112);
    canvas.rotate(-22 * pi / 180);
    _linha(canvas, _G.volante, const Color(0xFF6A7A90), 7);
    canvas.restore();
    // As correntes largas (por baixo das partículas) e as guias tracejadas das saídas fechadas.
    const larguras = {SaidaAr.vidro: 12.0, SaidaAr.cara: 18.0, SaidaAr.pes: 14.0};
    for (final s in SaidaAr.values) {
      final e = estados[s.index];
      if (e == EstadoSaida.fechada) {
        _linha(canvas, _G.guias[s]!, const Color(0xFF5A6778), 1.5, cap: StrokeCap.round);
      } else {
        _linha(canvas, _G.ar[s]!, cor.withValues(alpha: e == EstadoSaida.auto ? 0.07 : 0.12), larguras[s]!, cap: StrokeCap.round);
      }
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_Figura o) => o.cor != cor || !listEquals(o.estados, estados);
}

// ------------------------------------------------------------------ o ar (partículas)

/// A simulação das partículas, sem widgets: avança com [passo] e desenha-se com [_PintorAr].
class _SimAr extends ChangeNotifier {
  _SimAr() {
    final r = Random(7);
    for (final s in SaidaAr.values) {
      // Amostra o caminho uma vez, como `amostrar` (81 pontos).
      final m = _G.ar[s]!.computeMetrics().first;
      final pts = Float32List(2 * (_amostras + 1));
      for (var i = 0; i <= _amostras; i++) {
        final p = m.getTangentForOffset(m.length * i / _amostras)!.position;
        pts[2 * i] = p.dx;
        pts[2 * i + 1] = p.dy;
      }
      _pts.add(pts);
      _comp.add(m.length);
      // Pré-alocadas, como `criarParts`.
      final n = _nParts[s]!, esp = _espalhamento[s]!;
      final f = Float32List(n), o = Float32List(n), e = Float32List(n);
      for (var i = 0; i < n; i++) {
        f[i] = (i * 0.6180339 + r.nextDouble() * 0.05) % 1;
        o[i] = (r.nextDouble() * 2 - 1) * esp;
        e[i] = 0.65 + r.nextDouble() * 0.7;
      }
      _f.add(f);
      _o.add(o);
      _s.add(e);
    }
  }

  static const _amostras = 80;
  final _pts = <Float32List>[], _comp = <double>[], _f = <Float32List>[], _o = <Float32List>[], _s = <Float32List>[];
  final _prog = Float64List(3);

  List<EstadoSaida> _estados = const [EstadoSaida.fechada, EstadoSaida.fechada, EstadoSaida.fechada];
  bool _ligado = false, _auto = false;
  Color _cor = Cor.morno;
  TipoAr _tipo = TipoAr.morno;
  int _vent = 1;

  /// Há ar a sair: o Climatronic ligado e alguma saída não fechada.
  bool get haAr => _ligado && _estados.any((e) => e != EstadoSaida.fechada);

  void atualizar({
    required List<EstadoSaida> estados,
    required bool ligado,
    required Color cor,
    required TipoAr tipo,
    required int ventilacao,
    required bool auto,
  }) {
    if (listEquals(estados, _estados) && ligado == _ligado && cor == _cor && tipo == _tipo && ventilacao == _vent && auto == _auto) {
      return;
    }
    _estados = estados;
    _ligado = ligado;
    _cor = cor;
    _tipo = tipo;
    _vent = ventilacao;
    _auto = auto;
    notifyListeners();
  }

  void passo(double dt) {
    final v = velocidadeAr(_vent);
    for (var z = 0; z < 3; z++) {
      if (_estados[z] != EstadoSaida.fechada) _prog[z] = (_prog[z] + v * dt / _comp[z]) % 1;
    }
    notifyListeners();
  }

  void pintar(Canvas canvas) {
    if (!_ligado) return;
    final dens = densidadeAr(_vent), alfa = _auto ? 0.75 : 1.0;
    for (var z = 0; z < 3; z++) {
      if (_estados[z] == EstadoSaida.fechada) continue;
      final pts = _pts[z], f = _f[z], o = _o[z], s = _s[z];
      final lim = f.length * dens;
      for (var i = 0; i < f.length && i < lim; i++) {
        final u = (f[i] + _prog[z]) % 1;
        // Como `ponto`: interpola entre amostras e afasta-se na normal.
        final fi = min(_amostras - 1e-6, max(0.0, u * _amostras));
        final j = fi.floor(), t = fi - j;
        final x0 = pts[2 * j], y0 = pts[2 * j + 1], dx = pts[2 * j + 2] - x0, dy = pts[2 * j + 3] - y0;
        var l = sqrt(dx * dx + dy * dy);
        if (l == 0) l = 1;
        final off = o[i] * (0.4 + u);
        pintarParticula(canvas, x0 + dx * t - dy / l * off, y0 + dy * t + dx / l * off, s[i] * (0.8 + u * 0.5), _tipo, _cor,
            min(1.0, min(u * 5, (1 - u) * 7)) * alfa);
      }
    }
  }
}

class _PintorAr extends CustomPainter {
  _PintorAr(this.sim) : super(repaint: sim);

  final _SimAr sim;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / _larguraRef);
    sim.pintar(canvas);
    canvas.restore();
  }

  @override
  bool shouldRepaint(_PintorAr o) => o.sim != sim;
}
