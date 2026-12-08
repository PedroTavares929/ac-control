/// Os favoritos do arranque escolhidos pela temperatura interior (`ed530007` e `ed530008`).
enum ArranqueTemp { frio, quente }

/// As automações que o ESP32 corre sozinho (bit no B0 da característica `ed530006`).
enum Automacao {
  aquecimento(0),
  desembaciador(1),
  compressor(2),
  favoritoTemp(3),
  arejar(4);

  const Automacao(this.bit);
  final int bit;
}

/// Os limites que o ecrã oferece para um valor (°C, min ou s) e o valor por omissão. São mais estreitos
/// que os do firmware ([Automacoes.normalizarBytes]): o que vier de fora deles (gravado pela CAN) mostra-se na mesma.
class Faixa {
  const Faixa(this.min, this.max, this.omissao);
  final int min;
  final int max;
  final int omissao;
}

/// Configuração das automações: os 8 bytes de `ed530006`, guardados no ESP32.
/// O contrato só fixa os limites do B3 (1–30 min) e do B4 (3–60 s); os outros são da app e têm de
/// bater com os do firmware (ver o relatório da app).
class Automacoes {
  const Automacoes({
    this.ligadas = const {},
    this.aguaLiberta = 60,
    this.desembAbaixo = 5,
    this.desembMin = 10,
    this.portaSeg = 10,
    this.frioAbaixo = 12,
    this.quenteAcima = 28,
    this.arejarAcima = 35,
    this.fechoApp = false,
  });

  /// B0 bit 5: permitir trancar e destrancar pela app e pelo CAN (não é uma automação; desligado por omissão).
  static const bitFecho = 5;

  static const fAgua = Faixa(40, 80, 60); // B1: °C
  static const fDesembAbaixo = Faixa(-10, 15, 5); // B2: °C (+ 50 no byte)
  static const fDesembMin = Faixa(1, 30, 10); // B3: min
  static const fPortaSeg = Faixa(3, 60, 10); // B4: s
  static const fFrio = Faixa(0, 20, 12); // B5: °C (+ 50)
  static const fQuente = Faixa(18, 40, 28); // B6: °C (+ 50)
  static const fArejar = Faixa(25, 50, 35); // B7: °C (+ 50)

  /// A forma canónica, igual ao `ConfigAutomacoes::normalizar` do firmware (automacoes.h, v12): bits
  /// desconhecidos fora (B0 bits 0–5); água 20–110 °C; temperaturas em bruto 0–100 (−50 a +50 °C); B3 1–30; B4 3–60;
  /// o "quente" nunca abaixo do "frio".
  static List<int> normalizarBytes(List<int> b) {
    int lim(int v, int a, int z) => v < a ? a : (v > z ? z : v);
    final frio = lim(b[5], 0, 100);
    return [
      b[0] & 0x3F,
      lim(b[1], 20, 110),
      lim(b[2], 0, 100),
      lim(b[3], 1, 30),
      lim(b[4], 3, 60),
      frio,
      lim(b[6], frio, 100),
      lim(b[7], 0, 100),
    ];
  }

  final Set<Automacao> ligadas;

  /// Aquecimento à espera do motor: a água a partir da qual liberta (°C).
  final int aguaLiberta;

  /// Desembaciador automático: exterior abaixo disto (°C) e quanto tempo fica ligado (min).
  final int desembAbaixo;
  final int desembMin;

  /// Pausar o compressor: segundos com a porta ou o vidro aberto.
  final int portaSeg;

  /// Favorito pela temperatura: interior abaixo de [frioAbaixo] usa o "frio", acima de [quenteAcima] o "quente" (°C).
  final int frioAbaixo;
  final int quenteAcima;

  /// Arejar: interior acima disto (°C).
  final int arejarAcima;

  /// Permitir trancar e destrancar pela app e pelo CAN (B0 bit 5). Desligado, o ESP32 ignora `[0, 3]` / `[0, 4]`.
  final bool fechoApp;

  bool ligada(Automacao a) => ligadas.contains(a);

  /// Os 8 bytes, já na forma canónica (o que o ESP32 guarda e devolve).
  List<int> bytes() => normalizarBytes([
        ligadas.fold(fechoApp ? 1 << bitFecho : 0, (v, a) => v | (1 << a.bit)),
        aguaLiberta.clamp(0, 255),
        (desembAbaixo + 50).clamp(0, 255),
        desembMin.clamp(0, 255),
        portaSeg.clamp(0, 255),
        (frioAbaixo + 50).clamp(0, 255),
        (quenteAcima + 50).clamp(0, 255),
        (arejarAcima + 50).clamp(0, 255),
      ]);

  /// Lê os 8 bytes, normalizados como no firmware.
  static Automacoes? deBytes(List<int> entrada) {
    if (entrada.length != 8) return null;
    final b = normalizarBytes(entrada);
    return Automacoes(
      ligadas: {for (final a in Automacao.values) if (b[0] & (1 << a.bit) != 0) a},
      aguaLiberta: b[1],
      desembAbaixo: b[2] - 50,
      desembMin: b[3],
      portaSeg: b[4],
      frioAbaixo: b[5] - 50,
      quenteAcima: b[6] - 50,
      arejarAcima: b[7] - 50,
      fechoApp: b[0] & (1 << bitFecho) != 0,
    );
  }

  /// O que o ESP32 deve devolver depois de gravar isto.
  Automacoes get normalizada => deBytes(bytes())!;

  Automacoes copyWith({
    Set<Automacao>? ligadas,
    int? aguaLiberta,
    int? desembAbaixo,
    int? desembMin,
    int? portaSeg,
    int? frioAbaixo,
    int? quenteAcima,
    int? arejarAcima,
    bool? fechoApp,
  }) =>
      Automacoes(
        ligadas: ligadas ?? this.ligadas,
        aguaLiberta: aguaLiberta ?? this.aguaLiberta,
        desembAbaixo: desembAbaixo ?? this.desembAbaixo,
        desembMin: desembMin ?? this.desembMin,
        portaSeg: portaSeg ?? this.portaSeg,
        frioAbaixo: frioAbaixo ?? this.frioAbaixo,
        quenteAcima: quenteAcima ?? this.quenteAcima,
        arejarAcima: arejarAcima ?? this.arejarAcima,
        fechoApp: fechoApp ?? this.fechoApp,
      );

  Automacoes com(Automacao a, bool ligada) =>
      copyWith(ligadas: ligada ? {...ligadas, a} : ({...ligadas}..remove(a)));

  @override
  bool operator ==(Object other) {
    if (other is! Automacoes) return false;
    final a = bytes(), b = other.bytes();
    for (var i = 0; i < 8; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }

  @override
  int get hashCode => Object.hashAll(bytes());
}
