import 'dart:math';

import 'package:climatronic/controlo/automacoes.dart';
import 'package:climatronic/controlo/controlador.dart';
import 'package:climatronic/controlo/favoritos.dart';
import 'package:climatronic/painel/simulado.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';

/// Um ESP32 com automações em que a primeira leitura falha (o BLE devolve null numa exceção, ble.dart `_ler`).
class _LeituraFalhaUmaVez extends PainelSimulado {
  _LeituraFalhaUmaVez() : super(random: Random(1), probFalha: 0);
  var _falhou = false;

  @override
  Future<Automacoes?> lerAutomacoes() async {
    if (!_falhou) {
      _falhou = true;
      return null;
    }
    return super.lerAutomacoes();
  }
}

/// Grava bem, mas a leitura logo a seguir à escrita falha uma vez.
class _LeituraFalhaDepoisDeGravar extends PainelSimulado {
  _LeituraFalhaDepoisDeGravar() : super(random: Random(1), probFalha: 0);
  var _gravou = false;

  @override
  Future<bool> guardarAutomacoes(Automacoes a) async {
    _gravou = true;
    return super.guardarAutomacoes(a);
  }

  @override
  Future<Automacoes?> lerAutomacoes() async {
    if (_gravou) {
      _gravou = false;
      return null;
    }
    return super.lerAutomacoes();
  }
}

void main() {
  test('escreveu-se mas a leitura de volta falhou: "não confirmou", e as automações continuam lá', () {
    fakeAsync((a) {
      final s = _LeituraFalhaDepoisDeGravar();
      final c = Controlador(link: s, arquivo: ArquivoMemoria());
      final avisos = <String>[];
      c.avisos.listen(avisos.add);
      c.procurar();
      a.elapse(const Duration(seconds: 2));
      c.ligar(c.dispositivos.first);
      a.elapse(const Duration(seconds: 2));
      c.auto.ligar(Automacao.arejar, true);
      a.elapse(const Duration(seconds: 1));
      expect(avisos, [c.textos.autoNaoConfirmou]);
      expect(c.auto.suportadas, isTrue);
    });
  });

  test('uma leitura que falha uma vez ao ligar não é "firmware sem automações"', () {
    fakeAsync((a) {
      final s = _LeituraFalhaUmaVez();
      final c = Controlador(link: s, arquivo: ArquivoMemoria());
      c.procurar();
      a.elapse(const Duration(seconds: 2));
      c.ligar(c.dispositivos.first);
      a.elapse(const Duration(minutes: 5)); // a ligação continua
      expect(c.ligado, isTrue);
      expect(c.auto.suportadas, isNot(isFalse), reason: 'o separador das automações passa a "atualiza o firmware"');
    });
  });
}
