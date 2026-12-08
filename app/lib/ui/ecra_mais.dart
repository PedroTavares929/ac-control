import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../controlo/controlador.dart';
import '../l10n/textos.dart';
import '../painel/simulado.dart';
import 'ecra_clima.dart';
import 'ecra_estatisticas.dart';
import 'ecra_registo.dart';
import 'folha_simulador.dart';
import 'tema.dart';

/// A versão do `pubspec.yaml` (um teste confirma que são iguais).
const versaoApp = '1.0.0';

/// O resto da app, numa lista: estatísticas, registo, o carro, a língua, o simulador e o "sobre".
class EcraMais extends StatelessWidget {
  const EcraMais({super.key, required this.c, required this.sim});

  final Controlador c;

  /// O painel simulado, quando é ele que está ligado (só então aparece o simulador).
  final PainelSimulado? sim;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final (estado, _) = estadoLigacao(t, c);
    final idioma = switch (c.idioma.value) {
      'pt' => 'Português',
      'en' => 'English',
      'ru' => 'Русский',
      _ => t.idiomaAutomatico,
    };
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
      children: [
        Text(t.navMais, style: archivo(28, largura: 115, peso: 700)),
        const SizedBox(height: 18),
        _Entrada(
          icone: Icons.insights_outlined,
          titulo: t.menuEstatisticas,
          nota: t.maisEstatisticasNota,
          aoTocar: () => abrirEstatisticas(context, c),
        ),
        _Entrada(
          icone: Icons.receipt_long_outlined,
          titulo: t.registoTitulo,
          nota: t.maisRegistoNota,
          aoTocar: () => _abrir(
            context,
            _Interior(
              child: ListenableBuilder(
                listenable: c,
                builder: (_, _) => EcraRegisto(c: c),
              ),
            ),
          ),
        ),
        _Entrada(
          icone: Icons.directions_car_outlined,
          titulo: t.maisCarro,
          nota: '${sim == null ? t.carro : t.carroSimulado} · $estado',
          aoTocar: () => _abrir(context, EcraCarro(c: c, simulado: sim != null)),
        ),
        _Entrada(icone: Icons.translate, titulo: t.menuIdioma, nota: idioma, aoTocar: () => mostrarIdioma(context, c)),
        if (sim case final sim?)
          _Entrada(
            icone: Icons.science_outlined,
            titulo: t.menuSimulador,
            nota: t.maisSimuladorNota,
            aoTocar: () => mostrarSimulador(context, c, sim),
          ),
        _Entrada(
          icone: Icons.info_outline,
          titulo: t.maisSobre,
          nota: t.sobreVersao(versaoApp),
          aoTocar: () => _abrir(context, const EcraSobre()),
        ),
      ],
    );
  }
}

Future<void> _abrir(BuildContext context, Widget ecra) =>
    Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => ecra));

class _Entrada extends StatelessWidget {
  const _Entrada({required this.icone, required this.titulo, required this.nota, required this.aoTocar});

  final IconData icone;
  final String titulo;
  final String nota;
  final VoidCallback aoTocar;

  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: 10),
    child: Material(
      color: Cor.consola,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () {
          HapticFeedback.selectionClick();
          aoTocar();
        },
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 14, 12, 14),
          child: Row(
            children: [
              Icon(icone, color: Cor.tinta, size: 24),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(titulo, style: archivo(17, peso: 650)),
                    const SizedBox(height: 2),
                    Text(nota, style: archivo(13.5, largura: 92, cor: Cor.nevoa, altura: 1.3)),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              const Icon(Icons.chevron_right, color: Cor.nevoa),
            ],
          ),
        ),
      ),
    ),
  );
}

/// Voltar, no canto de cima, como nas estatísticas.
class BotaoVoltar extends StatelessWidget {
  const BotaoVoltar({super.key});

  @override
  Widget build(BuildContext context) => Align(
    alignment: Alignment.centerLeft,
    child: IconButton(
      icon: const Icon(Icons.arrow_back, color: Cor.tinta),
      tooltip: MaterialLocalizations.of(context).backButtonTooltip,
      onPressed: () => Navigator.of(context).maybePop(),
    ),
  );
}

/// Um ecrã aberto a partir de "Mais" que já tem o seu próprio scroll: o voltar por cima dele.
class _Interior extends StatelessWidget {
  const _Interior({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(padding: EdgeInsets.fromLTRB(8, 4, 0, 0), child: BotaoVoltar()),
          Expanded(child: child),
        ],
      ),
    ),
  );
}

/// Um ecrã de texto aberto a partir de "Mais": voltar, título e o conteúdo.
class _Pagina extends StatelessWidget {
  const _Pagina({required this.titulo, required this.children});

  final String titulo;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(
      child: ListView(
        padding: const EdgeInsets.fromLTRB(8, 4, 20, 32),
        children: [
          const BotaoVoltar(),
          Padding(
            padding: const EdgeInsets.only(left: 12),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(titulo, style: archivo(28, largura: 115, peso: 700)),
                const SizedBox(height: 18),
                ...children,
              ],
            ),
          ),
        ],
      ),
    ),
  );
}

/// O carro ligado, o estado e "Mudar de carro".
class EcraCarro extends StatelessWidget {
  const EcraCarro({super.key, required this.c, required this.simulado});

  final Controlador c;
  final bool simulado;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return ListenableBuilder(
      listenable: c,
      builder: (context, _) => _Pagina(
        titulo: t.maisCarro,
        children: [
          Container(
            padding: const EdgeInsets.fromLTRB(12, 6, 8, 6),
            decoration: BoxDecoration(color: Cor.consola, borderRadius: BorderRadius.circular(20)),
            child: BarraEstado(c: c, simulado: simulado),
          ),
          const SizedBox(height: 26),
          Text(t.carroMudarNota, style: archivo(15, largura: 95, cor: Cor.nevoa, altura: 1.35)),
          const SizedBox(height: 12),
          SizedBox(
            width: double.infinity,
            height: 56,
            child: OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                foregroundColor: Cor.tinta,
                side: const BorderSide(color: Cor.linha),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                textStyle: archivo(16, peso: 600),
              ),
              onPressed: () {
                // Primeiro fecha este ecrã: sem carro, a app volta ao ecrã de ligação.
                Navigator.of(context).popUntil((r) => r.isFirst);
                c.esquecer();
              },
              icon: const Icon(Icons.swap_horiz),
              label: Text(t.menuMudarCarro),
            ),
          ),
        ],
      ),
    );
  }
}

/// A versão, o que é a app e a licença das fontes.
class EcraSobre extends StatelessWidget {
  const EcraSobre({super.key});

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    return _Pagina(
      titulo: t.maisSobre,
      children: [
        Text(t.carro, style: archivo(20, largura: 105, peso: 650)),
        const SizedBox(height: 2),
        Text(t.sobreVersao(versaoApp), style: archivo(14, largura: 92, cor: Cor.nevoa)),
        const SizedBox(height: 14),
        Text(t.sobreFrase, style: archivo(15, largura: 95, altura: 1.35)),
        const SizedBox(height: 26),
        Text(t.sobreFontesTitulo, style: archivo(15, largura: 85, peso: 500, cor: Cor.nevoa)),
        const SizedBox(height: 8),
        Text(t.sobreFontes, style: archivo(15, largura: 95, altura: 1.35)),
      ],
    );
  }
}
