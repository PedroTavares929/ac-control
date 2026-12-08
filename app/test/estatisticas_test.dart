import 'package:climatronic/controlo/estatisticas.dart';
import 'package:climatronic/controlo/favoritos.dart';
import 'package:climatronic/painel/carro.dart';
import 'package:climatronic/painel/modelo.dart';
import 'package:flutter_test/flutter_test.dart';

Viagem v(DateTime i, {double? ext, double? a, double c = 0.5, int min = 20}) =>
    Viagem(inicio: i, duracao: Duration(minutes: min), extInicio: ext, minAte60: a, compressor: c);

EstadoPainel painel({bool ligado = true, Set<Led> leds = const {Led.auto}}) => EstadoPainel(
    esq: 10, dir: 10, ventilacao: 3, ligado: ligado, leds: leds, unidade: Unidade.c, bancos: const {});

void main() {
  final agora = DateTime(2026, 12, 8, 12);

  test('fica com as 300 mais recentes', () {
    final vs = [for (var k = 0; k < 350; k++) v(agora.subtract(Duration(hours: k)))];
    final r = Estatisticas.podar(vs, agora);
    expect(r.length, 300);
    expect(r.last.inicio, agora);
    expect(r.first.inicio, agora.subtract(const Duration(hours: 299)));
  });

  test('apaga as de há mais de 12 meses', () {
    final vs = [
      v(DateTime(2025, 12, 7)), // 12 meses e um dia
      v(DateTime(2025, 12, 9)),
      v(DateTime(2026, 6, 1)),
    ];
    final r = Estatisticas.podar(vs, agora);
    expect(r.map((x) => x.inicio), [DateTime(2025, 12, 9), DateTime(2026, 6, 1)]);
  });

  test('juntar guarda, ignora viagens curtas e volta a ler', () async {
    final arq = ArquivoMemoria();
    await Estatisticas.juntar(arq, 'viagens', v(agora, ext: 3, a: 6), agora);
    await Estatisticas.juntar(arq, 'viagens', v(agora, min: 1), agora);
    final lidas = Estatisticas.ler(arq, 'viagens');
    expect(lidas.length, 1);
    expect(lidas.single.extInicio, 3);
    expect(lidas.single.minAte60, 6);
    expect(lidas.single.duracao, const Duration(minutes: 20));
  });

  test('arquivo estragado: começa de novo', () {
    final arq = ArquivoMemoria()..escrever('viagens', '{não é json');
    expect(Estatisticas.ler(arq, 'viagens'), isEmpty);
  });

  test('gravador: minutos até 60 °C desde o arranque, compressor só com o Climatronic ligado', () {
    final t0 = agora;
    final g = GravadorViagem(t0);
    g.amostra(t0, painel: painel(ligado: false), carro: const DadosCarro(exterior: 2, interior: 5, agua: 10));
    // Motor arranca 2 min depois; o Climatronic liga ao mesmo tempo.
    final t1 = t0.add(const Duration(minutes: 2));
    g.amostra(t1, painel: painel(), carro: const DadosCarro(exterior: 2, interior: 5, agua: 12, motor: true));
    final t2 = t1.add(const Duration(minutes: 6));
    g.amostra(t2, carro: const DadosCarro(exterior: 3, interior: 18, agua: 61, motor: true));
    final t3 = t2.add(const Duration(minutes: 2));
    g.amostra(t3, painel: painel(leds: {Led.econ, Led.recirc}));
    final r = g.fechar(t3.add(const Duration(minutes: 10)));
    expect(r.duracao, const Duration(minutes: 20));
    expect(r.minAte60, 6);
    expect(r.extInicio, 2);
    expect(r.extFim, 3);
    expect(r.intInicio, 5);
    expect(r.intFim, 18);
    expect(r.compressor, closeTo(8 / 20, 1e-9)); // ligado e sem ECON de t1 a t3
    expect(r.recirc, closeTo(10 / 20, 1e-9));
  });

  test('gravador: motor já quente ou sem água = sem minutos até 60 °C', () {
    final g = GravadorViagem(agora)..amostra(agora, carro: const DadosCarro(agua: 80, motor: true));
    expect(g.fechar(agora.add(const Duration(minutes: 5))).minAte60, isNull);
    final h = GravadorViagem(agora)..amostra(agora, carro: const DadosCarro(exterior: 4));
    expect(h.fechar(agora.add(const Duration(minutes: 5))).minAte60, isNull);
  });

  test('resumo por faixa exterior', () {
    final vs = [
      v(agora, ext: 1, a: 6, c: 0),
      v(agora, ext: 4, a: 8, c: 0.2),
      v(agora, ext: 30, c: 0.9),
      v(agora),
    ];
    final f = Estatisticas.porFaixa(vs);
    expect(f.length, 2);
    expect((f[0].de, f[0].ate, f[0].viagens, f[0].minAte60), (0, 5, 2, 7.0));
    expect(f[0].compressor, closeTo(0.1, 1e-9));
    expect((f[1].de, f[1].ate, f[1].minAte60), (25, null, null));
    expect(Estatisticas.parteDoTempo(vs, (x) => x.compressor), closeTo(1.6 / 4, 1e-9));
  });
}
