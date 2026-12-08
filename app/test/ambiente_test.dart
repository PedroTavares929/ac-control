import 'dart:io';
import 'dart:math';
import 'dart:ui' show ImageByteFormat;

import 'package:climatronic/l10n/textos.dart';
import 'package:climatronic/painel/modelo.dart';
import 'package:climatronic/painel/simulado.dart';
import 'package:climatronic/ui/animacao/ambiente.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'animacoes_test.dart' show carregarFontes, fechar, montar;

/// Uma metade a correr [s] segundos a 60 fps.
Ambiente correr(int temp, {double s = 6, int vent = 4}) {
  final a = Ambiente(random: Random(3))
    ..tamanho = const Size(190, 284)
    ..alvo = Ambiente.intensidade(temp)
    ..ativo = true
    ..ventilacao = vent;
  for (var k = 0; k < s * 60; k++) {
    a.passo(1 / 60);
  }
  return a;
}

void main() {
  setUpAll(carregarFontes);
  final t = lookupAppLocalizations(const Locale('pt'));

  test('quente: brasas a subir, mais quanto mais quente; frio: a descer; 22 °C: nada', () {
    final hi = correr(Escala.hi), morno = correr(17), meio = correr(13), lo = correr(Escala.lo);
    expect(hi.vyMedio, lessThan(0));
    expect(lo.vyMedio, greaterThan(0));
    expect(hi.vivasAr, greaterThan(morno.vivasAr));
    expect(morno.vivasAr, greaterThan(0));
    expect(meio.vivasAr, 0);
    expect(meio.precisaFrames, isFalse);
  });

  test('com a ventilação no 12 o ar mexe-se mais depressa', () {
    expect(correr(Escala.hi, vent: 12).vyMedio, lessThan(correr(Escala.hi, vent: 1).vyMedio));
  });

  test('desligado, o ar desvanece-se e deixa de pedir frames', () {
    final a = correr(Escala.lo)..ativo = false;
    for (var k = 0; k < 4 * 60; k++) {
      a.passo(1 / 60);
    }
    expect(a.vivasAr, 0);
    expect(a.precisaFrames, isFalse);
  });

  test('banco aquecido: brasas a sair da faixa, proporcionais ao nível', () {
    Ambiente banco(int n) {
      final a = Ambiente(random: Random(3))
        ..tamanho = const Size(190, 284)
        ..alvo = 0
        ..ativo = true
        ..temFaixaBanco = true
        ..banco = n;
      for (var k = 0; k < 4 * 60; k++) {
        a.passo(1 / 60);
      }
      return a;
    }

    expect(banco(0).vivasBanco, 0);
    expect(banco(6).vivasBanco, greaterThan(banco(1).vivasBanco));
  });

  testWidgets('com "reduzir animações" o ambiente não tem ticker, nem em HI', (tester) async {
    final (c, sim) = await montar(tester, semAnimacoes: true);
    c.definir(Campo.esq, Escala.hi);
    c.definir(Campo.dir, Escala.lo);
    await tester.pump(const Duration(seconds: 8));
    expect(find.byType(AmbienteMetade), findsNWidgets(2));
    expect(find.descendant(of: find.byType(AmbienteMetade), matching: find.byType(CustomPaint)), findsNothing);
    expect(tester.stateList<AmbienteMetadeState>(find.byType(AmbienteMetade)).any((s) => s.animando), isFalse);
    expect(tester.binding.transientCallbackCount, 0);
    await fechar(tester, c, sim);
  });

  testWidgets('com animações, HI anima o ar; ao desligar o Climatronic tudo pára', (tester) async {
    final (c, sim) = await montar(tester);
    c.definir(Campo.esq, Escala.hi);
    c.definir(Campo.dir, Escala.hi);
    await tester.pump(const Duration(seconds: 8));
    expect(tester.stateList<AmbienteMetadeState>(find.byType(AmbienteMetade)).every((s) => s.animando), isTrue);
    c.desligarClima();
    for (var k = 0; k < 600 && c.painel!.ligado; k++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    for (var k = 0; k < 120; k++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(tester.binding.transientCallbackCount, 0);
    await fechar(tester, c, sim);
  });

  testWidgets('ESP32 sem bancos: o calor do banco vem do nível da CAN; trancado, tudo pára', (tester) async {
    final (c, sim) = await montar(tester);
    c.definir(Campo.esq, 13);
    c.definir(Campo.dir, 13);
    sim.mudarBancosNoEsp(false);
    sim.mexerComando(Lado.esq, 3);
    await tester.pump(const Duration(seconds: 3));
    expect(c.painel!.temBancos, isFalse);
    final metades = tester.widgetList<AmbienteMetade>(find.byType(AmbienteMetade)).toList();
    expect(metades.first.banco, 3);
    expect(tester.binding.transientCallbackCount, greaterThan(0));
    sim.trancar();
    for (var k = 0; k < 120; k++) {
      await tester.pump(const Duration(milliseconds: 50));
    }
    expect(tester.widgetList<AmbienteMetade>(find.byType(AmbienteMetade)).every((m) => m.banco == null && !m.ativo), isTrue);
    // (O ponto de "a ligar" da barra de estado continua a pulsar; o ar não.)
    expect(tester.stateList<AmbienteMetadeState>(find.byType(AmbienteMetade)).any((s) => s.animando), isFalse);
    sim.destrancar();
    await tester.pump(const Duration(minutes: 11));
    await fechar(tester, c, sim);
  });

  // Folhas de frames do ambiente, para rever à mão: CAPTURAS=1 flutter test test/ambiente_test.dart
  final pasta = Platform.environment['CAPTURAS'] == null ? null : Directory('../work/app_capturas/ambiente/frames');
  testWidgets('capturas do ambiente', skip: pasta == null, (tester) async {
    pasta!.createSync(recursive: true);
    final (c, sim) = await montar(tester);
    final cabine = find.byType(ClipRRect).first;

    Future<void> foto(String nome) async {
      final caixa = tester.renderObject<RenderBox>(cabine);
      // A cabine inteira, recortada do ecrã.
      final limite = tester.renderObject<RenderRepaintBoundary>(find.ancestor(of: cabine, matching: find.byType(RepaintBoundary)).last);
      final o = caixa.localToGlobal(Offset.zero);
      await tester.runAsync(() async {
        final img = await limite.toImage(pixelRatio: 2);
        final png = await img.toByteData(format: ImageByteFormat.png);
        File('${pasta.path}/$nome.png').writeAsBytesSync(png!.buffer.asUint8List());
        File('${pasta.path}/$nome.txt').writeAsStringSync('${o.dx * 2} ${o.dy * 2} ${caixa.size.width * 2} ${caixa.size.height * 2}');
      });
    }

    Future<void> filme(String nome, List<int> ms) async {
      var antes = 0;
      for (final m in ms) {
        while (antes < m) {
          await tester.pump(const Duration(milliseconds: 16));
          antes += 16;
        }
        await foto('${nome}_${m.toString().padLeft(4, '0')}');
      }
    }

    Future<void> esperar(int s) async {
      // Primeiro o painel assenta (os números deixam de estar "a caminho"), depois o ar.
      for (var k = 0; k < 900 && (c.aCaminho(Campo.esq) || c.aCaminho(Campo.dir)); k++) {
        await tester.pump(const Duration(milliseconds: 33));
      }
      for (var k = 0; k < s * 30; k++) {
        await tester.pump(const Duration(milliseconds: 33));
      }
    }

    const seq = [0, 400, 800, 1200, 1600, 2000];
    // HI nos dois lados, LO nos dois lados, HI / LO, 22 °C.
    c.definir(Campo.ventilacao, 6);
    for (final (nome, e, d) in [('1_hi', Escala.hi, Escala.hi), ('2_lo', Escala.lo, Escala.lo), ('3_hi_lo', Escala.hi, Escala.lo), ('4_22', 13, 13)]) {
      c.definir(Campo.esq, e);
      c.definir(Campo.dir, d);
      await esperar(6);
      await filme(nome, seq);
    }
    // O momento de carregar no + (de 22,0 para 22,5) e no − do passageiro.
    await tester.tap(find.bySemanticsLabel(t.subir).first);
    await filme('5_mais', [0, 150, 300, 500, 750, 1100, 1600]);
    await esperar(3);
    await tester.tap(find.bySemanticsLabel(t.baixar).last);
    await filme('6_menos', [0, 150, 300, 500, 750, 1100, 1600]);
    // Banco do condutor no 6, perto dos 22 °C.
    c.definir(Campo.esq, 13);
    c.definir(Campo.dir, 13);
    c.banco(Lado.esq, 6);
    c.banco(Lado.dir, 2);
    await esperar(5);
    await filme('7_banco6', seq);
    // HI e desligar: o ar abranda e desvanece-se.
    c.definir(Campo.esq, Escala.hi);
    c.definir(Campo.dir, 20);
    await esperar(6);
    c.desligarClima();
    while (c.painel!.ligado) {
      await tester.pump(const Duration(milliseconds: 16));
    }
    await filme('8_desligar', [0, 200, 400, 700, 1000, 1500]);
    await esperar(3);
    await filme('9_desligado', [0]);
    await tester.pump(const Duration(minutes: 11));
    await fechar(tester, c, sim);
  }, timeout: const Timeout(Duration(minutes: 5)));
}
