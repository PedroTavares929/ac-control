import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../tema.dart';

/// Ondas de Bluetooth a sair do carro enquanto a app procura ou liga. Paradas, não se desenham.
class OndasProcura extends StatefulWidget {
  const OndasProcura({super.key, required this.ativas, required this.child});

  final bool ativas;
  final Widget child;

  @override
  State<OndasProcura> createState() => _OndasProcuraState();
}

class _OndasProcuraState extends State<OndasProcura> with SingleTickerProviderStateMixin {
  late final _a = AnimationController(vsync: this, duration: const Duration(milliseconds: 2100));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _acertar();
  }

  @override
  void didUpdateWidget(OndasProcura old) {
    super.didUpdateWidget(old);
    _acertar();
  }

  /// A repetir (e não só a acabar a última onda).
  bool _aRepetir = false;

  void _acertar() {
    if (widget.ativas && !semAnimacoes(context)) {
      // Também quando a última onda ainda está a acabar: volta a repetir.
      if (!_aRepetir) _a.repeat();
      _aRepetir = true;
    } else if (_aRepetir) {
      _aRepetir = false;
      // Acaba a onda que vai a meio, em vez de a cortar.
      _a.animateTo(1, duration: _a.duration! * (1 - _a.value)).whenComplete(() {
        if (!_aRepetir) _a.value = 0;
      });
    }
  }

  @override
  void dispose() {
    _a.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => CustomPaint(
        painter: _OndasPainter(_a),
        child: RepaintBoundary(child: widget.child),
      );
}

class _OndasPainter extends CustomPainter {
  _OndasPainter(this.a) : super(repaint: a);

  final Animation<double> a;

  @override
  void paint(Canvas canvas, Size s) {
    if (a.value == 0) return;
    final centro = Offset(s.width / 2, s.height * 0.42);
    final maximo = s.height * 0.62;
    // Três anéis desfasados, que crescem e se apagam.
    for (var k = 0; k < 3; k++) {
      final f = (a.value + k / 3) % 1;
      final r = s.width * 0.28 + f * maximo;
      final alfa = sin(f * pi) * 0.45 * (1 - f);
      canvas.drawCircle(
        centro,
        r,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = 2
          ..color = Cor.gelo.withValues(alpha: alfa),
      );
    }
  }

  @override
  bool shouldRepaint(_OndasPainter o) => o.a != a;
}
