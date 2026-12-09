// Revisão da ligação: o ESP32 que está no carro tem a v12 antiga (commit dbf44cf). Nessa versão:
//  - ConfigAutomacoes::normalizar faz `c.b[0] = in[0] & 0x1F` (o bit 5, "permitir trancar", não existe e cai);
//  - codificarCarro não tem o bit 4 do B5 (porta do condutor trancada): vem sempre a 0;
//  - comandoTecla aceita [0, 3] / [0, 4] sempre, sem olhar para o bit 5.
// O simulado copia o HEAD (bit 5 guardado, bit 4 posto), por isso os testes existentes não veem isto.
import 'dart:math';

import 'package:climatronic/controlo/automacoes.dart';
import 'package:climatronic/controlo/controlador.dart';
import 'package:climatronic/controlo/favoritos.dart';
import 'package:climatronic/painel/carro.dart';
import 'package:climatronic/painel/simulado.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';

/// O simulado com o comportamento BLE da v12 antiga (dbf44cf).
class _SimV12Antiga extends PainelSimulado {
  _SimV12Antiga() : super(random: Random(1), probFalha: 0);

  /// As automações como a v12 antiga as grava e devolve (bits 5–7 do B0 a 0).
  List<int>? _gravado;

  /// As portas no carro (o 0x381 muda, mas a v12 antiga não o põe no "carro").
  bool portasNoCarro = false;

  /// O módulo de conforto não obedece (por exemplo, a trama não chegou): nada muda.
  bool fechoMudo = false;

  @override
  Future<Automacoes?> lerAutomacoes() async {
    final a = await super.lerAutomacoes();
    if (a == null) return null;
    final b = _gravado ?? a.bytes();
    return Automacoes.deBytes([b[0] & 0x1F, ...b.skip(1)]);
  }

  @override
  Future<bool> guardarAutomacoes(Automacoes a) async {
    final ok = await super.guardarAutomacoes(a.copyWith(fechoApp: true)); // a v12 antiga obedece sempre ao fecho
    if (ok) _gravado = [a.bytes()[0] & 0x1F, ...a.bytes().skip(1)];
    return ok;
  }

  /// Com a ignição ligada o ESP32 continua com energia depois de trancar: a ligação não cai.
  @override
  Future<bool> trancarPortas() async {
    portasNoCarro = true;
    return true;
  }

  @override
  Future<bool> destrancarPortas() async {
    if (!fechoMudo) portasNoCarro = false;
    return true;
  }

  /// O "carro" da v12 antiga: B5 bit 4 sempre a 0.
  @override
  Stream<DadosCarro> get carro => super.carro.map((d) => DadosCarro.deBytes([...d.bytes().take(5), d.bytes()[5] & 0x0F, ...d.bytes().skip(6)])!);

  @override
  DadosCarro? get ultimoCarro {
    final d = super.ultimoCarro;
    return d == null ? null : DadosCarro.deBytes([...d.bytes().take(5), d.bytes()[5] & 0x0F, ...d.bytes().skip(6)]);
  }
}

(Controlador, _SimV12Antiga, List<String>) _montar(FakeAsync a, {Arquivo? arquivo}) {
  final s = _SimV12Antiga();
  final c = Controlador(link: s, arquivo: arquivo ?? ArquivoMemoria());
  final avisos = <String>[];
  c.avisos.listen(avisos.add);
  c.procurar();
  a.elapse(const Duration(seconds: 2));
  c.ligar(c.dispositivos.first);
  a.elapse(const Duration(seconds: 2));
  return (c, s, avisos);
}

void main() {
  test('v12 antiga: ligar "Permitir trancar" não deixa as automações por confirmar nem avisa a cada ligação', () {
    fakeAsync((a) {
      final (c, s, avisos) = _montar(a);
      expect(c.ligado, isTrue);
      expect(avisos, isEmpty);
      c.permitirPortas(true);
      a.elapse(const Duration(seconds: 1));
      final depoisDeLigar = [...avisos];
      // Desliga e volta a ligar (por exemplo, sair do carro e voltar).
      c.link.desligar();
      a.elapse(const Duration(seconds: 1));
      c.ligar(c.dispositivos.first);
      a.elapse(const Duration(seconds: 3));
      final depoisDeReligar = avisos.length - depoisDeLigar.length;
      // E uma mudança qualquer de outra automação, que a v12 antiga grava bem.
      final antes = avisos.length;
      c.auto.ligar(Automacao.desembaciador, true);
      a.elapse(const Duration(seconds: 1));
      final aoMudarOutra = avisos.length - antes;
      expect(depoisDeLigar, isEmpty);
      expect(depoisDeReligar, 0);
      expect(aoMudarOutra, 0);
      expect(c.auto.porEnviar, isFalse);
      expect(s.automacoesGuardadas.ligada(Automacao.desembaciador), isTrue);
      s.fechar();
    });
  });

  test('v12 antiga: sem o bit "trancada", o estado das portas não aparece e trancar fica sem confirmação', () {
    fakeAsync((a) {
      final (c, s, _) = _montar(a);
      c.permitirPortas(true);
      a.elapse(const Duration(seconds: 1));
      ResultadoPortas? r;
      c.portas(trancar: true).then((v) => r = v);
      a.elapse(Controlador.confirmacaoPortas + const Duration(seconds: 2));
      expect(s.portasNoCarro, isTrue); // a v12 antiga trancou mesmo
      // A v12 antiga não diz se trancou: não se inventa um "destrancadas" nem um "confirmado".
      expect(c.auto.portasConhecidas, isFalse);
      expect(r, ResultadoPortas.semConfirmacao);
      s.fechar();
    });
  });

  test('v12 antiga: destrancar dá "confirmado" logo, mesmo que nada mude', () {
    fakeAsync((a) {
      final (c, s, _) = _montar(a);
      c.permitirPortas(true);
      a.elapse(const Duration(seconds: 1));
      s.portasNoCarro = true; // trancadas por dentro, com a ignição ligada
      s.fechoMudo = true; // e o destrancar não chega às portas
      ResultadoPortas? r;
      c.portas(trancar: false).then((v) => r = v);
      a.elapse(Controlador.confirmacaoPortas + const Duration(seconds: 1));
      // Ninguém confirmou nada: o "carro" da v12 antiga diz sempre "destrancada".
      expect(r, ResultadoPortas.semConfirmacao);
      s.fechar();
    });
  });
}
