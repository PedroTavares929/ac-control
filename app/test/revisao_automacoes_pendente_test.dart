import 'dart:math';

import 'package:climatronic/controlo/automacoes.dart';
import 'package:climatronic/controlo/controlador.dart';
import 'package:climatronic/controlo/favoritos.dart';
import 'package:climatronic/painel/modelo.dart';
import 'package:climatronic/painel/simulado.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';

/// O ESP32 verdadeiro do carro: um simulador com outro id.
class _Esp32 extends PainelSimulado {
  _Esp32() : super(random: Random(1), probFalha: 0);
  static const idEsp = 'AA:BB:CC:DD:EE:FF';

  @override
  Future<List<Dispositivo>> procurar({void Function(List<Dispositivo>)? aoEncontrar, bool pedirBluetooth = true}) async {
    await super.procurar();
    final r = [const Dispositivo(idEsp, 'Climatronic A4', -50)];
    aoEncontrar?.call(r);
    return r;
  }
}

Controlador _ligar(FakeAsync a, PainelSimulado s, ArquivoMemoria arq) {
  final c = Controlador(link: s, arquivo: arq);
  c.procurar();
  a.elapse(const Duration(seconds: 2));
  c.ligar(c.dispositivos.first);
  a.elapse(const Duration(seconds: 3));
  return c;
}

void main() {
  test('pendente para o ESP32 e só abrir o simulado pelo meio: o ESP32 recebe as automações do simulado', () {
    fakeAsync((a) {
      final arq = ArquivoMemoria();
      final sim = PainelSimulado(random: Random(1), probFalha: 0);
      // O simulado ficou com automações ligadas numa visita anterior.
      var c = _ligar(a, sim, arq);
      c.auto.mudar(const Automacoes(ligadas: {Automacao.arejar, Automacao.compressor}, fechoApp: true));
      a.elapse(const Duration(seconds: 1));
      c.esquecer();
      a.elapse(const Duration(seconds: 1));
      c.dispose();

      // O carro verdadeiro, tudo desligado. Sem ligação, o dono muda a duração do desembaciador.
      final esp = _Esp32();
      c = _ligar(a, esp, arq);
      expect(c.auto.config.ligadas, isEmpty);
      esp.trancar();
      a.elapse(const Duration(seconds: 1));
      c.auto.mudar(c.auto.config.copyWith(desembMin: 15));
      a.elapse(const Duration(seconds: 1));
      c.esquecer();
      a.elapse(const Duration(seconds: 1));
      c.dispose();

      // Só abrir o simulado, sem mexer em nada.
      c = _ligar(a, sim, arq);
      expect(c.auto.config.ligada(Automacao.arejar), isTrue); // a app adotou a do simulado
      c.esquecer();
      a.elapse(const Duration(seconds: 1));
      c.dispose();

      esp.destrancar();
      c = _ligar(a, esp, arq);
      a.elapse(const Duration(seconds: 2));
      // (Um record com um Set compara o Set por identidade: os dois ficam à parte.)
      expect(esp.automacoesGuardadas.ligadas, isEmpty, reason: 'as automações do simulado foram para o carro');
      expect(esp.automacoesGuardadas.fechoApp, isFalse, reason: 'o trancar pela app do simulado foi para o carro');
      expect(esp.automacoesGuardadas.desembMin, 15, reason: 'a escolha feita para o ESP32 perdeu-se');
      c.dispose();
      esp.fechar();
      sim.fechar();
    });
  });

  test('arranque (quando ligas o motor): pendente para o ESP32 e o simulado pelo meio', () {
    fakeAsync((a) {
      final arq = ArquivoMemoria();
      final sim = PainelSimulado(random: Random(1), probFalha: 0);
      var c = _ligar(a, sim, arq);
      c.escolherArranque(Favorito.exemplos.first.id); // o simulado aplica um favorito ao ligar o motor
      a.elapse(const Duration(seconds: 1));
      c.esquecer();
      a.elapse(const Duration(seconds: 1));
      c.dispose();

      final esp = _Esp32();
      c = _ligar(a, esp, arq);
      expect(c.arranqueId, isNull); // o ESP32 não faz nada
      esp.trancar();
      a.elapse(const Duration(seconds: 1));
      c.mudarEsperaArranque(20); // por enviar para o ESP32 (continua "não fazer nada")
      a.elapse(const Duration(seconds: 1));
      c.esquecer();
      a.elapse(const Duration(seconds: 1));
      c.dispose();

      c = _ligar(a, sim, arq);
      c.esquecer();
      a.elapse(const Duration(seconds: 1));
      c.dispose();

      esp.destrancar();
      c = _ligar(a, esp, arq);
      a.elapse(const Duration(seconds: 2));
      expect(esp.arranqueGuardado.ativo, isFalse, reason: 'o favorito do simulado foi para o carro');
      expect(esp.arranqueGuardado.esperaS, 20);
      c.dispose();
      esp.fechar();
      sim.fechar();
    });
  });

  test('uma mudança feita ligado ao simulado não apaga a escolha que espera pelo ESP32', () {
    fakeAsync((a) {
      final arq = ArquivoMemoria();
      final sim = PainelSimulado(random: Random(1), probFalha: 0);
      final esp = _Esp32();
      var c = _ligar(a, esp, arq);
      esp.trancar();
      a.elapse(const Duration(seconds: 1));
      c.auto.mudar(c.auto.config.copyWith(desembMin: 15)); // por enviar para o ESP32
      a.elapse(const Duration(seconds: 1));
      c.esquecer();
      a.elapse(const Duration(seconds: 1));
      c.dispose();

      c = _ligar(a, sim, arq);
      c.auto.ligar(Automacao.arejar, true); // vai para o simulado
      a.elapse(const Duration(seconds: 1));
      expect(sim.automacoesGuardadas.ligadas, {Automacao.arejar});
      expect(c.auto.porEnviar, isTrue); // a do ESP32 continua à espera
      c.esquecer();
      a.elapse(const Duration(seconds: 1));
      c.dispose();

      esp.destrancar();
      c = _ligar(a, esp, arq);
      a.elapse(const Duration(seconds: 2));
      expect(esp.automacoesGuardadas.desembMin, 15);
      expect(esp.automacoesGuardadas.ligadas, isEmpty);
      expect(c.auto.config.desembMin, 15); // o ecrã mostra o que este carro ficou a ter
      expect(c.auto.ligada(Automacao.arejar), isFalse);
      expect(c.auto.porEnviar, isFalse);
      c.dispose();
      esp.fechar();
      sim.fechar();
    });
  });
}
