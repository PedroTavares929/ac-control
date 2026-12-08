import 'dart:io';
import 'dart:math';
import 'dart:ui' show ImageByteFormat;

import 'package:climatronic/controlo/controlador.dart';
import 'package:climatronic/controlo/favoritos.dart';
import 'package:climatronic/l10n/textos.dart';
import 'package:climatronic/main.dart';
import 'package:climatronic/painel/modelo.dart';
import 'package:climatronic/painel/simulado.dart';
import 'package:climatronic/ui/animacao/entrada_cabine.dart';
import 'package:climatronic/ui/animacao/entrada_nova.dart';
import 'package:climatronic/ui/animacao/numero_rolante.dart';
import 'package:climatronic/ui/ecra_ligar.dart';
import 'package:climatronic/ui/tema.dart';
import 'package:climatronic/ui/ventilacao.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// Fontes verdadeiras (a de teste mede tudo em quadrados e transborda), como no idiomas_test.
Future<void> carregarFontes() async {
  Future<ByteData> ler(String p) async => ByteData.sublistView(await File(p).readAsBytes());
  await (FontLoader('Archivo')..addFont(ler('assets/fonts/Archivo.ttf'))).load();
  final raiz = Platform.environment['FLUTTER_ROOT'] ?? File(Platform.resolvedExecutable).parent.parent.parent.parent.parent.path;
  final roboto = FontLoader('Roboto');
  for (final n in ['Regular', 'Medium', 'Bold']) {
    roboto.addFont(ler('$raiz/bin/cache/artifacts/material_fonts/Roboto-$n.ttf'));
  }
  await roboto.load();
}

final _raiz = GlobalKey();

/// A app como no main.dart (ligação → clima), com o carro simulado, num telemóvel de 412 × 915 dp.
Future<(Controlador, PainelSimulado)> montar(WidgetTester tester, {bool semAnimacoes = false, bool ligar = true}) async {
  tester.view.physicalSize = const Size(412, 915);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final sim = PainelSimulado(random: Random(1), probFalha: 0);
  final c = Controlador(link: sim, arquivo: ArquivoMemoria());
  if (ligar) {
    c.procurar();
    await tester.pump(const Duration(seconds: 2));
    c.ligar(c.dispositivos.first);
    await tester.pump(const Duration(seconds: 2));
    expect(c.ligado, isTrue);
  }
  await tester.pumpWidget(RepaintBoundary(
    key: _raiz,
    child: MaterialApp(
      theme: temaApp(),
      locale: const Locale('pt'),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      builder: (context, child) {
        c.textos = AppLocalizations.of(context);
        return MediaQuery(data: MediaQuery.of(context).copyWith(disableAnimations: semAnimacoes), child: child!);
      },
      home: ListenableBuilder(
        listenable: c,
        builder: (_, _) => EntradaCabine(dentro: c.painel != null, child: c.painel == null ? EcraLigar(c: c) : Casa(c: c, sim: sim)),
      ),
    ),
  ));
  await tester.pump(const Duration(milliseconds: 300));
  return (c, sim);
}

Future<void> fechar(WidgetTester tester, Controlador c, PainelSimulado sim) async {
  await tester.pumpWidget(const SizedBox());
  c.dispose();
  sim.fechar();
  await tester.pump(const Duration(seconds: 10));
}

/// A risca de luz do botão com este nome.
Color corDaRisca(WidgetTester tester, String nome) {
  final led = find.descendant(of: find.widgetWithText(InkWell, nome), matching: find.byType(LuzLed));
  final caixa = find.descendant(of: led, matching: find.byType(Container));
  return ((tester.widget<Container>(caixa.first).decoration as BoxDecoration?)?.color)!;
}

void main() {
  setUpAll(carregarFontes);
  final t = lookupAppLocalizations(const Locale('pt'));

  testWidgets('com as animações desligadas, o clima mostra os valores logo, sem nada a mexer', (tester) async {
    final (c, sim) = await montar(tester, semAnimacoes: true);
    final antes = c.valor(Campo.esq);
    await tester.tap(find.bySemanticsLabel(t.subir).first);
    await tester.pump();
    final condutor = find.byType(NumeroRolante).first;
    expect(find.descendant(of: condutor, matching: find.text(t.temp(antes + 1, Unidade.c))), findsOneWidget);
    // A risca do LED também chega logo ao fim.
    await tester.tap(find.text('ECON'));
    await tester.pump();
    expect(corDaRisca(tester, 'ECON'), Cor.tinta);
    // Em repouso (o painel já respondeu), nada pede frames: a ventoinha está parada.
    await tester.pump(const Duration(seconds: 8));
    expect(tester.binding.transientCallbackCount, 0);
    await fechar(tester, c, sim);
  });

  testWidgets('com animações, os algarismos rolam e no fim fica um só texto', (tester) async {
    final (c, sim) = await montar(tester);
    final antes = c.valor(Campo.esq);
    await tester.tap(find.bySemanticsLabel(t.subir).first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    // A meio: o número está partido em algarismos que rolam.
    final condutor = find.byType(NumeroRolante).first;
    expect(find.descendant(of: condutor, matching: find.text(t.temp(antes + 1, Unidade.c))), findsNothing);
    expect(find.descendant(of: condutor, matching: find.byType(ClipRect)), findsWidgets);
    await tester.pump(const Duration(milliseconds: 400));
    expect(find.descendant(of: condutor, matching: find.text(t.temp(antes + 1, Unidade.c))), findsOneWidget);
    await fechar(tester, c, sim);
  });

  testWidgets('o que acaba num separador escondido não se anima atrasado quando se abre', (tester) async {
    final (c, sim) = await montar(tester);
    // Um favorito aplicado no clima (o cartão dele está nos Favoritos) e entradas novas no registo.
    c.aplicar(c.favoritos[1]);
    for (var i = 0; i < 300 && c.progresso != null; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    await tester.pump(const Duration(seconds: 10));
    await tester.tap(find.text(t.navFavoritos));
    await tester.pump(const Duration(milliseconds: 50));
    expect(find.byIcon(Icons.check), findsNothing);
    await tester.tap(find.text(t.navMais));
    await tester.pump(const Duration(milliseconds: 50));
    await tester.tap(find.text(t.registoTitulo));
    await tester.pump(); // a rota nova começa fora do palco
    await tester.pump(const Duration(milliseconds: 50));
    final abertas = tester.widgetList<SizeTransition>(find.descendant(of: find.byType(EntradaNova), matching: find.byType(SizeTransition)));
    expect(abertas, isNotEmpty);
    expect(abertas.every((s) => s.sizeFactor.value == 1), isTrue);
    await tester.pump(const Duration(minutes: 11)); // o desembaciador de trás do simulador
    await fechar(tester, c, sim);
  });

  testWidgets('mudar de carro a meio da entrada na cabine não rebenta', (tester) async {
    final (c, sim) = await montar(tester, ligar: false);
    c.procurar();
    await tester.pump(const Duration(seconds: 2));
    c.ligar(c.dispositivos.first);
    for (var i = 0; i < 25; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.byType(Casa), findsOneWidget);
    c.esquecer();
    for (var i = 0; i < 10; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    expect(find.byType(EcraLigar), findsOneWidget);
    expect(tester.takeException(), isNull);
    await fechar(tester, c, sim);
  });

  // Frames das animações em PNG, para rever à mão: CAPTURAS=1 flutter test test/animacoes_test.dart
  final pasta = Platform.environment['CAPTURAS'] == null ? null : Directory('../work/app_capturas/animacoes/frames');
  testWidgets('capturas das animações', skip: pasta == null, (tester) async {
    debugDisableShadows = false;
    addTearDown(() => debugDisableShadows = true);
    pasta!.createSync(recursive: true);
    Future<void> foto(String nome) async {
      final caixa = _raiz.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      await tester.runAsync(() async {
        final img = await caixa.toImage(pixelRatio: 1.5);
        final png = await img.toByteData(format: ImageByteFormat.png);
        File('${pasta.path}/$nome.png').writeAsBytesSync(png!.buffer.asUint8List());
      });
    }

    Future<void> filme(String nome, List<int> ms) async {
      var antes = 0;
      for (final m in ms) {
        await tester.pump(Duration(milliseconds: m - antes));
        antes = m;
        await foto('${nome}_${m.toString().padLeft(4, '0')}');
      }
    }

    const passos = [0, 40, 80, 120, 160, 220, 300, 420, 600];

    // 1. Ligação → clima: ondas a procurar e a cabine a abrir.
    final (c, sim) = await montar(tester, ligar: false);
    c.procurar();
    await filme('1_procurar', [100, 500, 900, 1300]);
    await tester.pump(const Duration(seconds: 2));
    c.ligar(c.dispositivos.first);
    await tester.pump(const Duration(milliseconds: 600));
    while (c.painel == null) {
      await tester.pump(const Duration(milliseconds: 20));
    }
    await filme('2_entrar', passos);
    await tester.pump(const Duration(seconds: 3));

    // 2. Temperatura: + no condutor e − no passageiro.
    await tester.tap(find.bySemanticsLabel(t.subir).first);
    await filme('3_mais', passos);
    await tester.tap(find.bySemanticsLabel(t.baixar).last);
    await filme('4_menos', passos);
    await tester.pump(const Duration(seconds: 3));

    // 3. Ventilação de 3 para 10 e uma luz.
    c.definir(Campo.ventilacao, 3);
    await tester.pump(const Duration(seconds: 3));
    c.definir(Campo.ventilacao, 10);
    await tester.tap(find.text('ECON'));
    await filme('5_vent', passos);
    await tester.pump(const Duration(seconds: 3));

    // 4. Banco do condutor no 5.
    c.banco(Lado.esq, 5);
    await filme('6_banco', passos);
    await tester.pump(const Duration(seconds: 2));

    // 5. Desligar e voltar a ligar o Climatronic.
    // (O desligar é um atalho de vários toques: os frames começam quando o painel apaga.)
    c.desligarClima();
    while (c.painel!.ligado) {
      await tester.pump(const Duration(milliseconds: 20));
    }
    await filme('7_desligar', [0, 100, 200, 300, 450, 600]);
    await tester.pump(const Duration(seconds: 3));
    c.ligarClima();
    while (!c.painel!.ligado) {
      await tester.pump(const Duration(milliseconds: 20));
    }
    await filme('8_ligar', [0, 100, 200, 300, 450, 600]);
    await tester.pump(const Duration(seconds: 3));

    // 6a. Calor máximo: a ficha (a primeira, inteira) enche-se, a cor vai para brasa, o número para HI.
    await tester.drag(find.byType(ListView).first, const Offset(0, -500));
    await tester.pump(const Duration(milliseconds: 300));
    c.maxCalor();
    await filme('9c_calor', [0, 80, 160, 300, 600, 1200, 2400]);
    for (var i = 0; i < 300 && c.progresso != null; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    await filme('9d_calor_fim', [0, 100, 300, 900, 1600]);
    await tester.drag(find.byType(ListView).first, const Offset(0, 500));
    await tester.pump(const Duration(milliseconds: 300));
    await filme('9e_calor_cabine', [0]);
    await tester.drag(find.byType(ListView).first, const Offset(0, -500));
    await tester.pump(const Duration(seconds: 2));

    // 6. Aplicar um favorito: a ficha enche-se e mostra o visto.
    await tester.drag(find.byType(ListView).first, const Offset(0, -500));
    await tester.pump(const Duration(milliseconds: 300));
    c.aplicar(c.favoritos.first);
    await filme('9a_favorito', [100, 600, 1200, 2000, 3000]);
    for (var i = 0; i < 300 && c.progresso != null; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    await filme('9b_fim', [0, 100, 300, 900, 1600]);
    await tester.pump(const Duration(seconds: 2));

    // 7. O mesmo no ecrã dos favoritos, onde o cartão se vê inteiro.
    await tester.tap(find.text(t.navFavoritos));
    await tester.pump(const Duration(milliseconds: 500));
    c.aplicar(c.favoritos[1]);
    await filme('10a_cartao', [100, 600, 1200, 2000, 3000]);
    for (var i = 0; i < 300 && c.progresso != null; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    await filme('10b_fim', [0, 100, 300, 900, 1600]);
    await tester.pump(const Duration(seconds: 2));

    // 8. Registo (em "Mais"): uma entrada nova a chegar com o ecrã aberto.
    await tester.tap(find.text(t.navMais));
    await tester.pump(const Duration(milliseconds: 500));
    await tester.tap(find.text(t.registoTitulo));
    await tester.pump(const Duration(seconds: 1));
    c.tecla(Kd.econ);
    await filme('11_registo', [0, 60, 120, 200, 320, 500]);

    // O desembaciador de trás do simulador apaga-se sozinho ao fim de 10 min: deixa-o acabar.
    await tester.pump(const Duration(minutes: 11));
    await fechar(tester, c, sim);
  }, timeout: const Timeout(Duration(minutes: 3)));
}
