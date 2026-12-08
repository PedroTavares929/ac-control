import 'dart:io';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:climatronic/controlo/automacoes.dart';
import 'package:climatronic/controlo/controlador.dart';
import 'package:climatronic/controlo/favoritos.dart';
import 'package:climatronic/l10n/textos.dart';
import 'package:climatronic/painel/modelo.dart';
import 'package:climatronic/painel/simulado.dart';
import 'package:climatronic/ui/cabine.dart';
import 'package:climatronic/ui/ecra_automacoes.dart';
import 'package:climatronic/ui/ecra_clima.dart';
import 'package:climatronic/ui/ecra_estatisticas.dart';
import 'package:climatronic/ui/simulador_carro.dart';
import 'package:climatronic/ui/tema.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// Com CAPTURAS=1 no ambiente grava PNG em ../work/app_capturas/ (sem o Pixel).
final capturas = Platform.environment['CAPTURAS'] == '1';
/// A letra dos ícones vem do SDK do Flutter (sem ela, os ícones saem em quadrados nas capturas).
final iconesSdk = '${Platform.environment['FLUTTER_ROOT'] ?? ''}/bin/cache/artifacts/material_fonts/MaterialIcons-Regular.otf';

Future<void> carregarLetras() async {
  final archivo = FontLoader('Archivo')..addFont(rootBundle.load('assets/fonts/Archivo.ttf'));
  await archivo.load();
  final f = File(iconesSdk);
  if (f.existsSync()) {
    final icones = FontLoader('MaterialIcons')..addFont(Future.value(ByteData.sublistView(f.readAsBytesSync())));
    await icones.load();
  }
}

final _moldura = GlobalKey();

Future<void> montarEcra(WidgetTester tester, Widget ecra, {String lingua = 'pt', double altura = 915}) async {
  tester.view.physicalSize = Size(412 * 2.625, altura * 2.625);
  tester.view.devicePixelRatio = 2.625;
  addTearDown(tester.view.reset);
  await tester.pumpWidget(RepaintBoundary(
    key: _moldura,
    child: MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: temaApp(),
      locale: Locale(lingua),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: ecra,
    ),
  ));
  await tester.pump(const Duration(milliseconds: 600));
}

Future<void> capturar(WidgetTester tester, String nome) async {
  // O Archivo não tem cirílico: no teste o russo sai em quadrados (no telemóvel usa a letra do sistema).
  if (!capturas || nome.endsWith('_ru')) return;
  final b = tester.renderObject<RenderRepaintBoundary>(find.byKey(_moldura));
  await tester.runAsync(() async {
    final img = await b.toImage(pixelRatio: 2.625);
    final png = await img.toByteData(format: ui.ImageByteFormat.png);
    final dir = Directory('../work/app_capturas')..createSync(recursive: true);
    File('${dir.path}/$nome.png').writeAsBytesSync(png!.buffer.asUint8List());
  });
}

/// Controlador ligado ao simulador (no relógio do teste).
Future<(Controlador, PainelSimulado)> ligar(WidgetTester tester) async {
  final s = PainelSimulado(random: Random(1), probFalha: 0);
  final c = Controlador(link: s, arquivo: ArquivoMemoria());
  c.procurar();
  await tester.pump(const Duration(seconds: 2));
  c.ligar(c.dispositivos.first);
  await tester.pump(const Duration(seconds: 2));
  return (c, s);
}

Future<void> fechar(WidgetTester tester, Controlador c, PainelSimulado s) async {
  await tester.pumpWidget(const SizedBox());
  c.dispose();
  s.fechar();
  await tester.pump(const Duration(minutes: 30));
}

Widget clima(Controlador c) => Scaffold(
      body: SafeArea(child: EcraClima(c: c, simulado: true, editarFavorito: (_) {})),
    );

void main() {
  setUpAll(carregarLetras);

  testWidgets('clima com os dados do carro e o desembaciador automático a correr', (tester) async {
    final (c, s) = await ligar(tester);
    c.auto.mudar(const Automacoes(ligadas: {Automacao.desembaciador}));
    await tester.pump(const Duration(seconds: 1));
    s.mudarExterior(3.5);
    s.mudarInterior(11);
    s.desligarMotor();
    s.mudarAgua(41);
    s.ligarMotor();
    await tester.pump(const Duration(seconds: 3));
    await montarEcra(tester, clima(c));
    expect(find.text('3,5°'), findsOneWidget);
    expect(find.text('lá fora'), findsOneWidget);
    expect(find.textContaining('desembaciar o vidro de trás'), findsOneWidget);
    await capturar(tester, 'clima_dados_do_carro');
    await fechar(tester, c, s);
  });

  testWidgets('a arejar: aviso dos vidros; ESP32 sem bancos mostra o nível da CAN sem transbordar', (tester) async {
    final (c, s) = await ligar(tester);
    s.mudarBancosNoEsp(false);
    s.mexerComando(Lado.esq, 3);
    c.auto.mudar(const Automacoes(ligadas: {Automacao.arejar}));
    await tester.pump(const Duration(seconds: 1));
    s.mudarInterior(41);
    s.desligarMotor();
    s.ligarMotor();
    await tester.pump(const Duration(seconds: 3));
    await montarEcra(tester, clima(c));
    expect(c.painel!.temBancos, isFalse);
    expect(find.byType(BancoDoCarro), findsNWidgets(2));
    expect(find.text('Abre os vidros um minuto para sair o ar quente.'), findsOneWidget);
    await capturar(tester, 'clima_a_arejar_bancos_da_can');
    await fechar(tester, c, s);
  });

  testWidgets('firmware antigo: sem linha do carro nem avisos', (tester) async {
    final (c, s) = await ligar(tester);
    s.trancar(); // sem ligação, a app esquece os dados do carro
    await tester.pump(const Duration(milliseconds: 100));
    await montarEcra(tester, clima(c));
    expect(find.text('lá fora'), findsNothing);
    await fechar(tester, c, s);
  });

  for (final lingua in ['pt', 'en', 'ru']) {
    testWidgets('ecrã das automações ($lingua)', (tester) async {
      final (c, s) = await ligar(tester);
      c.auto.mudar(const Automacoes(
        ligadas: {Automacao.arejar, Automacao.favoritoTemp, Automacao.aquecimento, Automacao.compressor},
      ));
      c.auto.escolherTemp(ArranqueTemp.frio, 'manha-fria');
      c.auto.escolherTemp(ArranqueTemp.quente, 'dia-de-calor');
      await tester.pump(const Duration(seconds: 2));
      await montarEcra(tester, Scaffold(body: SafeArea(child: EcraAutomacoes(c: c))), lingua: lingua, altura: 1720);
      if (lingua == 'pt') {
        expect(find.text('Guardadas no carro.'), findsOneWidget);
        expect(find.text('Manhã fria'), findsOneWidget);
        // + no frio sobe 1 °C e vai para o carro.
        await tester.tap(find.byTooltip('Subir: Frio abaixo de'));
        await tester.pump(const Duration(seconds: 1));
        expect(s.automacoesGuardadas.frioAbaixo, 13);
      }
      await capturar(tester, 'automacoes_$lingua');
      await fechar(tester, c, s);
    });
  }

  for (final lingua in ['pt', 'en', 'ru']) {
    testWidgets('ecrã das estatísticas ($lingua)', (tester) async {
      final (c, s) = await ligar(tester);
      c.auto.inventarViagens(viagensInventadas(DateTime.now()));
      await tester.pump(const Duration(milliseconds: 10));
      await montarEcra(tester, EcraEstatisticas(c: c), lingua: lingua, altura: 1500);
      if (lingua == 'pt') {
        expect(find.text('40'), findsOneWidget);
        expect(find.text('Pela temperatura lá fora'), findsOneWidget);
      }
      await capturar(tester, 'estatisticas_$lingua');
      await fechar(tester, c, s);
    });
  }

  testWidgets('estatísticas sem viagens', (tester) async {
    final (c, s) = await ligar(tester);
    await montarEcra(tester, EcraEstatisticas(c: c));
    expect(find.textContaining('Ainda não há viagens'), findsOneWidget);
    await fechar(tester, c, s);
  });

  test('os exemplos de favoritos existem (as capturas usam-nos)', () {
    expect(Favorito.exemplos.map((f) => f.id), containsAll(['manha-fria', 'dia-de-calor']));
  });
}
