import 'dart:io';
import 'dart:math';

import 'package:climatronic/controlo/arranque.dart';
import 'package:climatronic/controlo/automacoes.dart';
import 'package:climatronic/controlo/controlador.dart';
import 'package:climatronic/controlo/favoritos.dart';
import 'package:climatronic/l10n/textos.dart';
import 'package:climatronic/main.dart';
import 'package:climatronic/painel/ble.dart';
import 'package:climatronic/painel/carro.dart';
import 'package:climatronic/painel/link.dart';
import 'package:climatronic/painel/simulado.dart';
import 'package:climatronic/ui/ecra_automacoes.dart';
import 'package:climatronic/ui/ecra_clima.dart';
import 'package:climatronic/ui/ecra_estatisticas.dart';
import 'package:climatronic/ui/ecra_favoritos.dart';
import 'package:climatronic/ui/ecra_ligar.dart';
import 'package:climatronic/ui/ecra_mais.dart';
import 'package:climatronic/ui/ecra_registo.dart';
import 'package:climatronic/ui/tema.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

/// Um ESP32 com firmware antigo: sem os sinais do carro, sem automações e sem portas.
class SimAntigo extends PainelSimulado {
  SimAntigo() : super(random: Random(1), probFalha: 0);

  @override
  Stream<DadosCarro> get carro => const Stream.empty();
  @override
  DadosCarro? get ultimoCarro => null;
  @override
  Future<Automacoes?> lerAutomacoes() async => null;
  @override
  Future<bool> guardarAutomacoes(Automacoes a) async => false;
  @override
  Future<Arranque?> lerArranqueTemp(ArranqueTemp t) async => null;
  @override
  Future<bool> guardarArranqueTemp(ArranqueTemp t, Arranque a) async => false;
  @override
  bool get temPortas => false;
}

final t = lookupAppLocalizations(const Locale('pt'));

/// As fontes verdadeiras (a de teste mede tudo em quadrados e transborda onde o telemóvel não).
Future<void> carregarFontes() async {
  Future<ByteData> ler(String p) async => ByteData.sublistView(await File(p).readAsBytes());
  await (FontLoader('Archivo')..addFont(ler('assets/fonts/Archivo.ttf'))).load();
  await (FontLoader('GolosText')..addFont(ler('assets/fonts/GolosText.ttf'))).load();
}

/// A app como no main.dart (ligação → casa), ligada a [sim]; [comSimulador] = a app sabe que é o simulado.
Future<Controlador> montar(WidgetTester tester, PainelSimulado sim, {bool comSimulador = true}) async {
  tester.view.physicalSize = const Size(412, 915);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final c = Controlador(link: sim, arquivo: ArquivoMemoria());
  c.procurar();
  await tester.pump(const Duration(seconds: 2));
  c.ligar(c.dispositivos.first);
  await tester.pump(const Duration(seconds: 2));
  expect(c.ligado, isTrue);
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
      builder: (_, _) => c.painel == null ? EcraLigar(c: c) : Casa(c: c, sim: comSimulador ? sim : null),
    ),
  ));
  await tester.pump(const Duration(milliseconds: 300));
  return c;
}

Future<void> fechar(WidgetTester tester, Controlador c, PainelSimulado sim) async {
  await tester.pumpWidget(const SizedBox());
  c.dispose();
  sim.fechar();
  await tester.pump(const Duration(minutes: 11)); // o desembaciador de trás do simulador
}

/// Meio segundo em passos (rotas e folhas animam-se em vários frames).
Future<void> passar(WidgetTester tester) async {
  for (var i = 0; i < 6; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

Future<void> separador(WidgetTester tester, String nome) async {
  await tester.tap(find.descendant(of: find.byType(NavigationBar), matching: find.text(nome)));
  await passar(tester);
}

Future<void> voltar(WidgetTester tester) async {
  await tester.tap(find.byIcon(Icons.arrow_back));
  await passar(tester);
  await passar(tester);
}

void main() {
  setUpAll(carregarFontes);

  testWidgets('quatro separadores, por ordem, e cada um mostra o seu ecrã', (tester) async {
    final sim = PainelSimulado(random: Random(1), probFalha: 0);
    final c = await montar(tester, sim);
    final rotulos = tester.widgetList<NavigationDestination>(find.byType(NavigationDestination)).map((d) => d.label);
    expect(rotulos, [t.navClima, t.navFavoritos, t.navAutomacoes, t.navMais]);
    // A barra do clima é só o estado: sem engrenagem nem ⋮.
    expect(find.byIcon(Icons.settings_outlined), findsNothing);
    expect(find.byIcon(Icons.more_vert), findsNothing);
    expect(find.byType(PopupMenuButton<String>), findsNothing);
    expect(find.byType(EcraClima), findsOneWidget);

    await separador(tester, t.navFavoritos);
    expect(find.byType(EcraFavoritos), findsOneWidget);
    expect(find.byType(EcraClima), findsNothing); // escondido (fora do palco)
    await separador(tester, t.navAutomacoes);
    expect(find.byType(EcraAutomacoes), findsOneWidget);
    expect(find.text(t.autoSeccaoAoLigar), findsOneWidget);
    await separador(tester, t.navMais);
    expect(find.byType(EcraMais), findsOneWidget);
    await separador(tester, t.navClima);
    expect(find.byType(EcraClima), findsOneWidget);
    await fechar(tester, c, sim);
  });

  testWidgets('"Mais" abre cada entrada e volta', (tester) async {
    final sim = PainelSimulado(random: Random(1), probFalha: 0);
    final c = await montar(tester, sim);
    await separador(tester, t.navMais);

    await tester.tap(find.text(t.menuEstatisticas));
    await passar(tester);
    expect(find.byType(EcraEstatisticas), findsOneWidget);
    await voltar(tester);

    await tester.tap(find.text(t.registoTitulo));
    await passar(tester);
    expect(find.byType(EcraRegisto), findsOneWidget);
    expect(find.textContaining(t.regLigadoAoCarro), findsOneWidget);
    await voltar(tester);

    await tester.tap(find.text(t.maisCarro));
    await passar(tester);
    expect(find.byType(EcraCarro), findsOneWidget);
    expect(find.text(t.menuMudarCarro), findsOneWidget);
    expect(find.text(t.portasTitulo), findsOneWidget);
    await voltar(tester);

    await tester.tap(find.text(t.menuIdioma));
    await passar(tester);
    expect(find.text('Русский'), findsOneWidget);
    Navigator.pop(tester.element(find.text('Русский')));
    await passar(tester);

    await tester.tap(find.text(t.menuSimulador));
    await passar(tester);
    expect(find.text(t.simTitulo), findsWidgets);
    Navigator.pop(tester.element(find.text(t.simIntro)));
    await passar(tester);

    await tester.tap(find.text(t.maisSobre));
    await passar(tester);
    expect(find.byType(EcraSobre), findsOneWidget);
    expect(find.text(t.sobreVersao(versaoApp)), findsOneWidget);
    expect(find.textContaining('Golos Text'), findsOneWidget);
    await voltar(tester);
    expect(find.byType(EcraMais), findsOneWidget);
    await fechar(tester, c, sim);
  });

  testWidgets('"Mudar de carro" fecha o ecrã do carro e volta à ligação', (tester) async {
    final sim = PainelSimulado(random: Random(1), probFalha: 0);
    final c = await montar(tester, sim);
    await separador(tester, t.navMais);
    await tester.tap(find.text(t.maisCarro));
    await passar(tester);
    await tester.tap(find.text(t.menuMudarCarro));
    await passar(tester);
    await passar(tester);
    expect(find.byType(EcraCarro), findsNothing);
    expect(find.text(t.ligarTitulo), findsOneWidget);
    await fechar(tester, c, sim);
  });

  testWidgets('firmware antigo: Automações explica o v12; sem simulador nem portas', (tester) async {
    final sim = SimAntigo();
    final c = await montar(tester, sim, comSimulador: false);
    await tester.pump(const Duration(seconds: 2));
    expect(c.auto.suportadas, isFalse);
    await separador(tester, t.navAutomacoes);
    expect(find.text(t.autoSemFirmware), findsOneWidget);
    expect(find.text(t.autoSeccaoAoLigar), findsNothing);
    await separador(tester, t.navMais);
    expect(find.text(t.menuSimulador), findsNothing);
    await tester.tap(find.text(t.maisCarro));
    await passar(tester);
    expect(c.semPortas, isTrue);
    expect(find.text(t.portasTitulo), findsNothing);
    await voltar(tester);
    await fechar(tester, c, sim);
  });

  testWidgets('portas no simulado: confirmar e trancar corta a ligação; destrancar só com ligação', (tester) async {
    final sim = PainelSimulado(random: Random(1), probFalha: 0);
    final c = await montar(tester, sim);
    await separador(tester, t.navMais);
    await tester.tap(find.text(t.maisCarro));
    await passar(tester);

    // Por omissão não se pode: os botões ficam desligados, com a frase a explicar; o estado vem do "carro".
    InkWell botao(String texto) =>
        tester.widget<InkWell>(find.ancestor(of: find.text(texto), matching: find.byType(InkWell)).first);
    expect(c.auto.config.fechoApp, isFalse);
    expect(find.text(t.portasDesligado), findsOneWidget);
    expect(botao(t.portasTrancar).onTap, isNull);
    expect(botao(t.portasDestrancar).onTap, isNull);
    // Um 0 no B5 bit 4 não prova nada (a v12 antiga manda sempre 0): sem prova, o estado não aparece.
    expect(find.text(t.portasDestrancadas), findsNothing);

    // Ligar o interruptor grava no ESP32 pelas automações; lido de volta, prova que o firmware dá o estado.
    await tester.tap(find.text(t.portasPermitir));
    await passar(tester);
    expect(sim.automacoesGuardadas.fechoApp, isTrue);
    expect(find.text(t.portasDesligado), findsNothing);
    expect(botao(t.portasTrancar).onTap, isNotNull);
    expect(find.text(t.portasDestrancadas), findsOneWidget);

    // Destrancar, com confirmação.
    await tester.tap(find.text(t.portasDestrancar));
    await passar(tester);
    expect(find.text(t.portasConfirmarDestrancar), findsOneWidget);
    await tester.tap(find.text(t.portasDestrancar).last);
    await passar(tester);
    expect(find.text(t.portasDestrancadas), findsOneWidget); // confirmado pelo estado (não se repete)
    expect(c.ligado, isTrue);

    // Trancar: cancelar não faz nada.
    await tester.tap(find.text(t.portasTrancar));
    await passar(tester);
    await tester.tap(find.text(t.portasCancelar));
    await passar(tester);
    expect(sim.portasTrancadas, isFalse);

    // Trancar a sério: o ESP32 fica sem energia e a ligação cai; os botões ficam desligados.
    await tester.tap(find.text(t.portasTrancar));
    await passar(tester);
    expect(find.text(t.portasConfirmarTrancar), findsOneWidget);
    await tester.tap(find.text(t.portasTrancar).last);
    await passar(tester);
    expect(sim.portasTrancadas, isTrue);
    expect(sim.trancado, isTrue);
    expect(find.text(t.portasTrancadas), findsOneWidget);
    await tester.pump(const Duration(seconds: 2));
    expect(c.ligado, isFalse);
    final botoes = tester.widgetList<InkWell>(find.ancestor(of: find.text(t.portasDestrancar), matching: find.byType(InkWell)));
    expect(botoes.every((b) => b.onTap == null), isTrue);
    expect(c.registo.any((e) => e.texto == t.regPortasTrancar), isTrue);
    await fechar(tester, c, sim);
  });

  test('simulado: trancar as portas é como trancar o carro; destrancar só com ligação', () {
    fakeAsync((a) {
      final s = PainelSimulado(random: Random(1), probFalha: 0);
      final ligacoes = <Ligacao>[];
      final carros = <DadosCarro>[];
      s.ligacao.listen(ligacoes.add);
      s.carro.listen(carros.add);
      bool? ok;
      s.destrancarPortas().then((v) => ok = v);
      a.flushMicrotasks();
      expect(ok, isFalse); // sem ligação
      s.ligar(PainelSimulado.id);
      a.elapse(const Duration(seconds: 2));
      expect(s.temPortas, isTrue);
      // Como no firmware: sem o bit 5 das automações, a escrita resulta mas o carro não tranca.
      s.trancarPortas().then((v) => ok = v);
      a.flushMicrotasks();
      expect(ok, isTrue);
      expect(s.portasTrancadas, isFalse);
      expect(ligacoes.last, Ligacao.ligado);
      s.guardarAutomacoes(const Automacoes(fechoApp: true));
      a.elapse(const Duration(milliseconds: 100));
      s.trancarPortas().then((v) => ok = v);
      a.flushMicrotasks();
      expect(ok, isTrue);
      expect(s.portasTrancadas, isTrue);
      expect(s.trancado, isTrue);
      expect(carros.last.trancado, isTrue); // o "carro" diz trancado antes de a ligação cair
      expect(ligacoes.last, Ligacao.perdida);
      s.destrancarPortas().then((v) => ok = v);
      a.flushMicrotasks();
      expect(ok, isFalse);
      expect(s.portasTrancadas, isTrue);
      s.destrancar(); // a chave
      expect(s.portasTrancadas, isFalse);
      s.fechar();
    });
  });

  test('BLE: trancar = [0, 3], destrancar = [0, 4]; sem ligação não escreve', () async {
    expect(PainelBle.comandoPortas(trancar: true), [0, 3]);
    expect(PainelBle.comandoPortas(trancar: false), [0, 4]);
    final b = PainelBle();
    expect(b.temPortas, isFalse);
    expect(await b.trancarPortas(), isFalse);
    expect(await b.destrancarPortas(), isFalse);
  });

  test('a versão do "Sobre" é a do pubspec', () {
    final linha = File('pubspec.yaml').readAsLinesSync().firstWhere((l) => l.startsWith('version:'));
    expect(linha.split(':').last.trim().split('+').first, versaoApp);
  });
}
