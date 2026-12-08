import 'dart:math';
import 'dart:ui';

/// Um `Path` a partir do atributo `d` de um caminho SVG (M L H V C S Q T A Z, absolutos e relativos).
/// Serve para trazer os desenhos da página de propostas tal como estão, sem pacotes de SVG.
Path caminhoSvg(String d) {
  final p = Path();
  final tokens = RegExp(r'[MmLlHhVvCcSsQqTtAaZz]|-?(?:\d+\.?\d*|\.\d+)(?:[eE][-+]?\d+)?').allMatches(d).map((m) => m[0]!).toList();
  var i = 0;
  var cmd = '';
  var x = 0.0, y = 0.0, x0 = 0.0, y0 = 0.0;
  // Último ponto de controlo (para S e T).
  var cx = 0.0, cy = 0.0;
  var ultimo = '';
  bool eCmd(String t) => RegExp(r'^[A-Za-z]$').hasMatch(t);
  double n() => double.parse(tokens[i++]);
  bool flag() => n() != 0;

  while (i < tokens.length) {
    if (eCmd(tokens[i])) cmd = tokens[i++];
    final rel = cmd == cmd.toLowerCase();
    final dx = rel ? x : 0.0, dy = rel ? y : 0.0;
    switch (cmd.toUpperCase()) {
      case 'M':
        x = n() + dx;
        y = n() + dy;
        p.moveTo(x, y);
        x0 = x;
        y0 = y;
        cmd = rel ? 'l' : 'L'; // pares seguintes são linhas
      case 'L':
        x = n() + dx;
        y = n() + dy;
        p.lineTo(x, y);
      case 'H':
        x = n() + dx;
        p.lineTo(x, y);
      case 'V':
        y = n() + dy;
        p.lineTo(x, y);
      case 'C':
        final x1 = n() + dx, y1 = n() + dy, x2 = n() + dx, y2 = n() + dy;
        x = n() + dx;
        y = n() + dy;
        p.cubicTo(x1, y1, x2, y2, x, y);
        cx = x2;
        cy = y2;
      case 'S':
        final r = 'CS'.contains(ultimo.toUpperCase());
        final x1 = r ? 2 * x - cx : x, y1 = r ? 2 * y - cy : y;
        final x2 = n() + dx, y2 = n() + dy;
        x = n() + dx;
        y = n() + dy;
        p.cubicTo(x1, y1, x2, y2, x, y);
        cx = x2;
        cy = y2;
      case 'Q':
        final x1 = n() + dx, y1 = n() + dy;
        x = n() + dx;
        y = n() + dy;
        p.quadraticBezierTo(x1, y1, x, y);
        cx = x1;
        cy = y1;
      case 'T':
        final r = 'QT'.contains(ultimo.toUpperCase());
        final x1 = r ? 2 * x - cx : x, y1 = r ? 2 * y - cy : y;
        x = n() + dx;
        y = n() + dy;
        p.quadraticBezierTo(x1, y1, x, y);
        cx = x1;
        cy = y1;
      case 'A':
        final rx = n(), ry = n(), rot = n(), grande = flag(), horario = flag();
        x = n() + dx;
        y = n() + dy;
        p.arcToPoint(Offset(x, y),
            radius: Radius.elliptical(rx, ry), rotation: rot * pi / 180, largeArc: grande, clockwise: horario);
      case 'Z':
        p.close();
        x = x0;
        y = y0;
    }
    ultimo = cmd;
  }
  return p;
}
