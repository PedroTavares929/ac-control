import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../controlo/controlador.dart';
import '../controlo/favoritos.dart';
import '../l10n/textos.dart';
import '../painel/modelo.dart';
import 'animacao/entrada_nova.dart';
import 'animacao/progresso_ficha.dart';
import 'cabine.dart';
import 'distribuicao.dart';
import 'ecra_automacoes.dart';
import 'ecra_estatisticas.dart';
import 'folha_banco.dart';
import 'linha_carro.dart';
import 'tema.dart';
import 'ventilacao.dart';

class EcraClima extends StatelessWidget {
  const EcraClima({super.key, required this.c, required this.abrirSimulador, required this.editarFavorito});

  final Controlador c;

  /// Só no modo simulado.
  final VoidCallback? abrirSimulador;
  final void Function(Favorito? f) editarFavorito;

  @override
  Widget build(BuildContext context) {
    final trancado = c.ligacao != EstadoLigacao.ligado;
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
      children: [
        BarraEstado(c: c, abrirSimulador: abrirSimulador),
        const SizedBox(height: 10),
        AvisoAnimado(child: trancado ? const _AvisoTrancado() : null),
        AvisoAnimado(child: c.progresso == null ? null : _BarraProgresso(p: c.progresso!)),
        AvisoAnimado(child: !trancado && (c.painel?.arranque ?? false) ? _AvisoArranque(nome: c.nomeArranque) : null),
        if (!trancado) AvisosAutomacoes(c: c),
        AnimatedOpacity(
          duration: semAnimacoes(context) ? Duration.zero : const Duration(milliseconds: 250),
          opacity: trancado ? 0.4 : 1,
          child: IgnorePointer(
            ignoring: trancado,
            child: Column(
              children: [
                LinhaCarro(c: c),
                Cabine(c: c, aoTocarBanco: (l) => mostrarFolhaBanco(context, c, l)),
                const SizedBox(height: 12),
                FaixaVentilacao(c: c),
                const SizedBox(height: 12),
                const SizedBox(height: 10),
                ControlosAr(c: c),
                const SizedBox(height: 22),
                _Favoritos(c: c, editar: editarFavorito),
                const SizedBox(height: 22),
                _BotaoLigar(c: c),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

/// Estado da ligação. Toque longo abre o simulador (só nesta versão).
class BarraEstado extends StatelessWidget {
  const BarraEstado({super.key, required this.c, required this.abrirSimulador});

  final Controlador c;
  final VoidCallback? abrirSimulador;

  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final (texto, cor) = switch (c.ligacao) {
      EstadoLigacao.ligado => (c.painel?.repouso ?? false ? t.estadoLigadoRepouso : t.estadoLigado, Cor.gelo),
      EstadoLigacao.aLigar => (t.estadoALigar, Cor.nevoa),
      EstadoLigacao.aProcurar => (t.estadoAProcurar, Cor.nevoa),
      EstadoLigacao.trancado => (t.estadoTrancado, Cor.brasa),
      EstadoLigacao.semCarro => (t.estadoSemCarro, Cor.nevoa),
    };
    final rssi = c.dispositivos.where((d) => d.id == c.ultimoId).firstOrNull?.rssi ?? -60;
    return GestureDetector(
      onLongPress: abrirSimulador == null
          ? null
          : () {
              HapticFeedback.heavyImpact();
              abrirSimulador!();
            },
      child: Container(
        color: Colors.transparent,
        padding: const EdgeInsets.fromLTRB(4, 4, 0, 4),
        child: Row(
          children: [
            Container(width: 9, height: 9, decoration: BoxDecoration(color: cor, shape: BoxShape.circle)),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(abrirSimulador == null ? t.carro : t.carroSimulado,
                      maxLines: 1, overflow: TextOverflow.ellipsis, style: archivo(17, largura: 100, peso: 650)),
                  Text(texto, maxLines: 1, overflow: TextOverflow.ellipsis, style: archivo(13, largura: 90, cor: Cor.nevoa)),
                ],
              ),
            ),
            if (c.ligacao == EstadoLigacao.ligado) Sinal(rssi: rssi),
            IconButton(
              tooltip: t.definicoes,
              onPressed: () => mostrarIdioma(context, c),
              icon: const Icon(Icons.settings_outlined, color: Cor.nevoa),
            ),
            PopupMenuButton<String>(
              icon: const Icon(Icons.more_vert, color: Cor.nevoa),
              color: Cor.consolaAlta,
              onSelected: (v) {
                if (v == 'sim') abrirSimulador?.call();
                if (v == 'esquecer') c.esquecer();
                if (v == 'idioma') mostrarIdioma(context, c);
                if (v == 'automacoes') abrirAutomacoes(context, c);
                if (v == 'estatisticas') abrirEstatisticas(context, c);
              },
              itemBuilder: (_) => [
                if (automacoesVisiveis(c)) PopupMenuItem(value: 'automacoes', child: Text(t.menuAutomacoes, style: archivo(15))),
                PopupMenuItem(value: 'estatisticas', child: Text(t.menuEstatisticas, style: archivo(15))),
                if (abrirSimulador != null) PopupMenuItem(value: 'sim', child: Text(t.menuSimulador, style: archivo(15))),
                PopupMenuItem(value: 'esquecer', child: Text(t.menuMudarCarro, style: archivo(15))),
                PopupMenuItem(value: 'idioma', child: Text(t.menuIdioma, style: archivo(15))),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Força do sinal em 3 barras.
class Sinal extends StatelessWidget {
  const Sinal({super.key, required this.rssi});

  final int rssi;

  @override
  Widget build(BuildContext context) {
    final n = rssi > -62 ? 3 : (rssi > -76 ? 2 : 1);
    return Semantics(
      label: AppLocalizations.of(context).sinal(['fraco', 'medio', 'bom'][n - 1]),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          for (var k = 1; k <= 3; k++)
            Container(
              margin: const EdgeInsets.only(left: 2.5),
              width: 4,
              height: 5.0 + k * 4,
              decoration: BoxDecoration(
                color: k <= n ? Cor.tinta : Cor.tinta.withValues(alpha: 0.18),
                borderRadius: BorderRadius.circular(1.5),
              ),
            ),
        ],
      ),
    );
  }
}

class _AvisoTrancado extends StatelessWidget {
  const _AvisoTrancado();

  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(color: Cor.consolaAlta, borderRadius: BorderRadius.circular(20)),
        child: Row(
          children: [
            const Icon(Icons.lock_outline, color: Cor.tinta),
            const SizedBox(width: 14),
            Expanded(
              child: Text(AppLocalizations.of(context).avisoTrancado,
                  style: archivo(15, largura: 95, altura: 1.3)),
            ),
          ],
        ),
      );
}

/// O ESP32 está a aplicar a configuração ao ligar o motor (ou à espera de o fazer).
class _AvisoArranque extends StatelessWidget {
  const _AvisoArranque({required this.nome});

  final String? nome;

  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(color: Cor.consolaAlta, borderRadius: BorderRadius.circular(20)),
        child: Row(
          children: [
            const PontoACaminho(cor: Cor.gelo, tamanho: 9),
            const SizedBox(width: 14),
            Expanded(
              child: Text(AppLocalizations.of(context).avisoArranque(nome ?? AppLocalizations.of(context).arranqueOmissao),
                  style: archivo(15, largura: 95, altura: 1.3)),
            ),
          ],
        ),
      );
}

class _BarraProgresso extends StatelessWidget {
  const _BarraProgresso({required this.p});

  final Progresso p;

  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.only(bottom: 12),
        padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
        decoration: BoxDecoration(color: Cor.consolaAlta, borderRadius: BorderRadius.circular(20)),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(child: Text(p.nome, maxLines: 1, overflow: TextOverflow.ellipsis, style: archivo(15, peso: 600))),
                const SizedBox(width: 10),
                Text(AppLocalizations.of(context).progressoToques(p.feitos, p.total),
                    style: archivo(13, largura: 90, cor: Cor.nevoa)),
              ],
            ),
            const SizedBox(height: 10),
            ClipRRect(
              borderRadius: BorderRadius.circular(2),
              child: LinearProgressIndicator(
                value: p.total == 0 ? null : p.feitos / p.total,
                minHeight: 4,
                color: Cor.tinta,
                backgroundColor: Cor.tinta.withValues(alpha: 0.12),
              ),
            ),
          ],
        ),
      );
}

class _Favoritos extends StatelessWidget {
  const _Favoritos({required this.c, required this.editar});

  final Controlador c;
  final void Function(Favorito? f) editar;

  @override
  Widget build(BuildContext context) {
    final u = c.painel?.unidade ?? Unidade.c;
    final t = AppLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 10),
          child: Text(t.atalhosFavoritos, style: archivo(15, largura: 85, peso: 500, cor: Cor.nevoa)),
        ),
        SizedBox(
          height: 66,
          child: ListView(
            scrollDirection: Axis.horizontal,
            clipBehavior: Clip.none,
            children: [
              _Ficha(nome: t.calorMaximo, resumo: t.calorMaximoResumo, marca: Cor.brasa, aoTocar: c.maxCalor,
                  c: c, cumprido: () => maximoCumprido(c, Escala.hi)),
              _Ficha(nome: t.frioMaximo, resumo: t.frioMaximoResumo, marca: Cor.gelo, aoTocar: c.maxFrio,
                  c: c, cumprido: () => maximoCumprido(c, Escala.lo)),
              for (final f in c.favoritos)
                _Ficha(
                  nome: t.favorito(f),
                  resumo: t.resumo(f, u),
                  aoTocar: () => c.aplicar(f),
                  aoManter: () => editar(f),
                  c: c,
                  cumprido: () => favoritoCumprido(c, f),
                ),
              _Ficha(nome: t.guardarAtual, resumo: t.guardarAtualResumo, icone: Icons.add, aoTocar: () => editar(null)),
            ],
          ),
        ),
      ],
    );
  }
}

class _Ficha extends StatelessWidget {
  const _Ficha({required this.nome, required this.resumo, required this.aoTocar, this.aoManter, this.marca, this.icone, this.c, this.cumprido});

  final String nome;
  final String resumo;
  final VoidCallback aoTocar;
  final VoidCallback? aoManter;
  final Color? marca;
  final IconData? icone;

  /// Com [c] e [cumprido], a ficha mostra o progresso enquanto é aplicada e um visto no fim.
  final Controlador? c;
  final bool Function()? cumprido;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(right: 8),
        child: c == null ? _material() : ProgressoFicha(c: c!, nome: nome, cumprido: cumprido!, child: _material()),
      );

  Widget _material() => Material(
          color: Cor.consola,
          borderRadius: BorderRadius.circular(18),
          child: InkWell(
            borderRadius: BorderRadius.circular(18),
            onTap: () {
              HapticFeedback.lightImpact();
              aoTocar();
            },
            onLongPress: aoManter,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 10, 18, 10),
              child: Row(
                children: [
                  if (marca != null) ...[
                    Container(width: 4, height: 34, decoration: BoxDecoration(color: marca, borderRadius: BorderRadius.circular(2))),
                    const SizedBox(width: 12),
                  ],
                  if (icone != null) ...[Icon(icone, color: Cor.tinta, size: 22), const SizedBox(width: 10)],
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 190),
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(nome, maxLines: 1, overflow: TextOverflow.ellipsis, style: archivo(15, peso: 600)),
                        const SizedBox(height: 2),
                        Text(resumo,
                            maxLines: 1, overflow: TextOverflow.ellipsis, style: archivo(12.5, largura: 88, cor: Cor.nevoa)),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
      );
}

class _BotaoLigar extends StatelessWidget {
  const _BotaoLigar({required this.c});

  final Controlador c;

  @override
  Widget build(BuildContext context) {
    final ligado = c.painel?.ligado ?? false;
    return SizedBox(
      width: double.infinity,
      height: 56,
      child: OutlinedButton.icon(
        style: OutlinedButton.styleFrom(
          foregroundColor: Cor.tinta,
          side: const BorderSide(color: Cor.linha),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
          textStyle: archivo(16, peso: 600),
        ),
        onPressed: c.progresso != null
            ? null
            : () {
                HapticFeedback.mediumImpact();
                ligado ? c.desligarClima() : c.ligarClima();
              },
        icon: const Icon(Icons.power_settings_new),
        label: Text(ligado ? AppLocalizations.of(context).desligarClimatronic : AppLocalizations.of(context).ligarClimatronic),
      ),
    );
  }
}

/// A língua da app: a do telemóvel ou uma escolhida aqui (guardada no telemóvel).
Future<void> mostrarIdioma(BuildContext context, Controlador c) => showModalBottomSheet<void>(
      context: context,
      builder: (context) {
        final t = AppLocalizations.of(context);
        Widget opcao(String? valor, String texto, [String? nota]) => RadioListTile<String?>(
              value: valor,
              title: Text(texto, style: archivo(16)),
              subtitle: nota == null ? null : Text(nota, style: archivo(13.5, largura: 92, cor: Cor.nevoa)),
              contentPadding: EdgeInsets.zero,
              activeColor: Cor.tinta,
            );
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(t.menuIdioma, style: archivo(22, largura: 105, peso: 650)),
                const SizedBox(height: 8),
                RadioGroup<String?>(
                  groupValue: c.idioma.value,
                  onChanged: (v) {
                    c.mudarIdioma(v);
                    Navigator.pop(context);
                  },
                  child: Column(
                    children: [
                      opcao(null, t.idiomaAutomatico, t.idiomaAutomaticoNota),
                      opcao('pt', 'Português'),
                      opcao('en', 'English'),
                      opcao('ru', 'Русский'),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
