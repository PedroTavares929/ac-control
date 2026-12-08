import '../controlo/arranque.dart';
import 'modelo.dart';

enum Ligacao { desligado, aLigar, ligado, perdida }

/// A ligação ao painel: a única parte da app que muda quando o ESP32 tiver BLE.
/// Fala como o firmware: um toque (`p<KD>`) só acaba quando o painel leu a tecla ou desistiu,
/// "manter" (`h<KD>`) fica carregado até `largar` (`h0`) ou 5 s, e o banco vai ao nível pedido.
abstract class PainelLink {
  /// Procura e devolve o que encontrou; [aoEncontrar] recebe a lista à medida que cresce.
  Future<List<Dispositivo>> procurar({void Function(List<Dispositivo>)? aoEncontrar});
  Future<void> ligar(String id);
  Future<void> desligar();

  /// Acaba quando o toque terminou. true = feito (no simulador: o painel leu; no BLE: escrito e a fila
  /// do ESP32 esvaziou, a confirmação vem pelo estado). false = não leu, fila cheia ou sem ligação.
  Future<bool> toque(int kd);

  /// Carrega e mantém. Acaba quando o painel leu a tecla (true) ou não (false).
  Future<bool> manter(int kd);
  void largar();

  Future<void> banco(Lado lado, int nivel);

  /// A configuração ao ligar o motor guardada no ESP32. null = sem ligação ou ESP32 sem esta função (firmware < v10).
  Future<Arranque?> lerArranque();

  /// Guarda a configuração no ESP32. true se ficou guardada.
  Future<bool> guardarArranque(Arranque a);

  Stream<EstadoPainel> get estado;
  Stream<Ligacao> get ligacao;
  EstadoPainel? get ultimo;

  void fechar();
}

enum TipoErroBluetooth { semBluetooth, procura, autorizacao, desligado, naoEsp32 }

/// Um erro de Bluetooth; o ecrã mostra-o na língua da app.
class ErroBluetooth implements Exception {
  const ErroBluetooth(this.tipo, [this.detalhe]);
  final TipoErroBluetooth tipo;
  final String? detalhe;

  @override
  String toString() => detalhe == null ? tipo.name : '${tipo.name}: $detalhe';
}
