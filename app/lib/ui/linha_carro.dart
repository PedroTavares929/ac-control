import 'package:material_ui/material_ui.dart';

import '../controlo/controlador.dart';
import '../painel/carro.dart';
import '../l10n/textos.dart';
import '../painel/modelo.dart';
import '../textos/automacoes.dart';
import 'tema.dart';

/// A cor de uma temperatura em °C, na mesma escala da cabine (16–28 °C de gelo a brasa).
Color corDeGraus(double c) => Cor.daTemp(((c - 15.5) * 2).round().clamp(Escala.lo, Escala.hi));

/// Por cima da cabine: o exterior, o interior e a água, discretos, só quando há dados.
class LinhaCarro extends StatelessWidget {
  const LinhaCarro({super.key, required this.c});

  final Controlador c;

  @override
  Widget build(BuildContext context) {
    final d = c.auto.carro;
    if (d == null || !d.temTemperaturas) return const SizedBox.shrink();
    final agua = d.agua;
    return Padding(
      padding: const EdgeInsets.fromLTRB(6, 0, 6, 10),
      child: Row(
        children: [
          if (d.exterior case final e?) Expanded(child: _Medida(rotulo: AppLocalizations.of(context).carroLaFora, valor: AppLocalizations.of(context).grausCurto(e), cor: corDeGraus(e))),
          if (d.interior case final i?) Expanded(child: _Medida(rotulo: AppLocalizations.of(context).carroDentro, valor: AppLocalizations.of(context).grausCurto(i), cor: corDeGraus(i))),
          if (agua != null)
            Expanded(
              child: _Medida(
                rotulo: AppLocalizations.of(context).carroAgua,
                valor: '$agua°',
                // Fria até aos 60 °C (o motor ainda não aquece o carro), depois morna.
                cor: agua < 60 ? Color.lerp(Cor.gelo, Cor.morno, (agua.clamp(0, 60)) / 60)! : Cor.morno,
              ),
            ),
        ],
      ),
    );
  }
}

class _Medida extends StatelessWidget {
  const _Medida({required this.rotulo, required this.valor, required this.cor});

  final String rotulo;
  final String valor;
  final Color cor;

  @override
  Widget build(BuildContext context) => Semantics(
        label: '$rotulo $valor',
        excludeSemantics: true,
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            Container(width: 3, height: 18, decoration: BoxDecoration(color: cor, borderRadius: BorderRadius.circular(1.5))),
            const SizedBox(width: 7),
            Text(valor, style: archivo(16, largura: 105, peso: 620)),
            const SizedBox(width: 5),
            Flexible(
              child: Text(rotulo, maxLines: 1, overflow: TextOverflow.ellipsis, style: archivo(13, largura: 85, cor: Cor.nevoa)),
            ),
          ],
        ),
      );
}

/// Avisos do que o carro está a fazer sozinho (o arranque já tem o seu, no ecrã do clima).
class AvisosAutomacoes extends StatelessWidget {
  const AvisosAutomacoes({super.key, required this.c});

  final Controlador c;

  @override
  Widget build(BuildContext context) {
    final a = c.auto.aCorrer;
    final outras = [for (final x in ACorrer.values) if (x != ACorrer.arranque && x != ACorrer.arejar && a.contains(x)) x];
    return Column(
      children: [
        if (a.contains(ACorrer.arejar))
          Container(
            margin: const EdgeInsets.only(bottom: 12),
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Color.lerp(Cor.consolaAlta, Cor.brasa, 0.16),
              borderRadius: BorderRadius.circular(20),
            ),
            child: Row(
              children: [
                const Icon(Icons.air, color: Cor.brasa),
                const SizedBox(width: 14),
                Expanded(child: Text(AppLocalizations.of(context).avisoAbreVidros, style: archivo(15, largura: 95, peso: 550, altura: 1.3))),
              ],
            ),
          ),
        for (final x in outras)
          Padding(
            padding: const EdgeInsets.fromLTRB(6, 0, 6, 10),
            child: Row(
              children: [
                const PontoACaminho(cor: Cor.gelo, tamanho: 7),
                const SizedBox(width: 10),
                Expanded(child: Text(AppLocalizations.of(context).avisoACorrer(x)!, style: archivo(13.5, largura: 92, cor: Cor.nevoa, altura: 1.3))),
              ],
            ),
          ),
      ],
    );
  }
}
