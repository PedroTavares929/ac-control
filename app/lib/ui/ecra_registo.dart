import 'package:clock/clock.dart';
import 'package:material_ui/material_ui.dart';

import '../controlo/controlador.dart';
import '../l10n/textos.dart';
import 'animacao/entrada_nova.dart';
import 'tema.dart';

/// O que a app pediu e o que o painel fez, do mais recente para o mais antigo.
class EcraRegisto extends StatelessWidget {
  const EcraRegisto({super.key, required this.c});

  final Controlador c;

  @override
  Widget build(BuildContext context) {
    final r = c.registo;
    final t = AppLocalizations.of(context);
    return CustomScrollView(
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
          sliver: SliverToBoxAdapter(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(t.registoTitulo, style: archivo(28, largura: 115, peso: 700)),
                const SizedBox(height: 6),
                Text(t.registoIntro,
                    style: archivo(15, largura: 95, cor: Cor.nevoa, altura: 1.35)),
              ],
            ),
          ),
        ),
        if (r.isEmpty)
          SliverFillRemaining(
            hasScrollBody: false,
            child: Center(child: Text(t.registoVazio, style: archivo(15, cor: Cor.nevoa))),
          )
        else
          SliverList.builder(
            itemCount: r.length,
            // Só as entradas que chegam com o ecrã já aberto aparecem animadas.
            itemBuilder: (_, i) => EntradaNova(key: ObjectKey(r[i]), nova: _nova(r[i]), child: _Linha(e: r[i])),
          ),
        const SliverToBoxAdapter(child: SizedBox(height: 24)),
      ],
    );
  }
}

/// As entradas já mostradas, para não voltarem a animar quando o scroll as recria.
final _vistas = Expando<bool>();

/// Nova = acabou de chegar (menos de 2 s) e ainda não foi mostrada.
bool _nova(EntradaRegisto e) {
  final nova = _vistas[e] == null && clock.now().difference(e.hora) < const Duration(seconds: 2);
  _vistas[e] = true;
  return nova;
}

class _Linha extends StatelessWidget {
  const _Linha({required this.e});

  final EntradaRegisto e;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final (cor, quem) = switch (e.tipo) {
      TipoRegisto.app => (Cor.tinta, t.registoApp),
      TipoRegisto.painel => (Cor.gelo, t.registoPainel),
      TipoRegisto.aviso => (Cor.brasa, t.registoAviso),
      TipoRegisto.ligacao => (Cor.nevoa, t.registoLigacao),
    };
    final h = e.hora;
    final hora = '${h.hour.toString().padLeft(2, '0')}:${h.minute.toString().padLeft(2, '0')}:${h.second.toString().padLeft(2, '0')}';
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 7),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(width: 66, child: Text(hora, style: archivo(13, largura: 85, cor: Cor.nevoa, altura: 1.5))),
          Container(
            margin: const EdgeInsets.only(top: 6, right: 12),
            width: 3,
            height: 12,
            decoration: BoxDecoration(color: cor, borderRadius: BorderRadius.circular(2)),
          ),
          Expanded(
            child: Text.rich(
              TextSpan(children: [
                TextSpan(text: e.texto, style: archivo(15, largura: 95, altura: 1.35)),
                TextSpan(text: '  $quem', style: archivo(12, largura: 90, cor: Cor.nevoa)),
              ]),
            ),
          ),
        ],
      ),
    );
  }
}
