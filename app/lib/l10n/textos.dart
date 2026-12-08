import 'package:flutter/widgets.dart';

import '../controlo/favoritos.dart';
import '../painel/link.dart';
import '../painel/modelo.dart';
import 'app_localizations.dart';

export 'app_localizations.dart';

/// Línguas da app; qualquer outra cai em inglês.
const idiomas = ['pt', 'en', 'ru'];

/// A língua do telemóvel, se a app a tiver; senão, inglês.
Locale resolverIdioma(List<Locale>? doTelemovel) {
  for (final l in doTelemovel ?? const <Locale>[]) {
    if (idiomas.contains(l.languageCode)) return Locale(l.languageCode);
  }
  return const Locale('en');
}

/// Textos que dependem do modelo (nomes de teclas, LEDs, favoritos de exemplo, números).
extension Textos on AppLocalizations {
  /// Número com o separador decimal da língua.
  String dec(double v, [int casas = 1]) => v.toStringAsFixed(casas).replaceAll('.', decimal);

  String temp(int i, Unidade u) => rotuloTemp(i, u).replaceAll(',', decimal);

  /// Temperatura com unidade (sem unidade em LO e HI).
  String tempUnidade(int i, Unidade u) =>
      '${temp(i, u)}${i == Escala.lo || i == Escala.hi ? '' : ' ${simboloUnidade(u)}'}';

  String lado(Lado l) => l.name;

  /// O nome de um favorito: os exemplos que vêm com a app traduzem-se enquanto ninguém lhes mudou o nome.
  String favorito(Favorito f) {
    final ex = Favorito.exemplos.where((e) => e.id == f.id).firstOrNull;
    if (ex == null || ex.nome != f.nome) return f.nome;
    return switch (f.id) {
      'desembaciar' => exemploDesembaciar,
      'manha-fria' => exemploManhaFria,
      'dia-de-calor' => exemploDiaDeCalor,
      _ => f.nome,
    };
  }

  String ledCurto(Led l) => switch (l) {
        Led.auto => 'AUTO',
        Led.desembTras => ledDesembTras,
        Led.pes => ledPes,
        Led.face => ledFace,
        Led.paraBrisas => ledParaBrisas,
        Led.desembFrente => ledDesembFrente,
        Led.recircAuto => ledRecircAuto,
        Led.econ => 'ECON',
        Led.recirc => ledRecirc,
      };

  /// O nome de uma tecla do painel (KD).
  String tecla(int kd) => switch (kd) {
        Kd.recirc => teclaRecirc,
        Kd.econ => 'ECON',
        Kd.recircAuto => teclaRecircAuto,
        Kd.desembFrente => teclaDesembFrente,
        Kd.paraBrisas => teclaParaBrisas,
        Kd.face => teclaFace,
        Kd.pes => teclaPes,
        Kd.desembTras => teclaDesembTras,
        Kd.esqMais => teclaEsqMais,
        Kd.esqMenos => teclaEsqMenos,
        Kd.ventMenos => teclaVentMenos,
        Kd.autoEsq => teclaAutoEsq,
        Kd.dirMais => teclaDirMais,
        Kd.dirMenos => teclaDirMenos,
        Kd.ventMais => teclaVentMais,
        Kd.autoDir => teclaAutoDir,
        _ => 'KD$kd',
      };

  /// O nome de um LED, como no registo (o nome da sua tecla).
  String led(Led l) => l == Led.auto ? 'AUTO' : tecla(l.kd);

  /// Resumo curto de um favorito, na unidade do painel.
  String resumo(Favorito f, Unidade u) {
    final partes = <String>[];
    if (f.esq != null && f.dir != null && f.esq == f.dir) {
      partes.add('${temp(f.esq!, u)}°');
    } else {
      if (f.esq != null) partes.add('${temp(f.esq!, u)}°');
      if (f.dir != null) partes.add('${temp(f.dir!, u)}°');
    }
    if (f.ventilacao != null) partes.add(f.auto ? 'AUTO' : resumoVent(f.ventilacao!));
    partes.addAll(f.leds.entries.where((e) => e.value).map((e) => ledCurto(e.key)));
    final b = f.bancos.values.where((n) => n > 0);
    if (b.isNotEmpty) partes.add(resumoBancos(b.reduce((a, c) => a > c ? a : c)));
    return partes.join(', ');
  }

  /// A mensagem de um erro de Bluetooth (ou o texto do erro, se for outro).
  String erro(Object e) => e is ErroBluetooth
      ? switch (e.tipo) {
          TipoErroBluetooth.semBluetooth => erroSemBluetooth,
          TipoErroBluetooth.procura => erroProcura(e.detalhe ?? ''),
          TipoErroBluetooth.autorizacao => erroAutorizacao,
          TipoErroBluetooth.desligado => erroBluetoothDesligado,
          TipoErroBluetooth.naoEsp32 => erroNaoEsp32,
        }
      : '$e';
}
