import 'dart:math';

import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';

import '../tema.dart';

/// Ao ligar ao carro, o ecrã do clima abre-se a partir do sítio dos bancos do desenho do carro:
/// um círculo que cresce, como quem entra na cabine. Ao sair (mudar de carro) não há animação.
class EntradaCabine extends StatefulWidget {
  const EntradaCabine({super.key, required this.dentro, required this.child});

  final bool dentro;
  final Widget child;

  @override
  State<EntradaCabine> createState() => _EntradaCabineState();
}

class _EntradaCabineState extends State<EntradaCabine> with SingleTickerProviderStateMixin {
  late final _a = AnimationController(vsync: this, duration: const Duration(milliseconds: 520), value: 1);

  @override
  void didUpdateWidget(EntradaCabine old) {
    super.didUpdateWidget(old);
    if (!old.dentro && widget.dentro && !semAnimacoes(context)) _a.forward(from: 0);
    if (!widget.dentro) _a.value = 1;
  }

  @override
  void dispose() {
    _a.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ColoredBox(
        color: Cor.cabine,
        // A árvore é sempre a mesma (só muda o recorte), para o ecrã não perder o estado no fim.
        child: AnimatedBuilder(
          animation: _a,
          child: widget.child,
          builder: (context, child) {
            // Abre depressa ao início, para o ecrã não ficar vazio.
            final t = Curves.easeOutCubic.transform(_a.value);
            return _Recorte(
              clipper: _Circulo(t),
              clipBehavior: _a.value >= 1 ? Clip.none : Clip.antiAlias,
              child: Transform.scale(scale: 0.97 + 0.03 * t, child: child),
            );
          },
        ),
      );
}

class _Circulo extends CustomClipper<Path> {
  _Circulo(this.t);

  final double t;

  @override
  Path getClip(Size s) {
    // Os bancos da frente ficam a ~36 % da altura, onde o EcraLigar desenha o carro.
    final centro = Offset(s.width / 2, s.height * 0.36);
    final raio = 80 + t * sqrt(s.width * s.width + s.height * s.height);
    return Path()..addOval(Rect.fromCircle(center: centro, radius: raio));
  }

  @override
  bool shouldReclip(_Circulo o) => o.t != t;
}

/// Um ClipPath que só recorta o desenho: os toques passam em todo o ecrã, mesmo a meio da abertura.
class _Recorte extends SingleChildRenderObjectWidget {
  const _Recorte({required this.clipper, required this.clipBehavior, super.child});

  final CustomClipper<Path> clipper;
  final Clip clipBehavior;

  @override
  RenderClipPath createRenderObject(BuildContext context) => _RenderRecorte(clipper: clipper, clipBehavior: clipBehavior);

  @override
  void updateRenderObject(BuildContext context, RenderClipPath r) => r
    ..clipper = clipper
    ..clipBehavior = clipBehavior;
}

class _RenderRecorte extends RenderClipPath {
  _RenderRecorte({super.clipper, super.clipBehavior});

  @override
  bool hitTest(BoxHitTestResult result, {required Offset position}) {
    if (!size.contains(position) || !hitTestChildren(result, position: position)) return false;
    result.add(BoxHitTestEntry(this, position));
    return true;
  }
}
