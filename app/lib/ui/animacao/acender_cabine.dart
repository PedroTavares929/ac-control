import 'package:material_ui/material_ui.dart';

import '../tema.dart';

/// Ligar ou desligar o Climatronic: uma faixa de luz (ao ligar) ou de sombra (ao desligar) passa
/// de cima para baixo pela cabine, como um painel a acender ou a apagar. Por cima de tudo, sem tocar no toque.
class AcenderCabine extends StatefulWidget {
  const AcenderCabine({super.key, required this.ligado, required this.child});

  final bool ligado;
  final Widget child;

  @override
  State<AcenderCabine> createState() => _AcenderCabineState();
}

class _AcenderCabineState extends State<AcenderCabine> with SingleTickerProviderStateMixin {
  late final _a = AnimationController(vsync: this, duration: const Duration(milliseconds: 560), value: 1);

  @override
  void didUpdateWidget(AcenderCabine old) {
    super.didUpdateWidget(old);
    if (old.ligado != widget.ligado && !semAnimacoes(context)) _a.forward(from: 0);
  }

  @override
  void dispose() {
    _a.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Stack(
        fit: StackFit.passthrough,
        children: [
          widget.child,
          Positioned.fill(
            child: IgnorePointer(
              child: RepaintBoundary(
                child: CustomPaint(painter: _Faixa(_a, widget.ligado ? Cor.tinta.withValues(alpha: 0.22) : Colors.black.withValues(alpha: 0.4))),
              ),
            ),
          ),
        ],
      );
}

class _Faixa extends CustomPainter {
  _Faixa(this.a, this.cor) : super(repaint: a);

  final Animation<double> a;
  final Color cor;

  @override
  void paint(Canvas canvas, Size s) {
    if (a.value >= 1) return;
    final t = Curves.easeInOutCubic.transform(a.value);
    final alto = s.height * 0.55;
    final y = -alto + t * (s.height + alto);
    final r = Rect.fromLTWH(0, y, s.width, alto);
    canvas.drawRect(
      r,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [cor.withValues(alpha: 0), cor, cor.withValues(alpha: 0)],
        ).createShader(r),
    );
  }

  @override
  bool shouldRepaint(_Faixa o) => o.cor != cor || o.a != a;
}
