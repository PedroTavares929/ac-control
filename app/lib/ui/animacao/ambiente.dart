import 'dart:math';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:material_ui/material_ui.dart';

import '../../painel/modelo.dart';
import '../tema.dart';

/// O ar de uma metade da cabine, por trás dos números: brasas a subir quando está a aquecer,
/// cristais de gelo a descer quando está a arrefecer, quase nada perto dos 22 °C.
/// Um só ticker, um só painter e partículas pré-alocadas; com "reduzir animações" não desenha nada.
class AmbienteMetade extends StatefulWidget {
  const AmbienteMetade({
    super.key,
    required this.temp,
    required this.ventilacao,
    required this.ativo,
    this.banco,
    this.alturaBotoes = 172,
  });

  /// Índice da escala (0 = LO, 13 = 22,0 °C, 26 = HI).
  final int temp;
  final int ventilacao;

  /// Climatronic ligado (e o carro ligado à app). Desligado, o ar pára e desvanece-se.
  final bool ativo;

  /// Nível do banco aquecido; null quando a metade não tem a faixa do banco.
  final int? banco;

  /// Centro dos botões − / + (de onde sai a pulsação), medido do topo da metade.
  final double alturaBotoes;

  @override
  State<AmbienteMetade> createState() => AmbienteMetadeState();
}

class AmbienteMetadeState extends State<AmbienteMetade> with SingleTickerProviderStateMixin {
  final _sim = Ambiente();
  late final _ticker = createTicker(_tique);
  Duration _antes = Duration.zero;

  /// Para os testes: o ticker desta metade está a pedir frames.
  @visibleForTesting
  bool get animando => _ticker.isActive;

  @override
  void initState() {
    super.initState();
    _aplicar();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _acertar();
  }

  @override
  void didUpdateWidget(AmbienteMetade oldWidget) {
    super.didUpdateWidget(oldWidget);
    final antes = oldWidget;
    if (antes.temp != widget.temp && widget.ativo && antes.ativo) _sim.pulsar(widget.temp > antes.temp ? 1 : -1);
    _aplicar();
    _acertar();
  }

  void _aplicar() => _sim
    ..alvo = Ambiente.intensidade(widget.temp)
    ..ativo = widget.ativo
    ..ventilacao = widget.ventilacao
    ..banco = widget.banco ?? 0
    ..temFaixaBanco = widget.banco != null
    ..alturaBotoes = widget.alturaBotoes;

  void _acertar() {
    if (semAnimacoes(context)) {
      if (_ticker.isActive) _ticker.stop();
      _sim.limpar();
      return;
    }
    if (_sim.precisaFrames && !_ticker.isActive) {
      _antes = Duration.zero;
      _ticker.start();
    }
  }

  void _tique(Duration agora) {
    final dt = (agora - _antes).inMicroseconds / 1e6;
    _antes = agora;
    // Um salto grande (segundo plano, pump longo) conta como um frame normal.
    _sim.passo(dt.clamp(0.0, 0.05));
    if (!_sim.precisaFrames) _ticker.stop();
  }

  @override
  void dispose() {
    _ticker.dispose();
    _sim.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => semAnimacoes(context)
      ? const SizedBox.expand()
      : IgnorePointer(
          child: RepaintBoundary(
            child: CustomPaint(size: Size.infinite, painter: _Pintor(_sim)),
          ),
        );
}

/// A simulação, sem widgets: avança com [passo] e desenha-se com [_Pintor].
class Ambiente extends ChangeNotifier {
  Ambiente({Random? random}) : _r = random ?? Random() {
    // Entradas vazias têm de ser válidas (rect e escala não nulos), senão o drawRawAtlas não desenha nada.
    for (var k = 0; k < _cap; k++) {
      _rst[k * 4] = 1;
      _rst[k * 4 + 2] = -200;
      _rects[k * 4 + 2] = 64;
      _rects[k * 4 + 3] = 64;
    }
  }

  final Random _r;

  /// Partículas do ar e do banco (pré-alocadas).
  static const maxAr = 48;
  static const maxBanco = 14;
  static const _n = maxAr + maxBanco;

  // Sprites fixos: bafo (3), geada (2 cantos × 7), brilho do banco (2) e brilho da pulsação (1).
  static const _geadaPorCanto = 7;
  static const _fixos = 3 + 2 * (_geadaPorCanto + 1) + 3;
  static const _cap = _n + _fixos;

  static const _morta = 0, _quente = 1, _gota = 2, _cristal = 3, _brasa = 4;

  /// -1 (LO) … 0 (22,0 °C) … 1 (HI), a direito.
  static double intensidade(int temp) => ((temp - Cor.meio) / Cor.meio).clamp(-1.0, 1.0);

  // Entradas.
  double _alvo = 0;
  bool _ativo = false;
  bool _configurado = false;
  int ventilacao = 0;
  int banco = 0;
  bool temFaixaBanco = false;
  double alturaBotoes = 172;

  set alvo(double v) {
    _alvo = v;
    if (!_configurado) _e = v; // a primeira vez já começa no sítio, sem rampa
  }

  set ativo(bool v) {
    _ativo = v;
    if (!_configurado) _luz = v ? 1 : 0;
    _configurado = true;
  }

  // Estado.
  double _e = 0; // intensidade a seguir o alvo, sem saltos
  double _luz = 0; // 1 ligado, 0 desligado (desvanece)
  double _t = 0;
  double _pulso = 0;
  int _pulsoSinal = 1;
  double _acumAr = 0, _acumBanco = 0;
  double _w = 0, _h = 0;
  bool _aquecido = false;

  final _x = Float32List(_n), _y = Float32List(_n), _vy = Float32List(_n);
  final _fase = Float32List(_n), _amp = Float32List(_n), _tam = Float32List(_n);
  final _idade = Float32List(_n), _vida = Float32List(_n), _giro = Float32List(_n);
  final _tipo = Int8List(_n);
  final _rgb = Int32List(_n);

  // Geada: posições fixas, sorteadas uma vez (ângulo e distância ao canto, tamanho, fase).
  late final _geada = Float32List.fromList([
    for (var k = 0; k < _geadaPorCanto; k++) ...[_r.nextDouble(), 14 + _r.nextDouble() * 52, 2.6 + _r.nextDouble() * 3.4, _r.nextDouble() * 6.3],
  ]);

  // Buffers do drawRawAtlas (4 floats por sprite). Os que não se usam ficam com cor 0.
  final _rst = Float32List(_cap * 4), _rects = Float32List(_cap * 4);
  final _cores = Int32List(_cap);

  bool get precisaFrames =>
      (_ativo && _alvo.abs() > 0.001) || _e.abs() > 0.004 || _pulso > 0 || banco > 0 || _vivas(0, _n) > 0;

  int _vivas(int de, int ate) {
    var k = 0;
    for (var i = de; i < ate; i++) {
      if (_tipo[i] != _morta) k++;
    }
    return k;
  }

  /// Para os testes: quantas partículas do ar estão vivas e para onde vão em média (px/s, negativo = sobe).
  @visibleForTesting
  int get vivasAr => _vivas(0, maxAr);
  @visibleForTesting
  int get vivasBanco => _vivas(maxAr, _n);
  @visibleForTesting
  double get vyMedio {
    var s = 0.0;
    var k = 0;
    for (var i = 0; i < maxAr; i++) {
      if (_tipo[i] != _morta) {
        s += _vy[i];
        k++;
      }
    }
    return k == 0 ? 0 : s / k;
  }

  @visibleForTesting
  set tamanho(Size s) => _tamanho(s);

  void _tamanho(Size s) {
    _w = s.width;
    _h = s.height;
  }

  void pulsar(int sinal) {
    _pulso = 1;
    _pulsoSinal = sinal;
  }

  void limpar() {
    _tipo.fillRange(0, _n, _morta);
    _pulso = 0;
    _e = _ativo ? _alvo : 0;
    _aquecido = false; // ao voltar a animar (separador outra vez à vista), o ar já está em movimento
  }

  void passo(double dt) {
    if (_w <= 0 || _h <= 0) {
      notifyListeners(); // pede o primeiro paint, que traz o tamanho
      return;
    }
    if (!_aquecido) {
      // Ao aparecer, o ar já está em movimento (senão a metade começava vazia).
      _aquecido = true;
      for (var k = 0; k < 150; k++) {
        _avancar(1 / 30);
      }
    }
    _avancar(dt);
    notifyListeners();
  }

  void _avancar(double dt) {
    _t += dt;
    _e += ((_ativo ? _alvo : 0) - _e) * min(1, dt * 1.6);
    _luz += ((_ativo ? 1 : 0) - _luz) * min(1, dt * 2.5);
    _pulso = max(0, _pulso - dt / 1.5);
    // Desligado, o ar abranda até parar enquanto se desvanece; o banco continua (aquece na mesma).
    final movAr = _luz;
    for (var i = 0; i < _n; i++) {
      if (_tipo[i] == _morta) continue;
      final m = i < maxAr ? movAr : 1.0;
      _y[i] += _vy[i] * dt * m;
      _idade[i] += dt * m;
      if (_idade[i] >= _vida[i] || (i < maxAr && _luz < 0.01)) _tipo[i] = _morta;
    }

    // Ar: mais partículas quanto mais longe dos 22 °C.
    final forca = _e.abs();
    final quer = _ativo ? (maxAr * pow(forca, 1.15)).round() : 0;
    final vent = 1 + ventilacao / Escala.ventMax * 0.7;
    if (quer > 0) {
      final vel = _e > 0 ? (16 + 36 * forca) * vent : (10 + 22 * forca) * vent;
      final vidaMedia = (_e > 0 ? _h * 0.55 : _h * 0.8) / vel;
      _acumAr = min(3, _acumAr + dt * quer / vidaMedia);
      while (_acumAr >= 1) {
        _acumAr -= 1;
        if (vivasAr >= quer) break;
        _nascerAr(_e > 0, vel);
      }
    }

    // Banco: brasas a subir da faixa, mais com o nível.
    final querB = temFaixaBanco && banco > 0 ? min(maxBanco, 3 + (banco * 1.7).round()) : 0;
    if (querB > 0) {
      _acumBanco = min(3, _acumBanco + dt * querB / 1.7);
      while (_acumBanco >= 1) {
        _acumBanco -= 1;
        if (vivasBanco >= querB) break;
        _nascerBanco();
      }
    }
  }

  int _livre(int de, int ate) {
    for (var i = de; i < ate; i++) {
      if (_tipo[i] == _morta) return i;
    }
    return -1;
  }

  void _nascerAr(bool quente, double vel) {
    final i = _livre(0, maxAr);
    if (i < 0) return;
    final r = _r;
    _x[i] = r.nextDouble() * _w;
    _fase[i] = r.nextDouble() * 2 * pi;
    _idade[i] = 0;
    _giro[i] = (r.nextDouble() - 0.5) * 1.2;
    if (quente) {
      _tipo[i] = _quente;
      _y[i] = _h * (0.9 + r.nextDouble() * 0.14);
      _vy[i] = -vel * (0.7 + r.nextDouble() * 0.6);
      // Sobe até meio (entre 30 % e 55 % da altura) e apaga-se.
      _vida[i] = (_y[i] - _h * (0.3 + r.nextDouble() * 0.25)) / -_vy[i];
      _amp[i] = 3 + r.nextDouble() * 7;
      _tam[i] = 3.2 + r.nextDouble() * 3.6;
      _rgb[i] = r.nextDouble() < 0.35 ? 0xFFB98A : 0xFF7A3D;
    } else {
      _tipo[i] = r.nextDouble() < 0.3 ? _cristal : _gota;
      _y[i] = -_h * (0.02 + r.nextDouble() * 0.06);
      _vy[i] = vel * (0.6 + r.nextDouble() * 0.7);
      _vida[i] = (_h * (0.72 + r.nextDouble() * 0.25) - _y[i]) / _vy[i];
      _amp[i] = 2 + r.nextDouble() * 6;
      _tam[i] = _tipo[i] == _cristal ? 3.2 + r.nextDouble() * 3 : 1.6 + r.nextDouble() * 1.6;
      _rgb[i] = r.nextDouble() < 0.45 ? 0xDDF1FF : 0x5AB8FF;
    }
  }

  void _nascerBanco() {
    final i = _livre(maxAr, _n);
    if (i < 0) return;
    final r = _r;
    _tipo[i] = _brasa;
    _x[i] = _w / 2 + (r.nextDouble() - 0.5) * min(_w * 0.7, 120);
    _y[i] = _h - 58 + r.nextDouble() * 6;
    _vy[i] = -(14 + banco * 4) * (0.7 + r.nextDouble() * 0.6);
    _vida[i] = (18 + banco * 7 + r.nextDouble() * 14) / -_vy[i];
    _fase[i] = r.nextDouble() * 2 * pi;
    _amp[i] = 2 + r.nextDouble() * 3;
    _tam[i] = 1.8 + r.nextDouble() * 1.6;
    _idade[i] = 0;
    _rgb[i] = r.nextDouble() < 0.4 ? 0xFFC07A : 0xFF7A3D;
  }

  // ------------------------------------------------------------------ desenho

  static double _suave(double a, double b, double x) {
    final t = ((x - a) / (b - a)).clamp(0.0, 1.0);
    return t * t * (3 - 2 * t);
  }

  /// Onde estão o nome, o número e a linha "painel em": o efeito fica abaixo de ~35 % de opacidade.
  static double _banda(double y) => 1 - 0.55 * (_suave(6, 20, y) * (1 - _suave(140, 156, y)));

  void _poe(int k, int sprite, double x, double y, double raio, double rot, int rgb, double alfa) {
    final a = (alfa.clamp(0.0, 1.0) * 255).round();
    if (a == 0) {
      _cores[k] = 0;
      return;
    }
    final s = raio / 32;
    final c = cos(rot) * s, sn = sin(rot) * s;
    final o = k * 4;
    _rst[o] = c;
    _rst[o + 1] = sn;
    _rst[o + 2] = x - c * 32 + sn * 32;
    _rst[o + 3] = y - sn * 32 - c * 32;
    _rects[o] = sprite * 64.0;
    _rects[o + 1] = 0;
    _rects[o + 2] = sprite * 64.0 + 64;
    _rects[o + 3] = 64;
    _cores[k] = (a << 24) | rgb;
  }

  void _preencher() {
    final forca = _e.abs();
    final viva = 0.45 + 0.55 * forca;
    for (var i = 0; i < _n; i++) {
      final tipo = _tipo[i];
      if (tipo == _morta) {
        _cores[i] = 0;
        continue;
      }
      final u = _idade[i] / _vida[i];
      final y = _y[i];
      final x = _x[i] + sin(_fase[i] + _idade[i] * 1.4) * _amp[i];
      switch (tipo) {
        case _quente:
          final env = min(1.0, u / 0.18) * (1 - _suave(0.5, 1, u));
          _poe(i, 0, x, y, _tam[i], 0, _rgb[i], 0.78 * env * viva * _luz * _banda(y));
        case _gota || _cristal:
          final brilho = 0.62 + 0.38 * sin(_fase[i] * 3 + _idade[i] * 3.2);
          final env = min(1.0, u / 0.2) * (1 - _suave(0.7, 1, u)) * brilho;
          final cristal = tipo == _cristal;
          _poe(i, cristal ? 1 : 0, x, y, _tam[i], _fase[i] + _idade[i] * _giro[i], _rgb[i],
              (cristal ? 0.6 : 0.55) * env * viva * _luz * _banda(y));
        default: // brasa do banco
          final env = min(1.0, u / 0.15) * (1 - _suave(0.45, 1, u));
          _poe(i, 0, x, y, _tam[i], 0, _rgb[i], 0.75 * env * (0.5 + banco / 12));
      }
    }

    var k = _n;
    // Bafo: três manchas grandes e lentas, quentes em baixo (o calor a subir) ou frias em cima.
    final quente = _e > 0;
    for (var j = 0; j < 3; j++) {
      final x = _w * (0.18 + 0.32 * j) + sin(_t * 0.31 + j * 2.3) * _w * 0.1;
      final onda = sin(_t * (quente ? 0.7 : 0.45) + j * 1.9);
      final y = quente ? _h * (0.98 - 0.07 * onda) : _h * (0.02 + 0.05 * onda);
      _poe(k++, 0, x, y, _h * 0.42, 0, quente ? 0xFFA060 : 0x9BD3FF, (quente ? 0.2 : 0.16) * forca * _luz * (0.75 + 0.25 * onda));
    }
    // Geada nos cantos de cima, só com muito frio.
    final geada = ((-_e - 0.45) / 0.55).clamp(0.0, 1.0) * _luz;
    for (var canto = 0; canto < 2; canto++) {
      // Um véu branco-gelo no canto (afastado do arredondado da cabine), e os cristais por cima.
      _poe(k++, 0, canto == 0 ? 18 : _w - 18, 14, 34 + 30 * geada, 0, 0xCFEAFF, 0.3 * geada);
      for (var j = 0; j < _geadaPorCanto; j++) {
        final g = j * 4;
        final ang = _geada[g] * pi / 2;
        final d = _geada[g + 1] * (0.55 + 0.45 * geada);
        final x = canto == 0 ? cos(ang) * d : _w - cos(ang) * d;
        final y = sin(ang) * d;
        final brilho = 0.7 + 0.3 * sin(_geada[g + 3] + _t * 1.3);
        _poe(k++, 1, x, y, _geada[g + 2], _geada[g + 3], 0xDDF1FF, 0.55 * geada * brilho * _banda(y));
      }
    }
    // Calor a sair da faixa do banco.
    final calor = temFaixaBanco && banco > 0 ? (0.07 + 0.04 * banco) * (0.85 + 0.15 * sin(_t * 1.7)) : 0.0;
    _poe(k++, 0, _w / 2 - 30, _h - 66, 50, 0, 0xFF8A50, calor);
    _poe(k++, 0, _w / 2 + 30, _h - 66, 50, 0, 0xFF8A50, calor);
    // Pulsação: um clarão que nasce no botão e se apaga a crescer.
    final p = _pulso;
    final xb = _w / 2 + _pulsoSinal * 36;
    _poe(k++, 0, xb, alturaBotoes, 40 + (1 - p) * 230, 0, _pulsoSinal > 0 ? 0xFF8A50 : 0x6CC2FF, 0.34 * p);
  }
}

class _Pintor extends CustomPainter {
  _Pintor(this.sim) : super(repaint: sim);

  final Ambiente sim;

  static final ui.Image _atlas = _fazerAtlas();
  static final _pAtlas = Paint()..filterQuality = FilterQuality.low;
  static final _pTraco = Paint()
    ..style = PaintingStyle.stroke
    ..strokeCap = StrokeCap.round;
  static final _caminho = Path();

  /// Dois sprites brancos de 64 px: um ponto suave e um cristal de seis braços.
  static ui.Image _fazerAtlas() {
    final rec = ui.PictureRecorder();
    final c = Canvas(rec);
    const centro = Offset(32, 32);
    c.drawCircle(
      centro,
      32,
      Paint()
        ..shader = ui.Gradient.radial(centro, 32, const [Color(0xFFFFFFFF), Color(0xD9FFFFFF), Color(0x40FFFFFF), Color(0x00FFFFFF)], const [0, 0.16, 0.45, 1]),
    );
    c.translate(96, 32);
    c.drawCircle(Offset.zero, 12, Paint()..shader = ui.Gradient.radial(Offset.zero, 12, const [Color(0x66FFFFFF), Color(0x00FFFFFF)]));
    final braco = Paint()
      ..color = const Color(0xFFFFFFFF)
      ..strokeWidth = 4.5
      ..strokeCap = StrokeCap.round;
    final ramo = Paint()
      ..color = const Color(0xCCFFFFFF)
      ..strokeWidth = 3.2
      ..strokeCap = StrokeCap.round;
    for (var k = 0; k < 6; k++) {
      c.drawLine(Offset.zero, const Offset(0, -27), braco);
      c.drawLine(const Offset(0, -15), const Offset(-7, -22), ramo);
      c.drawLine(const Offset(0, -15), const Offset(7, -22), ramo);
      c.rotate(pi / 3);
    }
    return rec.endRecording().toImageSync(128, 64);
  }

  @override
  void paint(Canvas canvas, Size size) {
    sim._tamanho(size);
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    _tremor(canvas, size);
    sim._preencher();
    canvas.drawRawAtlas(_atlas, sim._rst, sim._rects, sim._cores, BlendMode.modulate, null, _pAtlas);
    _anel(canvas, size);
    canvas.restore();
  }

  /// Tremor de calor: fios finos e ondulados que sobem da parte de baixo e se apagam.
  void _tremor(Canvas canvas, Size s) {
    final forca = ((sim._e - 0.2) / 0.8).clamp(0.0, 1.0) * sim._luz;
    if (forca <= 0) return;
    const fios = 4;
    final vel = 0.28 + 0.12 * sim.ventilacao / Escala.ventMax;
    _pTraco.strokeWidth = 1.1;
    for (var k = 0; k < fios; k++) {
      final u = (sim._t * vel + k / fios) % 1.0;
      final comprido = s.height * 0.26;
      final base = s.height * (1.02 - 0.5 * u);
      final x0 = s.width * (0.14 + 0.24 * k) + sin(k * 2.1) * 8;
      final alfa = 0.11 * forca * sin(pi * u) * Ambiente._banda(base - comprido / 2);
      if (alfa < 0.004) continue;
      _caminho.reset();
      for (var j = 0; j <= 14; j++) {
        final y = base - comprido * j / 14;
        final x = x0 + sin(y * 0.06 + sim._t * 2.6 + k) * (2 + 1.5 * j / 14);
        j == 0 ? _caminho.moveTo(x, y) : _caminho.lineTo(x, y);
      }
      _pTraco.color = Cor.brasa.withValues(alpha: alfa);
      canvas.drawPath(_caminho, _pTraco);
    }
  }

  /// O anel da pulsação, a espalhar-se pela metade a partir do botão.
  void _anel(Canvas canvas, Size s) {
    final p = sim._pulso;
    if (p <= 0) return;
    final ida = Curves.easeOutQuad.transform(1 - p);
    final raio = 26 + ida * (s.width + s.height) * 0.6;
    final cor = sim._pulsoSinal > 0 ? Cor.brasa : Cor.gelo;
    final centro = Offset(s.width / 2 + sim._pulsoSinal * 36, sim.alturaBotoes);
    // Uma onda larga e suave com um fio mais nítido à frente.
    _pTraco
      ..strokeWidth = 22 * p + 4
      ..color = cor.withValues(alpha: 0.12 * p);
    canvas.drawCircle(centro, raio - 8, _pTraco);
    _pTraco
      ..strokeWidth = 1.2 + 1.4 * p
      ..color = cor.withValues(alpha: 0.32 * p);
    canvas.drawCircle(centro, raio, _pTraco);
  }

  @override
  bool shouldRepaint(_Pintor o) => o.sim != sim;
}
