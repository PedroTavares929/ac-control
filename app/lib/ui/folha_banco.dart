import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../controlo/controlador.dart';
import '../l10n/textos.dart';
import '../painel/modelo.dart';
import 'cabine.dart';
import 'tema.dart';

Future<void> mostrarFolhaBanco(BuildContext context, Controlador c, Lado lado) => showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => _FechaSemLigacao(c: c, child: ListenableBuilder(listenable: c, builder: (context, _) => _FolhaBanco(c: c, lado: lado))),
    );

/// Fecha a folha quando a ligação cai: sem ligação, os toques nos níveis perdiam-se (a cabine também deixa de os aceitar).
class _FechaSemLigacao extends StatefulWidget {
  const _FechaSemLigacao({required this.c, required this.child});

  final Controlador c;
  final Widget child;

  @override
  State<_FechaSemLigacao> createState() => _FechaSemLigacaoState();
}

class _FechaSemLigacaoState extends State<_FechaSemLigacao> {
  @override
  void initState() {
    super.initState();
    widget.c.addListener(_ver);
  }

  @override
  void dispose() {
    widget.c.removeListener(_ver);
    super.dispose();
  }

  void _ver() {
    if (widget.c.ligado) return;
    widget.c.removeListener(_ver);
    final rota = ModalRoute.of(context);
    if (rota == null || !rota.isActive) return;
    rota.isCurrent ? Navigator.of(context).pop() : Navigator.of(context).removeRoute(rota);
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

class _FolhaBanco extends StatelessWidget {
  const _FolhaBanco({required this.c, required this.lado});

  final Controlador c;
  final Lado lado;

  @override
  Widget build(BuildContext context) {
    final banco = c.painel?.bancos[lado] ?? const Banco(0, Dono.comando);
    final fim = c.fimTemporizador[lado];
    final t = AppLocalizations.of(context);
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(t.bancoTitulo(lado.name), style: archivo(22, largura: 105, peso: 650)),
            const SizedBox(height: 4),
            Text(
              banco.dono == Dono.comando ? t.bancoMandaComando : t.bancoMandaApp,
              style: archivo(14, largura: 95, cor: Cor.nevoa, altura: 1.35),
            ),
            const SizedBox(height: 18),
            Center(
              child: TweenAnimationBuilder<double>(
                tween: Tween(end: banco.nivel.toDouble()),
                duration: semAnimacoes(context) ? Duration.zero : const Duration(milliseconds: 480),
                curve: Curves.easeOutCubic,
                builder: (_, nivel, _) => CustomPaint(size: const Size(104, 126), painter: BancoPainter(nivel)),
              ),
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                for (var n = 0; n <= Escala.bancoMax; n++) ...[
                  if (n > 0) const SizedBox(width: 6),
                  Expanded(child: _Nivel(n: n, escolhido: banco.nivel == n, aoTocar: () => c.banco(lado, n))),
                ],
              ],
            ),
            const SizedBox(height: 22),
            Text(t.bancoDesligarSozinho, style: archivo(15, largura: 85, peso: 500, cor: Cor.nevoa)),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _Opcao(texto: t.bancoNunca, escolhida: fim == null, aoTocar: () => c.temporizador(lado, null)),
                for (final m in const [5, 10, 15, 20])
                  _Opcao(
                    texto: t.minutos(m),
                    escolhida: false,
                    aoTocar: banco.nivel == 0 ? null : () => c.temporizador(lado, m),
                  ),
              ],
            ),
            if (fim != null) ...[
              const SizedBox(height: 12),
              Text(t.bancoDesligaAs('${fim.hour.toString().padLeft(2, '0')}:${fim.minute.toString().padLeft(2, '0')}'), style: archivo(14, largura: 95, cor: Cor.nevoa)),
            ],
          ],
        ),
      ),
    );
  }
}

class _Nivel extends StatelessWidget {
  const _Nivel({required this.n, required this.escolhido, required this.aoTocar});

  final int n;
  final bool escolhido;
  final VoidCallback aoTocar;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return Semantics(
        button: true,
        selected: escolhido,
        label: n == 0 ? t.bancoDesligado : t.bancoNivel(n),
        child: Material(
          color: escolhido ? (n == 0 ? Cor.consolaAlta : Color.lerp(Cor.consola, Cor.brasa, 0.25 + n * 0.1)) : Cor.cabine,
          borderRadius: BorderRadius.circular(14),
          child: InkWell(
            borderRadius: BorderRadius.circular(14),
            onTap: () {
              HapticFeedback.selectionClick();
              aoTocar();
            },
            child: SizedBox(
              height: 52,
              // Num ecrã estreito, "Выкл" encolhe um pouco em vez de se partir a meio.
              child: Center(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Text(n == 0 ? t.bancoOff : '$n', style: archivo(17, largura: 110, peso: escolhido ? 700 : 500)),
                ),
              ),
            ),
          ),
        ),
      );
  }
}

class _Opcao extends StatelessWidget {
  const _Opcao({required this.texto, required this.escolhida, required this.aoTocar});

  final String texto;
  final bool escolhida;
  final VoidCallback? aoTocar;

  @override
  Widget build(BuildContext context) => ChoiceChip(
        label: Text(texto, style: archivo(14, peso: 550, cor: aoTocar == null ? Cor.nevoa : Cor.tinta)),
        selected: escolhida,
        onSelected: aoTocar == null ? null : (_) => aoTocar!(),
        showCheckmark: false,
        selectedColor: Cor.consolaAlta,
        backgroundColor: Cor.cabine,
        side: const BorderSide(color: Cor.linha),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 10),
      );
}
