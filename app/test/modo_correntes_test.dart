import 'package:climatronic/controlo/regras_ar.dart';
import 'package:climatronic/l10n/textos.dart';
import 'package:climatronic/painel/modelo.dart';
import 'package:climatronic/ui/ar/modo_correntes.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'apoio_ar.dart';
import 'idiomas_test.dart' show carregarFontes;

void main() {
  setUpAll(carregarFontes);
  final t = lookupAppLocalizations(const Locale('pt'));
  DistribuicaoCorrentesState estado(WidgetTester tester) => tester.state(find.byType(DistribuicaoCorrentes));

  testWidgets('tocar liga e desliga; a última acesa não se apaga', (tester) async {
    final (c, sim) = await ligarAr(tester);
    await mostrarAr(tester, c, () => DistribuicaoCorrentes(c: c));
    await tester.tap(find.text(t.arSaidaCara));
    await tester.pump(const Duration(seconds: 2));
    await tester.tap(find.text(t.arSaidaPes));
    await tester.pump(const Duration(seconds: 2));
    await tester.tap(find.text(t.arSaidaVidro));
    await tester.pump(const Duration(seconds: 2));
    await tester.tap(find.text(t.arSaidaVidro));
    await tester.pump(const Duration(seconds: 2));
    expect(sim.teclas, [17, 18, 16, 16]);
    expect(c.estadoSaida(SaidaAr.vidro), EstadoSaida.fechada);
    await tester.tap(find.text(t.arSaidaPes));
    await tester.pump(const Duration(seconds: 2));
    sim.teclas.clear();
    await tester.tap(find.text(t.arSaidaCara));
    await tester.pump(const Duration(seconds: 2));
    expect(sim.teclas, isEmpty);
    expect(find.text(t.arUltimaSaida), findsOneWidget);
    await fecharAr(tester, c, sim);
  });

  testWidgets('em AUTO as etiquetas; a desembaciar só o vidro', (tester) async {
    final (c, sim) = await ligarAr(tester);
    await mostrarAr(tester, c, () => DistribuicaoCorrentes(c: c));
    expect(find.text(t.arEtiquetaAuto), findsNWidgets(3));
    expect(find.text(t.arBAuto), findsNWidgets(3));
    c.tecla(Kd.desembFrente);
    await tester.pump(const Duration(seconds: 2));
    expect(find.text(t.arEtiquetaAuto), findsNothing);
    expect(find.text(t.arBAberta), findsOneWidget);
    expect(find.text(t.arBFechada), findsNWidgets(2));
    expect(find.text(t.arNotaDesembaciar), findsOneWidget);
    await fecharAr(tester, c, sim);
  });

  testWidgets('o ticker: anima com ar, não anima sem animações nem escondido', (tester) async {
    final (c, sim) = await ligarAr(tester);
    await mostrarAr(tester, c, () => DistribuicaoCorrentes(c: c));
    expect(estado(tester).animando, isTrue);
    await mostrarAr(tester, c, () => DistribuicaoCorrentes(c: c), semAnimacoes: true);
    expect(estado(tester).animando, isFalse);
    await tester.pump();
    expect(tester.binding.transientCallbackCount, 0);
    await mostrarAr(tester, c, () => TickerMode(enabled: false, child: DistribuicaoCorrentes(c: c)));
    await tester.pump();
    expect(tester.binding.transientCallbackCount, 0);
    await fecharAr(tester, c, sim);
  });

  for (final l in ['pt', 'en', 'ru']) {
    testWidgets('nada transborda em $l', (tester) async {
      final (c, sim) = await ligarAr(tester);
      await mostrarAr(tester, c, () => DistribuicaoCorrentes(c: c), lingua: l);
      final titulo = lookupAppLocalizations(Locale(l)).arTitulo;
      for (final passo in [() {}, () => c.tocarSaida(SaidaAr.cara), () => c.tecla(Kd.desembFrente)]) {
        passo();
        await tester.pump(const Duration(seconds: 2));
        expect(tester.takeException(), isNull);
        for (final p in tester.renderObjectList<RenderParagraph>(find.byType(RichText))) {
          // O título é do CabecalhoAr comum: em russo, ao lado de "выбирает AUTO", corta-se com reticências.
          if (p.text.toPlainText() == titulo) continue;
          expect(p.didExceedMaxLines, isFalse, reason: p.text.toPlainText());
        }
      }
      await fecharAr(tester, c, sim);
    });
  }
}
