import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'controlo/controlador.dart';
import 'controlo/favoritos.dart';
import 'l10n/textos.dart';
import 'painel/ble.dart';
import 'painel/misto.dart';
import 'painel/simulado.dart';
import 'ui/animacao/entrada_cabine.dart';
import 'ui/ecra_automacoes.dart';
import 'ui/ecra_clima.dart';
import 'ui/ecra_favoritos.dart';
import 'ui/ecra_ligar.dart';
import 'ui/ecra_mais.dart';
import 'ui/tema.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  runApp(App(prefs: prefs));
}

class ArquivoPrefs implements Arquivo {
  ArquivoPrefs(this.p);
  final SharedPreferences p;

  @override
  String? ler(String chave) => p.getString(chave);

  @override
  Future<void> escrever(String chave, String? valor) async {
    if (valor == null) {
      await p.remove(chave);
    } else {
      await p.setString(chave, valor);
    }
  }
}

/// Uma só lista de carros: o simulado aparece logo e os ESP32 verdadeiros quando a procura os encontra.
class App extends StatefulWidget {
  const App({super.key, required this.prefs});

  final SharedPreferences prefs;

  @override
  State<App> createState() => _AppState();
}

class _AppState extends State<App> {
  late final PainelMisto _link = PainelMisto(simulado: PainelSimulado(), real: PainelBle());
  late final Controlador _c = Controlador(link: _link, arquivo: ArquivoPrefs(widget.prefs));

  @override
  void initState() {
    super.initState();
    unawaited(_c.iniciar());
  }

  @override
  void dispose() {
    _c.dispose();
    _link.fechar();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder(
    valueListenable: _c.idioma,
    builder: (context, idioma, _) => MaterialApp(
      title: 'Climatronic A4',
      debugShowCheckedModeBanner: false,
      theme: temaApp(),
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      locale: idioma == null ? null : Locale(idioma),
      localeListResolutionCallback: (doTelemovel, _) => resolverIdioma(doTelemovel),
      // O controlador escreve o registo e os avisos na língua da app.
      builder: (context, child) {
        _c.textos = AppLocalizations.of(context);
        return child!;
      },
      home: ListenableBuilder(
        listenable: _c,
        builder: (context, _) => EntradaCabine(
          dentro: _c.painel != null,
          child: _c.painel == null ? EcraLigar(c: _c) : Casa(c: _c, sim: _link.usaSimulado ? _link.simulado : null),
        ),
      ),
    ),
  );
}

class Casa extends StatefulWidget {
  const Casa({super.key, required this.c, required this.sim});

  final Controlador c;

  /// O painel simulado, quando é ele que está ligado.
  final PainelSimulado? sim;

  @override
  State<Casa> createState() => _CasaState();
}

class _CasaState extends State<Casa> {
  int _separador = 0;
  StreamSubscription<String>? _avisos;

  @override
  void initState() {
    super.initState();
    _avisos = widget.c.avisos.listen((t) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(t), duration: const Duration(seconds: 4)));
    });
  }

  @override
  void dispose() {
    _avisos?.cancel();
    super.dispose();
  }

  void _editar(Favorito? f) => abrirEditorFavorito(context, widget.c, f);

  @override
  Widget build(BuildContext context) {
    final c = widget.c;
    final t = AppLocalizations.of(context);
    final mq = MediaQuery.of(context);
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: IndexedStack(
          index: _separador,
          // Os separadores escondidos ficam com as animações paradas (o IndexedStack não as pára) e o que lá
          // mudar fica logo no fim, como com "reduzir movimento": nada se anima atrasado quando o separador volta.
          children: [
            for (final (i, ecra) in [
              EcraClima(c: c, simulado: widget.sim != null, editarFavorito: _editar),
              EcraFavoritos(c: c, editar: _editar),
              EcraAutomacoes(c: c),
              EcraMais(c: c, sim: widget.sim),
            ].indexed)
              TickerMode(
                enabled: i == _separador,
                child: MediaQuery(data: mq.copyWith(disableAnimations: mq.disableAnimations || i != _separador), child: ecra),
              ),
          ],
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _separador,
        onDestinationSelected: (i) => setState(() => _separador = i),
        destinations: [
          NavigationDestination(
            icon: const Icon(Icons.thermostat_outlined),
            selectedIcon: const Icon(Icons.thermostat),
            label: t.navClima,
          ),
          NavigationDestination(
            icon: const Icon(Icons.star_outline),
            selectedIcon: const Icon(Icons.star),
            label: t.navFavoritos,
          ),
          NavigationDestination(
            icon: const Icon(Icons.auto_mode),
            label: t.navAutomacoes,
          ),
          NavigationDestination(
            icon: const Icon(Icons.more_horiz),
            label: t.navMais,
          ),
        ],
      ),
    );
  }
}
