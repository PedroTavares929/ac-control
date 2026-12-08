import '../painel/modelo.dart';
import 'favoritos.dart';

/// Configuração ao ligar o motor: os 8 bytes que o ESP32 guarda (docs/protocolo-ble.md, "Arranque").
/// Só os valores, sem nome: a app reconhece o favorito comparando os valores.
class Arranque {
  const Arranque({
    required this.ativo,
    this.esq,
    this.dir,
    this.ventilacao,
    this.leds = const {},
    this.esperaS = esperaPadrao,
  });

  static const esperaPadrao = 10;
  static const esperas = [5, 10, 20, 30];
  static const nada = Arranque(ativo: false);

  /// Bit de cada LED no B4/B5 (os mesmos do B3 do estado); a recirculação vai no B6.
  static const _bit = {
    Led.desembTras: 1,
    Led.pes: 2,
    Led.face: 3,
    Led.paraBrisas: 4,
    Led.desembFrente: 5,
    Led.recircAuto: 6,
    Led.econ: 7,
  };

  final bool ativo;
  final int? esq;
  final int? dir;

  /// 1–12 manual; [Favorito.ventAuto] (0) = AUTO; null = não mexer.
  final int? ventilacao;
  final Map<Led, bool> leds;
  final int esperaS;

  /// Os valores de um favorito (os bancos ficam de fora: o ESP32 ainda não os tem).
  factory Arranque.deFavorito(Favorito f, {int esperaS = esperaPadrao}) => Arranque(
        ativo: true,
        esq: f.esq,
        dir: f.dir,
        ventilacao: f.ventilacao,
        leds: {for (final e in f.leds.entries) if (e.key != Led.auto) e.key: e.value},
        esperaS: esperaS,
      );

  List<int> bytes() {
    var mascara = 0, valor = 0, b6 = 0;
    for (final e in leds.entries) {
      if (e.key == Led.recirc) {
        b6 = 1 | (e.value ? 2 : 0);
        continue;
      }
      final bit = _bit[e.key];
      if (bit == null) continue;
      mascara |= 1 << bit;
      if (e.value) valor |= 1 << bit;
    }
    return [
      ativo ? 1 : 0,
      esq?.clamp(Escala.lo, Escala.hi) ?? 255,
      dir?.clamp(Escala.lo, Escala.hi) ?? 255,
      ventilacao?.clamp(0, Escala.ventMax) ?? 255,
      mascara,
      valor,
      b6,
      (esperaS == 0 ? esperaPadrao : esperaS).clamp(5, 60),
    ];
  }

  static Arranque? deBytes(List<int> b) {
    if (b.length != 8) return null;
    int? v(int x, int max) => x == 255 || x > max ? null : x;
    return Arranque(
      ativo: b[0] == 1,
      esq: v(b[1], Escala.hi),
      dir: v(b[2], Escala.hi),
      ventilacao: v(b[3], Escala.ventMax),
      leds: {
        for (final e in _bit.entries)
          if (b[4] & (1 << e.value) != 0) e.key: b[5] & (1 << e.value) != 0,
        if (b[6] & 1 != 0) Led.recirc: b[6] & 2 != 0,
      },
      esperaS: b[7] == 0 ? esperaPadrao : b[7].clamp(5, 60),
    );
  }

  /// Os mesmos valores que o favorito (ignora a espera e os bancos).
  bool corresponde(Favorito f) {
    final o = Arranque.deFavorito(f).bytes();
    final a = bytes();
    for (var i = 0; i < 7; i++) {
      if (a[i] != o[i]) return false;
    }
    return true;
  }

  Arranque comEspera(int s) => Arranque(ativo: ativo, esq: esq, dir: dir, ventilacao: ventilacao, leds: leds, esperaS: s);

  @override
  bool operator ==(Object other) {
    if (other is! Arranque) return false;
    final a = bytes(), b = other.bytes();
    for (var i = 0; i < 8; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  @override
  int get hashCode => Object.hashAll(bytes());
}
