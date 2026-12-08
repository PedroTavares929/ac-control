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

/// Um valor de um byte: limites que a app aceita e o valor por omissão (em unidades do ecrã:
/// °C, min ou s). [desvio] passa do ecrã para o byte (°C + 50).
class Faixa {
  const Faixa(this.min, this.max, this.omissao, {this.desvio = 0});
  final int min;
  final int max;
  final int omissao;
  final int desvio;

  /// O byte normalizado: 0 e 255 valem o valor por omissão; o resto fica dentro dos limites.
  int normalizar(int byte) => byte == 0 || byte == 255 ? omissao : (byte - desvio).clamp(min, max);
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
  });

  static const fAgua = Faixa(40, 80, 60); // B1: °C
  static const fDesembAbaixo = Faixa(-10, 15, 5, desvio: 50); // B2: °C + 50
  static const fDesembMin = Faixa(1, 30, 10); // B3: min
  static const fPortaSeg = Faixa(3, 60, 10); // B4: s
  static const fFrio = Faixa(0, 20, 12, desvio: 50); // B5: °C + 50
  static const fQuente = Faixa(18, 40, 28, desvio: 50); // B6: °C + 50
  static const fArejar = Faixa(25, 50, 35, desvio: 50); // B7: °C + 50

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

  bool ligada(Automacao a) => ligadas.contains(a);

  List<int> bytes() => [
        ligadas.fold(0, (v, a) => v | (1 << a.bit)),
        aguaLiberta.clamp(fAgua.min, fAgua.max),
        desembAbaixo.clamp(fDesembAbaixo.min, fDesembAbaixo.max) + 50,
        desembMin.clamp(fDesembMin.min, fDesembMin.max),
        portaSeg.clamp(fPortaSeg.min, fPortaSeg.max),
        frioAbaixo.clamp(fFrio.min, fFrio.max) + 50,
        quenteAcima.clamp(fQuente.min, fQuente.max) + 50,
        arejarAcima.clamp(fArejar.min, fArejar.max) + 50,
      ];

  /// Lê os 8 bytes e normaliza cada valor (bits desconhecidos fora, 0/255 = por omissão, resto nos limites).
  static Automacoes? deBytes(List<int> b) {
    if (b.length != 8) return null;
    var frio = fFrio.normalizar(b[5]), quente = fQuente.normalizar(b[6]);
    if (frio >= quente) (frio, quente) = (fFrio.omissao, fQuente.omissao);
    return Automacoes(
      ligadas: {for (final a in Automacao.values) if (b[0] & (1 << a.bit) != 0) a},
      aguaLiberta: fAgua.normalizar(b[1]),
      desembAbaixo: fDesembAbaixo.normalizar(b[2]),
      desembMin: fDesembMin.normalizar(b[3]),
      portaSeg: fPortaSeg.normalizar(b[4]),
      frioAbaixo: frio,
      quenteAcima: quente,
      arejarAcima: fArejar.normalizar(b[7]),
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
