import 'package:climatronic/controlo/regras_ar.dart';
import 'package:climatronic/l10n/textos.dart';
import 'package:climatronic/painel/modelo.dart';
import 'package:climatronic/ui/ar/comuns.dart';
import 'package:climatronic/ui/ar/modo_corte.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'apoio_ar.dart';
import 'idiomas_test.dart' show carregarFontes;

DistribuicaoCorteState _estado(WidgetTester tester) => tester.state(find.byType(DistribuicaoCorte));

void main() {
  setUpAll(carregarFontes);
  final t = lookupAppLocalizations(const Locale('pt'));

  testWidgets('tocar nas pastilhas liga e desliga; a última não se apaga', (tester) async {
    final (c, sim) = await ligarAr(tester);
    await mostrarAr(tester, c, () => DistribuicaoCorte(c: c));
    await tester.tap(find.text(t.arSaidaCara));
    await tester.pump(const Duration(seconds: 2));
    await tester.tap(find.text(t.arSaidaPes));
    await tester.pump(const Duration(seconds: 2));
    await tester.tap(find.text(t.arSaidaVidro));
    await tester.pump(const Duration(seconds: 2));
    expect(sim.teclas, [Kd.face, Kd.pes, Kd.paraBrisas]);
    expect(Kd.paraBrisas, 16);
    await tester.tap(find.text(t.arSaidaVidro));
    await tester.pump(const Duration(seconds: 2));
    await tester.tap(find.text(t.arSaidaCara));
    await tester.pump(const Duration(seconds: 2));
    sim.teclas.clear();
    expect(c.eUltimaSaida(SaidaAr.pes), isTrue);
    await tester.tap(find.text(t.arSaidaPes));
    await tester.pump(const Duration(seconds: 2));
    expect(sim.teclas, isEmpty);
    expect(c.estadoSaida(SaidaAr.pes), EstadoSaida.aberta);
    await fecharAr(tester, c, sim);
  });

  testWidgets('tocar na figura (cara, pés, vidro) manda a tecla da zona', (tester) async {
    final (c, sim) = await ligarAr(tester);
    await mostrarAr(tester, c, () => DistribuicaoCorte(c: c));
    final caixa = tester.getRect(find.byType(CustomPaint).at(1));
    final k = caixa.width / 380;
    for (final p in [const Offset(300, 80), const Offset(200, 190), const Offset(40, 60)]) {
      await tester.tapAt(caixa.topLeft + p * k);
      await tester.pump(const Duration(seconds: 2));
    }
    expect(sim.teclas, [Kd.face, Kd.pes, Kd.paraBrisas]);
    await fecharAr(tester, c, sim);
  });

  testWidgets('em AUTO, etiquetas "auto"; a desembaciar, só o vidro', (tester) async {
    final (c, sim) = await ligarAr(tester);
    await mostrarAr(tester, c, () => DistribuicaoCorte(c: c));
    expect(find.byType(EtiquetaAuto), findsNWidgets(3));
    expect(find.text(t.arNotaAuto), findsOneWidget);
    c.tecla(Kd.desembFrente);
    await tester.pump(const Duration(seconds: 2));
    expect(find.byType(EtiquetaAuto), findsNothing);
    expect([for (final s in SaidaAr.values) c.estadoSaida(s)], [EstadoSaida.aberta, EstadoSaida.fechada, EstadoSaida.fechada]);
    expect(find.text(t.arNotaDesembaciar), findsOneWidget);
    await fecharAr(tester, c, sim);
  });

  testWidgets('com animações e ar a sair, anima', (tester) async {
    final (c, sim) = await ligarAr(tester);
    await mostrarAr(tester, c, () => DistribuicaoCorte(c: c));
    expect(_estado(tester).animando, isTrue);
    await fecharAr(tester, c, sim);
  });

  testWidgets('reduzir animações: sem ticker', (tester) async {
    final (c, sim) = await ligarAr(tester);
    await mostrarAr(tester, c, () => DistribuicaoCorte(c: c), semAnimacoes: true);
    expect(_estado(tester).animando, isFalse);
    await tester.pump();
    expect(tester.binding.transientCallbackCount, 0);
    await fecharAr(tester, c, sim);
  });

  testWidgets('TickerMode desligado: sem frames', (tester) async {
    final (c, sim) = await ligarAr(tester);
    await mostrarAr(tester, c, () => TickerMode(enabled: false, child: DistribuicaoCorte(c: c)));
    await tester.pump();
    expect(tester.binding.transientCallbackCount, 0);
    await fecharAr(tester, c, sim);
  });

  for (final lingua in ['pt', 'en', 'ru']) {
    testWidgets('nada transborda em $lingua', (tester) async {
      final (c, sim) = await ligarAr(tester);
      await mostrarAr(tester, c, () => DistribuicaoCorte(c: c), lingua: lingua);
      for (final estado in [0, 1]) {
        if (estado == 1) {
          c.tocarSaida(SaidaAr.cara);
          await tester.pump(const Duration(seconds: 2));
        }
        expect(tester.takeException(), isNull);
        for (final p in tester.renderObjectList<RenderParagraph>(find.byType(RichText))) {
          // O título é do CabecalhoAr comum (em russo encolhe com reticências, com qualquer nota): fica de fora.
          if (p.text.toPlainText() == lookupAppLocalizations(Locale(lingua)).arTitulo) continue;
          expect(p.didExceedMaxLines, isFalse, reason: p.text.toPlainText());
        }
        // As pastilhas cabem na figura.
        final figura = tester.getRect(find.byType(DistribuicaoCorte));
        for (final s in SaidaAr.values) {
          final r = tester.getRect(find.text(nomeSaida(lookupAppLocalizations(Locale(lingua)), s)));
          expect(figura.contains(r.topLeft) && figura.contains(r.bottomRight), isTrue);
        }
      }
      await fecharAr(tester, c, sim);
    });
  }
}
