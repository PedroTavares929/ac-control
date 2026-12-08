import 'dart:convert';

import '../painel/modelo.dart';

/// Um favorito só guarda os campos escolhidos; aplicar só mexe nesses.
/// As temperaturas são posições na escala (0–26), por isso valem em °C e em °F.
class Favorito {
  const Favorito({
    required this.id,
    required this.nome,
    this.esq,
    this.dir,
    this.ventilacao,
    this.leds = const {},
    this.bancos = const {},
  });

  /// `ventilacao == ventAuto` quer dizer AUTO.
  static const ventAuto = 0;

  final String id;
  final String nome;
  final int? esq;
  final int? dir;
  final int? ventilacao;
  final Map<Led, bool> leds;
  final Map<Lado, int> bancos;

  bool get auto => ventilacao == ventAuto;

  bool get vazio => esq == null && dir == null && ventilacao == null && leds.isEmpty && bancos.isEmpty;

  Favorito copyWith({String? nome}) =>
      Favorito(id: id, nome: nome ?? this.nome, esq: esq, dir: dir, ventilacao: ventilacao, leds: leds, bancos: bancos);

  Map<String, Object?> toJson() => {
        'id': id,
        'nome': nome,
        'esq': esq,
        'dir': dir,
        'ventilacao': ventilacao,
        'leds': {for (final e in leds.entries) e.key.name: e.value},
        'bancos': {for (final e in bancos.entries) e.key.name: e.value},
      };

  static Favorito fromJson(Map<String, Object?> j) => Favorito(
        id: j['id']! as String,
        nome: j['nome']! as String,
        esq: j['esq'] as int?,
        dir: j['dir'] as int?,
        ventilacao: j['ventilacao'] as int?,
        leds: {
          for (final e in ((j['leds'] as Map?) ?? const {}).entries)
            ?Led.values.asNameMap()[e.key]: e.value as bool,
        },
        bancos: {
          for (final e in ((j['bancos'] as Map?) ?? const {}).entries)
            ?Lado.values.asNameMap()[e.key]: e.value as int,
        },
      );

  static String codificar(List<Favorito> fs) => jsonEncode([for (final f in fs) f.toJson()]);

  static List<Favorito> descodificar(String s) =>
      [for (final j in jsonDecode(s) as List) Favorito.fromJson((j as Map).cast<String, Object?>())];

  /// Os exemplos que vêm com a app (editáveis). Os nomes traduzem-se enquanto não forem mudados (l10n/textos.dart).
  static const exemplos = [
    Favorito(
      id: 'desembaciar',
      nome: 'Desembaciar',
      leds: {Led.desembFrente: true, Led.desembTras: true, Led.recirc: false, Led.recircAuto: false},
    ),
    Favorito(
      id: 'manha-fria',
      nome: 'Manhã fria',
      esq: 15, // 23,0 °C
      dir: 15,
      ventilacao: ventAuto,
      leds: {Led.desembTras: true},
      bancos: {Lado.esq: 4, Lado.dir: 4},
    ),
    Favorito(
      id: 'dia-de-calor',
      nome: 'Dia de calor',
      esq: 5, // 18,0 °C
      dir: 5,
      ventilacao: 8,
      leds: {Led.recirc: true},
      bancos: {Lado.esq: 0, Lado.dir: 0},
    ),
  ];
}

/// Onde a app guarda as suas coisas (shared_preferences no telemóvel, memória nos testes).
abstract class Arquivo {
  String? ler(String chave);
  Future<void> escrever(String chave, String? valor);
}

class ArquivoMemoria implements Arquivo {
  final Map<String, String> _m = {};

  @override
  String? ler(String chave) => _m[chave];

  @override
  Future<void> escrever(String chave, String? valor) async {
    if (valor == null) {
      _m.remove(chave);
    } else {
      _m[chave] = valor;
    }
  }
}
