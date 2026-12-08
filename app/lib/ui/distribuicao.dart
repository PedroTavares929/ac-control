import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../controlo/controlador.dart';
import '../l10n/textos.dart';
import '../painel/modelo.dart';
import 'tema.dart';
import 'ventilacao.dart';

/// Todos os botões com luz do painel, numa grelha: para onde vai o ar, recirculação, ECON e desembaciadores.
class ControlosAr extends StatelessWidget {
  const ControlosAr({super.key, required this.c});

  final Controlador c;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final nota = c.led(Led.desembFrente) ? t.arTudoVidro : (c.led(Led.auto) ? t.arAutoEscolhe : '');
    Widget b(Led l, String nome, Widget icone) => Expanded(child: _Interruptor(c: c, led: l, nome: nome, icone: icone));
    const g = SizedBox(width: 8);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(4, 0, 4, 10),
          child: Row(
            children: [
              Expanded(
                child: Text(t.arTitulo,
                    maxLines: 1, overflow: TextOverflow.ellipsis, style: archivo(15, largura: 85, peso: 500, cor: Cor.nevoa)),
              ),
              const SizedBox(width: 8),
              Text(nota, style: archivo(13, largura: 90, cor: Cor.nevoa)),
            ],
          ),
        ),
        Row(children: [
          b(Led.paraBrisas, t.botaoParaBrisas, const Pictograma(Saida.paraBrisas)),
          g,
          b(Led.face, t.botaoCara, const Pictograma(Saida.face)),
          g,
          b(Led.pes, t.botaoPes, const Pictograma(Saida.pes)),
        ]),
        const SizedBox(height: 8),
        Row(children: [
          b(Led.recirc, t.botaoRecirc, const Icon(Icons.sync, size: 24)),
          g,
          b(Led.recircAuto, t.botaoRecircAuto, const Icon(Icons.autorenew, size: 24)),
          g,
          b(Led.econ, 'ECON', const Icon(Icons.eco_outlined, size: 24)),
        ]),
        const SizedBox(height: 8),
        Row(children: [
          b(Led.desembFrente, t.botaoDesembFrente, const IconeDesemb(frente: true)),
          g,
          b(Led.desembTras, t.botaoDesembTras, const IconeDesemb(frente: false)),
        ]),
      ],
    );
  }
}

class _Interruptor extends StatelessWidget {
  const _Interruptor({required this.c, required this.led, required this.nome, required this.icone});

  final Controlador c;
  final Led led;
  final String nome;
  final Widget icone;

  @override
  Widget build(BuildContext context) {
    final aceso = c.led(led);
    return Semantics(
      button: true,
      toggled: aceso,
      label: nome,
      child: Material(
        color: aceso ? Cor.consolaAlta : Cor.consola,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          borderRadius: BorderRadius.circular(18),
          onTap: () {
            HapticFeedback.selectionClick();
            c.tecla(led.kd);
          },
          child: SizedBox(
            height: 80,
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                LuzLed(aceso: aceso, aCaminho: c.ledACaminho(led)),
                const SizedBox(height: 9),
                IconTheme(data: IconThemeData(color: aceso ? Cor.tinta : Cor.nevoa), child: SizedBox(height: 26, child: Center(child: icone))),
                const SizedBox(height: 5),
                Text(nome,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: archivo(12.5, largura: 88, peso: aceso ? 600 : 450, cor: aceso ? Cor.tinta : Cor.nevoa)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

enum Saida { paraBrisas, face, pes }

/// Pictograma dos botões de distribuição do carro: pessoa sentada, de lado, com a seta da saída de ar.
class Pictograma extends StatelessWidget {
  const Pictograma(this.saida, {super.key});

  final Saida saida;

  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: const Size(32, 26), painter: _PictogramaPainter(saida, IconTheme.of(context).color ?? Cor.tinta));
}

class _PictogramaPainter extends CustomPainter {
  _PictogramaPainter(this.saida, this.cor);

  final Saida saida;
  final Color cor;

  @override
  void paint(Canvas canvas, Size s) {
    final t = Paint()
      ..color = cor
      ..strokeWidth = 1.9
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    // Pessoa sentada, virada para a esquerda.
    canvas.drawCircle(const Offset(23, 4.5), 2.6, Paint()..color = cor);
    final corpo = Path()
      ..moveTo(24, 8.5)
      ..lineTo(26, 17)
      ..lineTo(18, 17)
      ..lineTo(17, 24);
    canvas.drawPath(corpo, t);
    canvas.drawLine(const Offset(24.5, 11), const Offset(19, 14), t);
    // Saída de ar.
    switch (saida) {
      case Saida.paraBrisas:
        canvas.drawLine(const Offset(2, 15), const Offset(10, 2), t..strokeWidth = 1.6);
        _seta(canvas, const Offset(14, 13), const Offset(8.5, 6), t..strokeWidth = 1.9);
      case Saida.face:
        _seta(canvas, const Offset(3, 6), const Offset(17, 6), t);
      case Saida.pes:
        _seta(canvas, const Offset(4, 12), const Offset(12, 23), t);
    }
  }

  void _seta(Canvas canvas, Offset a, Offset b, Paint t) {
    canvas.drawLine(a, b, t);
    final d = b - a;
    final u = d / d.distance;
    final n = Offset(-u.dy, u.dx);
    final ponta = Path()
      ..moveTo(b.dx + u.dx * 1.5, b.dy + u.dy * 1.5)
      ..lineTo(b.dx - u.dx * 4.5 + n.dx * 3.5, b.dy - u.dy * 4.5 + n.dy * 3.5)
      ..lineTo(b.dx - u.dx * 4.5 - n.dx * 3.5, b.dy - u.dy * 4.5 - n.dy * 3.5)
      ..close();
    canvas.drawPath(ponta, Paint()..color = t.color);
  }

  @override
  bool shouldRepaint(_PictogramaPainter o) => o.saida != saida || o.cor != cor;
}

/// Ícone do desembaciador: para-brisas (trapézio) ou vidro de trás (retângulo) com três ondas de calor.
class IconeDesemb extends StatelessWidget {
  const IconeDesemb({super.key, required this.frente});

  final bool frente;

  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: const Size(28, 23), painter: _DesembPainter(frente, IconTheme.of(context).color ?? Cor.tinta));
}

class _DesembPainter extends CustomPainter {
  _DesembPainter(this.frente, this.cor);

  final bool frente;
  final Color cor;

  @override
  void paint(Canvas canvas, Size s) {
    final p = Paint()
      ..color = cor
      ..strokeWidth = 1.8
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;
    final vidro = Path();
    if (frente) {
      vidro
        ..moveTo(2, s.height - 2)
        ..quadraticBezierTo(s.width / 2, s.height - 5, s.width - 2, s.height - 2)
        ..lineTo(s.width - 6, 3)
        ..quadraticBezierTo(s.width / 2, 1, 6, 3)
        ..close();
    } else {
      vidro.addRRect(RRect.fromRectAndRadius(Rect.fromLTWH(2, 3, s.width - 4, s.height - 6), const Radius.circular(3)));
    }
    canvas.drawPath(vidro, p);
    for (var k = 0; k < 3; k++) {
      final x = s.width * (0.32 + k * 0.18);
      final onda = Path()
        ..moveTo(x, s.height - 6)
        ..quadraticBezierTo(x - 2.5, s.height * 0.55, x, s.height * 0.45)
        ..quadraticBezierTo(x + 2.5, s.height * 0.35, x, 6.5);
      canvas.drawPath(onda, p..strokeWidth = 1.5);
    }
  }

  @override
  bool shouldRepaint(_DesembPainter o) => o.frente != frente || o.cor != cor;
}
