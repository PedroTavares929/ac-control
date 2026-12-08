import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../controlo/controlador.dart';
import '../l10n/textos.dart';
import 'ar/zona_ar.dart';
import 'ecra_mais.dart';
import 'tema.dart';

/// O nome de um modo de "Para onde vai o ar".
String nomeModoAr(AppLocalizations t, ModoAr m) => switch (m) {
      ModoAr.corte => t.aparenciaModoCorte,
      ModoAr.correntes => t.aparenciaModoCorrentes,
      ModoAr.condutor => t.aparenciaModoCondutor,
      ModoAr.arrumado => t.aparenciaModoArrumado,
    };

String _notaModoAr(AppLocalizations t, ModoAr m) => switch (m) {
      ModoAr.corte => t.aparenciaModoCorteNota,
      ModoAr.correntes => t.aparenciaModoCorrentesNota,
      ModoAr.condutor => t.aparenciaModoCondutorNota,
      ModoAr.arrumado => t.aparenciaModoArrumadoNota,
    };

/// Mais → Aparência: o desenho de "Para onde vai o ar", com uma pré-visualização de cada modo.
class EcraAparencia extends StatelessWidget {
  const EcraAparencia({super.key, required this.c});

  final Controlador c;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return ValueListenableBuilder(
      valueListenable: c.modoAr,
      builder: (context, escolhido, _) => PaginaMais(
        titulo: t.aparenciaTitulo,
        children: [
          Text(t.aparenciaSeccaoAr, style: archivo(19, peso: 650)),
          const SizedBox(height: 4),
          Text(t.aparenciaSeccaoArNota, style: archivo(14, largura: 95, cor: Cor.nevoa, altura: 1.35)),
          const SizedBox(height: 16),
          for (final m in ModoAr.values) _CartaoModo(c: c, modo: m, escolhido: m == escolhido),
        ],
      ),
    );
  }
}

class _CartaoModo extends StatelessWidget {
  const _CartaoModo({required this.c, required this.modo, required this.escolhido});

  final Controlador c;
  final ModoAr modo;
  final bool escolhido;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final forma = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(20),
      side: BorderSide(color: escolhido ? Cor.tinta : Cor.linha, width: escolhido ? 2 : 1),
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Semantics(
        selected: escolhido,
        button: true,
        child: Material(
          color: Cor.consola,
          shape: forma,
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: () {
              HapticFeedback.selectionClick();
              c.mudarModoAr(modo);
            },
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 14, 14, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // O modo a sério, em miniatura e parado (sem ticker nem toques).
                  ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: ColoredBox(
                      color: Cor.cabine,
                      child: Padding(
                        padding: const EdgeInsets.all(8),
                        child: IgnorePointer(
                          child: ExcludeSemantics(
                            child: TickerMode(
                              enabled: false,
                              child: FittedBox(
                                fit: BoxFit.fitWidth,
                                alignment: Alignment.topCenter,
                                child: SizedBox(width: 380, child: DistribuicaoAr(c: c, modo: modo)),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 12),
                  Row(
                    children: [
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(nomeModoAr(t, modo), style: archivo(17, peso: 650)),
                            const SizedBox(height: 2),
                            Text(_notaModoAr(t, modo), style: archivo(13.5, largura: 92, cor: Cor.nevoa, altura: 1.3)),
                          ],
                        ),
                      ),
                      const SizedBox(width: 12),
                      Icon(
                        escolhido ? Icons.check_circle : Icons.radio_button_unchecked,
                        color: escolhido ? Cor.tinta : Cor.nevoa,
                        size: 26,
                        semanticLabel: escolhido ? t.aparenciaEscolhido : null,
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
