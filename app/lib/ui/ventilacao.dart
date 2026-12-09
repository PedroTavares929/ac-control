import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../controlo/controlador.dart';
import '../l10n/textos.dart';
import '../painel/modelo.dart';
import 'animacao/ventoinha.dart';
import 'tema.dart';

/// Ventilação 1–12: barras que se tocam ou arrastam, − / + ao lado e o AUTO.
class FaixaVentilacao extends StatelessWidget {
  const FaixaVentilacao({super.key, required this.c});

  final Controlador c;

  @override
  Widget build(BuildContext context) {
    final p = c.painel!;
    final v = c.valor(Campo.ventilacao);
    final aCaminho = c.aCaminho(Campo.ventilacao);
    final auto = c.led(Led.auto);
    final t = AppLocalizations.of(context);
    final texto = !p.ligado && !aCaminho ? t.ventDesligada : (auto ? t.ventAuto(v) : t.ventDe12(v));
    return Container(
      padding: const EdgeInsets.fromLTRB(18, 16, 14, 14),
      decoration: BoxDecoration(color: Cor.consola, borderRadius: BorderRadius.circular(26)),
      child: Column(
        children: [
          Row(
            children: [
              Ventoinha(nivel: v, ligada: p.ligado),
              const SizedBox(width: 8),
              Text(t.ventTitulo, style: archivo(15, largura: 85, peso: 500, cor: Cor.nevoa)),
              const SizedBox(width: 10),
              if (aCaminho) const PontoACaminho(tamanho: 6),
              const Spacer(),
              Text(texto, style: archivo(15, largura: 95, peso: 600)),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              _BotaoPequeno(icone: Icons.remove, rotulo: t.ventMenos, aoCarregar: () => c.mudar(Campo.ventilacao, -1)),
              const SizedBox(width: 6),
              Expanded(
                child: _Barras(
                  nivel: v,
                  doPainel: p.ventilacao,
                  ativo: p.ligado || aCaminho,
                  aCaminho: aCaminho,
                  aoEscolher: (n) => c.definir(Campo.ventilacao, n),
                ),
              ),
              const SizedBox(width: 6),
              _BotaoPequeno(icone: Icons.add, rotulo: t.ventMais, aoCarregar: () => c.mudar(Campo.ventilacao, 1)),
              const SizedBox(width: 10),
              BotaoAuto(c: c),
            ],
          ),
        ],
      ),
    );
  }
}

class _Barras extends StatefulWidget {
  const _Barras({required this.nivel, required this.doPainel, required this.ativo, required this.aCaminho, required this.aoEscolher});

  final int nivel;
  final int doPainel;
  final bool ativo;
  final bool aCaminho;
  final ValueChanged<int> aoEscolher;

  @override
  State<_Barras> createState() => _BarrasState();
}

class _BarrasState extends State<_Barras> {
  int? _ultimo;

  void _em(double x, double largura) {
    final n = (x / largura * Escala.ventMax).ceil().clamp(Escala.ventMin, Escala.ventMax);
    if (n == _ultimo) return;
    _ultimo = n;
    HapticFeedback.selectionClick();
    widget.aoEscolher(n);
  }

  @override
  Widget build(BuildContext context) => LayoutBuilder(
        builder: (context, box) => GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTapDown: (d) {
            _ultimo = null;
            _em(d.localPosition.dx, box.maxWidth);
          },
          onHorizontalDragStart: (d) => _ultimo = null,
          onHorizontalDragUpdate: (d) => _em(d.localPosition.dx, box.maxWidth),
          child: Semantics(
            label: AppLocalizations.of(context).ventNivel(widget.nivel),
            child: SizedBox(
              height: 48,
              // As barras enchem (ou esvaziam) em cascata, uma atrás da outra.
              child: TweenAnimationBuilder<double>(
                tween: Tween(end: widget.nivel.toDouble()),
                duration: semAnimacoes(context) ? Duration.zero : const Duration(milliseconds: 340),
                curve: Curves.easeOutCubic,
                builder: (_, cheio, _) => CustomPaint(
                    painter: _BarrasPainter(widget.nivel, cheio, widget.doPainel, widget.ativo, widget.aCaminho)),
              ),
            ),
          ),
        ),
      );
}

class _BarrasPainter extends CustomPainter {
  _BarrasPainter(this.nivel, this.cheio, this.doPainel, this.ativo, this.aCaminho);

  final int nivel;

  /// O nível a meio da cascata: cada barra enche-se à vez.
  final double cheio;
  final int doPainel;
  final bool ativo;
  final bool aCaminho;

  @override
  void paint(Canvas canvas, Size s) {
    const n = Escala.ventMax;
    const gap = 4.0;
    final w = (s.width - gap * (n - 1)) / n;
    for (var k = 1; k <= n; k++) {
      final h = 12 + (s.height - 12) * (k - 1) / (n - 1);
      final r = RRect.fromRectAndRadius(Rect.fromLTWH((k - 1) * (w + gap), s.height - h, w, h), const Radius.circular(3));
      final Color cor;
      if (!ativo) {
        cor = Cor.tinta.withValues(alpha: k == 1 ? 0.22 : 0.08);
      } else {
        final cheia = aCaminho && k > doPainel ? Cor.tinta.withValues(alpha: 0.5) : Cor.tinta;
        final vazia = aCaminho && k <= doPainel ? Cor.tinta.withValues(alpha: 0.28) : Cor.tinta.withValues(alpha: 0.1);
        cor = Color.lerp(vazia, cheia, (cheio - (k - 1)).clamp(0.0, 1.0))!;
      }
      canvas.drawRRect(r, Paint()..color = cor);
    }
  }

  @override
  bool shouldRepaint(_BarrasPainter o) =>
      o.nivel != nivel || o.cheio != cheio || o.doPainel != doPainel || o.ativo != ativo || o.aCaminho != aCaminho;
}

class _BotaoPequeno extends StatelessWidget {
  const _BotaoPequeno({required this.icone, required this.rotulo, required this.aoCarregar});

  final IconData icone;
  final String rotulo;
  final VoidCallback aoCarregar;

  @override
  Widget build(BuildContext context) => IconButton(
        tooltip: rotulo,
        onPressed: () {
          HapticFeedback.selectionClick();
          aoCarregar();
        },
        style: IconButton.styleFrom(backgroundColor: Cor.tinta.withValues(alpha: 0.08), fixedSize: const Size(48, 48)),
        icon: Icon(icone, color: Cor.tinta),
      );
}

/// AUTO: tocar = um toque; manter = fica carregado no painel (ao fim de ~3 s iguala os lados, como no carro).
class BotaoAuto extends StatelessWidget {
  const BotaoAuto({super.key, required this.c});

  final Controlador c;

  @override
  Widget build(BuildContext context) {
    final aceso = c.led(Led.auto);
    return Semantics(
      button: true,
      toggled: aceso,
      label: 'AUTO',
      child: GestureDetector(
        onLongPressStart: (_) {
          HapticFeedback.mediumImpact();
          c.manter(Kd.autoEsq);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text(AppLocalizations.of(context).autoCarregado), duration: const Duration(seconds: 3)),
          );
        },
        onLongPressEnd: (_) => c.largar(),
        child: Material(
          color: aceso ? Cor.consolaAlta : Cor.tinta.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(16),
          child: InkWell(
            borderRadius: BorderRadius.circular(16),
            onTap: () {
              HapticFeedback.selectionClick();
              c.tecla(Kd.autoEsq);
            },
            child: SizedBox(
              width: 66,
              height: 52,
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  LuzLed(aceso: aceso, aCaminho: c.ledACaminho(Led.auto)),
                  const SizedBox(height: 7),
                  // Com letra muito grande, encolhe para caber no botão.
                  Flexible(child: FittedBox(fit: BoxFit.scaleDown, child: Text('AUTO', style: archivo(14, largura: 110, peso: 700)))),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A risca de luz por cima de cada botão, como os LEDs do painel.
class LuzLed extends StatelessWidget {
  const LuzLed({super.key, required this.aceso, this.aCaminho = false, this.largura = 22});

  final bool aceso;
  final bool aCaminho;
  final double largura;

  @override
  Widget build(BuildContext context) {
    // A risca acende com um brilho que cresce e passa um pouco do fim antes de assentar.
    final risca = TweenAnimationBuilder<double>(
      tween: Tween(end: aceso ? 1 : 0),
      duration: semAnimacoes(context) ? Duration.zero : const Duration(milliseconds: 300),
      curve: aceso ? Curves.easeOutBack : Curves.easeOutCubic,
      builder: (_, v, _) {
        final luz = v.clamp(0.0, 1.0);
        return Container(
          width: largura,
          height: 3,
          decoration: BoxDecoration(
            color: Color.lerp(Cor.tinta.withValues(alpha: 0.14), Cor.tinta, luz),
            borderRadius: BorderRadius.circular(2),
            boxShadow: v > 0.01 ? [BoxShadow(color: Cor.tinta.withValues(alpha: 0.6 * luz), blurRadius: 6 * v)] : null,
          ),
        );
      },
    );
    // Sempre a mesma árvore, para o brilho não recomeçar quando o pedido parte ou chega.
    return _Pulsar(ativo: aCaminho, child: risca);
  }
}

class _Pulsar extends StatefulWidget {
  const _Pulsar({required this.ativo, required this.child});
  final bool ativo;
  final Widget child;

  @override
  State<_Pulsar> createState() => _PulsarState();
}

class _PulsarState extends State<_Pulsar> with SingleTickerProviderStateMixin {
  late final _a = AnimationController(vsync: this, duration: const Duration(milliseconds: 500));
  late final _opacidade = Tween(begin: 0.35, end: 1.0).animate(_a);

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _acertar();
  }

  @override
  void didUpdateWidget(_Pulsar old) {
    super.didUpdateWidget(old);
    _acertar();
  }

  void _acertar() {
    if (!widget.ativo || semAnimacoes(context)) {
      _a.value = 1;
    } else if (!_a.isAnimating) {
      _a.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _a.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FadeTransition(opacity: _opacidade, child: widget.child);
}
