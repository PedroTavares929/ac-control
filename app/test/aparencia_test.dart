import 'package:climatronic/controlo/controlador.dart';
import 'package:climatronic/controlo/favoritos.dart';
import 'package:climatronic/l10n/textos.dart';
import 'package:climatronic/main.dart';
import 'package:climatronic/ui/ar/modo_arrumado.dart';
import 'package:climatronic/ui/ar/modo_corte.dart';
import 'package:climatronic/ui/ar/zona_ar.dart';
import 'package:climatronic/ui/ecra_aparencia.dart';
import 'package:climatronic/ui/tema.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'apoio_ar.dart';
import 'idiomas_test.dart' show carregarFontes;

void main() {
  setUpAll(carregarFontes);
  final t = lookupAppLocalizations(const Locale('pt'));

  Future<void> passar(WidgetTester tester) async {
    for (var i = 0; i < 8; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
  }

  testWidgets('Mais → Aparência: escolher um modo grava-o e muda o ecrã do clima', (tester) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final arquivo = ArquivoMemoria();
    final (c, sim) = await ligarAr(tester, arquivo: arquivo);
    await tester.pumpWidget(MaterialApp(
      theme: temaApp(),
      locale: const Locale('pt'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      builder: (context, child) {
        c.textos = AppLocalizations.of(context);
        return child!;
      },
      home: ListenableBuilder(listenable: c, builder: (_, _) => Casa(c: c, sim: sim)),
    ));
    await passar(tester);

    // Mais: a entrada mostra o modo escolhido (por omissão, o corte lateral), antes de "Idioma".
    await tester.tap(find.text(t.navMais));
    await passar(tester);
    final nota = find.text(t.aparenciaNota(t.aparenciaModoCorte));
    expect(nota, findsOneWidget);
    expect(tester.getTopLeft(nota).dy, lessThan(tester.getTopLeft(find.text(t.menuIdioma)).dy));

    // O ecrã: os quatro modos, em miniatura e parados.
    await tester.tap(find.text(t.aparenciaTitulo));
    await passar(tester);
    expect(find.byType(EcraAparencia), findsOneWidget);
    final noEcra = find.descendant(of: find.byType(EcraAparencia), matching: find.byType(DistribuicaoAr), skipOffstage: false);
    expect(noEcra, findsNWidgets(ModoAr.values.length));
    expect(tester.widgetList<DistribuicaoAr>(noEcra).map((d) => d.modo), ModoAr.values);
    await tester.pump();
    expect(tester.binding.transientCallbackCount, 0);

    // Escolher "Arrumado" (o último cartão: desliza até ele).
    await tester.ensureVisible(find.text(t.aparenciaModoArrumado));
    await tester.pump();
    await tester.tap(find.text(t.aparenciaModoArrumado));
    await passar(tester);
    expect(c.modoAr.value, ModoAr.arrumado);
    expect(arquivo.ler('modo_ar'), 'arrumado');
    expect(ModoAr.ler(arquivo.ler('modo_ar')), ModoAr.arrumado);
    await tester.pump();
    expect(tester.binding.transientCallbackCount, 0);

    // De volta a Mais, a nota mudou; no Clima aparece o modo novo.
    Navigator.of(tester.element(find.byType(EcraAparencia))).pop();
    await passar(tester);
    expect(find.text(t.aparenciaNota(t.aparenciaModoArrumado)), findsOneWidget);
    await tester.tap(find.text(t.navClima));
    await passar(tester);
    await tester.ensureVisible(find.byType(ZonaAr));
    await tester.pump();
    expect(find.descendant(of: find.byType(ZonaAr), matching: find.byType(DistribuicaoArrumado)), findsOneWidget);
    expect(find.byType(DistribuicaoCorte), findsNothing);

    await fecharAr(tester, c, sim);
  });
}
