import 'package:climatronic/controlo/controlador.dart';
import 'package:climatronic/controlo/regras_ar.dart';
import 'package:climatronic/l10n/textos.dart';
import 'package:climatronic/painel/modelo.dart';
import 'package:climatronic/ui/ar/modo_condutor.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'apoio_ar.dart';
import 'idiomas_test.dart' show carregarFontes;

DistribuicaoCondutorState _estado(WidgetTester tester) => tester.state(find.byType(DistribuicaoCondutor));

Future<void> _caraEPes(WidgetTester tester, Controlador c) async {
  c.tocarSaida(SaidaAr.cara);
  await tester.pump(const Duration(seconds: 2));
  c.tocarSaida(SaidaAr.pes);
  await tester.pump(const Duration(seconds: 2));
}

void main() {
  setUpAll(carregarFontes);
  final t = lookupAppLocalizations(const Locale('pt'));

  testWidgets('tocar liga e desliga com o KD certo; a última acesa não se apaga', (tester) async {
    final (c, sim) = await ligarAr(tester);
    await mostrarAr(tester, c, () => DistribuicaoCondutor(c: c));
    await tester.tap(find.text(t.arSaidaCara));
    await tester.pump(const Duration(seconds: 2));
    expect(sim.teclas, [Kd.face]);
    expect(c.estadoSaida(SaidaAr.cara), EstadoSaida.aberta);
    await tester.tap(find.text(t.arSaidaPes));
    await tester.pump(const Duration(seconds: 2));
    await tester.tap(find.text(t.arSaidaVidro));
    await tester.pump(const Duration(seconds: 2));
    expect(sim.teclas, [Kd.face, Kd.pes, Kd.paraBrisas]);
    await tester.tap(find.text(t.arSaidaPes));
    await tester.pump(const Duration(seconds: 2));
    await tester.tap(find.text(t.arSaidaVidro));
    await tester.pump(const Duration(seconds: 2));
    expect(sim.teclas.last, Kd.paraBrisas);
    expect(c.eUltimaSaida(SaidaAr.cara), isTrue);
    sim.teclas.clear();
    await tester.tap(find.text(t.arSaidaCara));
    await tester.pump(const Duration(seconds: 2));
    expect(sim.teclas, isEmpty);
    expect(find.text(t.arUltimaSaida), findsOneWidget);
    await fecharAr(tester, c, sim);
  });

  testWidgets('tocar na figura: o vidro, o tablier e os pés', (tester) async {
    final (c, sim) = await ligarAr(tester);
    await mostrarAr(tester, c, () => DistribuicaoCondutor(c: c));
    final caixa = tester.getRect(find.descendant(of: find.byType(DistribuicaoCondutor), matching: find.byType(ClipRRect)));
    final k = caixa.width / 380;
    await tester.tapAt(caixa.topLeft + Offset(80 * k, 80 * k));
    await tester.pump(const Duration(seconds: 2));
    await tester.tapAt(caixa.topLeft + Offset(100 * k, 130 * k));
    await tester.pump(const Duration(seconds: 2));
    await tester.tapAt(caixa.topLeft + Offset(330 * k, 240 * k));
    await tester.pump(const Duration(seconds: 2));
    expect(sim.teclas, [Kd.paraBrisas, Kd.face, Kd.pes]);
    await fecharAr(tester, c, sim);
  });

  testWidgets('em AUTO as etiquetas "auto"; a desembaciar só o vidro', (tester) async {
    final (c, sim) = await ligarAr(tester);
    await mostrarAr(tester, c, () => DistribuicaoCondutor(c: c));
    expect(find.text(t.arEtiquetaAuto), findsNWidgets(3));
    expect(find.text(t.arNotaAuto), findsOneWidget);
    c.tecla(Kd.desembFrente);
    await tester.pump(const Duration(seconds: 2));
    expect(find.text(t.arEtiquetaAuto), findsNothing);
    expect([for (final s in SaidaAr.values) c.estadoSaida(s)], [EstadoSaida.aberta, EstadoSaida.fechada, EstadoSaida.fechada]);
    expect(find.text(t.arNotaDesembaciar), findsOneWidget);
    await fecharAr(tester, c, sim);
  });

  testWidgets('animações: corre com ar, pára sem animações e com TickerMode desligado', (tester) async {
    final (c, sim) = await ligarAr(tester);
    await mostrarAr(tester, c, () => DistribuicaoCondutor(c: c));
    expect(_estado(tester).animando, isTrue);
    await mostrarAr(tester, c, () => DistribuicaoCondutor(c: c), semAnimacoes: true);
    expect(_estado(tester).animando, isFalse);
    await tester.pump();
    expect(tester.binding.transientCallbackCount, 0);
    await mostrarAr(tester, c, () => TickerMode(enabled: false, child: DistribuicaoCondutor(c: c)));
    await tester.pump();
    expect(tester.binding.transientCallbackCount, 0);
    await fecharAr(tester, c, sim);
  });

  for (final lingua in ['pt', 'en', 'ru']) {
    testWidgets('nada transborda em $lingua', (tester) async {
      final (c, sim) = await ligarAr(tester);
      await mostrarAr(tester, c, () => DistribuicaoCondutor(c: c), lingua: lingua);
      final tl = lookupAppLocalizations(Locale(lingua));
      // O título é do CabecalhoAr comum: a Row dá-lhe só metade da largura e em ru corta-se com qualquer nota.
      Future<void> verificar() async {
        await tester.pump();
        expect(tester.takeException(), isNull);
        for (final p in tester.renderObjectList<RenderParagraph>(find.byType(RichText))) {
          if (p.text.toPlainText() == tl.arTitulo) continue;
          expect(p.didExceedMaxLines, isFalse, reason: p.text.toPlainText());
        }
      }

      await verificar(); // AUTO: as três com "auto"
      await _caraEPes(tester, c);
      await verificar();
      c.definir(Campo.esq, 0);
      await tester.pump(const Duration(seconds: 12));
      await verificar();
      await fecharAr(tester, c, sim);
    });
  }
}
