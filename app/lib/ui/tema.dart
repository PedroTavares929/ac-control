import 'dart:math';

import 'package:material_ui/material_ui.dart';

import '../painel/modelo.dart';

/// Paleta: a cor tem significado (temperatura); o resto é a cabine, escura, para se usar no carro à noite.
abstract final class Cor {
  static const cabine = Color(0xFF18202B);
  static const consola = Color(0xFF222C3A);
  static const consolaAlta = Color(0xFF2B3747);
  static const gelo = Color(0xFF5AB8FF);
  static const morno = Color(0xFFE9E4DA);
  static const brasa = Color(0xFFFF7A3D);
  static const tinta = Color(0xFFF2F4F7);
  static const nevoa = Color(0xFF8C99AB);
  static const linha = Color(0x1FF2F4F7);

  /// Gelo (LO) → morno (22,0 °C, a meio) → brasa (HI). A curva afasta-se depressa do meio,
  /// para 20,5 já se ver frio e 23,5 já se ver quente.
  static Color daTemp(int i) {
    final d = afastamento(i);
    return i < meio ? Color.lerp(morno, gelo, d)! : Color.lerp(morno, brasa, d)!;
  }

  /// Quanto a temperatura está longe dos 22,0 °C: 0 no meio, 1 em LO ou HI.
  static double afastamento(int i) => pow(((i - meio).abs() / meio).clamp(0.0, 1.0), 0.6).toDouble();

  static const meio = Escala.hi / 2;
}

/// Archivo variável: larga e pesada nos números, estreita nas etiquetas.
/// A Archivo não tem cirílico: o russo sai na Roboto (a do Android).
TextStyle archivo(double tamanho, {double largura = 100, double peso = 400, Color cor = Cor.tinta, double? altura}) =>
    TextStyle(
      fontFamily: 'Archivo',
      fontFamilyFallback: const ['GolosText', 'Roboto'], // cirílico na Golos Text (a Archivo não o tem)
      fontSize: tamanho,
      height: altura,
      color: cor,
      fontWeight: FontWeight.values[((peso / 100).round() - 1).clamp(0, 8)],
      fontVariations: [FontVariation('wdth', largura), FontVariation('wght', peso)],
      fontFeatures: const [FontFeature.tabularFigures()],
    );

ThemeData temaApp() {
  final base = ThemeData(
    brightness: Brightness.dark,
    colorScheme: const ColorScheme.dark(
      surface: Cor.cabine,
      primary: Cor.tinta,
      onPrimary: Cor.cabine,
      secondary: Cor.gelo,
      onSurface: Cor.tinta,
      surfaceContainerHighest: Cor.consolaAlta,
    ),
    scaffoldBackgroundColor: Cor.cabine,
    fontFamily: 'Archivo',
    splashFactory: InkSparkle.splashFactory,
  );
  return base.copyWith(
    textTheme: base.textTheme.apply(fontFamily: 'Archivo', bodyColor: Cor.tinta, displayColor: Cor.tinta),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: Cor.cabine,
      indicatorColor: Cor.consolaAlta,
      labelTextStyle: WidgetStatePropertyAll(archivo(13, largura: 90, peso: 500, cor: Cor.nevoa)),
      iconTheme: const WidgetStatePropertyAll(IconThemeData(color: Cor.tinta)),
      height: 68,
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: Cor.consolaAlta,
      contentTextStyle: archivo(15, cor: Cor.tinta),
      behavior: SnackBarBehavior.floating,
    ),
    bottomSheetTheme: const BottomSheetThemeData(backgroundColor: Cor.consola, showDragHandle: true),
  );
}

bool semAnimacoes(BuildContext context) => MediaQuery.maybeDisableAnimationsOf(context) ?? false;

/// Ponto que pulsa enquanto um pedido vai a caminho do painel.
class PontoACaminho extends StatefulWidget {
  const PontoACaminho({super.key, this.cor = Cor.tinta, this.tamanho = 8});
  final Color cor;
  final double tamanho;

  @override
  State<PontoACaminho> createState() => _PontoACaminhoState();
}

class _PontoACaminhoState extends State<PontoACaminho> with SingleTickerProviderStateMixin {
  late final _a = AnimationController(vsync: this, duration: const Duration(milliseconds: 650));

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (semAnimacoes(context)) {
      _a.value = 1;
    } else if (!_a.isAnimating) {
      _a.repeat(reverse: true);
    }
  }

  @override
  void dispose() {
    _a.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => FadeTransition(
        opacity: Tween(begin: 0.25, end: 1.0).animate(_a),
        child: Container(
          width: widget.tamanho,
          height: widget.tamanho,
          decoration: BoxDecoration(color: widget.cor, shape: BoxShape.circle),
        ),
      );
}
