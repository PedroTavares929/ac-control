import 'package:climatronic/controlo/estatisticas.dart';
import 'package:climatronic/painel/modelo.dart';
import 'package:flutter_test/flutter_test.dart';

EstadoPainel _painel() => const EstadoPainel(
    esq: 10, dir: 10, ventilacao: 3, ligado: true, leds: {Led.auto}, unidade: Unidade.c, bancos: {});

void main() {
  test('relógio acertado para trás a meio da viagem: o compressor não pode passar de 100 %', () {
    final t0 = DateTime(2026, 12, 9, 10);
    final g = GravadorViagem(t0);
    g.amostra(t0, painel: _painel()); // compressor a trabalhar a viagem toda
    // 50 min depois o telemóvel acerta a hora 30 min para trás (rede, ou o dono a mexer no relógio).
    g.amostra(t0.add(const Duration(minutes: 50)), painel: _painel());
    // A viagem acaba 10 min depois (60 min de viagem a sério); o relógio diz 10:30.
    final v = g.fechar(t0.add(const Duration(minutes: 30)));
    expect(v.duracao, greaterThanOrEqualTo(Estatisticas.minDuracao)); // fica guardada
    expect(v.compressor, lessThanOrEqualTo(1.0), reason: 'compressor ${(v.compressor * 100).round()} % do tempo');
  });

  test('relógio acertado para trás mais do que a viagem: a viagem não se perde nem passa de 100 %', () {
    final t0 = DateTime(2026, 12, 9, 10);
    final g = GravadorViagem(t0);
    g.amostra(t0, painel: _painel());
    g.amostra(t0.add(const Duration(minutes: 10)), painel: _painel());
    // O relógio volta 1 h para trás; a viagem continua mais 5 min (as amostras seguintes contam de novo).
    final atras = t0.subtract(const Duration(minutes: 50));
    g.amostra(atras, painel: _painel());
    final v = g.fechar(atras.add(const Duration(minutes: 5)));
    expect(v.duracao, const Duration(minutes: 15)); // o intervalo do salto não conta
    expect(v.inicio, t0); // a data de início continua a do relógio de parede
    expect(v.compressor, closeTo(1.0, 1e-9));
  });
}
