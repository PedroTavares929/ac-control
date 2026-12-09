// Revisão da UI: varrimento de layout em russo/português com letra grande e ecrãs estreitos.
// Junta TODOS os erros de layout (overflow) e os textos cortados na vertical/horizontal, por ecrã.
import 'dart:io';
import 'dart:math';

import 'package:climatronic/controlo/automacoes.dart';
import 'package:climatronic/controlo/controlador.dart';
import 'package:climatronic/controlo/favoritos.dart';
import 'package:climatronic/l10n/textos.dart';
import 'package:climatronic/main.dart';
import 'package:climatronic/painel/modelo.dart';
import 'package:climatronic/painel/simulado.dart';
import 'package:climatronic/ui/ar/controlos_comuns.dart';
import 'package:climatronic/ui/ecra_automacoes.dart';
import 'package:climatronic/ui/ecra_clima.dart';
import 'package:climatronic/ui/ecra_favoritos.dart';
import 'package:climatronic/ui/ecra_ligar.dart';
import 'package:climatronic/ui/ecra_mais.dart';
import 'package:climatronic/ui/ecra_aparencia.dart';
import 'package:climatronic/ui/ecra_estatisticas.dart';
import 'package:climatronic/ui/ecra_registo.dart';
import 'package:climatronic/ui/simulador_carro.dart';
import 'package:climatronic/ui/folha_banco.dart';
import 'package:climatronic/ui/folha_simulador.dart';
import 'package:climatronic/ui/tema.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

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

/// A escala de letra não linear do Android 14+ (FontScaleConverterFactory), como o Flutter a aplica no Pixel.
class EscalaAndroid extends TextScaler {
  const EscalaAndroid(this.fator);
  final double fator;

  static const _de = [8.0, 10, 12, 14, 18, 20, 24, 30, 100];
  static final _tabelas = <double, List<double>>{
    1.3: [10.4, 13.0, 15.6, 18.8, 21.6, 23.6, 26.4, 30.0, 100.0],
    1.5: [12.0, 15.0, 18.0, 22.0, 24.0, 26.0, 28.0, 30.0, 100.0],
    2.0: [16.0, 20.0, 24.0, 26.0, 30.0, 34.0, 36.0, 38.0, 100.0],
  };

  @override
  double scale(double fontSize) {
    final para = _tabelas[fator]!;
    if (fontSize <= _de.first) return fontSize * para.first / _de.first;
    for (var i = 1; i < _de.length; i++) {
      if (fontSize <= _de[i]) {
        final u = (fontSize - _de[i - 1]) / (_de[i] - _de[i - 1]);
        return para[i - 1] + u * (para[i] - para[i - 1]);
      }
    }
    return fontSize;
  }

  @override
  double get textScaleFactor => fator;

  @override
  bool operator ==(Object other) => other is EscalaAndroid && other.fator == fator;
  @override
  int get hashCode => fator.hashCode;
  @override
  String toString() => 'Android(${fator}x)';
}

class Problemas {
  final overflows = <String>{};
  final cortados = <String>{};
}

/// Onde no código da app (lib/) foi criado o widget culpado, tirado do texto do erro.
String _local(String s) {
  final m = RegExp(r'(lib/[\w/]+\.dart:\d+:\d+)').allMatches(s).map((m) => m.group(1)).toSet();
  return m.join(' | ');
}

/// Textos visíveis com altura menor do que a que precisam (cortados) ou palavras partidas a meio.
void _verTextos(WidgetTester tester, Problemas p, String onde) {
  for (final r in tester.allRenderObjects.whereType<RenderParagraph>()) {
    if (!r.attached || !r.hasSize || r.size.width <= 0) continue;
    final texto = r.text.toPlainText();
    if (texto.trim().isEmpty) continue;
    final precisa = r.getMaxIntrinsicHeight(r.size.width);
    final palavra = r.getMinIntrinsicWidth(double.infinity);
    if (r.maxLines == null && precisa > r.size.height + 1) {
      p.cortados.add('[$onde] altura ${r.size.height.toStringAsFixed(0)} < ${precisa.toStringAsFixed(0)}: "$texto"');
    }
    if (r.maxLines == null && r.softWrap && palavra > r.size.width + 1) {
      p.cortados.add('[$onde] palavra partida (${palavra.toStringAsFixed(0)} > ${r.size.width.toStringAsFixed(0)}): "$texto"');
    }
  }
}

Future<void> _passar(WidgetTester tester) async {
  for (var i = 0; i < 6; i++) {
    await tester.pump(const Duration(milliseconds: 100));
  }
}

void main() {
  setUpAll(carregarFontes);

  final casos = <(String, Size, TextScaler)>[
    ('ru', const Size(448, 998), const EscalaAndroid(1.3)),
    ('ru', const Size(448, 998), const EscalaAndroid(2.0)),
    ('ru', const Size(360, 780), TextScaler.noScaling),
    ('ru', const Size(360, 780), const EscalaAndroid(1.3)),
    ('ru', const Size(360, 780), const EscalaAndroid(2.0)),
    ('pt', const Size(448, 998), const EscalaAndroid(2.0)),
    ('pt', const Size(360, 780), const EscalaAndroid(1.3)),
  ];

  for (final (lingua, tamanho, escala) in casos) {
    testWidgets('varrimento $lingua ${tamanho.width.toInt()} $escala', (tester) async {
      tester.view.physicalSize = tamanho;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final p = Problemas();
      var onde = 'início';
      final antes = FlutterError.onError;
      FlutterError.onError = (d) {
        final s = d.toString();
        final primeira = d.exceptionAsString().split('\n').first;
        p.overflows.add('[$onde] $primeira @ ${_local(s)}');
      };
      try {
        final sim = PainelSimulado(random: Random(1), probFalha: 0);
        final c = Controlador(link: sim, arquivo: ArquivoMemoria());
        c.procurar();
        await tester.pump(const Duration(seconds: 2));

        // 1) Ecrã de ligação.
        await tester.pumpWidget(MaterialApp(
          theme: temaApp(),
          locale: Locale(lingua),
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          builder: (context, child) {
            c.textos = AppLocalizations.of(context);
            return MediaQuery(data: MediaQuery.of(context).copyWith(textScaler: escala), child: child!);
          },
          home: ListenableBuilder(
            listenable: c,
            builder: (_, _) => c.painel == null ? EcraLigar(c: c) : Casa(c: c, sim: sim),
          ),
        ));
        onde = 'ligar';
        await _passar(tester);
        _verTextos(tester, p, onde);

        c.ligar(c.dispositivos.first);
        await tester.pump(const Duration(seconds: 2));
        await _passar(tester);
        expect(c.ligado, isTrue);

        // 2) Clima: lados diferentes, valor a caminho, progresso.
        onde = 'clima';
        c.mudar(Campo.esq, 3);
        c.maxCalor();
        await tester.pump(const Duration(milliseconds: 150));
        final lista = find.byType(ListView).first;
        for (var i = 0; i < 8; i++) {
          _verTextos(tester, p, onde);
          await tester.drag(lista, const Offset(0, -300));
          await tester.pump(const Duration(milliseconds: 100));
        }
        for (var i = 0; i < 40 && c.progresso != null; i++) {
          await tester.pump(const Duration(seconds: 1));
        }
        await tester.drag(lista, const Offset(0, 5000));
        await _passar(tester);

        // Para cada modo do ar.
        for (final m in ModoAr.values) {
          onde = 'clima/${m.name}';
          c.mudarModoAr(m);
          await _passar(tester);
          await tester.ensureVisible(find.byType(ControlosArComuns));
          await _passar(tester);
          _verTextos(tester, p, onde);
          await tester.drag(lista, const Offset(0, 5000));
          await _passar(tester);
        }

        // 3) Favoritos.
        onde = 'favoritos';
        await tester.tap(find.text(c.textos.navFavoritos));
        await _passar(tester);
        final lf = find.descendant(of: find.byType(EcraFavoritos), matching: find.byType(ListView)).first;
        for (var i = 0; i < 6; i++) {
          _verTextos(tester, p, onde);
          await tester.drag(lf, const Offset(0, -300));
          await tester.pump(const Duration(milliseconds: 100));
        }

        // 4) Automações (todas ligadas, para mostrar os valores).
        onde = 'automacoes';
        for (final a in Automacao.values) {
          c.auto.ligar(a, true);
          await tester.pump(const Duration(seconds: 1));
        }
        await tester.tap(find.text(c.textos.navAutomacoes));
        await _passar(tester);
        final la = find.descendant(of: find.byType(EcraAutomacoes), matching: find.byType(ListView)).first;
        for (var i = 0; i < 12; i++) {
          _verTextos(tester, p, onde);
          await tester.drag(la, const Offset(0, -250));
          await tester.pump(const Duration(milliseconds: 100));
        }

        // 5) Mais e os seus ecrãs.
        c.auto.inventarViagens(viagensInventadas(DateTime.now()));
        await tester.pump(const Duration(seconds: 1));
        onde = 'mais';
        await tester.tap(find.text(c.textos.navMais));
        await _passar(tester);
        _verTextos(tester, p, onde);
        final ctx = tester.element(find.byType(EcraMais));
        for (final (nome, ecra) in [
          ('carro', EcraCarro(c: c, simulado: true)),
          ('sobre', const EcraSobre()),
          ('aparencia', EcraAparencia(c: c)),
          ('registo', Scaffold(body: SafeArea(child: EcraRegisto(c: c)))),
          ('estatisticas', EcraEstatisticas(c: c)),
        ]) {
          onde = 'mais/$nome';
          Navigator.of(ctx).push(MaterialPageRoute<void>(builder: (_) => ecra));
          await _passar(tester);
          _verTextos(tester, p, onde);
          await tester.drag(find.byType(Scrollable).last, const Offset(0, -600));
          await _passar(tester);
          _verTextos(tester, p, onde);
          Navigator.of(ctx).pop();
          await _passar(tester);
        }

        // 6) Folhas.
        final ctxCasa = tester.element(find.byType(Casa));
        onde = 'folha banco';
        if (c.painel!.temBancos) {
          c.banco(Lado.esq, 3);
          await _passar(tester);
          c.temporizador(Lado.esq, 10);
          mostrarFolhaBanco(ctxCasa, c, Lado.esq);
          await _passar(tester);
          _verTextos(tester, p, onde);
          Navigator.of(ctxCasa).pop();
          await _passar(tester);
          // E a faixa do banco na cabine, com o temporizador a contar.
          onde = 'clima/banco com temporizador';
          await tester.tap(find.text(c.textos.navClima));
          await _passar(tester);
          _verTextos(tester, p, onde);
        }
        onde = 'folha simulador';
        mostrarSimulador(ctxCasa, c, sim);
        await _passar(tester);
        _verTextos(tester, p, onde);
        Navigator.of(ctxCasa).pop();
        await _passar(tester);
        onde = 'folha idioma';
        mostrarIdioma(ctxCasa, c);
        await _passar(tester);
        _verTextos(tester, p, onde);
        Navigator.of(ctxCasa).pop();
        await _passar(tester);
        onde = 'editor';
        abrirEditorFavorito(ctxCasa, c, c.favoritos[1]);
        await _passar(tester);
        _verTextos(tester, p, onde);
        Navigator.of(ctxCasa).pop();
        await _passar(tester);

        // 7) Sem ligação (trancado).
        onde = 'clima trancado';
        sim.trancar();
        await tester.pump(const Duration(seconds: 2));
        await _passar(tester);
        _verTextos(tester, p, onde);

        await tester.pumpWidget(const SizedBox());
        c.dispose();
        sim.fechar();
        await tester.pump(const Duration(minutes: 11));
      } finally {
        FlutterError.onError = antes;
      }
      // ignore: avoid_print
      print('==== $lingua ${tamanho.width.toInt()} $escala: ${p.overflows.length} overflows, ${p.cortados.length} cortados');
      for (final o in p.overflows) {
        // ignore: avoid_print
        print('  OVERFLOW $o');
      }
      final unicos = <String, String>{};
      for (final o in p.cortados) {
        final k = o.substring(o.indexOf(']') + 2);
        unicos.putIfAbsent(k, () => o);
      }
      for (final o in unicos.values) {
        // ignore: avoid_print
        print('  CORTADO $o');
      }
      expect(p.overflows, isEmpty);
    }, timeout: const Timeout(Duration(minutes: 3)));
  }
}

