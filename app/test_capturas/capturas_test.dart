// Capturas da app para o README, desenhadas pelo Flutter (412 × 915 dp, com a Archivo e a Roboto verdadeiras).
// Não corre com `flutter test`; corre-se à parte e escreve PNG em build/capturas/:
//   cd app && flutter test test_capturas/capturas_test.dart
// Depois, reduzir para ~540 px e copiar para docs/img/app/ (ver o README).
import 'dart:io';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:climatronic/controlo/automacoes.dart';
import 'package:climatronic/controlo/controlador.dart';
import 'package:climatronic/controlo/favoritos.dart';
import 'package:climatronic/l10n/textos.dart';
import 'package:climatronic/main.dart';
import 'package:climatronic/painel/modelo.dart';
import 'package:climatronic/painel/simulado.dart';
import 'package:climatronic/ui/ecra_favoritos.dart';
import 'package:climatronic/ui/ecra_ligar.dart';
import 'package:climatronic/ui/ecra_registo.dart';
import 'package:climatronic/ui/folha_banco.dart';
import 'package:climatronic/ui/folha_simulador.dart';
import 'package:climatronic/ui/tema.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

const _tamanho = Size(412, 915);
const _escala = 2.625;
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

/// O simulado e um ESP32 "verdadeiro" a aparecer na procura (só para o ecrã de ligação).
class _ComVizinho extends PainelSimulado {
  _ComVizinho() : super(random: Random(3), probFalha: 0);

  @override
  Future<List<Dispositivo>> procurar({void Function(List<Dispositivo>)? aoEncontrar, bool pedirBluetooth = true}) async {
    final r = [...await super.procurar(), const Dispositivo('esp32', 'Climatronic A4', -67)];
    aoEncontrar?.call(r);
    return r;
  }
}

Future<void> _guardar(WidgetTester tester, String nome, {String pasta = 'build/capturas'}) async {
  await tester.pump();
  await tester.runAsync(() async {
    final b = _raiz.currentContext!.findRenderObject()! as RenderRepaintBoundary;
    final img = await b.toImage(pixelRatio: _escala);
    final png = await img.toByteData(format: ui.ImageByteFormat.png);
    final f = File('$pasta/$nome.png')..createSync(recursive: true);
    f.writeAsBytesSync(png!.buffer.asUint8List());
  });
}

Future<void> _esperar(WidgetTester tester, Duration d) async {
  for (var t = Duration.zero; t < d; t += const Duration(milliseconds: 100)) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Widget _app(Controlador c, PainelSimulado sim, String lingua) => RepaintBoundary(
      key: _raiz,
      child: MaterialApp(
        debugShowCheckedModeBanner: false,
        theme: temaApp(),
        locale: Locale(lingua),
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
      ),
    );

/// Liga ao simulado e deixa o painel com os dois lados diferentes e um banco aquecido.
Future<(Controlador, PainelSimulado)> _preparar(WidgetTester tester, String lingua) async {
  tester.view.physicalSize = _tamanho * _escala;
  tester.view.devicePixelRatio = _escala;
  addTearDown(tester.view.reset);
  final sim = _ComVizinho();
  final c = Controlador(link: sim, arquivo: ArquivoMemoria());
  await tester.pumpWidget(_app(c, sim, lingua));
  c.procurar();
  await _esperar(tester, const Duration(seconds: 2));
  c.ligar(c.dispositivos.first);
  await _esperar(tester, const Duration(seconds: 2));
  c.definir(Campo.esq, 16); // 23,5 °C
  c.definir(Campo.dir, 5); // 18,0 °C
  await _esperar(tester, const Duration(seconds: 12));
  c.tecla(Kd.recirc);
  await _esperar(tester, const Duration(seconds: 3));
  c.banco(Lado.esq, 3);
  await _esperar(tester, const Duration(seconds: 1));
  return (c, sim);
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

  testWidgets('pt', (tester) async {
    tester.view.physicalSize = _tamanho * _escala;
    tester.view.devicePixelRatio = _escala;
    // Ligação: a lista com o simulado e o ESP32.
    final sim0 = _ComVizinho();
    final c0 = Controlador(link: sim0, arquivo: ArquivoMemoria());
    await tester.pumpWidget(_app(c0, sim0, 'pt'));
    c0.procurar();
    await _esperar(tester, const Duration(seconds: 3));
    await _guardar(tester, '01_ligar');
    await _fechar(tester, c0, sim0);

    final (c, sim) = await _preparar(tester, 'pt');
    await _guardar(tester, '02_clima');
    final ctx = tester.element(find.byType(Casa));

    // Um valor a caminho: o ecrã mostra o pedido e o painel ainda no valor antigo.
    c.mudar(Campo.dir, 4);
    await _esperar(tester, const Duration(milliseconds: 500));
    await _guardar(tester, '03_a_caminho');
    await _esperar(tester, const Duration(seconds: 6));

    mostrarFolhaBanco(ctx, c, Lado.esq);
    await _esperar(tester, const Duration(seconds: 1));
    c.temporizador(Lado.esq, 15);
    await _esperar(tester, const Duration(milliseconds: 300));
    await _guardar(tester, '04_banco');
    Navigator.pop(tester.element(find.text('Banco do condutor')));
    await _esperar(tester, const Duration(seconds: 1));

    await tester.tap(find.text('Favoritos').last);
    await _esperar(tester, const Duration(seconds: 1));
    c.escolherArranque('manha-fria');
    await _esperar(tester, const Duration(seconds: 6)); // o aviso dos bancos sai do ecrã
    await tester.drag(find.descendant(of: find.byType(EcraFavoritos), matching: find.byType(ListView)).first,
        const Offset(0, -150));
    await _esperar(tester, const Duration(seconds: 1));
    await _guardar(tester, '05_favoritos');

    abrirEditorFavorito(ctx, c, c.favoritos[1]);
    await _esperar(tester, const Duration(seconds: 1));
    await _guardar(tester, '06_editor');
    Navigator.pop(tester.element(find.text('Editar favorito')));
    await _esperar(tester, const Duration(seconds: 1));

    c.aplicar(c.favoritos[2]);
    await _esperar(tester, const Duration(seconds: 20));
    await tester.tap(find.text('Mais').last);
    await _esperar(tester, const Duration(seconds: 1));
    await tester.tap(find.text('Registo').last);
    await _esperar(tester, const Duration(seconds: 1));
    await _guardar(tester, '07_registo');
    Navigator.pop(tester.element(find.byType(EcraRegisto)));
    await _esperar(tester, const Duration(seconds: 1));

    await tester.tap(find.text('Clima').last);
    await _esperar(tester, const Duration(seconds: 1));
    mostrarSimulador(ctx, c, sim);
    await _esperar(tester, const Duration(seconds: 1));
    await _guardar(tester, '08_simulador');
    Navigator.pop(tester.element(find.text('Simulador').last));
    await _esperar(tester, const Duration(seconds: 1));
    await _fechar(tester, c, sim);
  }, timeout: limite);

  for (final lingua in ['en', 'ru']) {
    testWidgets(lingua, (tester) async {
      final (c, sim) = await _preparar(tester, lingua);
      await _guardar(tester, '10_clima_$lingua');
      final t = lookupAppLocalizations(Locale(lingua));
      await tester.tap(find.text(t.navFavoritos).last);
      await _esperar(tester, const Duration(seconds: 1));
      await _guardar(tester, '11_favoritos_$lingua');
      await _fechar(tester, c, sim);
    }, timeout: limite);
  }

  // A navegação em 4 separadores, nas três línguas: guardadas em ../work/app_capturas/navegacao/.
  for (final lingua in ['pt', 'en', 'ru']) {
    testWidgets('navegação ($lingua)', (tester) async {
      const pasta = '../work/app_capturas/navegacao';
      final (c, sim) = await _preparar(tester, lingua);
      final t = lookupAppLocalizations(Locale(lingua));
      await _guardar(tester, 'clima_$lingua', pasta: pasta);
      await tester.tap(find.text(t.navAutomacoes).last);
      await _esperar(tester, const Duration(seconds: 1));
      await _guardar(tester, 'automacoes_$lingua', pasta: pasta);
      await tester.tap(find.text(t.navMais).last);
      await _esperar(tester, const Duration(seconds: 1));
      await _guardar(tester, 'mais_$lingua', pasta: pasta);
      await tester.tap(find.text(t.maisCarro));
      await _esperar(tester, const Duration(seconds: 1));
      await _guardar(tester, 'carro_$lingua', pasta: pasta);
      await tester.tap(find.byIcon(Icons.arrow_back));
      await _esperar(tester, const Duration(seconds: 1));
      await tester.tap(find.text(t.maisSobre));
      await _esperar(tester, const Duration(seconds: 1));
      await _guardar(tester, 'sobre_$lingua', pasta: pasta);
      await tester.tap(find.byIcon(Icons.arrow_back));
      await _esperar(tester, const Duration(seconds: 1));
      await _fechar(tester, c, sim);
    }, timeout: limite);
  }

  testWidgets('navegação: ligação e firmware antigo', (tester) async {
    const pasta = '../work/app_capturas/navegacao';
    tester.view.physicalSize = _tamanho * _escala;
    tester.view.devicePixelRatio = _escala;
    addTearDown(tester.view.reset);
    final sim0 = _ComVizinho();
    final c0 = Controlador(link: sim0, arquivo: ArquivoMemoria());
    await tester.pumpWidget(_app(c0, sim0, 'pt'));
    c0.procurar();
    await _esperar(tester, const Duration(seconds: 3));
    await _guardar(tester, 'ligar_pt', pasta: pasta);
    await _fechar(tester, c0, sim0);

    final sim = _Antigo();
    final c = Controlador(link: sim, arquivo: ArquivoMemoria());
    await tester.pumpWidget(_app(c, sim, 'pt'));
    c.procurar();
    await _esperar(tester, const Duration(seconds: 2));
    c.ligar(c.dispositivos.first);
    await _esperar(tester, const Duration(seconds: 3));
    await tester.tap(find.text('Automações').last);
    await _esperar(tester, const Duration(seconds: 1));
    await _guardar(tester, 'automacoes_firmware_antigo_pt', pasta: pasta);
    await _fechar(tester, c, sim);
  }, timeout: limite);
}

/// Um ESP32 com firmware antigo (sem automações nem portas).
class _Antigo extends PainelSimulado {
  _Antigo() : super(random: Random(3), probFalha: 0);

  @override
  Future<Automacoes?> lerAutomacoes() async => null;
  @override
  bool get temPortas => false;
}
