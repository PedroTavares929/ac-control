import 'package:climatronic/controlo/automacoes.dart';
import 'package:climatronic/painel/carro.dart';
import 'package:climatronic/painel/modelo.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('"carro" (ed530005)', () {
    test('descodifica exterior, interior, água, velocidade, bancos e bits', () {
      // 8,5 °C lá fora, 21,0 °C dentro, água 62 °C, 37 km/h, condutor 3 / passageiro 1,
      // motor e vidro aberto com CAN, a desembaciar e a arejar.
      final d = DadosCarro.deBytes([117, 142, 102, 37, 3 | (1 << 3), 1 | 4 | 8, (1 << 2) | (1 << 4), 9])!;
      expect(d.exterior, 8.5);
      expect(d.interior, 21.0);
      expect(d.agua, 62);
      expect(d.velocidade, 37);
      expect(d.bancos, {Lado.esq: 3, Lado.dir: 1});
      expect(d.motor, isTrue);
      expect(d.porta, isFalse);
      expect(d.vidro, isTrue);
      expect(d.temCan, isTrue);
      expect(d.aCorrer, {ACorrer.desembaciador, ACorrer.arejar});
      expect(d.contador, 9);
      expect(d.temTemperaturas, isTrue);
    });

    test('temperaturas abaixo de zero e água fria', () {
      final d = DadosCarro.deBytes([90, 0, 35, 0, 0, 0, 0, 0])!;
      expect(d.exterior, -5.0);
      expect(d.interior, -50.0);
      expect(d.agua, -5);
      expect(d.velocidade, 0);
    });

    test('255 = sem dados', () {
      final d = DadosCarro.deBytes([255, 255, 255, 255, 255, 0, 0, 0])!;
      expect(d.exterior, isNull);
      expect(d.interior, isNull);
      expect(d.agua, isNull);
      expect(d.velocidade, isNull);
      expect(d.bancos, isNull);
      expect(d.temCan, isFalse);
      expect(d.temTemperaturas, isFalse);
    });

    test('menos de 8 bytes é ignorado', () {
      expect(DadosCarro.deBytes([1, 2, 3]), isNull);
      expect(DadosCarro.deBytes(const []), isNull);
    });

    test('B5 bit 4: porta do condutor trancada', () {
      expect(DadosCarro.deBytes([255, 255, 255, 255, 255, 8 | 16, 0, 0])!.trancado, isTrue);
      expect(DadosCarro.deBytes([255, 255, 255, 255, 255, 8, 0, 0])!.trancado, isFalse);
      expect(const DadosCarro(temCan: true, trancado: true).bytes()[5], 8 | 16);
    });

    test('bytes → DadosCarro → bytes dá o mesmo', () {
      const b = [117, 142, 102, 37, 11, 13 | 16, 17, 200];
      expect(DadosCarro.deBytes(b)!.bytes(), b);
      const sem = [255, 255, 255, 255, 255, 0, 0, 0];
      expect(DadosCarro.deBytes(sem)!.bytes(), sem);
    });
  });

  group('automações (ed530006)', () {
    test('por omissão: tudo desligado e os valores do design', () {
      expect(const Automacoes().bytes(), [0, 60, 55, 10, 10, 62, 78, 85]);
    });

    test('bits das automações no B0', () {
      final a = const Automacoes().copyWith(ligadas: {Automacao.aquecimento, Automacao.favoritoTemp, Automacao.arejar});
      expect(a.bytes()[0], 1 | 8 | 16);
      expect(Automacoes.deBytes(a.bytes()), a);
    });

    test('B0 bit 5: permitir trancar e destrancar, desligado por omissão e fora das automações', () {
      expect(const Automacoes().fechoApp, isFalse);
      final a = const Automacoes().copyWith(fechoApp: true);
      expect(a.bytes()[0], 1 << 5);
      expect(a.ligadas, isEmpty);
      final de = Automacoes.deBytes(a.bytes())!;
      expect(de.fechoApp, isTrue);
      expect(de, a);
      expect(de, isNot(const Automacoes()));
      expect(Automacoes.deBytes([0x20 | 4, 60, 55, 10, 10, 62, 78, 85])!.ligadas, {Automacao.compressor});
      expect(Automacoes.deBytes([0xC0, 60, 55, 10, 10, 62, 78, 85])!.bytes()[0], 0); // bits 6 e 7 fora
    });

    test('valores com °C + 50', () {
      const a = Automacoes(desembAbaixo: -3, frioAbaixo: 10, quenteAcima: 30, arejarAcima: 40);
      final b = a.bytes();
      expect(b[2], 47);
      expect(b[5], 60);
      expect(b[6], 80);
      expect(b[7], 90);
      final de = Automacoes.deBytes(b)!;
      expect(de.desembAbaixo, -3);
      expect(de.frioAbaixo, 10);
      expect(de.quenteAcima, 30);
      expect(de.arejarAcima, 40);
    });

    test('normaliza como o firmware: bits desconhecidos fora e cada byte nos seus limites', () {
      final a = Automacoes.deBytes([0xFF, 0, 255, 0, 255, 0, 255, 0])!;
      expect(a.ligadas, Automacao.values.toSet());
      expect(a.fechoApp, isTrue);
      expect(a.bytes(), [0x3F, 20, 100, 1, 60, 0, 100, 0]);
      final b = Automacoes.deBytes([0, 200, 250, 99, 1, 120, 51, 60])!;
      expect(b.aguaLiberta, 110);
      expect(b.desembAbaixo, 50);
      expect(b.desembMin, 30);
      expect(b.portaSeg, 3);
      expect(b.frioAbaixo, 50);
      expect(b.quenteAcima, 50); // nunca abaixo do frio
      expect(b.arejarAcima, 10);
    });

    test('quente abaixo do frio: fica igual ao frio', () {
      final a = Automacoes.deBytes([0, 60, 55, 10, 10, 70, 65, 85])!;
      expect(a.frioAbaixo, 20);
      expect(a.quenteAcima, 20);
    });

    test('bytes errados', () {
      expect(Automacoes.deBytes([1, 2]), isNull);
    });

    test('a normalizada é o que o ESP32 devolve', () {
      const a = Automacoes(desembMin: 90, aguaLiberta: 5);
      expect(a.normalizada.desembMin, 30);
      expect(a.normalizada.aguaLiberta, 20);
      expect(a, a.normalizada); // os bytes já vão dentro dos limites
    });
  });
}
