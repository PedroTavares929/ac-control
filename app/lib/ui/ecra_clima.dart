import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../controlo/controlador.dart';
import '../controlo/favoritos.dart';
import '../painel/modelo.dart';
import 'cabine.dart';
import 'distribuicao.dart';
import 'folha_banco.dart';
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
        if (trancado) const _AvisoTrancado(),
        if (c.progresso case final p?) _BarraProgresso(p: p),
        if (!trancado && (c.painel?.arranque ?? false)) _AvisoArranque(nome: c.nomeArranque),
        AnimatedOpacity(
          duration: const Duration(milliseconds: 250),
          opacity: trancado ? 0.4 : 1,
          child: IgnorePointer(
            ignoring: trancado,
            child: Column(
              children: [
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
    final (texto, cor) = switch (c.ligacao) {
      EstadoLigacao.ligado => (c.painel?.repouso ?? false ? 'ligado, painel a dormir' : 'ligado', Cor.gelo),
      EstadoLigacao.aLigar => ('a ligar…', Cor.nevoa),
      EstadoLigacao.aProcurar => ('a procurar…', Cor.nevoa),
      EstadoLigacao.trancado => ('carro trancado', Cor.brasa),
      EstadoLigacao.semCarro => ('sem carro', Cor.nevoa),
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
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(abrirSimulador == null ? 'Climatronic A4' : 'Climatronic A4 (simulado)', style: archivo(17, largura: 100, peso: 650)),
                Text(texto, style: archivo(13, largura: 90, cor: Cor.nevoa)),
              ],
            ),
            const Spacer(),
            if (c.ligacao == EstadoLigacao.ligado) Sinal(rssi: rssi),
            PopupMenuButton<String>(
              icon: const Icon(Icons.more_vert, color: Cor.nevoa),
              color: Cor.consolaAlta,
              onSelected: (v) {
                if (v == 'sim') abrirSimulador?.call();
                if (v == 'esquecer') c.esquecer();
              },
              itemBuilder: (_) => [
                if (abrirSimulador != null) PopupMenuItem(value: 'sim', child: Text('Simulador', style: archivo(15))),
                PopupMenuItem(value: 'esquecer', child: Text('Mudar de carro', style: archivo(15))),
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
      label: 'Sinal ${['fraco', 'médio', 'bom'][n - 1]}',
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
              child: Text('Sem ligação ao carro. Quando o destrancares, a app liga-se sozinha.',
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
              child: Text('O carro está a aplicar «${nome ?? 'a configuração ao ligar o motor'}». Mexer num botão cancela.',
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
                Text(p.nome, style: archivo(15, peso: 600)),
                const Spacer(),
                Text('${p.feitos} de ${p.total} ${p.total == 1 ? 'toque' : 'toques'}',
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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(left: 4, bottom: 10),
          child: Text('Atalhos e favoritos', style: archivo(15, largura: 85, peso: 500, cor: Cor.nevoa)),
        ),
        SizedBox(
          height: 66,
          child: ListView(
            scrollDirection: Axis.horizontal,
            clipBehavior: Clip.none,
            children: [
              _Ficha(nome: 'Calor máximo', resumo: 'HI dos dois lados', marca: Cor.brasa, aoTocar: c.maxCalor),
              _Ficha(nome: 'Frio máximo', resumo: 'LO dos dois lados', marca: Cor.gelo, aoTocar: c.maxFrio),
              for (final f in c.favoritos)
                _Ficha(
                  nome: f.nome,
                  resumo: f.resumo(u),
                  aoTocar: () => c.aplicar(f),
                  aoManter: () => editar(f),
                ),
              _Ficha(nome: 'Guardar o atual', resumo: 'como novo favorito', icone: Icons.add, aoTocar: () => editar(null)),
            ],
          ),
        ),
      ],
    );
  }
}

class _Ficha extends StatelessWidget {
  const _Ficha({required this.nome, required this.resumo, required this.aoTocar, this.aoManter, this.marca, this.icone});

  final String nome;
  final String resumo;
  final VoidCallback aoTocar;
  final VoidCallback? aoManter;
  final Color? marca;
  final IconData? icone;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(right: 8),
        child: Material(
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
                        Text(nome, style: archivo(15, peso: 600)),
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
        label: Text(ligado ? 'Desligar o Climatronic' : 'Ligar o Climatronic'),
      ),
    );
  }
}
