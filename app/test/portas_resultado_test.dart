// Revisão da UI: o resultado de um pedido às portas não fica a contradizer o estado depois de voltar a ligar.
import 'dart:io';
import 'dart:math';

import 'package:climatronic/controlo/controlador.dart';
import 'package:climatronic/controlo/favoritos.dart';
import 'package:climatronic/l10n/textos.dart';
import 'package:climatronic/main.dart';
import 'package:climatronic/painel/simulado.dart';
import 'package:climatronic/ui/ecra_ligar.dart';
import 'package:climatronic/ui/tema.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

final t = lookupAppLocalizations(const Locale('pt'));

Future<void> _passar(WidgetTester tester) async {
  for (var i = 0; i < 6; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Future<(Controlador, PainelSimulado)> _ligar(WidgetTester tester) async {
  tester.view.physicalSize = const Size(412, 915);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final sim = PainelSimulado(random: Random(1), probFalha: 0);
  final c = Controlador(link: sim, arquivo: ArquivoMemoria());
  c.procurar();
  await tester.pump(const Duration(seconds: 2));
  c.ligar(c.dispositivos.first);
  await tester.pump(const Duration(seconds: 2));
  await tester.pumpWidget(MaterialApp(
    theme: temaApp(),
    locale: const Locale('pt'),
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    builder: (context, child) {
      c.textos = AppLocalizations.of(context);
      return child!;
    },
    home: ListenableBuilder(
      listenable: c,
      builder: (_, _) => c.painel == null ? EcraLigar(c: c) : Casa(c: c, sim: sim),
    ),
  ));
  await _passar(tester);
  return (c, sim);
}

/// As fontes verdadeiras (a de teste é mais larga e transborda onde a app não transborda).
Future<void> _fontes() async {
  Future<ByteData> ler(String p) async => ByteData.sublistView(await File(p).readAsBytes());
  await (FontLoader('Archivo')..addFont(ler('assets/fonts/Archivo.ttf'))).load();
  await (FontLoader('GolosText')..addFont(ler('assets/fonts/GolosText.ttf'))).load();
}

void main() {
  setUpAll(_fontes);

  testWidgets('trancar pela app, destrancar com a chave: ao voltar a ligar só aparece o estado atual', (tester) async {
    final (c, sim) = await _ligar(tester);
    await tester.tap(find.text(t.navMais));
    await _passar(tester);
    await tester.tap(find.text(t.maisCarro));
    await _passar(tester);
    await tester.tap(find.text(t.portasPermitir));
    await _passar(tester);
    await tester.tap(find.text(t.portasTrancar));
    await _passar(tester);
    await tester.tap(find.text(t.portasTrancar).last);
    await _passar(tester);
    await tester.pump(const Duration(seconds: 2));
    expect(sim.portasTrancadas, isTrue);
    expect(c.ligado, isFalse);
    expect(find.text(t.portasTrancadas), findsOneWidget); // o resultado (a ligação caiu): fica à vista sem ligação

    // Destranca-se com a chave e a app volta a ligar sozinha, com o ecrã do carro aberto.
    sim.destrancar();
    for (var i = 0; i < 10 && !c.ligado; i++) {
      await tester.pump(const Duration(seconds: 1));
    }
    await _passar(tester);
    expect(c.ligado, isTrue);
    expect(find.text(t.portasDestrancadas), findsOneWidget);
    expect(find.text(t.portasTrancadas), findsNothing, reason: 'o resultado velho contradiz o estado atual');
    await tester.pumpWidget(const SizedBox());
    c.dispose();
    sim.fechar();
    await tester.pump(const Duration(minutes: 11));
  });
}
