import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../controlo/controlador.dart';
import '../painel/modelo.dart';
import 'cabine.dart';
import 'tema.dart';

Future<void> mostrarFolhaBanco(BuildContext context, Controlador c, Lado lado) => showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => ListenableBuilder(listenable: c, builder: (context, _) => _FolhaBanco(c: c, lado: lado)),
    );

class _FolhaBanco extends StatelessWidget {
  const _FolhaBanco({required this.c, required this.lado});

  final Controlador c;
  final Lado lado;

  @override
  Widget build(BuildContext context) {
    final banco = c.painel?.bancos[lado] ?? const Banco(0, Dono.comando);
    final fim = c.fimTemporizador[lado];
    final nome = lado == Lado.esq ? 'condutor' : 'passageiro';
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Banco do $nome', style: archivo(22, largura: 105, peso: 650)),
            const SizedBox(height: 4),
            Text(
              banco.dono == Dono.comando
                  ? 'Agora manda o comando do banco. Escolher aqui passa a mandar a app, até alguém rodar o comando.'
                  : 'Manda a app. Rodar o comando no carro devolve-lhe o controlo.',
              style: archivo(14, largura: 95, cor: Cor.nevoa, altura: 1.35),
            ),
            const SizedBox(height: 18),
            Center(child: CustomPaint(size: const Size(104, 126), painter: BancoPainter(banco.nivel))),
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
            Text('Desligar sozinho', style: archivo(15, largura: 85, peso: 500, cor: Cor.nevoa)),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                _Opcao(texto: 'Nunca', escolhida: fim == null, aoTocar: () => c.temporizador(lado, null)),
                for (final m in const [5, 10, 15, 20])
                  _Opcao(
                    texto: '$m min',
                    escolhida: false,
                    aoTocar: banco.nivel == 0 ? null : () => c.temporizador(lado, m),
                  ),
              ],
            ),
            if (fim != null) ...[
              const SizedBox(height: 12),
              Text('Desliga às ${fim.hour.toString().padLeft(2, '0')}:${fim.minute.toString().padLeft(2, '0')}. '
                  'Só conta com a app ligada ao carro.', style: archivo(14, largura: 95, cor: Cor.nevoa)),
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
  Widget build(BuildContext context) => Semantics(
        button: true,
        selected: escolhido,
        label: n == 0 ? 'Desligado' : 'Nível $n',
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
              child: Center(child: Text(n == 0 ? 'Off' : '$n', style: archivo(17, largura: 110, peso: escolhido ? 700 : 500))),
            ),
          ),
        ),
      );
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
