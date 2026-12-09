import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../../controlo/controlador.dart';
import '../../controlo/regras_ar.dart';
import '../../l10n/textos.dart';
import '../../painel/modelo.dart';
import '../tema.dart';
import 'comuns.dart';

/// A parte de baixo de "Para onde vai o ar", igual nos três modos (o mosaico da proposta B):
/// a entrada de ar num só controlo e, por baixo, três ladrilhos: A/C, desembaciar à frente e o óculo.
class ControlosArComuns extends StatelessWidget {
  const ControlosArComuns({super.key, required this.c});

  final Controlador c;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final ac = c.acLigado;
    return Column(
      children: [
        SeletorEntradaAr(c: c),
        const SizedBox(height: 8),
        Row(
          children: [
            Expanded(
              flex: 5,
              child: _Ladrilho(
                icone: IconeAr.floco,
                nome: t.arAC,
                nota: ac ? t.arACLigado : t.arACDesligado,
                aceso: ac,
                estilo: _Estilo.ac,
                aoTocar: c.alternarAC,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              flex: 4,
              child: _Ladrilho(
                icone: IconeAr.frente,
                nome: t.arDesembFrente,
                nota: t.arDesembFrenteNota,
                aceso: c.aDesembaciar,
                estilo: _Estilo.frente,
                aoTocar: c.alternarDesembFrente,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              flex: 4,
              child: _Ladrilho(
                icone: IconeAr.tras,
                nome: t.arDesembTras,
                nota: t.arDesembTrasNota,
                aceso: c.led(Led.desembTras),
                estilo: _Estilo.tras,
                aoTocar: c.alternarDesembTras,
              ),
            ),
          ],
        ),
      ],
    );
  }
}

String nomeEntrada(AppLocalizations t, EntradaAr e) => switch (e) {
      EntradaAr.fora => t.arEntradaFora,
      EntradaAr.auto => t.arEntradaAuto,
      EntradaAr.recircular => t.arEntradaRecircular,
    };

/// Entrada de ar: de fora, auto ou recircular, num só controlo (manda as teclas certas a partir do estado do painel).
class SeletorEntradaAr extends StatelessWidget {
  const SeletorEntradaAr({super.key, required this.c});

  final Controlador c;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final atual = c.entradaAr;
    return Semantics(
      label: t.arEntrada,
      container: true,
      child: Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(color: Cor.consola, borderRadius: BorderRadius.circular(18)),
        child: Row(
          children: [
            for (final e in EntradaAr.values)
              Expanded(
                child: _Opcao(
                  e: e,
                  nome: nomeEntrada(t, e),
                  escolhida: e == atual,
                  aoTocar: () {
                    if (e == atual) return;
                    HapticFeedback.selectionClick();
                    c.mudarEntradaAr(e);
                  },
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _Opcao extends StatelessWidget {
  const _Opcao({required this.e, required this.nome, required this.escolhida, required this.aoTocar});

  final EntradaAr e;
  final String nome;
  final bool escolhida;
  final VoidCallback aoTocar;

  @override
  Widget build(BuildContext context) {
    final cor = escolhida ? Cor.tinta : Cor.nevoa;
    final raio = BorderRadius.circular(14);
    return Semantics(
      inMutuallyExclusiveGroup: true,
      checked: escolhida,
      button: true,
      child: AnimatedContainer(
        duration: semAnimacoes(context) ? Duration.zero : const Duration(milliseconds: 200),
        height: 56,
        decoration: BoxDecoration(
          color: escolhida ? Cor.consolaAlta : Cor.consola,
          borderRadius: raio,
          border: Border.all(color: escolhida ? CorAr.contornoSeg : Cor.consola),
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: raio,
            onTap: aoTocar,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: Row(mainAxisAlignment: MainAxisAlignment.center, children: [
                Icone(IconeAr.daEntrada(e), tamanho: 20, cor: cor),
                const SizedBox(width: 8),
                Flexible(
                  child: Text(nome,
                      maxLines: 1, overflow: TextOverflow.ellipsis, style: archivo(14, largura: 90, peso: 600, cor: cor, altura: 1.1)),
                ),
              ]),
            ),
          ),
        ),
      ),
    );
  }
}

enum _Estilo { ac, frente, tras }

/// Um ladrilho de 76: ícone, nome grande e uma nota. Aceso, o A/C fica gelo com contorno, a frente clara e o óculo brasa.
class _Ladrilho extends StatelessWidget {
  const _Ladrilho({
    required this.icone,
    required this.nome,
    required this.nota,
    required this.aceso,
    required this.estilo,
    required this.aoTocar,
  });

  final IconeAr icone;
  final String nome;
  final String nota;
  final bool aceso;
  final _Estilo estilo;
  final VoidCallback aoTocar;

  @override
  Widget build(BuildContext context) {
    final (fundo, tinta, suave) = !aceso
        ? (Cor.consola, Cor.tinta, Cor.nevoa)
        : switch (estilo) {
            _Estilo.ac => (Color.lerp(Cor.consola, Cor.gelo, 0.22)!, Cor.tinta, const Color(0xFFBFE2FF)),
            _Estilo.frente => (Cor.tinta, CorAr.escuro, CorAr.escuro.withValues(alpha: 0.75)),
            _Estilo.tras => (Cor.brasa, const Color(0xFF1A1108), const Color(0xFF1A1108).withValues(alpha: 0.75)),
          };
    final raio = BorderRadius.circular(18);
    return Semantics(
      button: true,
      toggled: aceso,
      label: '$nome, $nota',
      excludeSemantics: true,
      child: AnimatedContainer(
        duration: semAnimacoes(context) ? Duration.zero : const Duration(milliseconds: 200),
        constraints: const BoxConstraints(minHeight: 76), // cresce com letra muito grande
        decoration: BoxDecoration(
          color: fundo,
          borderRadius: raio,
          border: Border.all(width: 1.5, color: aceso && estilo == _Estilo.ac ? Cor.gelo : fundo),
        ),
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            borderRadius: raio,
            onTap: () {
              HapticFeedback.selectionClick();
              aoTocar();
            },
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12.5),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icone(icone, cor: aceso ? suave : Cor.nevoa),
                  const SizedBox(height: 2),
                  Text(nome, maxLines: 1, overflow: TextOverflow.ellipsis, style: archivo(17, largura: 105, peso: 750, cor: tinta, altura: 1.15)),
                  Text(nota, maxLines: 1, overflow: TextOverflow.ellipsis, style: archivo(12, largura: 92, cor: suave, altura: 1.2)),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
