import '../painel/modelo.dart';
import 'controlador.dart';

/// As três saídas de ar, de cima para baixo, com o LED (e a tecla) de cada uma.
enum SaidaAr {
  vidro(Led.paraBrisas),
  cara(Led.face),
  pes(Led.pes);

  const SaidaAr(this.led);
  final Led led;
}

/// Como se mostra uma saída: fechada, aberta por ti, ou entregue ao AUTO (contorno tracejado e "auto").
enum EstadoSaida { fechada, aberta, auto }

/// De onde vem o ar: um só controlo para os dois LED da recirculação.
enum EntradaAr { fora, auto, recircular }

/// As regras de "Para onde vai o ar", iguais nos três modos. Tudo sai dos LED do painel (`c.led`, que já
/// conta com os pedidos a caminho) e tudo o que se faz são teclas (`c.tecla`): o painel verdadeiro manda.
extension RegrasAr on Controlador {
  /// O Climatronic está ligado (desligado, o ar não corre).
  bool get arLigado => painel?.ligado ?? false;

  bool get emAuto => led(Led.auto);

  /// A desembaciar à frente: o painel apaga a distribuição e manda tudo para o vidro.
  bool get aDesembaciar => led(Led.desembFrente);

  /// - A desembaciar: o vidro aberto, o resto fechado.
  /// - Em AUTO: o painel apaga os LED da distribuição e não diz o que escolheu. Se algum estiver aceso,
  ///   só esse é do AUTO; se nenhum, as três ficam "auto" (a app não inventa a escolha).
  /// - Fora disso: o LED.
  /// Um toque numa saída a caminho (acesa no pedido) já mostra só as saídas acesas, sem esperar que o painel
  /// saia do AUTO ou do desembaciar.
  EstadoSaida estadoSaida(SaidaAr s) {
    if (SaidaAr.values.any((x) => ledACaminho(x.led) && led(x.led))) {
      return led(s.led) ? EstadoSaida.aberta : EstadoSaida.fechada;
    }
    if (aDesembaciar) return s == SaidaAr.vidro ? EstadoSaida.aberta : EstadoSaida.fechada;
    if (emAuto) {
      final algum = SaidaAr.values.any((x) => led(x.led));
      return !algum || led(s.led) ? EstadoSaida.auto : EstadoSaida.fechada;
    }
    return led(s.led) ? EstadoSaida.aberta : EstadoSaida.fechada;
  }

  /// O ar está a sair por aqui (aberta ou do AUTO) e o Climatronic está ligado.
  bool arSai(SaidaAr s) => arLigado && estadoSaida(s) != EstadoSaida.fechada;

  /// Fora do AUTO e do desembaciar, esta é a única saída acesa: não se apaga.
  bool eUltimaSaida(SaidaAr s) =>
      !emAuto && !aDesembaciar && led(s.led) && SaidaAr.values.where((x) => led(x.led)).length == 1;

  /// Toca numa saída: manda a tecla, a não ser que seja a última acesa (devolve false e não manda nada).
  /// Em AUTO ou a desembaciar, o painel sai disso e fica só com esta saída (como no carro).
  bool tocarSaida(SaidaAr s) {
    if (eUltimaSaida(s)) return false;
    tecla(s.led.kd);
    return true;
  }

  /// A recirculação manual manda sobre a automática. Uma acesa a caminho já apaga a outra (o painel fá-lo),
  /// para o controlo mudar logo ao toque e um segundo toque não mandar a tecla errada.
  EntradaAr get entradaAr {
    final recirc = led(Led.recirc) && !(ledACaminho(Led.recircAuto) && led(Led.recircAuto));
    final auto = led(Led.recircAuto) && !(ledACaminho(Led.recirc) && led(Led.recirc));
    return recirc ? EntradaAr.recircular : (auto ? EntradaAr.auto : EntradaAr.fora);
  }

  /// As teclas para passar da entrada de ar atual para [alvo]. Uma tecla chega sempre: no painel as duas
  /// recirculações excluem-se (acender uma apaga a outra, como no simulado).
  List<int> teclasEntradaAr(EntradaAr de, EntradaAr alvo) => switch ((de, alvo)) {
        (EntradaAr.fora, EntradaAr.auto) || (EntradaAr.auto, EntradaAr.fora) => const [Kd.recircAuto],
        (EntradaAr.fora, EntradaAr.recircular) || (EntradaAr.recircular, EntradaAr.fora) => const [Kd.recirc],
        (EntradaAr.auto, EntradaAr.recircular) => const [Kd.recirc],
        (EntradaAr.recircular, EntradaAr.auto) => const [Kd.recircAuto],
        _ => const [],
      };

  void mudarEntradaAr(EntradaAr alvo) {
    for (final kd in teclasEntradaAr(entradaAr, alvo)) {
      tecla(kd);
    }
  }

  /// A/C pela positiva: ligado = ECON apagado.
  bool get acLigado => !led(Led.econ);

  void alternarAC() => tecla(Kd.econ);

  void alternarDesembFrente() => tecla(Kd.desembFrente);

  void alternarDesembTras() => tecla(Kd.desembTras);

  /// A cor do ar: a temperatura do condutor (índice da escala, para `Cor.daTemp`).
  int get tempAr => valor(Campo.esq);

  /// A força do ar, de 0 (parado, Climatronic desligado) a 1 (ventilação 12).
  double get forcaAr => arLigado ? (valor(Campo.ventilacao) / Escala.ventMax).clamp(0.0, 1.0) : 0;
}
