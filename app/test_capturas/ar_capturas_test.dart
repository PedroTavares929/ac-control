// Capturas de "Para onde vai o ar" (cada modo em quatro estados) e de Mais → Aparência (pt, en, ru),
// desenhadas pelo Flutter (412 × 915 dp, com a Archivo e a Roboto verdadeiras).
// Não corre com `flutter test`; corre-se à parte e escreve PNG em ../work/app_capturas/ar/:
//   cd app && flutter test test_capturas/ar_capturas_test.dart
import 'dart:io';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:climatronic/controlo/controlador.dart';
import 'package:climatronic/controlo/favoritos.dart';
import 'package:climatronic/controlo/regras_ar.dart';
import 'package:climatronic/l10n/textos.dart';
import 'package:climatronic/main.dart';
import 'package:climatronic/painel/modelo.dart';
import 'package:climatronic/painel/simulado.dart';
import 'package:climatronic/ui/ar/zona_ar.dart';
import 'package:climatronic/ui/tema.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

const _tamanho = Size(412, 915);
const _escala = 2.625;
const _pasta = '../work/app_capturas/ar';
final _raiz = GlobalKey();

Future<void> _fontes() async {
  Future<ByteData> ler(String p) async => ByteData.sublistView(await File(p).readAsBytes());
  final flutter = Platform.environment['FLUTTER_ROOT']!;
  final material = '$flutter/bin/cache/artifacts/material_fonts';
  await (FontLoader('Archivo')..addFont(ler('assets/fonts/Archivo.ttf'))).load();
  await (FontLoader('GolosText')..addFont(ler('assets/fonts/GolosText.ttf'))).load();
  final roboto = FontLoader('Roboto');
  for (final n in ['Regular', 'Medium', 'Bold']) {
    roboto.addFont(ler('$material/Roboto-$n.ttf'));
  }
  await roboto.load();
  await (FontLoader('MaterialIcons')..addFont(ler('$material/MaterialIcons-Regular.otf'))).load();
}

Future<void> _guardar(WidgetTester tester, String nome) async {
  await tester.pump();
  await tester.runAsync(() async {
    final b = _raiz.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final img = await b.toImage(pixelRatio: _escala);
    final png = await img.toByteData(format: ui.ImageByteFormat.png);
    File('$_pasta/$nome.png')
      ..createSync(recursive: true)
      ..writeAsBytesSync(png!.buffer.asUint8List());
  });
}

Future<void> _esperar(WidgetTester tester, Duration d) async {
  for (var t = Duration.zero; t < d; t += const Duration(milliseconds: 100)) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

/// Liga ao simulado (condutor a 23,5 °C), na língua pedida e no modo pedido.
Future<(Controlador, PainelSimulado)> _preparar(WidgetTester tester, String lingua,
    {ModoAr modo = ModoAr.corte, bool semAnimacoes = false}) async {
  tester.view.physicalSize = _tamanho * _escala;
  tester.view.devicePixelRatio = _escala;
  addTearDown(tester.view.reset);
  final sim = PainelSimulado(random: Random(3), probFalha: 0);
  final c = Controlador(link: sim, arquivo: ArquivoMemoria());
  await c.mudarModoAr(modo);
  await tester.pumpWidget(RepaintBoundary(
    key: _raiz,
    child: MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: temaApp(),
      locale: Locale(lingua),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      builder: (context, child) {
        c.textos = AppLocalizations.of(context);
        return MediaQuery(
          data: MediaQuery.of(context).copyWith(disableAnimations: semAnimacoes),
          child: child!,
        );
      },
      home: ListenableBuilder(
        listenable: c,
        builder: (_, _) => c.painel == null ? const SizedBox() : Casa(c: c, sim: sim),
      ),
    ),
  ));
  c.procurar();
  await _esperar(tester, const Duration(seconds: 2));
  c.ligar(c.dispositivos.first);
  await _esperar(tester, const Duration(seconds: 2));
  c.definir(Campo.esq, 16); // 23,5 °C
  await _esperar(tester, const Duration(seconds: 12));
  return (c, sim);
}

/// Cara + pés abertos (o simulado arranca em AUTO).
Future<void> _caraEPes(WidgetTester tester, Controlador c) async {
  c.tocarSaida(SaidaAr.cara);
  await _esperar(tester, const Duration(seconds: 2));
  c.tocarSaida(SaidaAr.pes);
  await _esperar(tester, const Duration(seconds: 2));
}

/// Desliza o ecrã do clima até se ver a zona do ar inteira.
Future<void> _verZona(WidgetTester tester) async {
  await tester.ensureVisible(find.byType(ZonaAr));
  await tester.pump();
  final caixa = tester.getRect(find.byType(ZonaAr));
  final lista = find.ancestor(of: find.byType(ZonaAr), matching: find.byType(Scrollable)).first;
  final topo = tester.getRect(lista).top;
  await tester.drag(lista, Offset(0, topo + 8 - caixa.top), warnIfMissed: false);
  await _esperar(tester, const Duration(milliseconds: 800));
}

Future<void> _fechar(WidgetTester tester, Controlador c, PainelSimulado sim) async {
  c.dispose();
  sim.fechar();
  await tester.pumpWidget(const SizedBox());
  await _esperar(tester, const Duration(seconds: 15));
}

void main() {
  setUpAll(_fontes);
  const limite = Timeout(Duration(minutes: 3));

  for (final modo in ModoAr.values) {
    final n = modo.name;
    testWidgets('$n: normal, AUTO com frio e a desembaciar', (tester) async {
      final (c, sim) = await _preparar(tester, 'pt', modo: modo);
      await _caraEPes(tester, c);
      await _verZona(tester);
      await _guardar(tester, '${n}_1_normal');

      c.definir(Campo.esq, 5); // 18,0 °C
      await _esperar(tester, const Duration(seconds: 12));
      c.tecla(Kd.autoEsq);
      await _esperar(tester, const Duration(seconds: 3));
      await _verZona(tester);
      await _guardar(tester, '${n}_2_auto_frio');

      c.tecla(Kd.desembFrente);
      await _esperar(tester, const Duration(seconds: 3));
      await _verZona(tester);
      await _guardar(tester, '${n}_3_desembaciar');
      await _fechar(tester, c, sim);
    }, timeout: limite);

    testWidgets('$n: sem animações', (tester) async {
      final (c, sim) = await _preparar(tester, 'pt', modo: modo, semAnimacoes: true);
      await _caraEPes(tester, c);
      await _verZona(tester);
      await _guardar(tester, '${n}_4_sem_animacao');
      await _fechar(tester, c, sim);
    }, timeout: limite);
  }

  for (final lingua in ['pt', 'en', 'ru']) {
    testWidgets('Aparência em $lingua', (tester) async {
      final (c, sim) = await _preparar(tester, lingua, modo: ModoAr.correntes);
      final t = lookupAppLocalizations(Locale(lingua));
      await tester.tap(find.text(t.navMais).last);
      await _esperar(tester, const Duration(seconds: 1));
      await tester.tap(find.text(t.aparenciaTitulo));
      await _esperar(tester, const Duration(seconds: 1));
      await _guardar(tester, 'aparencia_$lingua');
      await _fechar(tester, c, sim);
    }, timeout: limite);
  }
}
