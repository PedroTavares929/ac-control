import '../controlo/arranque.dart';
import '../controlo/automacoes.dart';
import 'carro.dart';
import 'modelo.dart';

enum Ligacao { desligado, aLigar, ligado, perdida }

/// A ligação ao painel: a única parte da app que muda quando o ESP32 tiver BLE.
/// Fala como o firmware: um toque (`p<KD>`) só acaba quando o painel leu a tecla ou desistiu,
/// "manter" (`h<KD>`) fica carregado até `largar` (`h0`) ou 5 s, e o banco vai ao nível pedido.
abstract class PainelLink {
  /// Procura e devolve o que encontrou; [aoEncontrar] recebe a lista à medida que cresce.
  /// [pedirBluetooth]: com o Bluetooth do telemóvel desligado, pode abrir o pedido do sistema para o ligar (só numa
  /// procura pedida no ecrã; a religação automática não o abre de 3 em 3 s).
  Future<List<Dispositivo>> procurar({void Function(List<Dispositivo>)? aoEncontrar, bool pedirBluetooth = true});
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

  /// Os sinais do carro (`ed530005`). Com firmware sem esta característica, nunca chega nada.
  Stream<DadosCarro> get carro;

  /// O último "carro" desta ligação (null = sem dados ou sem ligação).
  DadosCarro? get ultimoCarro;

  /// As automações guardadas no ESP32 (`ed530006`). null = sem ligação ou firmware sem automações.
  Future<Automacoes?> lerAutomacoes();
  Future<bool> guardarAutomacoes(Automacoes a);

  /// Os favoritos "frio" e "quente" do arranque (`ed530007` / `ed530008`). null como acima.
  Future<Arranque?> lerArranqueTemp(ArranqueTemp t);
  Future<bool> guardarArranqueTemp(ArranqueTemp t, Arranque a);

  /// O fecho central pelo ESP32 (firmware v12, que tem a característica `ed530005`).
  bool get temPortas;

  /// Tranca ou destranca as portas: `[0, 3]` / `[0, 4]` no comando. true = escrito.
  Future<bool> trancarPortas();
  Future<bool> destrancarPortas();

  Stream<EstadoPainel> get estado;
  Stream<Ligacao> get ligacao;
  EstadoPainel? get ultimo;

  void fechar();
}

/// Para ligações sem os sinais do carro, automações nem portas (por exemplo, as de teste).
mixin SemCarro {
  Stream<DadosCarro> get carro => const Stream.empty();
  DadosCarro? get ultimoCarro => null;
  Future<Automacoes?> lerAutomacoes() async => null;
  Future<bool> guardarAutomacoes(Automacoes a) async => false;
  Future<Arranque?> lerArranqueTemp(ArranqueTemp t) async => null;
  Future<bool> guardarArranqueTemp(ArranqueTemp t, Arranque a) async => false;
  bool get temPortas => false;
  Future<bool> trancarPortas() async => false;
  Future<bool> destrancarPortas() async => false;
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
