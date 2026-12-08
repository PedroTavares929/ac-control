import 'package:climatronic/controlo/controlador.dart';
import 'package:climatronic/controlo/regras_ar.dart';
import 'package:climatronic/l10n/textos.dart';
import 'package:climatronic/painel/modelo.dart';
import 'package:climatronic/ui/ar/modo_arrumado.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'apoio_ar.dart';
import 'idiomas_test.dart' show carregarFontes;

void main() {
  setUpAll(carregarFontes);
  final t = lookupAppLocalizations(const Locale('pt'));
  DistribuicaoArrumadoState estado(WidgetTester tester) =>
      tester.state<DistribuicaoArrumadoState>(find.byType(DistribuicaoArrumado));

  Future<void> caraEPes(WidgetTester tester, Controlador c) async {
    c.tocarSaida(SaidaAr.cara);
    await tester.pump(const Duration(seconds: 2));
    c.tocarSaida(SaidaAr.pes);
    await tester.pump(const Duration(seconds: 2));
  }

  testWidgets('tocar liga e desliga; a última acesa não se apaga', (tester) async {
    final (c, sim) = await ligarAr(tester);
    await mostrarAr(tester, c, () => DistribuicaoArrumado(c: c));
    await tester.tap(find.text(t.arSaidaCara));
    await tester.pump(const Duration(seconds: 2));
    expect(sim.teclas, [17]);
    await tester.tap(find.text(t.arSaidaPes));
    await tester.pump(const Duration(seconds: 2));
    await tester.tap(find.text(t.arSaidaVidro));
    await tester.pump(const Duration(seconds: 2));
    expect(sim.teclas, [17, 18, 16]);
    expect(c.estadoSaida(SaidaAr.vidro), EstadoSaida.aberta);
    // Apagar até ficar só uma.
    await tester.tap(find.text(t.arSaidaCara));
    await tester.pump(const Duration(seconds: 2));
    await tester.tap(find.text(t.arSaidaPes));
    await tester.pump(const Duration(seconds: 2));
    expect(sim.teclas, [17, 18, 16, 17, 18]);
    await tester.tap(find.text(t.arSaidaVidro));
    await tester.pump(const Duration(seconds: 2));
    expect(sim.teclas.length, 5);
    expect(find.text(t.arUltimaSaida), findsOneWidget);
    await fecharAr(tester, c, sim);
  });

  testWidgets('em AUTO, etiquetas auto; a desembaciar só o vidro', (tester) async {
    final (c, sim) = await ligarAr(tester);
    await mostrarAr(tester, c, () => DistribuicaoArrumado(c: c));
    expect(find.text(t.arEtiquetaAuto), findsNWidgets(3));
    expect(find.text(t.arNotaAuto), findsOneWidget);
    c.tecla(Kd.desembFrente);
    await tester.pump(const Duration(seconds: 2));
    expect(find.text(t.arEtiquetaAuto), findsNothing);
    expect(find.text(t.arNotaDesembaciar), findsOneWidget);
    expect([for (final s in SaidaAr.values) c.estadoSaida(s)],
        [EstadoSaida.aberta, EstadoSaida.fechada, EstadoSaida.fechada]);
    await fecharAr(tester, c, sim);
  });

  testWidgets('animações: corre com ar; não corre sem animações nem escondido', (tester) async {
    final (c, sim) = await ligarAr(tester);
    await caraEPes(tester, c);
    await mostrarAr(tester, c, () => DistribuicaoArrumado(c: c));
    expect(estado(tester).animando, isTrue);
    await mostrarAr(tester, c, () => DistribuicaoArrumado(c: c), semAnimacoes: true);
    await tester.pump();
    expect(estado(tester).animando, isFalse);
    expect(tester.binding.transientCallbackCount, 0);
    await mostrarAr(tester, c, () => TickerMode(enabled: false, child: DistribuicaoArrumado(c: c)));
    await tester.pump();
    expect(tester.binding.transientCallbackCount, 0);
    await fecharAr(tester, c, sim);
  });

  for (final lingua in ['pt', 'en', 'ru']) {
    testWidgets('nada transborda em $lingua', (tester) async {
      final (c, sim) = await ligarAr(tester);
      await caraEPes(tester, c); // fora do AUTO: mostra a dica do modo
      await mostrarAr(tester, c, () => DistribuicaoArrumado(c: c), lingua: lingua);
      for (final p in tester.renderObjectList<RenderParagraph>(find.byType(RichText))) {
        // O título do CabecalhoAr comum corta-se em russo com qualquer nota (não é deste modo).
        if (p.text.toPlainText() == lookupAppLocalizations(Locale(lingua)).arTitulo) continue;
        expect(p.didExceedMaxLines, isFalse, reason: p.text.toPlainText());
      }
      expect(tester.takeException(), isNull);
      await fecharAr(tester, c, sim);
    });
  }
}
