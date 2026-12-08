import 'dart:math';

import 'package:flutter/scheduler.dart';
import 'package:material_ui/material_ui.dart';

import '../tema.dart';

/// Ventoinha pequena que roda à velocidade do nível (parada com o Climatronic desligado).
/// Acelera e trava devagar, como uma ventoinha a sério; desenha-se sozinha, sem reconstruir o ecrã.
class Ventoinha extends StatefulWidget {
  const Ventoinha({super.key, required this.nivel, required this.ligada, this.tamanho = 18});

  final int nivel;
  final bool ligada;
  final double tamanho;

  @override
  State<Ventoinha> createState() => _VentoinhaState();
}

class _VentoinhaState extends State<Ventoinha> with SingleTickerProviderStateMixin {
  late final Ticker _ticker = createTicker(_passo);
  final _angulo = ValueNotifier(0.0);
  double _vel = 0; // voltas por segundo
  Duration _antes = Duration.zero;

  double get _alvo => widget.ligada ? 0.35 + widget.nivel * 0.22 : 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _acertar();
  }

  @override
  void didUpdateWidget(Ventoinha old) {
    super.didUpdateWidget(old);
    _acertar();
  }

  void _acertar() {
    if (semAnimacoes(context)) {
      if (_ticker.isActive) _ticker.stop();
      _vel = 0;
      return;
    }
    if (_alvo > 0 && !_ticker.isActive) {
      _antes = Duration.zero;
      _ticker.start();
    }
  }

  void _passo(Duration agora) {
    final dt = (agora - _antes).inMicroseconds / 1e6;
    _antes = agora;
    if (dt <= 0 || dt > 0.1) return;
    // Aproxima-se da velocidade do nível em ~0,4 s.
    _vel += (_alvo - _vel) * min(1, dt * 6);
    _angulo.value = (_angulo.value + _vel * dt * 2 * pi) % (2 * pi);
    if (_alvo == 0 && _vel < 0.02) {
      _vel = 0;
      _ticker.stop();
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    _angulo.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => RepaintBoundary(
        child: CustomPaint(
          size: Size.square(widget.tamanho),
          painter: _VentoinhaPainter(_angulo, widget.ligada ? Cor.tinta : Cor.nevoa),
        ),
      );
}

class _VentoinhaPainter extends CustomPainter {
  _VentoinhaPainter(this.angulo, this.cor) : super(repaint: angulo);

  final ValueNotifier<double> angulo;
  final Color cor;

  @override
  void paint(Canvas canvas, Size s) {
    final r = s.width / 2;
    canvas
      ..translate(r, r)
      ..rotate(angulo.value);
    final p = Paint()..color = cor;
    // Três pás curvas e o cubo.
    for (var k = 0; k < 3; k++) {
      final pa = Path()
        ..moveTo(0, 0)
        ..quadraticBezierTo(r * 0.75, -r * 0.55, r * 0.95, -r * 0.05)
        ..quadraticBezierTo(r * 0.55, r * 0.2, 0, 0);
      canvas.drawPath(pa, p);
      canvas.rotate(2 * pi / 3);
    }
    canvas.drawCircle(Offset.zero, r * 0.2, p);
  }

  @override
  bool shouldRepaint(_VentoinhaPainter o) => o.cor != cor || o.angulo != angulo;
}
