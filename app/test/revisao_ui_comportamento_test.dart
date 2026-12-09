// Revisão da UI: comportamentos (folhas, ondas da procura, teclado).
import 'dart:io';
import 'dart:math';

import 'package:climatronic/controlo/controlador.dart';
import 'package:climatronic/controlo/favoritos.dart';
import 'package:climatronic/l10n/textos.dart';
import 'package:climatronic/main.dart';
import 'package:climatronic/painel/modelo.dart';
import 'package:climatronic/painel/simulado.dart';
import 'package:climatronic/ui/animacao/ambiente.dart';
import 'package:climatronic/ui/animacao/ventoinha.dart';
import 'package:climatronic/ui/ecra_clima.dart';
import 'package:climatronic/ui/ecra_ligar.dart';
import 'package:climatronic/ui/folha_banco.dart';
import 'package:climatronic/ui/tema.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

Future<void> carregarFontes() async {
  Future<ByteData> ler(String p) async => ByteData.sublistView(await File(p).readAsBytes());
  await (FontLoader('Archivo')..addFont(ler('assets/fonts/Archivo.ttf'))).load();
  await (FontLoader('GolosText')..addFont(ler('assets/fonts/GolosText.ttf'))).load();
}

final t = lookupAppLocalizations(const Locale('pt'));

Widget _app(Controlador c, PainelSimulado sim) => MaterialApp(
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
    );

Future<void> _passar(WidgetTester tester) async {
  for (var i = 0; i < 6; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

/// Uma procura de Bluetooth como a verdadeira: demora 10 s e não encontra nada.
class ProcuraLenta extends PainelSimulado {
  ProcuraLenta() : super(random: Random(1), probFalha: 0);

  @override
  Future<List<Dispositivo>> procurar({void Function(List<Dispositivo>)? aoEncontrar}) async {
    await Future<void>.delayed(const Duration(seconds: 10));
    return const [];
  }
}

/// O carro está longe: a procura vê-o com sinal fraco (-90 dBm).
class SinalFraco extends PainelSimulado {
  SinalFraco() : super(random: Random(1), probFalha: 0);

  @override
  Future<List<Dispositivo>> procurar({void Function(List<Dispositivo>)? aoEncontrar}) async {
    await Future<void>.delayed(const Duration(milliseconds: 500));
    final r = [const Dispositivo(PainelSimulado.id, 'Climatronic A4', -90)];
    aoEncontrar?.call(r);
    return r;
  }
}

void main() {
  setUpAll(carregarFontes);

  testWidgets('ondas da procura: "Procurar outra vez" logo a seguir ao fim de uma procura deixa as ondas paradas',
      (tester) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final sim = ProcuraLenta();
    final c = Controlador(link: sim, arquivo: ArquivoMemoria());
    await tester.pumpWidget(_app(c, sim));
    c.procurar();
    await tester.pump(const Duration(seconds: 3));
    expect(tester.binding.transientCallbackCount, greaterThan(0), reason: 'a procurar: as ondas andam');
    await tester.pump(const Duration(seconds: 8)); // a procura acaba (não encontrou nada)
    expect(c.ligacao, EstadoLigacao.semCarro);
    // A onda que ia a meio ainda está a acabar; a pessoa carrega logo em "Procurar outra vez".
    await tester.pump(const Duration(milliseconds: 100));
    await tester.tap(find.text(t.ligarProcurarOutraVez));
    await tester.pump();
    expect(c.ligacao, EstadoLigacao.aProcurar);
    // Ainda a procurar (faltam ~7 s), mas as ondas pararam.
    await tester.pump(const Duration(seconds: 3));
    expect(c.ligacao, EstadoLigacao.aProcurar);
    expect(tester.binding.transientCallbackCount, greaterThan(0), reason: 'continua a procurar: as ondas deviam andar');
    await tester.pump(const Duration(seconds: 10));
    await tester.pumpWidget(const SizedBox());
    c.dispose();
    sim.fechar();
    await tester.pump(const Duration(minutes: 11));
  });

  testWidgets('folha do banco aberta quando a ligação cai: fecha-se em vez de engolir os toques',
      (tester) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final sim = PainelSimulado(random: Random(1), probFalha: 0);
    final c = Controlador(link: sim, arquivo: ArquivoMemoria());
    c.procurar();
    await tester.pump(const Duration(seconds: 2));
    c.ligar(c.dispositivos.first);
    await tester.pump(const Duration(seconds: 2));
    await tester.pumpWidget(_app(c, sim));
    await _passar(tester);
    expect(c.painel!.temBancos, isTrue);
    mostrarFolhaBanco(tester.element(find.byType(Casa)), c, Lado.esq);
    await _passar(tester);
    expect(find.text(t.bancoTitulo('esq')), findsOneWidget);
    sim.trancar(); // o carro fica fora de alcance
    await tester.pump(const Duration(seconds: 2));
    await _passar(tester);
    expect(c.ligado, isFalse);
    // A folha fecha-se (como a cabine, que sem ligação deixa de aceitar toques no banco).
    expect(find.text(t.bancoTitulo('esq')), findsNothing,
        reason: 'sem ligação a folha devia fechar-se, em vez de engolir os toques nos níveis');
    expect(find.byType(Casa), findsOneWidget);
    await tester.pumpWidget(const SizedBox());
    c.dispose();
    sim.fechar();
    await tester.pump(const Duration(minutes: 11));
  });

  testWidgets('sinal: com o carro conhecido (a app liga sozinha, sem leitura de rssi) não inventa "Sinal bom"', (tester) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final sim = SinalFraco();
    final arq = ArquivoMemoria();
    await arq.escrever('ultimo_dispositivo', PainelSimulado.id);
    final c = Controlador(link: sim, arquivo: arq);
    await tester.pumpWidget(_app(c, sim));
    c.iniciar();
    await tester.pump(const Duration(seconds: 4));
    await _passar(tester);
    expect(c.ligado, isTrue);
    // O controlador não guarda o rssi da procura de religação: sem leitura, não há barras.
    // (Quando o guardar, as barras voltam com o valor visto: -90 dBm, 1 barra.)
    final sinais = find.byType(Sinal);
    if (sinais.evaluate().isNotEmpty) expect(tester.widget<Sinal>(sinais).rssi, -90);
    expect(find.bySemanticsLabel(t.sinal('bom')), findsNothing);
    await tester.pumpWidget(const SizedBox());
    c.dispose();
    sim.fechar();
    await tester.pump(const Duration(minutes: 11));
  });

  testWidgets('sinal: ligado à mão depois de uma procura, mostra as barras do rssi visto', (tester) async {
    tester.view.physicalSize = const Size(412, 915);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    final sim = SinalFraco();
    final c = Controlador(link: sim, arquivo: ArquivoMemoria());
    await tester.pumpWidget(_app(c, sim));
    c.procurar();
    await tester.pump(const Duration(seconds: 1));
    c.ligar(c.dispositivos.first);
    await tester.pump(const Duration(seconds: 2));
    await _passar(tester);
    expect(c.ligado, isTrue);
    expect(tester.widget<Sinal>(find.byType(Sinal)).rssi, -90);
    await tester.pumpWidget(const SizedBox());
    c.dispose();
    sim.fechar();
    await tester.pump(const Duration(minutes: 11));
  });

  Future<(Controlador, PainelSimulado)> ligarCom(WidgetTester tester, {bool semAnimacoes = false}) async {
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
        return MediaQuery(data: MediaQuery.of(context).copyWith(disableAnimations: semAnimacoes), child: child!);
      },
      home: ListenableBuilder(
        listenable: c,
        builder: (_, _) => c.painel == null ? EcraLigar(c: c) : Casa(c: c, sim: sim),
      ),
    ));
    await _passar(tester);
    return (c, sim);
  }

  testWidgets('separadores escondidos: as animações do clima param no "Mais" e voltam no "Clima"', (tester) async {
    final (c, sim) = await ligarCom(tester);
    if (!c.painel!.ligado) c.ligarClima();
    await tester.pump(const Duration(seconds: 3));
    c.mudar(Campo.esq, 6);
    for (var i = 0; i < 40; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    final noClima = tester.binding.transientCallbackCount;
    await tester.tap(find.text(t.navMais));
    for (var i = 0; i < 15; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    final noMais = tester.binding.transientCallbackCount;
    final amb = tester.element(find.byType(AmbienteMetade, skipOffstage: false).first);
    final vent = tester.element(find.byType(Ventoinha, skipOffstage: false).first);
    await tester.pump(const Duration(seconds: 3));
    // ignore: avoid_print
    print('no Mais: TickerMode(ambiente)=${TickerMode.valuesOf(amb).enabled} TickerMode(ventoinha)=${TickerMode.valuesOf(vent).enabled} '
        'frames +3 s=${tester.binding.transientCallbackCount} ventilação=${c.painel!.ventilacao} ligado=${c.painel!.ligado}');
    await tester.tap(find.text(t.navClima));
    for (var i = 0; i < 5; i++) {
      await tester.pump(const Duration(milliseconds: 100));
    }
    final deVolta = tester.binding.transientCallbackCount;
    // ignore: avoid_print
    print('frames pedidos: clima=$noClima mais=$noMais de volta=$deVolta');
    expect(noClima, greaterThan(0));
    expect(noMais, 0);
    expect(deVolta, greaterThan(0));
    await tester.pumpWidget(const SizedBox());
    c.dispose();
    sim.fechar();
    await tester.pump(const Duration(minutes: 11));
  });

  testWidgets('reduzir movimento: o contínuo pára (a caminho, LED), mas ligar uma automação rebenta o AnimatedSize de duração zero', (tester) async {
    final (c, sim) = await ligarCom(tester, semAnimacoes: true);
    final contagens = <String, int>{};
    c.mudar(Campo.esq, 3);
    await tester.pump(const Duration(milliseconds: 300));
    contagens['a caminho'] = tester.binding.transientCallbackCount;
    await tester.pump(const Duration(seconds: 8));
    c.tecla(Kd.recirc);
    await tester.pump(const Duration(milliseconds: 300));
    contagens['LED pedido'] = tester.binding.transientCallbackCount;
    await tester.pump(const Duration(seconds: 8));
    c.maxFrio();
    await tester.pump(const Duration(milliseconds: 300));
    contagens['atalho'] = tester.binding.transientCallbackCount;
    for (final (n, f) in [
      ('Linear', find.byType(LinearProgressIndicator)),
      ('Circular', find.byType(CircularProgressIndicator)),
      ('Ponto', find.byType(PontoACaminho)),
      ('SnackBar', find.byType(SnackBar)),
      ('AnimatedSize', find.byType(AnimatedSize)),
      ('AnimatedSwitcher', find.byType(AnimatedSwitcher)),
    ]) {
      // ignore: avoid_print
      print('  durante o atalho: $n=${f.evaluate().length}');
    }
    await tester.pump(const Duration(seconds: 2));
    // ignore: avoid_print
    print('  atalho +2 s: frames=${tester.binding.transientCallbackCount} progresso=${c.progresso?.feitos}/${c.progresso?.total} snack=${find.byType(SnackBar).evaluate().length}');
    for (var i = 0; i < 60 && c.progresso != null; i++) {
      await tester.pump(const Duration(seconds: 1));
    }
    await tester.tap(find.text(t.navAutomacoes));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.byType(Switch).first);
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.byType(Switch).first);
    await tester.pump(const Duration(milliseconds: 300));
    contagens['automação'] = tester.binding.transientCallbackCount;
    // ignore: avoid_print
    print('frames pedidos com reduzir movimento: $contagens');
    expect(contagens['a caminho'], 0);
    expect(contagens['LED pedido'], 0);
    // Falha com "A RenderAnimatedSize was mutated in its own performLayout" (ecra_automacoes.dart:166).
    await tester.pumpWidget(const SizedBox());
    c.dispose();
    sim.fechar();
    await tester.pump(const Duration(minutes: 11));
  });
}
