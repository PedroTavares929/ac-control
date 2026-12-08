import 'package:material_ui/material_ui.dart';

import '../tema.dart';

/// Um número cujos algarismos rolam para o valor novo: a subir, o novo vem de baixo; a descer, de cima.
/// Parado (e com as animações desligadas) é um só [Text], com o valor inteiro.
class NumeroRolante extends StatefulWidget {
  const NumeroRolante({super.key, required this.texto, required this.valor, required this.estilo});

  final String texto;

  /// Dá o sentido da rolagem (sobe ou desce), mesmo quando o algarismo que muda desce (21,5 → 22,0).
  final int valor;
  final TextStyle estilo;

  @override
  State<NumeroRolante> createState() => _NumeroRolanteState();
}

class _NumeroRolanteState extends State<NumeroRolante> with SingleTickerProviderStateMixin {
  late final _a = AnimationController(vsync: this, duration: const Duration(milliseconds: 320));
  String _de = '';
  int _sentido = 1;

  @override
  void didUpdateWidget(NumeroRolante old) {
    super.didUpdateWidget(old);
    if (old.texto == widget.texto) return;
    if (semAnimacoes(context)) {
      _a.value = 1;
      return;
    }
    // A meio de outra rolagem, parte do que já lá estava: o arrastar dá muitos passos seguidos.
    _de = old.texto;
    _sentido = widget.valor >= old.valor ? 1 : -1;
    _a.forward(from: 0);
  }

  @override
  void dispose() {
    _a.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
        animation: _a,
        builder: (context, _) {
          final para = widget.texto;
          if (!_a.isAnimating) return Text(para, style: widget.estilo);
          final t = Curves.easeOutCubic.transform(_a.value);
          // Mesmo número de casas: rolam só os algarismos que mudam, os da direita um pouco antes.
          // Casas diferentes (LO, HI, —, 9,5 → 10,0): o número todo rola de uma vez.
          final casas = _de.length == para.length
              ? [for (var k = 0; k < para.length; k++) (_de[k], para[k])]
              : [(_de, para)];
          return Semantics(
            label: para,
            child: ExcludeSemantics(
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  for (var k = 0; k < casas.length; k++)
                    casas[k].$1 == casas[k].$2
                        ? Text(casas[k].$2, style: widget.estilo)
                        : _Rolo(
                            de: casas[k].$1,
                            para: casas[k].$2,
                            t: (t * 1.15 - 0.15 * (casas.length - 1 - k) / casas.length).clamp(0.0, 1.0),
                            sentido: _sentido,
                            estilo: widget.estilo,
                          ),
                ],
              ),
            ),
          );
        },
      );
}

class _Rolo extends StatelessWidget {
  const _Rolo({required this.de, required this.para, required this.t, required this.sentido, required this.estilo});

  final String de;
  final String para;
  final double t;
  final int sentido;
  final TextStyle estilo;

  @override
  Widget build(BuildContext context) => ClipRect(
        child: Stack(
          alignment: Alignment.center,
          children: [
            // O novo define o tamanho; o antigo sai por cima (a subir) ou por baixo (a descer).
            Opacity(opacity: 0, child: Text(para, style: estilo)),
            FractionalTranslation(
              translation: Offset(0, -sentido * t),
              child: Opacity(opacity: 1 - t, child: Text(de, style: estilo)),
            ),
            FractionalTranslation(
              translation: Offset(0, sentido * (1 - t)),
              child: Opacity(opacity: t, child: Text(para, style: estilo)),
            ),
          ],
        ),
      );
}
