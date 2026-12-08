import 'package:climatronic/controlo/controlador.dart';
import 'package:climatronic/controlo/favoritos.dart';
import 'package:climatronic/controlo/regras_ar.dart';
import 'package:climatronic/l10n/textos.dart';
import 'package:climatronic/main.dart';
import 'package:climatronic/painel/modelo.dart';
import 'package:climatronic/painel/simulado.dart';
import 'package:climatronic/ui/ar/controlos_comuns.dart';
import 'package:climatronic/ui/ar/modo_arrumado.dart';
import 'package:climatronic/ui/ar/modo_corte.dart';
import 'package:climatronic/ui/ar/zona_ar.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'apoio_ar.dart';
import 'idiomas_test.dart' show carregarFontes;

void main() {
  setUpAll(carregarFontes);
  final t = lookupAppLocalizations(const Locale('pt'));

  group('o modo', () {
    test('por omissão é o corte; um nome desconhecido também', () {
      expect(ModoAr.ler(null), ModoAr.corte);
      expect(ModoAr.ler('cubismo'), ModoAr.corte);
      expect(ModoAr.ler('arrumado'), ModoAr.arrumado);
      expect(ModoAr.values.length, 4);
    });

    test('fica guardado em modo_ar e é lido ao abrir', () async {
      final arquivo = ArquivoMemoria();
      final sim = PainelSimulado();
      final c = Controlador(link: sim, arquivo: arquivo);
      expect(c.modoAr.value, ModoAr.corte);
      await c.mudarModoAr(ModoAr.correntes);
      expect(arquivo.ler('modo_ar'), 'correntes');
      c.dispose();
      final c2 = Controlador(link: sim, arquivo: arquivo);
      expect(c2.modoAr.value, ModoAr.correntes);
      c2.dispose();
      sim.fechar();
    });

    testWidgets('a app abre no modo guardado', (tester) async {
      tester.view.physicalSize = const Size(412, 915);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      SharedPreferences.setMockInitialValues({'modo_ar': 'arrumado', 'idioma': 'pt'});
      final prefs = await SharedPreferences.getInstance();
      await tester.pumpWidget(App(prefs: prefs));
      await tester.pump(const Duration(seconds: 3));
      await tester.tap(find.text(t.carroSimulado));
      await tester.pump(const Duration(seconds: 3));
      expect(find.byType(DistribuicaoArrumado), findsOneWidget);
      expect(find.byType(DistribuicaoCorte), findsNothing);
      await tester.pumpWidget(const SizedBox());
      await tester.pump(const Duration(seconds: 15));
    });

    testWidgets('mudar o modo muda logo a zona; a parte de baixo fica', (tester) async {
      final (c, sim) = await ligarAr(tester);
      await mostrarAr(tester, c, () => ZonaAr(c: c));
      expect(find.byType(DistribuicaoCorte), findsOneWidget);
      expect(find.byType(ControlosArComuns), findsOneWidget);
      await c.mudarModoAr(ModoAr.arrumado);
      await tester.pump();
      expect(find.byType(DistribuicaoArrumado), findsOneWidget);
      expect(find.byType(DistribuicaoCorte), findsNothing);
      expect(find.byType(ControlosArComuns), findsOneWidget);
      await fecharAr(tester, c, sim);
    });
  });

  group('as regras', () {
    testWidgets('em AUTO as três são do AUTO; tocar numa sai do AUTO e fica só essa', (tester) async {
      final (c, sim) = await ligarAr(tester);
      expect(c.emAuto, isTrue);
      expect([for (final s in SaidaAr.values) c.estadoSaida(s)], everyElement(EstadoSaida.auto));
      expect(c.tocarSaida(SaidaAr.cara), isTrue);
      expect(sim.teclas, [Kd.face]);
      await tester.pump(const Duration(seconds: 2));
      expect(c.emAuto, isFalse);
      expect([for (final s in SaidaAr.values) c.estadoSaida(s)], [EstadoSaida.fechada, EstadoSaida.aberta, EstadoSaida.fechada]);
      await fecharAr(tester, c, sim);
    });

    testWidgets('a última saída acesa não se apaga e não manda tecla', (tester) async {
      final (c, sim) = await ligarAr(tester);
      c.tocarSaida(SaidaAr.cara);
      await tester.pump(const Duration(seconds: 2));
      sim.teclas.clear();
      expect(c.eUltimaSaida(SaidaAr.cara), isTrue);
      expect(c.tocarSaida(SaidaAr.cara), isFalse);
      expect(sim.teclas, isEmpty);
      // Com duas acesas, já se apaga uma.
      c.tocarSaida(SaidaAr.pes);
      await tester.pump(const Duration(seconds: 2));
      expect(c.tocarSaida(SaidaAr.cara), isTrue);
      await tester.pump(const Duration(seconds: 2));
      expect(sim.teclas, [Kd.pes, Kd.face]);
      expect(c.estadoSaida(SaidaAr.cara), EstadoSaida.fechada);
      expect(c.estadoSaida(SaidaAr.pes), EstadoSaida.aberta);
      await fecharAr(tester, c, sim);
    });

    testWidgets('a desembaciar: o vidro aberto, o resto fechado', (tester) async {
      final (c, sim) = await ligarAr(tester);
      c.alternarDesembFrente();
      await tester.pump(const Duration(seconds: 2));
      expect(sim.teclas, [Kd.desembFrente]);
      expect([for (final s in SaidaAr.values) c.estadoSaida(s)], [EstadoSaida.aberta, EstadoSaida.fechada, EstadoSaida.fechada]);
      await fecharAr(tester, c, sim);
    });

    testWidgets('ao toque, a entrada de ar e as saídas mudam logo, sem esperar pelo painel', (tester) async {
      final (c, sim) = await ligarAr(tester);
      c.mudarEntradaAr(EntradaAr.recircular);
      await tester.pump(const Duration(seconds: 2));
      c.mudarEntradaAr(EntradaAr.auto);
      await tester.pump();
      expect(c.entradaAr, EntradaAr.auto);
      // A desembaciar, tocar na cara mostra logo só a cara.
      c.alternarDesembFrente();
      await tester.pump(const Duration(seconds: 2));
      expect(c.aDesembaciar, isTrue);
      c.tocarSaida(SaidaAr.cara);
      await tester.pump();
      expect([for (final s in SaidaAr.values) c.estadoSaida(s)], [EstadoSaida.fechada, EstadoSaida.aberta, EstadoSaida.fechada]);
      await tester.pump(const Duration(seconds: 3));
      expect(sim.teclas, [Kd.recirc, Kd.recircAuto, Kd.desembFrente, Kd.face]);
      expect(c.aDesembaciar, isFalse);
      expect(c.entradaAr, EntradaAr.auto);
      await fecharAr(tester, c, sim);
    });

    test('a entrada de ar: uma tecla por mudança', () {
      final c = Controlador(link: PainelSimulado(), arquivo: ArquivoMemoria());
      expect(c.teclasEntradaAr(EntradaAr.fora, EntradaAr.auto), [Kd.recircAuto]);
      expect(c.teclasEntradaAr(EntradaAr.auto, EntradaAr.fora), [Kd.recircAuto]);
      expect(c.teclasEntradaAr(EntradaAr.fora, EntradaAr.recircular), [Kd.recirc]);
      expect(c.teclasEntradaAr(EntradaAr.recircular, EntradaAr.fora), [Kd.recirc]);
      expect(c.teclasEntradaAr(EntradaAr.auto, EntradaAr.recircular), [Kd.recirc]);
      expect(c.teclasEntradaAr(EntradaAr.recircular, EntradaAr.auto), [Kd.recircAuto]);
      for (final e in EntradaAr.values) {
        expect(c.teclasEntradaAr(e, e), isEmpty);
      }
      c.dispose();
    });

    testWidgets('os controlos de baixo mandam as teclas certas', (tester) async {
      final (c, sim) = await ligarAr(tester);
      await mostrarAr(tester, c, () => ControlosArComuns(c: c));
      expect(c.entradaAr, EntradaAr.fora);
      await tester.tap(find.text(t.arEntradaRecircular));
      await tester.pump(const Duration(seconds: 2));
      expect(c.entradaAr, EntradaAr.recircular);
      await tester.tap(find.text(t.arEntradaAuto));
      await tester.pump(const Duration(seconds: 2));
      expect(c.entradaAr, EntradaAr.auto);
      await tester.tap(find.text(t.arEntradaFora));
      await tester.pump(const Duration(seconds: 2));
      expect(c.entradaAr, EntradaAr.fora);
      expect(sim.teclas, [Kd.recirc, Kd.recircAuto, Kd.recircAuto]);
      sim.teclas.clear();
      expect(c.acLigado, isTrue);
      expect(find.text(t.arACLigado), findsOneWidget);
      await tester.tap(find.text(t.arAC));
      await tester.pump(const Duration(seconds: 2));
      expect(c.acLigado, isFalse);
      expect(find.text(t.arACDesligado), findsOneWidget);
      await tester.tap(find.text(t.arDesembFrente));
      await tester.pump(const Duration(seconds: 2));
      await tester.tap(find.text(t.arDesembTras));
      await tester.pump(const Duration(seconds: 2));
      expect(sim.teclas, [Kd.econ, Kd.desembFrente, Kd.desembTras]);
      await fecharAr(tester, c, sim);
    });
  });
}
