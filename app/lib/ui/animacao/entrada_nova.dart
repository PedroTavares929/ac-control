import 'package:material_ui/material_ui.dart';

import '../tema.dart';

/// Uma linha que acabou de chegar abre espaço e aparece, a deslizar um pouco de cima.
/// Só anima se for mesmo nova ([nova]); as antigas (ao abrir o ecrã ou ao fazer scroll) aparecem logo.
class EntradaNova extends StatefulWidget {
  const EntradaNova({super.key, required this.nova, required this.child});

  final bool nova;
  final Widget child;

  @override
  State<EntradaNova> createState() => _EntradaNovaState();
}

class _EntradaNovaState extends State<EntradaNova> with SingleTickerProviderStateMixin {
  late final _a = AnimationController(vsync: this, duration: const Duration(milliseconds: 320), value: 1);
  late final _curva = CurvedAnimation(parent: _a, curve: Curves.easeOutCubic);
  late final _deslizar = Tween(begin: const Offset(0, -0.25), end: Offset.zero).animate(_curva);
  bool _visto = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_visto) return;
    _visto = true;
    if (widget.nova && !semAnimacoes(context)) _a.forward(from: 0);
  }

  @override
  void dispose() {
    _curva.dispose();
    _a.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => SizeTransition(
    sizeFactor: _curva,
    alignment: Alignment.topCenter,
    child: FadeTransition(
      opacity: _curva,
      child: SlideTransition(position: _deslizar, child: widget.child),
    ),
  );
}

/// Um aviso no topo do ecrã que aparece ou some abrindo e fechando o seu espaço, sem empurrar o resto aos saltos.
class AvisoAnimado extends StatelessWidget {
  const AvisoAnimado({super.key, required this.child});

  /// Null = sem aviso.
  final Widget? child;

  @override
  Widget build(BuildContext context) => semAnimacoes(context)
      ? child ?? const SizedBox(width: double.infinity)
      : AnimatedSize(
          duration: const Duration(milliseconds: 260),
          curve: Curves.easeOutCubic,
          alignment: Alignment.topCenter,
          child: AnimatedSwitcher(
            duration: const Duration(milliseconds: 220),
            child: child ?? const SizedBox(width: double.infinity),
          ),
        );
}
