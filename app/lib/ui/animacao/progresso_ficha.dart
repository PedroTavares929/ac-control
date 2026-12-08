import 'package:material_ui/material_ui.dart';

import '../../controlo/controlador.dart';
import '../../controlo/favoritos.dart';
import '../tema.dart';

/// O favorito ficou mesmo no painel? (O `toquesPara` não conta os bancos.)
bool favoritoCumprido(Controlador c, Favorito f) {
  final p = c.painel;
  if (p == null || c.toquesPara(f) > 0) return false;
  return !p.temBancos || f.bancos.entries.every((e) => p.bancos[e.key]?.nivel == e.value);
}

/// Calor ou frio máximo: as duas temperaturas no limite.
bool maximoCumprido(Controlador c, int alvo) => c.painel?.esq == alvo && c.painel?.dir == alvo;

/// Fundo de uma ficha de favorito: enche-se com o progresso enquanto o favorito é aplicado e,
/// se no fim o painel ficou como pedido, mostra um visto curto. Não muda o tamanho nem o texto.
class ProgressoFicha extends StatefulWidget {
  const ProgressoFicha({super.key, required this.c, required this.nome, required this.cumprido, required this.child, this.raio = 18});

  final Controlador c;
  final String nome;
  final bool Function() cumprido;
  final Widget child;
  final double raio;

  @override
  State<ProgressoFicha> createState() => _ProgressoFichaState();
}

class _ProgressoFichaState extends State<ProgressoFicha> with SingleTickerProviderStateMixin {
  late final _visto = AnimationController(vsync: this, duration: const Duration(milliseconds: 1500));
  bool _aCorrer = false;

  bool get _minha => widget.c.progresso?.nome == widget.nome;

  @override
  void initState() {
    super.initState();
    _aCorrer = _minha;
    // No fim do visto, o enchimento apaga-se.
    _visto.addStatusListener((s) {
      if (s == AnimationStatus.completed && mounted) setState(() {});
    });
  }

  @override
  void didUpdateWidget(ProgressoFicha old) {
    super.didUpdateWidget(old);
    final agora = _minha;
    if (_aCorrer && !agora && widget.c.progresso == null && widget.cumprido()) {
      if (semAnimacoes(context)) {
        _visto.value = 0;
      } else {
        _visto.forward(from: 0);
      }
    }
    if (agora) _visto.value = 0;
    _aCorrer = agora;
  }

  @override
  void dispose() {
    _visto.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.c.progresso;
    final fracao = _minha && p != null ? (p.total == 0 ? 0.0 : p.feitos / p.total) : null;
    final semAnim = semAnimacoes(context);
    // Por cima da ficha (a cor dela é opaca), translúcido e sem apanhar toques.
    return Stack(
      clipBehavior: Clip.none,
      children: [
        widget.child,
        Positioned.fill(
          child: IgnorePointer(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(widget.raio),
              child: Align(
                alignment: Alignment.centerLeft,
                child: TweenAnimationBuilder<double>(
                  tween: Tween(end: fracao ?? (_visto.isAnimating ? 1 : 0)),
                  duration: semAnim ? Duration.zero : const Duration(milliseconds: 300),
                  curve: Curves.easeOutCubic,
                  builder: (_, v, _) => FractionallySizedBox(
                    widthFactor: v.clamp(0.0, 1.0),
                    heightFactor: 1,
                    child: AnimatedOpacity(
                      opacity: fracao != null || _visto.isAnimating ? 1 : 0,
                      duration: semAnim ? Duration.zero : const Duration(milliseconds: 250),
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          color: Cor.tinta.withValues(alpha: 0.09),
                          border: const Border(bottom: BorderSide(color: Cor.tinta, width: 2)),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
        Positioned(
          // No canto, um pouco por fora, para não tapar o nome.
          top: -5,
          right: -5,
          child: IgnorePointer(
            child: AnimatedBuilder(
              animation: _visto,
              builder: (_, _) {
                final v = _visto.value;
                if (v == 0 || v == 1) return const SizedBox.shrink();
                // Entra depressa com um pequeno salto, fica e apaga-se no fim.
                final entrar = Curves.easeOutBack.transform((v / 0.18).clamp(0.0, 1.0));
                final sair = 1 - ((v - 0.8) / 0.2).clamp(0.0, 1.0);
                return Opacity(
                  opacity: sair,
                  child: Transform.scale(
                    scale: entrar,
                    child: Container(
                      width: 18,
                      height: 18,
                      decoration: const BoxDecoration(color: Cor.tinta, shape: BoxShape.circle),
                      child: const Icon(Icons.check, size: 13, color: Cor.cabine),
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ],
    );
  }
}
