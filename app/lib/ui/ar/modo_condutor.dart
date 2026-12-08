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

// Modo C (Do lugar do condutor): o tablier visto do banco. Especificação: `propC` e o CSS `.pov`/`.pill`
// em work/propostas_ar/index.html. A figura é desenhada em 380 × 248 e escala com a largura.

const _w = 380.0, _h = 248.0;

/// As pastilhas como em `pill(z, x, y, w)`: o centro da caixa de 48 de altura.
const _centros = {SaidaAr.vidro: Offset(190, 54), SaidaAr.cara: Offset(274, 128), SaidaAr.pes: Offset(302, 214)};

/// Modo C (Do lugar do condutor): a distribuição (vidro, cara, pés).
class DistribuicaoCondutor extends StatefulWidget {
  const DistribuicaoCondutor({super.key, required this.c});

  final Controlador c;

  @override
  State<DistribuicaoCondutor> createState() => DistribuicaoCondutorState();
}

class DistribuicaoCondutorState extends State<DistribuicaoCondutor> with SingleTickerProviderStateMixin {
  late final _sim = _ArCondutor(widget.c);
  late final _ticker = createTicker(_tique);
  Duration _antes = Duration.zero;

  /// Para os testes: o ticker está a pedir frames.
  @visibleForTesting
  bool get animando => _ticker.isActive;

  @override
  void initState() {
    super.initState();
    widget.c.addListener(_mudou);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _acertar();
  }

  @override
  void didUpdateWidget(DistribuicaoCondutor oldWidget) {
    super.didUpdateWidget(oldWidget);
    final antes = oldWidget;
    if (antes.c != widget.c) {
      antes.c.removeListener(_mudou);
      widget.c.addListener(_mudou);
      _sim.c = widget.c;
    }
    _acertar();
  }

  void _mudou() {
    if (!mounted) return;
    _acertar();
    _sim.mudou();
    setState(() {});
  }

  bool get _haAr => SaidaAr.values.any(widget.c.arSai);

  void _acertar() {
    final correr = _haAr && !semAnimacoes(context);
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
    if (!_haAr) _ticker.stop();
  }

  @override
  void dispose() {
    widget.c.removeListener(_mudou);
    _ticker.dispose();
    _sim.dispose();
    super.dispose();
  }

  void _tocarFigura(TapUpDetails d, double k) {
    final y = d.localPosition.dy / k;
    tocarSaida(context, widget.c, y < 100 ? SaidaAr.vidro : (y < 154 ? SaidaAr.cara : SaidaAr.pes));
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.c;
    final t = AppLocalizations.of(context);
    final unidade = c.painel?.unidade ?? Unidade.c;
    final cor = Cor.daTemp(c.tempAr);
    final estados = {for (final s in SaidaAr.values) s: c.estadoSaida(s)};
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        CabecalhoAr(c: c, dica: t.arCDica),
        LayoutBuilder(builder: (context, caixa) {
          final k = caixa.maxWidth / _w;
          final mini = archivo(10 * k, peso: 700, cor: Cor.morno);
          Widget aoCentro(Offset p, Widget filho) => Positioned(
                left: p.dx * k,
                top: p.dy * k,
                child: FractionalTranslation(translation: const Offset(-0.5, -0.5), child: filho),
              );
          return ClipRRect(
            borderRadius: BorderRadius.circular(22 * k),
            child: SizedBox(
              width: caixa.maxWidth,
              height: _h * k,
              child: Stack(
                children: [
                  Positioned.fill(
                    child: GestureDetector(
                      behavior: HitTestBehavior.opaque,
                      onTapUp: (d) => _tocarFigura(d, k),
                      child: CustomPaint(painter: _Figura(estados, cor)),
                    ),
                  ),
                  Positioned.fill(
                    child: IgnorePointer(
                      child: RepaintBoundary(child: CustomPaint(painter: _Particulas(_sim))),
                    ),
                  ),
                  aoCentro(const Offset(172, 179.5), Text(t.temp(c.valor(Campo.esq), unidade), style: mini)),
                  aoCentro(const Offset(208, 179.5), Text(t.temp(c.valor(Campo.dir), unidade), style: mini)),
                  for (final s in SaidaAr.values)
                    aoCentro(
                      _centros[s]!,
                      _Pastilha(nome: nomeSaida(t, s), estado: estados[s]!, cor: cor, aoTocar: () => tocarSaida(context, c, s)),
                    ),
                ],
              ),
            ),
          );
        }),
      ],
    );
  }
}

/// A pastilha `.pill`: alvo de 48, visual de 34, com o ponto, o nome e o "auto".
class _Pastilha extends StatelessWidget {
  const _Pastilha({required this.nome, required this.estado, required this.cor, required this.aoTocar});

  final String nome;
  final EstadoSaida estado;
  final Color cor;
  final VoidCallback aoTocar;

  @override
  Widget build(BuildContext context) {
    final aberta = estado == EstadoSaida.aberta, auto = estado == EstadoSaida.auto;
    final tinta = aberta || auto ? Cor.tinta : Cor.nevoa;
    final fundo = aberta
        ? Color.alphaBlend(cor.withValues(alpha: 0.24), const Color(0xE618202B))
        : const Color(0xFF18202B).withValues(alpha: auto ? 0.86 : 0.82);
    final conteudo = Container(
      height: 34,
      padding: const EdgeInsets.fromLTRB(10, 0, 13, 0),
      decoration: BoxDecoration(
        color: fundo,
        borderRadius: BorderRadius.circular(17),
        border: auto ? null : Border.all(color: aberta ? cor : const Color(0xFF3B4859), width: 1.5),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 9,
            height: 9,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: aberta || auto ? cor : null,
              border: Border.all(color: aberta || auto ? cor : tinta, width: 1.5),
            ),
          ),
          const SizedBox(width: 7),
          Text(nome, maxLines: 1, style: archivo(14, peso: 650, cor: tinta)),
          if (auto) ...[const SizedBox(width: 7), const EtiquetaAuto()],
        ],
      ),
    );
    return Semantics(
      button: true,
      toggled: estado != EstadoSaida.fechada,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: aoTocar,
        child: SizedBox(
          height: 48,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 2),
            child: Center(
              widthFactor: 1,
              child: auto
                  ? CustomPaint(
                      foregroundPainter: ContornoTracejado(cor: cor.withValues(alpha: 0.8), raio: 17),
                      child: conteudo,
                    )
                  : conteudo,
            ),
          ),
        ),
      ),
    );
  }
}

// ------------------------------------------------------------------ a figura

Path _ret(double x, double y, double w, double h, double r) =>
    Path()..addRRect(RRect.fromLTRBR(x, y, x + w, y + h, Radius.circular(r)));

final _vidro = caminhoSvg('M54 4H326L372 100H8Z');
final _horizonte = caminhoSvg('M8 66Q80 56 140 62T260 58T372 64');
final _estrada = caminhoSvg('M168 100 188 62H192L212 100Z');
final _riscos = caminhoSvg('M190 70V74M190 80V86M190 92V99');
final _reflexo = caminhoSvg('M90 14 60 64M110 14 86 54');
final _pilares = caminhoSvg('M54 4 8 100M326 4 372 100');
final _tejadilho = caminhoSvg('M0 0H380V6H0Z');
final _hasteEspelho = caminhoSvg('M190 6V12');
final _espelho = _ret(164, 11, 52, 15, 7);
final _tablier = caminhoSvg('M0 98Q190 84 380 98V160Q190 150 0 160Z');
final _bordaTablier = caminhoSvg('M0 98Q190 84 380 98');
final _limpa = caminhoSvg('M86 100Q190 90 294 100');
const _saidas = [(14.0, 114.0, 54.0, 30.0), (146.0, 112.0, 40.0, 32.0), (194.0, 112.0, 40.0, 32.0), (312.0, 114.0, 54.0, 30.0)];
final _consola = caminhoSvg('M150 158H230L240 248H140Z');
final _visor = _ret(156, 166, 68, 26, 6);
final _pedal1 = _ret(58, 218, 16, 22, 3);
final _pedal2 = _ret(88, 214, 20, 26, 3);
final _bracos = caminhoSvg('M40 206H70M118 206H148M94 222V258');

Paint _traco(Color cor, double w, {StrokeCap cap = StrokeCap.butt}) => Paint()
  ..color = cor
  ..style = PaintingStyle.stroke
  ..strokeWidth = w
  ..strokeCap = cap;

class _Figura extends CustomPainter {
  _Figura(this.estados, this.cor);

  final Map<SaidaAr, EstadoSaida> estados;
  final Color cor;

  static final _pChao = Paint()
    ..shader = ui.Gradient.linear(Offset.zero, const Offset(0, _h), const [Color(0xFF0C1117), Color(0xFF1E2733)]);
  static final _pCeu = Paint()
    ..shader = ui.Gradient.linear(const Offset(0, 4), const Offset(0, 100),
        const [Color(0xFF1B2735), Color(0xFF2D3E52), Color(0xFF1F2833), Color(0xFF242E3A)], const [0, .62, .63, 1]);
  static final _pTab = Paint()
    ..shader = ui.Gradient.linear(const Offset(0, 84), const Offset(0, 160), const [Color(0xFF2F3B4C), Color(0xFF222C3A)]);
  static final _pEscuro = Paint()..color = const Color(0xFF0C1117);
  static final _pFundoSaida = Paint()..color = const Color(0xFF0F151C);
  static final _pContornoSaida = _traco(const Color(0xFF3A4859), 2);
  static final _pLamela = _traco(const Color(0xFF34414F), 2);

  /// O brilho de `C-glow` (a 50 % → 0, na cor do ar) num círculo unitário em [centro], esticado a [raio].
  void _brilho(Canvas canvas, Offset centro, Size raio, double opacidade) {
    if (opacidade <= 0) return;
    canvas.save();
    canvas.translate(centro.dx, centro.dy);
    canvas.scale(raio.width, raio.height);
    canvas.drawCircle(
      Offset.zero,
      1,
      Paint()
        ..shader = ui.Gradient.radial(Offset.zero, 1, [cor.withValues(alpha: 0.5 * opacidade), cor.withValues(alpha: 0)]),
    );
    canvas.restore();
  }

  double _op(SaidaAr s) => switch (estados[s]!) {
        EstadoSaida.fechada => 0,
        EstadoSaida.auto => .16,
        EstadoSaida.aberta => .26,
      };

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / _w);
    canvas.drawRect(const Rect.fromLTWH(0, 0, _w, _h), _pChao);
    canvas.drawPath(_vidro, _pCeu);
    canvas.drawPath(_horizonte, _traco(const Color(0xFF3A4B5F), 1));
    canvas.drawPath(_estrada, Paint()..color = const Color(0xFF2A3542));
    canvas.drawPath(_riscos, _traco(const Color(0xFF5A6778), 1.5));
    canvas.drawPath(_reflexo, _traco(Colors.white.withValues(alpha: .05), 6));
    canvas.save();
    canvas.clipPath(_vidro);
    _brilho(canvas, const Offset(190, 52), const Size(182, 48), _op(SaidaAr.vidro));
    canvas.restore();
    canvas.drawPath(_pilares, _traco(const Color(0xFF0C1117), 14));
    canvas.drawPath(_tejadilho, _pEscuro);
    canvas.drawPath(_hasteEspelho, _traco(const Color(0xFF0C1117), 4));
    canvas.drawPath(_espelho, _pEscuro);
    canvas.drawPath(_tablier, _pTab);
    canvas.drawPath(_bordaTablier, _traco(const Color(0xFF465468), 2));
    canvas.drawPath(_limpa, _traco(const Color(0xFF0C1117), 4, cap: StrokeCap.round));
    for (final (x, y, w, h) in _saidas) {
      final r = RRect.fromLTRBR(x, y, x + w, y + h, const Radius.circular(6));
      canvas.drawRRect(r, _pFundoSaida);
      canvas.drawRRect(r, _pContornoSaida);
      for (var k = 1; k < 4; k++) {
        canvas.drawLine(Offset(x + 5, y + h * k / 4), Offset(x + w - 5, y + h * k / 4), _pLamela);
      }
    }
    // Os pés: o brilho da página e, para a zona não ficar escura demais, o tapete na cor do ar quando sai.
    final pes = _op(SaidaAr.pes);
    _brilho(canvas, const Offset(96, 206), const Size(90, 40), pes);
    _brilho(canvas, const Offset(300, 206), const Size(90, 40), pes);
    if (pes > 0) {
      final chao = _traco(cor.withValues(alpha: pes * 1.6), 2, cap: StrokeCap.round);
      canvas.drawLine(const Offset(20, 243), const Offset(130, 243), chao);
      canvas.drawLine(const Offset(250, 243), const Offset(360, 243), chao);
    }
    canvas.drawPath(_consola, Paint()..color = const Color(0xFF1D2633));
    canvas.drawPath(_visor, _pEscuro);
    final pedal = Paint()..color = const Color(0xFF2A3442);
    canvas.drawPath(_pedal1, pedal);
    canvas.drawPath(_pedal2, pedal);
    _brilho(canvas, const Offset(190, 132), const Size(190, 190), _op(SaidaAr.cara));
    canvas.drawCircle(const Offset(94, 206), 58, _traco(const Color(0xFF3A4859), 13));
    canvas.drawPath(_bracos, _traco(const Color(0xFF3A4859), 10));
    canvas.drawCircle(const Offset(94, 208), 21, Paint()..color = const Color(0xFF34414F));
    canvas.restore();
  }

  @override
  bool shouldRepaint(_Figura o) => o.cor != cor || !mapEquals(o.estados, estados);
}

// ------------------------------------------------------------------ o ar

/// As partículas de `criarParts` (pré-alocadas) e o avanço de cada saída, como no `desenhar` da página.
class _ArCondutor extends ChangeNotifier {
  _ArCondutor(this.c);

  Controlador c;

  static const _n = [44, 56, 40];
  static const _passo = [90.0, 80.0, 70.0];
  final prog = Float64List(3);
  final parts = [for (final n in _n) _criar(n, Random(n))];

  static (Float32List, Float32List, Float32List) _criar(int n, Random r) {
    final f = Float32List(n), s = Float32List(n), rr = Float32List(n);
    for (var i = 0; i < n; i++) {
      f[i] = (i * .6180339 + r.nextDouble() * .05) % 1;
      s[i] = .65 + r.nextDouble() * .7;
      rr[i] = r.nextDouble();
    }
    return (f, s, rr);
  }

  void passo(double dt) {
    final v = velocidadeAr(c.valor(Campo.ventilacao)) * dt;
    for (final s in SaidaAr.values) {
      if (c.arSai(s)) prog[s.index] = (prog[s.index] + v / _passo[s.index]) % 1;
    }
    notifyListeners();
  }

  /// O painel mudou (cor, saídas): redesenha mesmo sem ticker ("reduzir animações").
  void mudou() => notifyListeners();
}

class _Particulas extends CustomPainter {
  _Particulas(this.sim) : super(repaint: sim);

  final _ArCondutor sim;

  static const _vents = [(41.0, 129.0, -1.0), (166.0, 128.0, -.3), (214.0, 128.0, .3), (339.0, 129.0, 1.0)];

  @override
  void paint(Canvas canvas, Size size) {
    final c = sim.c;
    if (!c.arLigado) return;
    final cor = Cor.daTemp(c.tempAr), tipo = TipoAr.daTemp(c.tempAr);
    final dens = densidadeAr(c.valor(Campo.ventilacao)), k = c.emAuto ? .75 : 1.0;
    canvas.save();
    canvas.scale(size.width / _w);
    if (c.arSai(SaidaAr.vidro)) {
      final (f, s, r) = sim.parts[0];
      for (var i = 0; i < f.length * dens; i++) {
        final u = (f[i] + sim.prog[0]) % 1, x0 = 92 + r[i] * 196;
        pintarParticula(canvas, x0 + (x0 - 190) * u * .28, 97 - u * 84, s[i], tipo, cor, sin(pi * u) * k);
      }
    }
    if (c.arSai(SaidaAr.cara)) {
      final (f, s, r) = sim.parts[1];
      for (var i = 0; i < f.length * dens; i++) {
        final u = (f[i] + sim.prog[1]) % 1;
        final (vx, vy, d) = _vents[i % 4];
        pintarParticula(canvas, vx + d * u * 46 + (r[i] - .5) * u * 60, vy + u * 64 * (.4 + s[i] * .5),
            s[i] * (.7 + u * 1.9), tipo, cor, sin(pi * u) * k);
      }
    }
    if (c.arSai(SaidaAr.pes)) {
      final (f, s, r) = sim.parts[2];
      for (var i = 0; i < f.length * dens; i++) {
        final u = (f[i] + sim.prog[2]) % 1, lado = i.isOdd;
        final x0 = lado ? 250 + r[i] * 110 : 18 + r[i] * 116;
        pintarParticula(canvas, x0 + (lado ? 1 : -1) * u * 22, 162 + u * 80, s[i] * (.8 + u * 1.2), tipo, cor,
            sin(pi * u) * k * .9);
      }
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_Particulas o) => o.sim != sim;
}
