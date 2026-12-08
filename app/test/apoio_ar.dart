// Apoio aos testes de "Para onde vai o ar" (não é um teste: não acaba em _test.dart).
import 'dart:math';

import 'package:climatronic/controlo/controlador.dart';
import 'package:climatronic/controlo/favoritos.dart';
import 'package:climatronic/l10n/textos.dart';
import 'package:climatronic/painel/simulado.dart';
import 'package:climatronic/ui/tema.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// O simulado, a apontar as teclas que a app carrega.
class SimuladoQueConta extends PainelSimulado {
  SimuladoQueConta() : super(random: Random(1), probFalha: 0);

  final teclas = <int>[];

  @override
  Future<bool> toque(int kd) {
    teclas.add(kd);
    return super.toque(kd);
  }
}

/// Liga um controlador ao simulado (dentro de um testWidgets: o tempo anda com `pump`).
Future<(Controlador, SimuladoQueConta)> ligarAr(WidgetTester tester, {Arquivo? arquivo}) async {
  final sim = SimuladoQueConta();
  final c = Controlador(link: sim, arquivo: arquivo ?? ArquivoMemoria());
  c.procurar();
  await tester.pump(const Duration(seconds: 2));
  c.ligar(c.dispositivos.first);
  await tester.pump(const Duration(seconds: 2));
  expect(c.ligado, isTrue);
  sim.teclas.clear();
  return (c, sim);
}

/// Um widget sozinho, com o tema e os textos, num ecrã de 412 × 915 (com Scaffold, para os avisos).
Future<void> mostrarAr(WidgetTester tester, Controlador c, Widget Function() filho,
    {String lingua = 'pt', bool semAnimacoes = false}) async {
  tester.view.physicalSize = const Size(412, 915);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(MaterialApp(
    theme: temaApp(),
    locale: Locale(lingua),
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: MediaQuery(
      data: MediaQueryData(size: const Size(412, 915), disableAnimations: semAnimacoes),
      child: Scaffold(
        body: ListenableBuilder(
          listenable: c,
          builder: (_, _) => ListView(padding: const EdgeInsets.all(16), children: [filho()]),
        ),
      ),
    ),
  ));
  await tester.pump(const Duration(milliseconds: 300));
}

/// Fecha tudo e deixa acabar os temporizadores do simulado (o óculo desliga-se sozinho ao fim de 10 min).
Future<void> fecharAr(WidgetTester tester, Controlador c, PainelSimulado sim) async {
  await tester.pumpWidget(const SizedBox());
  c.dispose();
  sim.fechar();
  await tester.pump(const Duration(minutes: 11));
}
