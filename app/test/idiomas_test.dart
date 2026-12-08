import 'dart:io';
import 'dart:math';

import 'package:climatronic/controlo/controlador.dart';
import 'package:climatronic/controlo/favoritos.dart';
import 'package:climatronic/l10n/textos.dart';
import 'package:climatronic/main.dart';
import 'package:climatronic/painel/modelo.dart';
import 'package:climatronic/painel/simulado.dart';
import 'package:climatronic/controlo/regras_ar.dart';
import 'package:climatronic/ui/ar/zona_ar.dart';
import 'package:climatronic/ui/ecra_aparencia.dart';
import 'package:climatronic/ui/ecra_automacoes.dart';
import 'package:climatronic/ui/ecra_clima.dart';
import 'package:climatronic/ui/ecra_favoritos.dart';
import 'package:climatronic/ui/folha_banco.dart';
import 'package:climatronic/ui/folha_simulador.dart';
import 'package:climatronic/ui/tema.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Fontes verdadeiras (a de teste mede tudo em quadrados): Archivo e, para o cirílico, a Roboto do Flutter.
Future<void> carregarFontes() async {
  Future<ByteData> ler(String p) async => ByteData.sublistView(await File(p).readAsBytes());
  await (FontLoader('Archivo')..addFont(ler('assets/fonts/Archivo.ttf'))).load();
  await (FontLoader('GolosText')..addFont(ler('assets/fonts/GolosText.ttf'))).load();
  final raiz = Platform.environment['FLUTTER_ROOT']!;
  final roboto = FontLoader('Roboto');
  for (final n in ['Regular', 'Medium', 'Bold']) {
    roboto.addFont(ler('$raiz/bin/cache/artifacts/material_fonts/Roboto-$n.ttf'));
  }
  await roboto.load();
}

class Montagem {
  Montagem(this.c, this.sim);
  final Controlador c;
  final PainelSimulado sim;

  void fechar() {
    c.dispose();
    sim.fechar();
  }
}

/// A app ligada ao carro simulado, num telemóvel de 412 × 915 dp, na língua pedida.
Future<Montagem> montar(WidgetTester tester, String lingua) async {
  tester.view.physicalSize = const Size(412, 915);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final sim = PainelSimulado(random: Random(1), probFalha: 0);
  final c = Controlador(link: sim, arquivo: ArquivoMemoria());
  c.procurar();
  await tester.pump(const Duration(seconds: 2));
  c.ligar(c.dispositivos.first);
  await tester.pump(const Duration(seconds: 2));
  expect(c.ligado, isTrue);
  await tester.pumpWidget(MaterialApp(
    theme: temaApp(),
    locale: Locale(lingua),
    localizationsDelegates: AppLocalizations.localizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    builder: (context, child) {
      c.textos = AppLocalizations.of(context);
      return child!;
    },
    home: ListenableBuilder(listenable: c, builder: (_, _) => Casa(c: c, sim: sim)),
  ));
  await tester.pump(const Duration(milliseconds: 300));
  return Montagem(c, sim);
}

/// Textos de uma linha cortados com "…" (não dão erro de overflow, mas ficam ilegíveis).
/// O resumo dos favoritos nos atalhos pode ser cortado (já o é em português).
List<String> cortados(WidgetTester tester, Montagem m) {
  final t = m.c.textos;
  final resumos = {for (final f in m.c.favoritos) t.resumo(f, Unidade.c)};
  return [
    for (final p in tester.allRenderObjects.whereType<RenderParagraph>())
      if (p.didExceedMaxLines && !resumos.contains(p.text.toPlainText())) p.text.toPlainText(),
  ];
}

void main() {
  setUpAll(carregarFontes);
  const limite = Timeout(Duration(seconds: 60));

  for (final lingua in ['pt', 'en', 'ru']) {
    group(lingua, () {
      testWidgets('ecrã do clima: lados diferentes, valor a caminho, progresso e avisos cabem', (tester) async {
        final m = await montar(tester, lingua);
        final t = lookupAppLocalizations(Locale(lingua));
        expect(find.text(t.atalhosFavoritos), findsOneWidget);
        expect(find.textContaining(t.igualar('')), findsNothing); // tem a temperatura no meio
        // Valor a caminho e progresso de um atalho.
        m.c.mudar(Campo.esq, 3);
        await tester.pump(const Duration(milliseconds: 100));
        expect(find.textContaining(t.painelEm('').trim()), findsWidgets);
        m.c.maxCalor();
        await tester.pump(const Duration(milliseconds: 100));
        expect(find.text(t.calorMaximo), findsWidgets);
        await tester.drag(find.byType(ListView).first, const Offset(0, -600));
        await tester.pump();
        expect(cortados(tester, m), isEmpty);
        // Arranque ao ligar o motor (depois de o atalho acabar: um toque cancela-o) e carro trancado.
        for (var i = 0; i < 40 && m.c.progresso != null; i++) {
          await tester.pump(const Duration(seconds: 1));
        }
        m.c.escolherArranque('manha-fria');
        await tester.pump(const Duration(milliseconds: 500));
        m.sim.desligarMotor();
        m.sim.ligarMotor();
        await tester.pump(const Duration(milliseconds: 1500));
        expect(m.c.painel!.arranque, isTrue);
        // Duas vezes: os avisos de cima cresceram fora do ecrã e a lista corrige a posição ao voltar a eles.
        for (var i = 0; i < 2; i++) {
          await tester.drag(find.byType(ListView).first, const Offset(0, 3000));
          await tester.pump();
        }
        expect(find.textContaining(t.exemploManhaFria), findsWidgets);
        m.sim.trancar();
        await tester.pump(const Duration(seconds: 2));
        expect(find.text(t.avisoTrancado), findsOneWidget);
        expect(cortados(tester, m), isEmpty);
        m.fechar();
        await tester.pump(const Duration(seconds: 10));
      }, timeout: limite);

      testWidgets('favoritos, quando ligas o motor e editor cabem', (tester) async {
        final m = await montar(tester, lingua);
        final t = lookupAppLocalizations(Locale(lingua));
        await tester.tap(find.text(t.navFavoritos));
        await tester.pump(const Duration(milliseconds: 300));
        expect(find.text(t.exemploDiaDeCalor), findsWidgets);
        await tester.drag(find.descendant(of: find.byType(EcraFavoritos), matching: find.byType(ListView)).first, const Offset(0, -900));
        await tester.pump();
        expect(find.text(t.motorTitulo), findsOneWidget);
        expect(cortados(tester, m), isEmpty);
        // Editor de um exemplo: o nome vem traduzido; guardar sem mexer mantém o nome original.
        final ctx = tester.element(find.byType(Casa));
        abrirEditorFavorito(ctx, m.c, m.c.favoritos[1]);
        await tester.pump(const Duration(milliseconds: 500));
        expect(find.text(t.editorEditar), findsOneWidget);
        expect(find.widgetWithText(TextField, t.exemploManhaFria), findsOneWidget);
        await tester.tap(find.text(t.editorGuardar));
        for (var i = 0; i < 5; i++) {
          await tester.pump(const Duration(milliseconds: 200));
        }
        expect(m.c.favoritos[1].nome, Favorito.exemplos[1].nome);
        m.fechar();
        await tester.pump(const Duration(seconds: 10));
      }, timeout: limite);

      testWidgets('separadores, Automações, Mais, Carro e Sobre cabem', (tester) async {
        final m = await montar(tester, lingua);
        final t = lookupAppLocalizations(Locale(lingua));
        Future<void> passar() async {
          for (var i = 0; i < 8; i++) {
            await tester.pump(const Duration(milliseconds: 100));
          }
        }

        // Os quatro rótulos cabem numa linha, cada um no seu quarto da largura.
        for (final r in [t.navClima, t.navFavoritos, t.navAutomacoes, t.navMais]) {
          final p = tester.renderObject<RenderParagraph>(find.text(r));
          expect(p.getMaxIntrinsicWidth(double.infinity), lessThanOrEqualTo(412 / 4 - 8), reason: r);
        }
        await tester.tap(find.text(t.navAutomacoes));
        await passar();
        expect(find.text(t.autoSeccaoAoLigar), findsOneWidget);
        await tester.drag(find.descendant(of: find.byType(EcraAutomacoes), matching: find.byType(ListView)), const Offset(0, -1500));
        await tester.pump();
        expect(cortados(tester, m), isEmpty);
        await tester.tap(find.text(t.navMais));
        await passar();
        expect(find.text(t.maisSobre), findsOneWidget);
        expect(cortados(tester, m), isEmpty);
        await tester.tap(find.text(t.maisCarro));
        await passar();
        expect(find.text(t.portasNota), findsOneWidget);
        expect(find.text(t.portasDesligado), findsOneWidget);
        expect(cortados(tester, m), isEmpty);
        await tester.tap(find.text(t.portasPermitir));       // desligado por omissão
        await passar();
        expect(cortados(tester, m), isEmpty);
        await tester.tap(find.text(t.portasDestrancar));
        await passar();
        expect(find.text(t.portasConfirmarDestrancar), findsOneWidget);
        expect(cortados(tester, m), isEmpty);
        await tester.tap(find.text(t.portasCancelar));
        await passar();
        await tester.tap(find.byIcon(Icons.arrow_back));
        await passar();
        await tester.tap(find.text(t.maisSobre));
        await passar();
        expect(find.text(t.sobreFontes), findsOneWidget);
        expect(cortados(tester, m), isEmpty);
        m.fechar();
        await tester.pump(const Duration(minutes: 11));
      }, timeout: limite);

      testWidgets('folhas do banco, do simulador e da língua cabem', (tester) async {
        final m = await montar(tester, lingua);
        final t = lookupAppLocalizations(Locale(lingua));
        final ctx = tester.element(find.byType(Casa));
        mostrarFolhaBanco(ctx, m.c, Lado.dir);
        await tester.pump(const Duration(milliseconds: 500));
        expect(find.text(t.bancoTitulo('dir')), findsOneWidget);
        expect(cortados(tester, m), isEmpty);
        Navigator.pop(tester.element(find.text(t.bancoTitulo('dir'))));
        await tester.pump(const Duration(milliseconds: 500));
        mostrarSimulador(ctx, m.c, m.sim);
        await tester.pump(const Duration(milliseconds: 500));
        expect(find.text(t.simTitulo), findsOneWidget);
        expect(cortados(tester, m), isEmpty);
        Navigator.pop(tester.element(find.text(t.simTitulo)));
        await tester.pump(const Duration(milliseconds: 500));
        mostrarIdioma(ctx, m.c);
        await tester.pump(const Duration(milliseconds: 500));
        expect(find.text('Русский'), findsOneWidget);
        m.fechar();
        await tester.pump(const Duration(seconds: 10));
      }, timeout: limite);

      testWidgets('Mais → Aparência cabe', (tester) async {
        final m = await montar(tester, lingua);
        final t = lookupAppLocalizations(Locale(lingua));
        Future<void> passar() async {
          for (var i = 0; i < 8; i++) {
            await tester.pump(const Duration(milliseconds: 100));
          }
        }

        await tester.tap(find.text(t.navMais));
        await passar();
        expect(cortados(tester, m), isEmpty);
        await tester.tap(find.text(t.aparenciaTitulo));
        await passar();
        expect(find.text(t.aparenciaSeccaoArNota), findsOneWidget);
        expect(cortados(tester, m), isEmpty);
        await tester.drag(find.descendant(of: find.byType(EcraAparencia), matching: find.byType(ListView)), const Offset(0, -3000));
        await tester.pump();
        expect(find.text(t.aparenciaModoArrumado), findsOneWidget);
        expect(cortados(tester, m), isEmpty);
        m.fechar();
        await tester.pump(const Duration(seconds: 10));
      }, timeout: limite);

      for (final modo in ModoAr.values) {
        testWidgets('"Para onde vai o ar" (${modo.name}) cabe: cara + pés, AUTO e a desembaciar', (tester) async {
          final m = await montar(tester, lingua);
          await m.c.mudarModoAr(modo);
          Future<void> verificar(String estado) async {
            await tester.pump(const Duration(seconds: 2));
            await tester.ensureVisible(find.byType(ZonaAr));
            await tester.pump(const Duration(milliseconds: 300));
            expect(find.descendant(of: find.byType(ZonaAr), matching: find.byType(DistribuicaoAr)), findsOneWidget);
            expect(cortados(tester, m), isEmpty, reason: estado);
          }

          m.c.tocarSaida(SaidaAr.cara);
          await tester.pump(const Duration(seconds: 2));
          m.c.tocarSaida(SaidaAr.pes);
          await verificar('cara + pés');
          expect(m.c.estadoSaida(SaidaAr.cara), EstadoSaida.aberta);
          expect(m.c.estadoSaida(SaidaAr.pes), EstadoSaida.aberta);
          m.c.tecla(Kd.autoEsq);
          await verificar('AUTO');
          expect(m.c.emAuto, isTrue);
          m.c.tecla(Kd.desembFrente);
          await verificar('a desembaciar');
          expect(m.c.aDesembaciar, isTrue);
          m.fechar();
          await tester.pump(const Duration(seconds: 10));
        }, timeout: limite);
      }
    });
  }

  group('a app inteira', () {
    Future<SharedPreferences> abrir(WidgetTester tester, Locale doTelemovel) async {
      tester.view.physicalSize = const Size(412, 915);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      tester.platformDispatcher.localesTestValue = [doTelemovel];
      addTearDown(tester.platformDispatcher.clearLocalesTestValue);
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      await tester.pumpWidget(App(prefs: prefs));
      await tester.pump(const Duration(seconds: 3));
      return prefs;
    }

    /// Meio segundo, em passos (as folhas animam-se em vários frames).
    Future<void> passar(WidgetTester tester) async {
      for (var i = 0; i < 5; i++) {
        await tester.pump(const Duration(milliseconds: 100));
      }
    }

    Future<void> fechar(WidgetTester tester) async {
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 15));
    }

    final pt = lookupAppLocalizations(const Locale('pt'));
    final en = lookupAppLocalizations(const Locale('en'));
    final ru = lookupAppLocalizations(const Locale('ru'));

    testWidgets('telemóvel em alemão: inglês', (tester) async {
      await abrir(tester, const Locale('de', 'DE'));
      expect(find.text(en.ligarIntro), findsOneWidget);
      await fechar(tester);
    });

    testWidgets('telemóvel em russo; "Idioma" muda a língua e grava-a', (tester) async {
      final prefs = await abrir(tester, const Locale('ru', 'RU'));
      expect(find.text(ru.ligarIntro), findsOneWidget);
      // "Idioma" no canto do ecrã de ligação → Português.
      await tester.tap(find.text(ru.menuIdioma));
      await passar(tester);
      await tester.tap(find.text('Português'));
      await passar(tester);
      expect(find.text(pt.ligarIntro), findsOneWidget);
      expect(prefs.getString('idioma'), 'pt');
      // Liga ao simulado: o registo (em "Mais") sai em português.
      await tester.tap(find.text(pt.carroSimulado));
      await tester.pump(const Duration(seconds: 3));
      expect(find.text(pt.navClima), findsOneWidget);
      await tester.tap(find.text(pt.navMais));
      await passar(tester);
      await tester.tap(find.text(pt.registoTitulo));
      await passar(tester);
      expect(find.textContaining(pt.regLigadoAoCarro), findsOneWidget);
      await tester.tap(find.byIcon(Icons.arrow_back));
      await passar(tester);
      await passar(tester);
      // "Mais" → Idioma → Automático: volta ao russo e apaga a escolha.
      await tester.tap(find.text(pt.menuIdioma));
      await passar(tester);
      await tester.tap(find.text(pt.idiomaAutomatico).last);
      await passar(tester);
      expect(find.text(ru.navClima), findsOneWidget);
      expect(prefs.getString('idioma'), isNull);
      await fechar(tester);
    });
  });

  test('o registo e os avisos saem na língua dos textos', () async {
    final sim = PainelSimulado(random: Random(1), probFalha: 0);
    final c = Controlador(link: sim, arquivo: ArquivoMemoria())..textos = lookupAppLocalizations(const Locale('ru'));
    await c.procurar();
    await c.ligar(c.dispositivos.first);
    await Future<void>.delayed(const Duration(milliseconds: 1200));
    expect(c.registo.first.texto, 'Подключено к машине');
    expect(c.nomeArranque, isNull);
    await c.escolherArranque('dia-de-calor');
    expect(c.nomeArranque, 'Жаркий день');
    c.dispose();
    sim.fechar();
  });

  test('a língua do telemóvel: pt, en e ru; qualquer outra cai em inglês', () {
    expect(resolverIdioma(const [Locale('pt', 'PT')]), const Locale('pt'));
    expect(resolverIdioma(const [Locale('ru', 'RU')]), const Locale('ru'));
    expect(resolverIdioma(const [Locale('de'), Locale('ru')]), const Locale('ru'));
    expect(resolverIdioma(const [Locale('fr')]), const Locale('en'));
    final ru = lookupAppLocalizations(const Locale('ru'));
    final en = lookupAppLocalizations(const Locale('en'));
    expect(ru.temp(15, Unidade.c), '23,0');
    expect(en.temp(15, Unidade.c), '23.0');
    expect(ru.progressoToques(1, 21), '1 из 21 нажатия');
    expect(ru.progressoToques(1, 5), '1 из 5 нажатий');
  });
}
