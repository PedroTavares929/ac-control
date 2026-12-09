import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../controlo/controlador.dart';
import '../l10n/textos.dart';
import '../painel/modelo.dart';
import 'animacao/acender_cabine.dart';
import 'animacao/ambiente.dart';
import 'animacao/entrada_nova.dart';
import 'animacao/numero_rolante.dart';
import 'tema.dart';

/// A cabine vista de cima: condutor à esquerda, passageiro à direita, cada metade com a cor da sua temperatura.
class Cabine extends StatelessWidget {
  const Cabine({super.key, required this.c, required this.aoTocarBanco});

  final Controlador c;
  final void Function(Lado) aoTocarBanco;

  @override
  Widget build(BuildContext context) {
    final p = c.painel!;
    final esq = c.valor(Campo.esq);
    final iguais = esq == c.valor(Campo.dir);
    final t = AppLocalizations.of(context);
    return Column(
      children: [
        ClipRRect(
          borderRadius: const BorderRadius.vertical(top: Radius.circular(40), bottom: Radius.circular(26)),
          // Altura fixa, a não ser que a letra grande precise de mais (então cresce o que for preciso).
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: p.temBancos || c.auto.carro?.bancos != null ? 284 : 222),
            child: IntrinsicHeight(
              child: AcenderCabine(
                ligado: p.ligado,
                child: Row(
                  children: [
                    Expanded(child: _Metade(c: c, lado: Lado.esq, aoTocarBanco: aoTocarBanco)),
                    // A consola do meio, entre os dois bancos.
                    Container(width: 8, color: Cor.cabine),
                    Expanded(child: _Metade(c: c, lado: Lado.dir, aoTocarBanco: aoTocarBanco)),
                  ],
                ),
              ),
            ),
          ),
        ),
        // O AnimatedSize com duração zero (reduzir animações) rebentava; o AvisoAnimado salta-o.
        AvisoAnimado(
          child: iguais
              ? null
              : Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: _Igualar(
                    texto: t.igualar(t.tempUnidade(esq, p.unidade)),
                    aoCarregar: c.igualar,
                  ),
                ),
        ),
      ],
    );
  }
}

class _Metade extends StatefulWidget {
  const _Metade({required this.c, required this.lado, required this.aoTocarBanco});

  final Controlador c;
  final Lado lado;
  final void Function(Lado) aoTocarBanco;

  @override
  State<_Metade> createState() => _MetadeState();
}

class _MetadeState extends State<_Metade> {
  static const passoArrastar = 22.0;
  double _arrastado = 0;

  Campo get _campo => widget.lado == Lado.esq ? Campo.esq : Campo.dir;

  void _arrastar(DragUpdateDetails d) {
    _arrastado += d.delta.dy;
    while (_arrastado <= -passoArrastar) {
      _arrastado += passoArrastar;
      _passo(1);
    }
    while (_arrastado >= passoArrastar) {
      _arrastado -= passoArrastar;
      _passo(-1);
    }
  }

  void _passo(int delta) {
    final antes = widget.c.valor(_campo);
    widget.c.mudar(_campo, delta);
    if (widget.c.valor(_campo) != antes) HapticFeedback.selectionClick();
  }

  @override
  Widget build(BuildContext context) {
    final c = widget.c;
    final p = c.painel!;
    final i = c.valor(_campo);
    final aCaminho = c.aCaminho(_campo);
    final ligado = p.ligado;
    final cor = ligado ? Cor.daTemp(i) : Cor.nevoa;
    final forca = ligado ? 0.3 + 0.45 * Cor.afastamento(i) : 0.22;
    final limite = i == Escala.lo || i == Escala.hi;
    final semLeitura = p.semLeitura.contains(_campo) && !aCaminho;
    final t = AppLocalizations.of(context);

    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onVerticalDragStart: (_) => _arrastado = 0,
      onVerticalDragUpdate: _arrastar,
      child: AnimatedContainer(
        duration: semAnimacoes(context) ? Duration.zero : const Duration(milliseconds: 500),
        curve: Curves.easeOutCubic,
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            // Perto dos 22 °C a metade fica quase da cor da cabine; quanto mais longe, mais viva.
            colors: [Color.lerp(Cor.cabine, cor, forca)!, Color.lerp(Cor.cabine, cor, forca * 0.22)!],
          ),
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            AmbienteMetade(
              temp: i,
              ventilacao: p.ventilacao,
              ativo: ligado && c.ligado,
              // Sem ligação (carro trancado) o nível é velho: não se anima.
              banco: !c.ligado
                  ? null
                  : p.temBancos
                      ? p.bancos[widget.lado]?.nivel
                      : c.auto.carro?.bancos?[widget.lado]?.clamp(0, Escala.bancoMax),
            ),
            Column(
              children: [
                const SizedBox(height: 22),
                Text(widget.lado == Lado.esq ? t.condutor : t.passageiro,
                    style: archivo(15, largura: 85, peso: 500, cor: Cor.tinta.withValues(alpha: 0.78))),
                const SizedBox(height: 4),
                SizedBox(
                  height: 70,
                  child: FittedBox(
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        AnimatedOpacity(
                          duration: semAnimacoes(context) ? Duration.zero : const Duration(milliseconds: 200),
                          opacity: aCaminho ? 0.62 : 1,
                          child: NumeroRolante(
                              texto: semLeitura ? '—' : t.temp(i, p.unidade),
                              valor: i,
                              estilo: archivo(62, largura: 125, peso: 640, altura: 1.1)),
                        ),
                        if (!limite && !semLeitura)
                          Padding(
                            padding: const EdgeInsets.only(top: 10, left: 2),
                            child: Text(simboloUnidade(p.unidade), style: archivo(17, peso: 500, cor: Cor.tinta.withValues(alpha: 0.8))),
                          ),
                      ],
                    ),
                  ),
                ),
                // Pelo menos 22 (com letra grande cresce, e a cabine com ela).
                ConstrainedBox(
                  constraints: const BoxConstraints(minHeight: 22),
                  child: aCaminho
                      ? Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const PontoACaminho(tamanho: 7),
                            const SizedBox(width: 7),
                            Flexible(
                              child: Text(t.painelEm(t.temp(p.temp(widget.lado), p.unidade)),
                                  textAlign: TextAlign.center, style: archivo(13, largura: 90, cor: Cor.tinta.withValues(alpha: 0.8))),
                            ),
                          ],
                        )
                      : Text(ligado ? '' : t.desligadoCabine, style: archivo(13, largura: 90, cor: Cor.tinta.withValues(alpha: 0.7))),
                ),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    _BotaoRedondo(icone: Icons.remove, rotulo: t.baixar, aoCarregar: () => _passo(-1)),
                    const SizedBox(width: 16),
                    _BotaoRedondo(icone: Icons.add, rotulo: t.subir, aoCarregar: () => _passo(1)),
                  ],
                ),
                const Spacer(),
                if (p.temBancos) _BancoCompacto(c: c, lado: widget.lado, aoTocar: () => widget.aoTocarBanco(widget.lado)),
                if (!p.temBancos && c.auto.carro?.bancos?[widget.lado] != null) BancoDoCarro(nivel: c.auto.carro!.bancos![widget.lado]!),
                const SizedBox(height: 16),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// O banco aquecido numa faixa: um banco pequeno e 6 riscas que acendem em brasa. Tocar abre os detalhes.
class _BancoCompacto extends StatelessWidget {
  const _BancoCompacto({required this.c, required this.lado, required this.aoTocar});

  final Controlador c;
  final Lado lado;
  final VoidCallback aoTocar;

  @override
  Widget build(BuildContext context) {
    final banco = c.painel?.bancos[lado] ?? const Banco(0, Dono.comando);
    final fim = c.fimTemporizador[lado];
    final t = AppLocalizations.of(context);
    return Semantics(
      button: true,
      label: t.bancoAquecido(lado.name, banco.nivel == 0 ? t.desligadoMinusculo : t.nivelMinusculo(banco.nivel)),
      child: Material(
        color: Colors.black.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: c.ligado ? aoTocar : null,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 0, 14, 0),
            child: SizedBox(
              height: 48,
              // Num ecrã estreito, com o temporizador a contar, a faixa encolhe um pouco em vez de transbordar.
              child: Align(
                widthFactor: 1,
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      CustomPaint(size: const Size(15, 20), painter: _MiniBanco(banco.nivel > 0 ? Cor.brasa : Cor.tinta.withValues(alpha: 0.55))),
                      const SizedBox(width: 9),
                      // As riscas acendem em brasa uma a uma (e apagam-se pela ordem inversa).
                      TweenAnimationBuilder<double>(
                        tween: Tween(end: banco.nivel.toDouble()),
                        duration: semAnimacoes(context) ? Duration.zero : const Duration(milliseconds: 420),
                        curve: Curves.easeOutCubic,
                        builder: (_, cheio, _) => Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            for (var k = 1; k <= Escala.bancoMax; k++)
                              _Risca(luz: (cheio - (k - 1)).clamp(0.0, 1.0)),
                          ],
                        ),
                      ),
                      const SizedBox(width: 10),
                      if (fim != null) ...[
                        const Icon(Icons.timer_outlined, size: 15, color: Cor.tinta),
                        const SizedBox(width: 3),
                        Text(_contagem(fim), style: archivo(13.5, largura: 90, peso: 600)),
                      ] else
                        Text(banco.nivel == 0 ? t.bancoOffCurto : '${banco.nivel}', style: archivo(14, largura: 100, peso: 650)),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  static String _contagem(DateTime fim) {
    final s = fim.difference(DateTime.now()).inSeconds.clamp(0, 99 * 60);
    return '${s ~/ 60}:${(s % 60).toString().padLeft(2, '0')}';
  }
}

class _Risca extends StatelessWidget {
  const _Risca({required this.luz});

  final double luz;

  @override
  Widget build(BuildContext context) => Container(
        margin: const EdgeInsets.only(left: 3),
        width: 6,
        height: 16,
        decoration: BoxDecoration(
          color: Color.lerp(Cor.tinta.withValues(alpha: 0.16), Cor.brasa, luz),
          borderRadius: BorderRadius.circular(2),
          boxShadow: luz > 0 ? [BoxShadow(color: Cor.brasa.withValues(alpha: 0.55 * luz), blurRadius: 5)] : null,
        ),
      );
}

/// O nível do banco aquecido que vem na CAN, só para ver (o ESP32 ainda não tem os bancos dele).
class BancoDoCarro extends StatelessWidget {
  const BancoDoCarro({super.key, required this.nivel});

  final int nivel;

  @override
  Widget build(BuildContext context) {
    final n = nivel.clamp(0, Escala.bancoMax);
    return Semantics(
      label: AppLocalizations.of(context).bancoDoCarro('$n'),
      excludeSemantics: true,
      child: Container(
        height: 48,
        padding: const EdgeInsets.fromLTRB(12, 0, 14, 0),
        decoration: BoxDecoration(
          border: Border.all(color: Cor.tinta.withValues(alpha: 0.12)),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            CustomPaint(size: const Size(15, 20), painter: _MiniBanco(n > 0 ? Cor.brasa : Cor.tinta.withValues(alpha: 0.4))),
            const SizedBox(width: 9),
            for (var k = 1; k <= Escala.bancoMax; k++)
              Container(
                margin: const EdgeInsets.only(left: 3),
                width: 6,
                height: 16,
                decoration: BoxDecoration(
                  color: k <= n ? Cor.brasa.withValues(alpha: 0.85) : Cor.tinta.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            const SizedBox(width: 10),
            Column(
              mainAxisAlignment: MainAxisAlignment.center,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(n == 0 ? AppLocalizations.of(context).bancoOffCurto : '$n', style: archivo(14, largura: 100, peso: 650, altura: 1.05)),
                Text(AppLocalizations.of(context).bancoDoCarroCurto, style: archivo(10.5, largura: 85, cor: Cor.tinta.withValues(alpha: 0.6), altura: 1.05)),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Banco pequeno visto de cima, para a faixa.
class _MiniBanco extends CustomPainter {
  _MiniBanco(this.cor);

  final Color cor;

  @override
  void paint(Canvas canvas, Size s) {
    final p = Paint()
      ..color = cor
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.6;
    canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(s.width * 0.12, 0, s.width * 0.76, s.height * 0.5), const Radius.circular(4)), p);
    canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(0, s.height * 0.56, s.width, s.height * 0.28), const Radius.circular(3)), p);
    canvas.drawRRect(RRect.fromRectAndRadius(Rect.fromLTWH(s.width * 0.3, s.height * 0.88, s.width * 0.4, s.height * 0.12), const Radius.circular(2)), p);
  }

  @override
  bool shouldRepaint(_MiniBanco o) => o.cor != cor;
}

class _BotaoRedondo extends StatelessWidget {
  const _BotaoRedondo({required this.icone, required this.rotulo, required this.aoCarregar});

  final IconData icone;
  final String rotulo;
  final VoidCallback aoCarregar;

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        label: rotulo,
        child: Material(
          color: Cor.tinta.withValues(alpha: 0.13),
          shape: const CircleBorder(),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: aoCarregar,
            child: SizedBox(width: 56, height: 56, child: Icon(icone, size: 26, color: Cor.tinta)),
          ),
        ),
      );
}

class _Igualar extends StatelessWidget {
  const _Igualar({required this.texto, required this.aoCarregar});

  final String texto;
  final VoidCallback aoCarregar;

  @override
  Widget build(BuildContext context) => SizedBox(
        width: double.infinity,
        height: 50,
        child: OutlinedButton.icon(
          style: OutlinedButton.styleFrom(
            foregroundColor: Cor.tinta,
            side: const BorderSide(color: Cor.linha),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            textStyle: archivo(14.5, largura: 92, peso: 600),
          ),
          onPressed: () {
            HapticFeedback.lightImpact();
            aoCarregar();
          },
          icon: const Icon(Icons.east, size: 18),
          label: Text(texto),
        ),
      );
}

/// O banco visto de cima (a frente do carro para cima): assento, encosto e apoio de cabeça.
/// Os 6 fios do aquecimento acendem em brasa de trás para a frente, um por nível.
class BancoPainter extends CustomPainter {
  BancoPainter(this.nivel);

  /// Pode ser fracionário a meio da animação: o fio seguinte acende aos poucos.
  final double nivel;

  @override
  void paint(Canvas canvas, Size s) {
    final w = s.width, h = s.height;
    final corpo = Paint()..color = Cor.tinta.withValues(alpha: 0.07);
    final contorno = Paint()
      ..color = Cor.tinta.withValues(alpha: 0.26)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1.4;

    final assento = RRect.fromRectAndCorners(Rect.fromLTWH(w * 0.13, 0, w * 0.74, h * 0.47),
        topLeft: const Radius.circular(16), topRight: const Radius.circular(16), bottomLeft: const Radius.circular(5), bottomRight: const Radius.circular(5));
    final encosto = RRect.fromRectAndRadius(Rect.fromLTWH(w * 0.03, h * 0.51, w * 0.94, h * 0.31), const Radius.circular(11));
    final cabeca = RRect.fromRectAndRadius(Rect.fromLTWH(w * 0.3, h * 0.86, w * 0.4, h * 0.14), const Radius.circular(6));
    for (final r in [assento, encosto, cabeca]) {
      canvas
        ..drawRRect(r, corpo)
        ..drawRRect(r, contorno);
    }

    // Fios: 2 no encosto e 4 no assento, contados de trás (em baixo) para a frente.
    final ys = [h * 0.73, h * 0.61, h * 0.39, h * 0.29, h * 0.19, h * 0.09];
    for (var k = 0; k < 6; k++) {
      final luz = (nivel - k).clamp(0.0, 1.0);
      final aceso = luz > 0;
      final x0 = k < 2 ? w * 0.18 : w * 0.26, x1 = k < 2 ? w * 0.82 : w * 0.74;
      final p0 = Offset(x0, ys[k]), p1 = Offset(x1, ys[k]);
      if (aceso) {
        canvas.drawLine(
            p0,
            p1,
            Paint()
              ..color = Cor.brasa.withValues(alpha: 0.55 * luz)
              ..strokeWidth = 7
              ..strokeCap = StrokeCap.round
              ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 4));
      }
      canvas.drawLine(
          p0,
          p1,
          Paint()
            ..color = Color.lerp(Cor.tinta.withValues(alpha: 0.12), Cor.brasa, luz)!
            ..strokeWidth = 2.6
            ..strokeCap = StrokeCap.round);
    }
  }

  @override
  bool shouldRepaint(BancoPainter old) => old.nivel != nivel;
}
