import 'dart:convert';

import '../painel/carro.dart';
import '../painel/modelo.dart';
import 'favoritos.dart';

/// Uma viagem: o tempo em que a app esteve ligada ao carro. Só no telemóvel, nunca no ESP32.
class Viagem {
  const Viagem({
    required this.inicio,
    required this.duracao,
    this.extInicio,
    this.extFim,
    this.intInicio,
    this.intFim,
    this.minAte60,
    this.compressor = 0,
    this.recirc = 0,
  });

  final DateTime inicio;
  final Duration duracao;
  final double? extInicio;
  final double? extFim;
  final double? intInicio;
  final double? intFim;

  /// Minutos desde o arranque do motor até a água chegar aos 60 °C. null = já estava quente, sem dados
  /// da água ou não chegou lá.
  final double? minAte60;

  /// Parte do tempo (0–1) com o compressor a trabalhar (Climatronic ligado e ECON apagado) e com a recirculação.
  final double compressor;
  final double recirc;

  Map<String, Object?> toJson() => {
        'i': inicio.millisecondsSinceEpoch,
        'd': duracao.inSeconds,
        if (extInicio != null) 'ei': extInicio,
        if (extFim != null) 'ef': extFim,
        if (intInicio != null) 'ii': intInicio,
        if (intFim != null) 'if': intFim,
        if (minAte60 != null) 'a': double.parse(minAte60!.toStringAsFixed(1)),
        'c': double.parse(compressor.toStringAsFixed(3)),
        'r': double.parse(recirc.toStringAsFixed(3)),
      };

  static Viagem fromJson(Map<String, Object?> j) {
    double? d(String k) => (j[k] as num?)?.toDouble();
    return Viagem(
      inicio: DateTime.fromMillisecondsSinceEpoch(j['i']! as int),
      duracao: Duration(seconds: j['d']! as int),
      extInicio: d('ei'),
      extFim: d('ef'),
      intInicio: d('ii'),
      intFim: d('if'),
      minAte60: d('a'),
      compressor: d('c') ?? 0,
      recirc: d('r') ?? 0,
    );
  }
}

/// Junta as amostras de uma viagem enquanto a app está ligada ao carro.
class GravadorViagem {
  GravadorViagem(this.inicio) : _ultima = inicio;

  final DateTime inicio;
  DateTime _ultima;
  double? _extI, _extF, _intI, _intF;

  /// Quando o motor arrancou com a água abaixo de 60 °C (o relógio do "a aquecer").
  DateTime? _frioDesde;
  bool _aguaVista = false;
  double? _minAte60;
  /// O tempo da viagem: a soma dos intervalos entre amostras, para um acerto do relógio do telemóvel a meio
  /// (para trás) não dar uma duração negativa nem frações acima de 100 %.
  Duration _total = Duration.zero, _comp = Duration.zero, _rec = Duration.zero;
  bool _compAgora = false, _recAgora = false;

  /// Uma amostra nova: conta o tempo desde a anterior com o estado que havia e guarda o que mudou.
  void amostra(DateTime t, {DadosCarro? carro, EstadoPainel? painel}) {
    _contar(t);
    if (painel != null) {
      _compAgora = painel.ligado && !painel.leds.contains(Led.econ);
      _recAgora = painel.ligado && painel.leds.contains(Led.recirc);
    }
    if (carro == null) return;
    if (carro.exterior case final e?) {
      _extI ??= e;
      _extF = e;
    }
    if (carro.interior case final i?) {
      _intI ??= i;
      _intF = i;
    }
    final agua = carro.agua;
    if (agua != null && _minAte60 == null) {
      if (!_aguaVista) {
        _aguaVista = true;
        if (agua >= 60) _minAte60 = -1; // já estava quente: não conta
      }
      if (_minAte60 == null) {
        if (carro.motor && agua < 60) _frioDesde ??= t;
        if (agua >= 60 && _frioDesde != null) _minAte60 = t.difference(_frioDesde!).inSeconds / 60;
      }
    }
  }

  void _contar(DateTime t) {
    final d = t.difference(_ultima);
    _ultima = t;
    if (d.isNegative) return; // o relógio andou para trás: este intervalo não conta, os seguintes sim
    _total += d;
    if (_compAgora) _comp += d;
    if (_recAgora) _rec += d;
  }

  Viagem fechar(DateTime t) {
    _contar(t);
    final s = _total.inMilliseconds;
    double parte(Duration d) => s <= 0 ? 0 : (d.inMilliseconds / s).clamp(0.0, 1.0);
    final m = _minAte60;
    return Viagem(
      inicio: inicio,
      duracao: _total,
      extInicio: _extI,
      extFim: _extF,
      intInicio: _intI,
      intFim: _intF,
      minAte60: m == null || m < 0 ? null : m,
      compressor: parte(_comp),
      recirc: parte(_rec),
    );
  }
}

/// Uma faixa de temperatura exterior, para os resumos.
class ResumoFaixa {
  const ResumoFaixa(this.de, this.ate, this.viagens, this.minAte60, this.compressor, this.intInicio, this.intFim);

  /// Limites em °C; null = sem limite desse lado.
  final int? de;
  final int? ate;
  final int viagens;
  final double? minAte60;
  final double compressor;
  final double? intInicio;
  final double? intFim;
}

/// As viagens guardadas no telemóvel: no máximo 300 e só dos últimos 12 meses (as mais antigas saem sozinhas).
abstract final class Estatisticas {
  static const maxViagens = 300;

  /// Viagens mais curtas não contam (ligações que caem e voltam logo, ou só abrir o carro).
  static const minDuracao = Duration(minutes: 2);
  static const limitesFaixas = [0, 5, 10, 15, 20, 25];

  static DateTime limiteIdade(DateTime agora) => DateTime(agora.year - 1, agora.month, agora.day, agora.hour, agora.minute);

  /// Ordena, tira as de há mais de 12 meses e fica com as 300 mais recentes.
  static List<Viagem> podar(List<Viagem> vs, DateTime agora) {
    final limite = limiteIdade(agora);
    final r = vs.where((v) => !v.inicio.isBefore(limite)).toList()..sort((a, b) => a.inicio.compareTo(b.inicio));
    return r.length > maxViagens ? r.sublist(r.length - maxViagens) : r;
  }

  static List<Viagem> ler(Arquivo arquivo, String chave) {
    final s = arquivo.ler(chave);
    if (s == null || s.isEmpty) return [];
    try {
      return [for (final j in jsonDecode(s) as List) Viagem.fromJson((j as Map).cast<String, Object?>())];
    } catch (_) {
      return []; // estragado: começa de novo
    }
  }

  static Future<void> guardar(Arquivo arquivo, String chave, List<Viagem> vs) =>
      arquivo.escrever(chave, jsonEncode([for (final v in vs) v.toJson()]));

  /// Junta uma viagem (se for longa que chegue) e poda. Devolve a lista guardada.
  static Future<List<Viagem>> juntar(Arquivo arquivo, String chave, Viagem v, DateTime agora) async {
    final vs = ler(arquivo, chave);
    if (v.duracao >= minDuracao) vs.add(v);
    final r = podar(vs, agora);
    await guardar(arquivo, chave, r);
    return r;
  }

  static double? _media(Iterable<double> xs) => xs.isEmpty ? null : xs.reduce((a, b) => a + b) / xs.length;

  /// Médias por faixa de temperatura exterior (a do início da viagem). Só as faixas com viagens.
  static List<ResumoFaixa> porFaixa(List<Viagem> vs) {
    final r = <ResumoFaixa>[];
    for (var k = 0; k <= limitesFaixas.length; k++) {
      final de = k == 0 ? null : limitesFaixas[k - 1];
      final ate = k == limitesFaixas.length ? null : limitesFaixas[k];
      final nas = vs.where((v) {
        final e = v.extInicio;
        return e != null && (de == null || e >= de) && (ate == null || e < ate);
      }).toList();
      if (nas.isEmpty) continue;
      final comInt = nas.where((v) => v.intInicio != null && v.intFim != null);
      r.add(ResumoFaixa(
        de,
        ate,
        nas.length,
        _media([for (final v in nas) ?v.minAte60]),
        _media([for (final v in nas) v.compressor])!,
        _media([for (final v in comInt) v.intInicio!]),
        _media([for (final v in comInt) v.intFim!]),
      ));
    }
    return r;
  }

  static Duration total(List<Viagem> vs) => vs.fold(Duration.zero, (t, v) => t + v.duracao);

  /// Média pesada pelo tempo de cada viagem.
  static double? parteDoTempo(List<Viagem> vs, double Function(Viagem) f) {
    final t = total(vs).inSeconds;
    if (t == 0) return null;
    return vs.fold(0.0, (s, v) => s + f(v) * v.duracao.inSeconds) / t;
  }
}
