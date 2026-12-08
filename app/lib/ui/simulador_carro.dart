import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../controlo/controlador.dart';
import '../controlo/estatisticas.dart';
import '../l10n/textos.dart';
import '../painel/simulado.dart';
import '../textos/automacoes.dart';
import 'tema.dart';

/// Na folha do simulador: os sinais do carro que o ESP32 ouve na CAN (para experimentar as automações).
class SimuladorSinais extends StatefulWidget {
  const SimuladorSinais({super.key, required this.c, required this.sim});

  final Controlador c;
  final PainelSimulado sim;

  @override
  State<SimuladorSinais> createState() => _SimuladorSinaisState();
}

class _SimuladorSinaisState extends State<SimuladorSinais> {
  @override
  Widget build(BuildContext context) {
    final t = AppLocalizations.of(context);
    final sim = widget.sim;
    final ativo = !sim.trancado;
    Widget deslizador(String rotulo, double valor, double min, double max, void Function(double) mudar) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.only(top: 6, left: 4),
              child: Text(rotulo, style: archivo(14, largura: 92)),
            ),
            Slider(
              value: valor.clamp(min, max),
              min: min,
              max: max,
              divisions: ((max - min) * 2).round(),
              activeColor: Cor.tinta,
              inactiveColor: Cor.tinta.withValues(alpha: 0.15),
              onChanged: ativo ? (v) => setState(() => mudar(v)) : null,
            ),
          ],
        );
    Widget interruptor(String rotulo, bool valor, void Function(bool) mudar) => SwitchListTile(
          title: Text(rotulo, style: archivo(15)),
          value: valor,
          dense: true,
          contentPadding: const EdgeInsets.only(left: 4),
          activeThumbColor: Cor.cabine,
          activeTrackColor: Cor.tinta,
          onChanged: ativo ? (v) => setState(() => mudar(v)) : null,
        );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(top: 22, bottom: 4),
          child: Text(t.simSinais, style: archivo(15, largura: 85, peso: 500, cor: Cor.nevoa)),
        ),
        deslizador(t.simExterior(t.num1(sim.exterior)), sim.exterior, -20, 45, sim.mudarExterior),
        deslizador(t.simInterior(t.num1(sim.interior)), sim.interior, -20, 60, sim.mudarInterior),
        deslizador(t.simAgua('${sim.agua}'), sim.agua.toDouble(), -20, 110, (v) => sim.mudarAgua(v.round())),
        interruptor(t.simPorta, sim.portaAberta, sim.abrirPorta),
        interruptor(t.simVidro, sim.vidroAberto, sim.abrirVidro),
        interruptor(t.simAndar, sim.velocidade > 0, (v) => sim.mudarVelocidade(v ? 50 : 0)),
        interruptor(t.simBancosEsp, sim.bancosNoEsp, sim.mudarBancosNoEsp),
        const SizedBox(height: 6),
        OutlinedButton.icon(
          style: OutlinedButton.styleFrom(
            foregroundColor: Cor.tinta,
            side: const BorderSide(color: Cor.linha),
            minimumSize: const Size(double.infinity, 50),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            textStyle: archivo(14.5, peso: 600),
          ),
          onPressed: () => widget.c.auto.inventarViagens(viagensInventadas(DateTime.now())),
          icon: const Icon(Icons.auto_graph, size: 20),
          label: Text(t.simViagens),
        ),
      ],
    );
  }
}

/// 40 viagens dos últimos 3 meses, coerentes: quanto mais frio lá fora, mais tempo a aquecer e
/// menos compressor. Sempre as mesmas (semente fixa).
List<Viagem> viagensInventadas(DateTime agora) {
  final r = Random(7);
  return [
    for (var k = 0; k < 40; k++)
      () {
        final ext = (-4 + r.nextDouble() * 34 * 2).roundToDouble() / 2;
        final frio = ext < 15;
        final dur = Duration(minutes: 8 + r.nextInt(50));
        final intI = (ext + 2 + r.nextDouble() * (frio ? 3 : 12) * 2).roundToDouble() / 2;
        return Viagem(
          inicio: agora.subtract(Duration(hours: 4 + k * 52 + r.nextInt(20))),
          duracao: dur,
          extInicio: ext,
          extFim: ext + (r.nextDouble() * 2).roundToDouble() / 2,
          intInicio: intI,
          intFim: 20.0 + r.nextInt(5),
          minAte60: ext > 20 || r.nextInt(6) == 0 ? null : (11 - ext * 0.35 + r.nextDouble() * 2).clamp(2.5, 14),
          compressor: (frio ? 0.1 + r.nextDouble() * 0.3 : 0.55 + r.nextDouble() * 0.4).clamp(0, 1),
          recirc: r.nextDouble() * (frio ? 0.15 : 0.5),
        );
      }(),
  ];
}
