import 'modelo.dart';

/// O que o ESP32 está a fazer sozinho (B6 do "carro").
enum ACorrer { arranque, aquecimento, desembaciador, compressorPausado, arejar }

/// Os sinais do carro que o ESP32 ouve na CAN de conforto: característica `ed530005` (8 bytes,
/// docs/superpowers/specs/2026-12-08-automacoes-design.md). null = sem dados (255).
class DadosCarro {
  const DadosCarro({
    this.exterior,
    this.interior,
    this.agua,
    this.velocidade,
    this.bancos,
    this.motor = false,
    this.porta = false,
    this.vidro = false,
    this.temCan = false,
    this.trancado = false,
    this.aCorrer = const {},
    this.contador = 0,
  });

  /// °C, em passos de 0,5.
  final double? exterior;
  final double? interior;

  /// Água do motor, em °C.
  final int? agua;

  /// km/h (até 254).
  final int? velocidade;

  /// O nível dos bancos aquecidos que vem na CAN (só para ver).
  final Map<Lado, int>? bancos;
  final bool motor;
  final bool porta;
  final bool vidro;

  /// Houve tramas na CAN no último segundo.
  final bool temCan;

  /// A porta do condutor está trancada (B5 bit 4, do 0x381). Sem dados, false: só vale com [temCan].
  final bool trancado;
  final Set<ACorrer> aCorrer;
  final int contador;

  bool get temTemperaturas => exterior != null || interior != null || agua != null;

  static DadosCarro? deBytes(List<int> b) {
    if (b.length < 8) return null;
    double? meio(int x) => x == 255 ? null : x * 0.5 - 50;
    return DadosCarro(
      exterior: meio(b[0]),
      interior: meio(b[1]),
      agua: b[2] == 255 ? null : b[2] - 40,
      velocidade: b[3] == 255 ? null : b[3],
      bancos: b[4] == 255 ? null : {Lado.esq: b[4] & 7, Lado.dir: (b[4] >> 3) & 7},
      motor: b[5] & 1 != 0,
      porta: b[5] & 2 != 0,
      vidro: b[5] & 4 != 0,
      temCan: b[5] & 8 != 0,
      trancado: b[5] & 16 != 0,
      aCorrer: {for (final a in ACorrer.values) if (b[6] & (1 << a.index) != 0) a},
      contador: b[7],
    );
  }

  /// Os 8 bytes (o simulador e os testes usam-nos para passar pelo mesmo caminho do BLE).
  List<int> bytes() {
    int meio(double? v) => v == null ? 255 : ((v + 50) * 2).round().clamp(0, 254);
    final b = bancos;
    return [
      meio(exterior),
      meio(interior),
      agua == null ? 255 : (agua! + 40).clamp(0, 254),
      velocidade == null ? 255 : velocidade!.clamp(0, 254),
      b == null ? 255 : ((b[Lado.esq] ?? 0) & 7) | (((b[Lado.dir] ?? 0) & 7) << 3),
      (motor ? 1 : 0) | (porta ? 2 : 0) | (vidro ? 4 : 0) | (temCan ? 8 : 0) | (trancado ? 16 : 0),
      aCorrer.fold(0, (v, a) => v | (1 << a.index)),
      contador & 0xFF,
    ];
  }
}
