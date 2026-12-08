import 'package:material_ui/material_ui.dart';

import '../controlo/controlador.dart';
import '../painel/modelo.dart';
import '../painel/simulado.dart';
import 'ecra_clima.dart';
import 'tema.dart';

/// Procurar o carro e ligar. Com um carro conhecido, a app liga sozinha e este ecrã só aparece de passagem.
class EcraLigar extends StatelessWidget {
  const EcraLigar({super.key, required this.c});

  final Controlador c;

  @override
  Widget build(BuildContext context) {
    final aProcurar = c.ligacao == EstadoLigacao.aProcurar;
    final aLigar = c.ligacao == EstadoLigacao.aLigar;
    final aEsperar = c.ligacao == EstadoLigacao.trancado;
    final procurouSemNada = c.ligacao == EstadoLigacao.semCarro && c.dispositivos.isEmpty && c.procurou;
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Spacer(),
              Center(child: CustomPaint(size: const Size(150, 260), painter: CarroPainter())),
              const SizedBox(height: 36),
              Text('Climatronic', style: archivo(34, largura: 120, peso: 700)),
              const SizedBox(height: 8),
              Text(
                aEsperar
                    ? 'À procura do Climatronic A4. Destranca o carro para o ESP32 ligar.'
                    : 'Escolhe o carro. O simulado serve para experimentar sem o carro; o verdadeiro aparece com o carro destrancado.',
                style: archivo(16, largura: 95, cor: Cor.nevoa, altura: 1.4),
              ),
              const SizedBox(height: 24),
              if (c.dispositivos.isNotEmpty && !aEsperar)
                for (final d in c.dispositivos)
                  _Achado(d: d, simulado: d.id == PainelSimulado.id, aLigar: aLigar, aoTocar: () => c.ligar(d)),
              if (c.erroProcura case final erro?)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Text(erro, style: archivo(15, cor: Cor.brasa, altura: 1.35)),
                )
              else if (procurouSemNada)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Text('Não encontrei o carro. Destranca-o, fica perto e procura outra vez.',
                      style: archivo(15, cor: Cor.brasa, altura: 1.35)),
                ),
              const Spacer(),
              if (!aEsperar)
                SizedBox(
                  width: double.infinity,
                  height: 58,
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: Cor.tinta,
                      foregroundColor: Cor.cabine,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                      textStyle: archivo(17, peso: 650),
                    ),
                    onPressed: aProcurar || aLigar
                        ? null
                        : c.procurar,
                    child: Text(aProcurar ? 'A procurar o carro…' : (aLigar ? 'A ligar…' : 'Procurar outra vez')),
                  ),
                )
              else
                Row(
                  children: [
                    const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2, color: Cor.nevoa)),
                    const SizedBox(width: 14),
                    Text('A procurar…', style: archivo(15, cor: Cor.nevoa)),
                    const Spacer(),
                    TextButton(onPressed: c.esquecer, child: Text('Esquecer o carro', style: archivo(15, peso: 600))),
                  ],
                ),

            ],
          ),
        ),
      ),
    );
  }
}

class _Achado extends StatelessWidget {
  const _Achado({required this.d, required this.simulado, required this.aLigar, required this.aoTocar});

  final Dispositivo d;
  final bool simulado;
  final bool aLigar;
  final VoidCallback aoTocar;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Material(
          color: Cor.consola,
          borderRadius: BorderRadius.circular(20),
          child: InkWell(
            borderRadius: BorderRadius.circular(20),
            onTap: aLigar ? null : aoTocar,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
              child: Row(
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(d.nome, style: archivo(17, peso: 650)),
                      Text(simulado ? 'simulado' : 'ESP32 do painel', style: archivo(13, largura: 90, cor: Cor.nevoa)),
                    ],
                  ),
                  const Spacer(),
                  Sinal(rssi: d.rssi),
                  const SizedBox(width: 16),
                  aLigar
                      ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(strokeWidth: 2, color: Cor.tinta))
                      : Text('Ligar', style: archivo(15, peso: 650)),
                ],
              ),
            ),
          ),
        ),
      );
}

/// O carro visto de cima, com os dois bancos da frente nas cores da app.
class CarroPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size s) {
    final w = s.width, h = s.height;
    final linha = Paint()
      ..color = Cor.tinta.withValues(alpha: 0.32)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;
    final corpo = RRect.fromRectAndCorners(Rect.fromLTWH(w * 0.08, 0, w * 0.84, h),
        topLeft: Radius.elliptical(w * 0.34, h * 0.13),
        topRight: Radius.elliptical(w * 0.34, h * 0.13),
        bottomLeft: Radius.elliptical(w * 0.26, h * 0.07),
        bottomRight: Radius.elliptical(w * 0.26, h * 0.07));
    canvas.drawRRect(corpo, Paint()..color = Cor.consola);
    canvas.drawRRect(corpo, linha);
    // Espelhos.
    for (final x in [w * 0.02, w * 0.9]) {
      canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(x, h * 0.3, w * 0.08, h * 0.035), const Radius.circular(4)), linha);
    }
    // Para-brisas e vidro de trás.
    final vidro = Path()
      ..moveTo(w * 0.2, h * 0.32)
      ..quadraticBezierTo(w * 0.5, h * 0.22, w * 0.8, h * 0.32);
    canvas.drawPath(vidro, linha);
    final tras = Path()
      ..moveTo(w * 0.22, h * 0.86)
      ..quadraticBezierTo(w * 0.5, h * 0.91, w * 0.78, h * 0.86);
    canvas.drawPath(tras, linha);
    // Bancos da frente: gelo e brasa, como as duas metades do ecrã.
    void banco(double x, double y, Color c) {
      final r = RRect.fromRectAndRadius(Rect.fromLTWH(x, y, w * 0.25, h * 0.15), const Radius.circular(9));
      canvas.drawRRect(r, Paint()..color = Color.lerp(Cor.consola, c, 0.75)!);
    }

    banco(w * 0.2, h * 0.4, Cor.gelo);
    banco(w * 0.55, h * 0.4, Cor.brasa);
    // Banco de trás.
    canvas.drawRRect(
        RRect.fromRectAndRadius(Rect.fromLTWH(w * 0.2, h * 0.65, w * 0.6, h * 0.13), const Radius.circular(10)),
        Paint()..color = Cor.tinta.withValues(alpha: 0.08));
  }

  @override
  bool shouldRepaint(CarroPainter oldDelegate) => false;
}
