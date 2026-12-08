// Modelo do painel do Climatronic: o que se lê do painel e as teclas que se carregam.
// Os números vêm do projeto (README, secções 3 e 10): 16 teclas KD, 12 LEDs, escala de temperatura 0–26.

enum Lado { esq, dir }

enum Campo { esq, dir, ventilacao }

enum Unidade { c, f }

/// Quem manda no banco aquecido: o comando físico (relé em repouso) ou a app (o MCP4261 do ESP32).
enum Dono { comando, app }

/// As 16 teclas do painel (KD = 5 × (KS − 1) + KI), confirmadas pelos PC817 a 2026-12-06.
abstract final class Kd {
  static const recirc = 11;
  static const econ = 12;
  static const recircAuto = 13;
  static const desembFrente = 14;
  static const paraBrisas = 16;
  static const face = 17;
  static const pes = 18;
  static const desembTras = 19;
  static const esqMais = 21;
  static const esqMenos = 22;
  static const ventMenos = 23;
  static const autoEsq = 24;
  static const dirMais = 26;
  static const dirMenos = 27;
  static const ventMais = 28;
  static const autoDir = 29;

  static const nomes = {
    recirc: 'Recirculação',
    econ: 'ECON',
    recircAuto: 'Recirculação automática',
    desembFrente: 'Desembaciador da frente',
    paraBrisas: 'Ar ao para-brisas',
    face: 'Ar à cara',
    pes: 'Ar aos pés',
    desembTras: 'Desembaciador de trás',
    esqMais: 'Condutor +',
    esqMenos: 'Condutor −',
    ventMenos: 'Ventilação −',
    autoEsq: 'AUTO (condutor)',
    dirMais: 'Passageiro +',
    dirMenos: 'Passageiro −',
    ventMais: 'Ventilação +',
    autoDir: 'AUTO (passageiro)',
  };
}

/// LEDs do painel (HEF4894BT). AUTO acende as posições 1 e 4; aqui é um só.
enum Led {
  auto(1, Kd.autoEsq),
  desembTras(5, Kd.desembTras),
  pes(6, Kd.pes),
  face(7, Kd.face),
  paraBrisas(8, Kd.paraBrisas),
  desembFrente(9, Kd.desembFrente),
  recircAuto(10, Kd.recircAuto),
  econ(11, Kd.econ),
  recirc(12, Kd.recirc);

  const Led(this.posicao, this.kd);
  final int posicao;
  final int kd;

  static const distribuicao = {Led.paraBrisas, Led.face, Led.pes};

  static Led? daTecla(int kd) {
    for (final l in values) {
      if (l.kd == kd) return l;
    }
    return null;
  }
}

/// Escala de temperatura: 0 = LO, 1–25 = 16,0–28,0 °C (passos de 0,5) ou 60–84 °F, 26 = HI.
abstract final class Escala {
  static const lo = 0;
  static const hi = 26;
  static const ventMin = 1;
  static const ventMax = 12;
  static const bancoMax = 6;
}

String rotuloTemp(int i, Unidade u) {
  if (i <= Escala.lo) return 'LO';
  if (i >= Escala.hi) return 'HI';
  if (u == Unidade.f) return '${59 + i}';
  final v = 15.5 + i * 0.5;
  return v.toStringAsFixed(1).replaceAll('.', ',');
}

String simboloUnidade(Unidade u) => u == Unidade.c ? '°C' : '°F';

class Banco {
  const Banco(this.nivel, this.dono);
  final int nivel;
  final Dono dono;

  @override
  bool operator ==(Object other) => other is Banco && other.nivel == nivel && other.dono == dono;

  @override
  int get hashCode => Object.hash(nivel, dono);
}

/// O que a app sabe do painel. Tudo o que aqui está vem do próprio painel (visor, LEDs) ou do ESP32 (bancos).
class EstadoPainel {
  const EstadoPainel({
    required this.esq,
    required this.dir,
    required this.ventilacao,
    required this.ligado,
    required this.leds,
    required this.unidade,
    required this.bancos,
    this.repouso = false,
    this.incertos = const {},
    this.semLeitura = const {},
    this.arranque = false,
  });

  final int esq;
  final int dir;
  final int ventilacao;

  /// O visor não mostra "desligado": deduz-se das teclas e dos LEDs (todos apagados).
  final bool ligado;
  final Set<Led> leds;
  final Unidade unidade;
  final Map<Lado, Banco> bancos;

  /// Visor apagado (painel a dormir ou a arrancar).
  final bool repouso;

  /// Campos sem leitura certa agora (o visor a mudar): o valor é o último certo.
  final Set<Campo> incertos;

  /// Campos que ainda não tiveram nenhuma leitura certa nesta ligação (o ecrã mostra "—").
  final Set<Campo> semLeitura;

  /// O ESP32 está a aplicar a configuração ao ligar o motor (ou à espera de a aplicar).
  final bool arranque;

  /// Sem bancos aquecidos (o ESP32 ainda não tem esse hardware): o mapa vem vazio.
  bool get temBancos => bancos.isNotEmpty;

  int valor(Campo c) => switch (c) {
        Campo.esq => esq,
        Campo.dir => dir,
        Campo.ventilacao => ventilacao,
      };

  int temp(Lado l) => l == Lado.esq ? esq : dir;

  bool get auto => leds.contains(Led.auto);

  EstadoPainel copyWith({
    int? esq,
    int? dir,
    int? ventilacao,
    bool? ligado,
    Set<Led>? leds,
    Unidade? unidade,
    Map<Lado, Banco>? bancos,
    bool? repouso,
    Set<Campo>? incertos,
    Set<Campo>? semLeitura,
    bool? arranque,
  }) =>
      EstadoPainel(
        esq: esq ?? this.esq,
        dir: dir ?? this.dir,
        ventilacao: ventilacao ?? this.ventilacao,
        ligado: ligado ?? this.ligado,
        leds: leds ?? this.leds,
        unidade: unidade ?? this.unidade,
        bancos: bancos ?? this.bancos,
        repouso: repouso ?? this.repouso,
        incertos: incertos ?? this.incertos,
        semLeitura: semLeitura ?? this.semLeitura,
        arranque: arranque ?? this.arranque,
      );
}

class Dispositivo {
  const Dispositivo(this.id, this.nome, this.rssi);
  final String id;
  final String nome;

  /// Força do sinal em dBm (−40 muito perto, −90 no limite).
  final int rssi;
}
