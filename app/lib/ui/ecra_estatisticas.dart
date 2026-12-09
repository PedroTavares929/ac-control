import 'package:material_ui/material_ui.dart';

import '../controlo/controlador.dart';
import '../controlo/estatisticas.dart';
import '../l10n/textos.dart';
import '../textos/automacoes.dart';
import 'linha_carro.dart';
import 'tema.dart';

Future<void> abrirEstatisticas(BuildContext context, Controlador c) => Navigator.of(context).push(
      MaterialPageRoute<void>(builder: (_) => EcraEstatisticas(c: c)),
    );

/// Resumos das viagens guardadas no telemóvel: números grandes, uma linha por faixa de temperatura
/// lá fora e as últimas viagens. Sem gráficos.
class EcraEstatisticas extends StatelessWidget {
  const EcraEstatisticas({super.key, required this.c});

  final Controlador c;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return Scaffold(
      body: SafeArea(
        child: ListenableBuilder(
          listenable: c,
          builder: (context, _) {
            final vs = c.auto.viagens();
            final faixas = Estatisticas.porFaixa(vs);
            final ultimas = vs.reversed.take(10).toList();
            return ListView(
              padding: const EdgeInsets.fromLTRB(8, 4, 20, 32),
              children: [
                Align(
                  alignment: Alignment.centerLeft,
                  child: IconButton(
                    icon: const Icon(Icons.arrow_back, color: Cor.tinta),
                    tooltip: MaterialLocalizations.of(context).backButtonTooltip,
                    onPressed: () => Navigator.of(context).maybePop(),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.only(left: 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(t.estTitulo, style: archivo(28, largura: 115, peso: 700)),
                      const SizedBox(height: 6),
                      Text(t.estIntro, style: archivo(15, largura: 95, cor: Cor.nevoa, altura: 1.35)),
                      const SizedBox(height: 22),
                      if (vs.isEmpty)
                        Text(t.estSemViagens, style: archivo(15, largura: 95, altura: 1.35))
                      else ...[
                        _Numeros(vs: vs),
                        if (faixas.isNotEmpty) ...[
                          const SizedBox(height: 28),
                          _Titulo(t.estPorFaixa),
                          for (final f in faixas) _LinhaFaixa(f: f),
                        ],
                        const SizedBox(height: 28),
                        _Titulo(t.estUltimas),
                        for (final v in ultimas) _LinhaViagem(v: v),
                        const SizedBox(height: 24),
                        TextButton.icon(
                          onPressed: () => _apagar(context),
                          icon: const Icon(Icons.delete_outline, color: Cor.nevoa, size: 20),
                          label: Text(t.estApagar, style: archivo(14.5, peso: 550, cor: Cor.nevoa)),
                        ),
                      ],
                    ],
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Future<void> _apagar(BuildContext context) async {
    final t = AppLocalizations.of(context);
    final sim = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Cor.consolaAlta,
        content: Text(t.estApagarPergunta, style: archivo(16, altura: 1.35)),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: Text(t.estCancelar, style: archivo(15, peso: 600))),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(t.estApagarSim, style: archivo(15, peso: 650, cor: Cor.brasa)),
          ),
        ],
      ),
    );
    if (sim ?? false) await c.auto.apagarViagens();
  }
}

class _Titulo extends StatelessWidget {
  const _Titulo(this.texto);

  final String texto;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Text(texto, style: archivo(15, largura: 85, peso: 500, cor: Cor.nevoa)),
      );
}

/// Quatro números grandes: viagens, tempo ao volante, compressor e recirculação.
class _Numeros extends StatelessWidget {
  const _Numeros({required this.vs});

  final List<Viagem> vs;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final comp = Estatisticas.parteDoTempo(vs, (v) => v.compressor) ?? 0;
    final rec = Estatisticas.parteDoTempo(vs, (v) => v.recirc) ?? 0;
    Widget numero(String valor, String rotulo, {Color? marca}) => Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(valor, maxLines: 1, style: archivo(30, largura: 112, peso: 680, altura: 1.05)),
              const SizedBox(height: 4),
              Row(
                children: [
                  if (marca != null) ...[
                    Container(width: 3, height: 13, color: marca),
                    const SizedBox(width: 6),
                  ],
                  Flexible(child: Text(rotulo, style: archivo(13, largura: 88, cor: Cor.nevoa))),
                ],
              ),
            ],
          ),
        );
    return Column(
      children: [
        Row(children: [
          numero('${vs.length}', t.estViagens(vs.length)),
          numero(t.duracao(Estatisticas.total(vs)), t.estTempoTotal),
        ]),
        const SizedBox(height: 18),
        Row(children: [
          numero(t.percentagem(comp), t.estCompressor, marca: Cor.gelo),
          numero(t.percentagem(rec), t.estRecirculacao, marca: Cor.nevoa),
        ]),
      ],
    );
  }
}

/// Uma faixa de temperatura lá fora: quantas viagens, quanto tempo a aquecer, compressor e interior.
class _LinhaFaixa extends StatelessWidget {
  const _LinhaFaixa({required this.f});

  final ResumoFaixa f;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final meio = ((f.de ?? (f.ate! - 5)) + (f.ate ?? (f.de! + 5))) / 2;
    final dentro = t.estDentro(t.grausCurto(f.intInicio), t.grausCurto(f.intFim));
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      decoration: BoxDecoration(color: Cor.consola, borderRadius: BorderRadius.circular(18)),
      clipBehavior: Clip.antiAlias,
      child: IntrinsicHeight(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(width: 4, color: corDeGraus(meio)),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(child: Text(t.faixaExterior(f.de, f.ate), style: archivo(16, peso: 650))),
                        Text(t.estNViagens(f.viagens), style: archivo(13, largura: 88, cor: Cor.nevoa)),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Wrap(
                      spacing: 14,
                      runSpacing: 4,
                      children: [
                        Text(t.aquecer(f.minAte60), style: archivo(14, largura: 94, peso: f.minAte60 == null ? 400 : 600)),
                        Text(t.estCompressorDe(t.percentagem(f.compressor)), style: archivo(14, largura: 94)),
                        if (f.intInicio != null) Text(dentro, style: archivo(14, largura: 94, cor: Cor.nevoa)),
                      ],
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _LinhaViagem extends StatelessWidget {
  const _LinhaViagem({required this.v});

  final Viagem v;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final m = MaterialLocalizations.of(context);
    final quando = '${m.formatShortMonthDay(v.inicio)}, ${m.formatTimeOfDay(TimeOfDay.fromDateTime(v.inicio), alwaysUse24HourFormat: true)}';
    final ext = v.extInicio;
    return Container(
      height: 44,
      decoration: const BoxDecoration(border: Border(bottom: BorderSide(color: Cor.linha))),
      child: Row(
        children: [
          Expanded(flex: 5, child: Text(quando, maxLines: 1, overflow: TextOverflow.ellipsis, style: archivo(14, largura: 92))),
          Expanded(flex: 3, child: Text(t.duracao(v.duracao), maxLines: 1, style: archivo(14, largura: 92, cor: Cor.nevoa))),
          // Com letra grande, estas colunas encolhem um pouco em vez de transbordar.
          Expanded(
            flex: 3,
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerLeft,
              child: Row(
                children: [
                  if (ext != null) ...[
                    Container(width: 3, height: 14, color: corDeGraus(ext)),
                    const SizedBox(width: 6),
                  ],
                  Text(t.grausCurto(ext), style: archivo(14, largura: 92)),
                ],
              ),
            ),
          ),
          // Minutos até a água chegar aos 60 °C.
          Expanded(
            flex: 3,
            child: v.minAte60 == null
                ? const SizedBox.shrink()
                : Semantics(
                    label: t.aquecer(v.minAte60),
                    excludeSemantics: true,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.centerRight,
                      child: Row(
                        children: [
                          const Icon(Icons.water_drop_outlined, size: 14, color: Cor.nevoa),
                          const SizedBox(width: 3),
                          Text(t.estMinutos(t.num1(v.minAte60!)), maxLines: 1, style: archivo(14, largura: 92, cor: Cor.nevoa)),
                        ],
                      ),
                    ),
                  ),
          ),
        ],
      ),
    );
  }
}
