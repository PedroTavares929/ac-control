import 'package:material_ui/material_ui.dart';

import '../../controlo/controlador.dart';
import 'controlos_comuns.dart';
import 'modo_arrumado.dart';
import 'modo_condutor.dart';
import 'modo_correntes.dart';
import 'modo_corte.dart';

/// "Para onde vai o ar": em cima a distribuição, no modo escolhido em Mais → Aparência; em baixo a entrada de ar,
/// o A/C e o desembaciar, sempre iguais. Muda logo quando se escolhe outro modo.
class ZonaAr extends StatelessWidget {
  const ZonaAr({super.key, required this.c});

  final Controlador c;

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
        valueListenable: c.modoAr,
        builder: (context, modo, _) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            DistribuicaoAr(c: c, modo: modo),
            const SizedBox(height: 14),
            ControlosArComuns(c: c),
          ],
        ),
      );
}

/// Só a parte de cima, num modo dado (também serve para as pré-visualizações da Aparência).
class DistribuicaoAr extends StatelessWidget {
  const DistribuicaoAr({super.key, required this.c, required this.modo});

  final Controlador c;
  final ModoAr modo;

  @override
  Widget build(BuildContext context) => switch (modo) {
        ModoAr.corte => DistribuicaoCorte(c: c),
        ModoAr.correntes => DistribuicaoCorrentes(c: c),
        ModoAr.condutor => DistribuicaoCondutor(c: c),
        ModoAr.arrumado => DistribuicaoArrumado(c: c),
      };
}
