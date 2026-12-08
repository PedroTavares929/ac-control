import 'package:material_ui/material_ui.dart';

import '../controlo/controlador.dart';
import '../painel/modelo.dart';
import '../painel/simulado.dart';
import 'tema.dart';

/// Só nesta versão: fingir o que acontece no carro, para ver a app reagir.
Future<void> mostrarSimulador(BuildContext context, Controlador c, PainelSimulado sim) => showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      builder: (_) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: 0.75,
        maxChildSize: 0.95,
        builder: (context, scroll) => ListenableBuilder(
          listenable: c,
          builder: (context, _) => _Simulador(c: c, sim: sim, scroll: scroll),
        ),
      ),
    );

class _Simulador extends StatefulWidget {
  const _Simulador({required this.c, required this.sim, required this.scroll});

  final Controlador c;
  final PainelSimulado sim;
  final ScrollController scroll;

  @override
  State<_Simulador> createState() => _SimuladorState();
}

class _SimuladorState extends State<_Simulador> {
  @override
  Widget build(BuildContext context) {
    final sim = widget.sim;
    final p = widget.c.painel;
    Widget titulo(String t) => Padding(
          padding: const EdgeInsets.only(top: 22, bottom: 10),
          child: Text(t, style: archivo(15, largura: 85, peso: 500, cor: Cor.nevoa)),
        );
    return ListView(
      controller: widget.scroll,
      padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
      children: [
        Text('Simulador', style: archivo(24, largura: 110, peso: 700)),
        const SizedBox(height: 4),
        Text('Finge o que acontece no carro. Desaparece quando a app falar com o ESP32 verdadeiro.',
            style: archivo(14, largura: 95, cor: Cor.nevoa, altura: 1.35)),
        titulo('Carro'),
        Row(
          children: [
            Expanded(
              child: _Botao(
                texto: sim.trancado ? 'Destrancar o carro' : 'Trancar o carro',
                icone: sim.trancado ? Icons.lock_open : Icons.lock_outline,
                aoTocar: () => setState(() => sim.trancado ? sim.destrancar() : sim.trancar()),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _Botao(
                texto: p?.unidade == Unidade.f ? 'Passar a °C' : 'Passar a °F',
                icone: Icons.thermostat,
                aoTocar: sim.trancado ? null : sim.mudarUnidade,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        _Botao(
          texto: sim.motor ? 'Desligar o motor' : 'Ligar o motor',
          icone: Icons.power_settings_new,
          aoTocar: sim.trancado ? null : () => setState(() => sim.motor ? sim.desligarMotor() : sim.ligarMotor()),
        ),
        titulo('Toques que o painel não lê: ${(sim.probFalha * 100).round()} %'),
        Slider(
          value: sim.probFalha,
          max: 0.5,
          divisions: 10,
          activeColor: Cor.tinta,
          inactiveColor: Cor.tinta.withValues(alpha: 0.15),
          onChanged: (v) => setState(() => sim.probFalha = v),
        ),
        titulo('Carregar num botão do painel, à mão'),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (final e in Kd.nomes.entries)
              ActionChip(
                label: Text(e.value, style: archivo(13.5, largura: 92)),
                backgroundColor: Cor.cabine,
                side: const BorderSide(color: Cor.linha),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                onPressed: sim.trancado ? null : () => sim.carregarFisico(e.key),
              ),
          ],
        ),
        for (final l in Lado.values) ...[
          titulo('Rodar o comando do banco ${l == Lado.esq ? 'do condutor' : 'do passageiro'}'),
          Row(
            children: [
              for (var n = 0; n <= Escala.bancoMax; n++) ...[
                if (n > 0) const SizedBox(width: 6),
                Expanded(
                  child: OutlinedButton(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: Cor.tinta,
                      side: const BorderSide(color: Cor.linha),
                      padding: EdgeInsets.zero,
                      minimumSize: const Size(0, 46),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                    ),
                    onPressed: sim.trancado ? null : () => sim.mexerComando(l, n),
                    child: Text('$n', style: archivo(15, peso: 600)),
                  ),
                ),
              ],
            ],
          ),
        ],
      ],
    );
  }
}

class _Botao extends StatelessWidget {
  const _Botao({required this.texto, required this.icone, required this.aoTocar});

  final String texto;
  final IconData icone;
  final VoidCallback? aoTocar;

  @override
  Widget build(BuildContext context) => SizedBox(
        height: 54,
        child: OutlinedButton.icon(
          style: OutlinedButton.styleFrom(
            foregroundColor: Cor.tinta,
            side: const BorderSide(color: Cor.linha),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            textStyle: archivo(14.5, peso: 600),
          ),
          onPressed: aoTocar,
          icon: Icon(icone, size: 20),
          label: Text(texto),
        ),
      );
}
