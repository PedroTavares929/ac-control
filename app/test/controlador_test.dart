import 'dart:async';
import 'dart:math';

import 'package:climatronic/controlo/arranque.dart';
import 'package:climatronic/controlo/controlador.dart';
import 'package:climatronic/controlo/favoritos.dart';
import 'package:climatronic/painel/link.dart';
import 'package:climatronic/painel/misto.dart';
import 'package:climatronic/painel/modelo.dart';
import 'package:climatronic/painel/simulado.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';

(Controlador, PainelSimulado) montar(FakeAsync a, {double falha = 0, int semente = 2, Arquivo? arquivo}) {
  final s = PainelSimulado(random: Random(semente), probFalha: falha);
  final c = Controlador(link: s, arquivo: arquivo ?? ArquivoMemoria());
  c.procurar();
  a.elapse(const Duration(seconds: 2));
  c.ligar(c.dispositivos.first);
  a.elapse(const Duration(seconds: 2));
  return (c, s);
}

bool noRegisto(Controlador c, String texto) => c.registo.any((e) => e.texto.contains(texto));

void main() {
  test('liga ao carro simulado', () {
    fakeAsync((a) {
      final (c, _) = montar(a);
      expect(c.ligacao, EstadoLigacao.ligado);
      expect(c.painel!.esq, 10);
    });
  });

  test('cliques rápidos em + somam-se e o painel chega lá', () {
    fakeAsync((a) {
      final (c, _) = montar(a);
      c.mudar(Campo.esq, 1);
      c.mudar(Campo.esq, 1);
      c.mudar(Campo.esq, 1);
      expect(c.valor(Campo.esq), 13);
      expect(c.aCaminho(Campo.esq), isTrue);
      a.elapse(const Duration(seconds: 3));
      expect(c.painel!.esq, 13);
      expect(c.alvos, isEmpty);
      expect(noRegisto(c, 'Condutor 20,5 °C → 22,0 °C: 3 toques'), isTrue);
    });
  });

  test('o pedido fica entre LO e HI', () {
    fakeAsync((a) {
      final (c, _) = montar(a);
      c.definir(Campo.esq, 40);
      expect(c.valor(Campo.esq), Escala.hi);
      c.definir(Campo.ventilacao, 0);
      expect(c.valor(Campo.ventilacao), 1);
      a.elapse(const Duration(seconds: 10));
    });
  });

  test('se o painel não lê as teclas, desiste e volta ao valor do painel', () {
    fakeAsync((a) {
      final (c, s) = montar(a);
      s.probFalha = 1;
      final avisos = <String>[];
      c.avisos.listen(avisos.add);
      c.mudar(Campo.esq, 2);
      a.elapse(const Duration(seconds: 10));
      expect(c.alvos, isEmpty);
      expect(c.valor(Campo.esq), 10);
      expect(avisos, ['O painel não chegou a 21,5 °C. Ficou em 20,5 °C.']);
    });
  });

  test('outra mão a mexer ao contrário durante a perseguição: ganha o painel', () {
    fakeAsync((a) {
      final (c, s) = montar(a);
      c.definir(Campo.esq, 20);
      a.elapse(const Duration(milliseconds: 500));
      s.carregarFisico(Kd.esqMenos);
      a.elapse(const Duration(seconds: 3));
      expect(c.alvos, isEmpty);
      expect(c.painel!.esq, lessThan(20));
      expect(noRegisto(c, 'Condutor mudado no painel'), isTrue);
    });
  });

  test('mudança no painel sem alvo fica no registo', () {
    fakeAsync((a) {
      final (c, s) = montar(a);
      s.carregarFisico(Kd.ventMais);
      a.flushMicrotasks();
      expect(noRegisto(c, 'Ventilação mudada no painel: 4 → 5'), isTrue);
    });
  });

  test('descer a ventilação até 1 nunca desliga, mesmo com toques perdidos', () {
    for (var semente = 0; semente < 15; semente++) {
      fakeAsync((a) {
        final (c, s) = montar(a, semente: semente);
        s.probFalha = 0.3;
        c.definir(Campo.ventilacao, 1);
        a.elapse(const Duration(seconds: 20));
        expect(c.painel!.ligado, isTrue, reason: 'semente $semente');
        if (c.alvos.isEmpty && !noRegisto(c, 'não chegou')) expect(c.painel!.ventilacao, 1);
      });
    }
  });

  test('carro trancado: limpa os alvos e volta a ligar sozinho quando destranca', () {
    fakeAsync((a) {
      final (c, s) = montar(a);
      c.definir(Campo.esq, 20);
      a.elapse(const Duration(milliseconds: 300));
      s.trancar();
      a.flushMicrotasks();
      expect(c.ligacao, EstadoLigacao.trancado);
      expect(c.alvos, isEmpty);
      a.elapse(const Duration(seconds: 10));
      expect(c.ligacao, EstadoLigacao.trancado);
      s.destrancar();
      a.elapse(const Duration(seconds: 6));
      expect(c.ligacao, EstadoLigacao.ligado);
    });
  });

  test('ao abrir a app liga sozinha ao último carro', () {
    fakeAsync((a) {
      final arq = ArquivoMemoria();
      montar(a, arquivo: arq);
      final s2 = PainelSimulado(random: Random(3), probFalha: 0);
      final c2 = Controlador(link: s2, arquivo: arq);
      c2.iniciar();
      a.elapse(const Duration(seconds: 4));
      expect(c2.ligacao, EstadoLigacao.ligado);
    });
  });

  test('igualar põe o passageiro igual ao condutor', () {
    fakeAsync((a) {
      final (c, _) = montar(a);
      c.definir(Campo.esq, 14);
      a.elapse(const Duration(seconds: 3));
      c.igualar();
      a.elapse(const Duration(seconds: 3));
      expect(c.painel!.dir, 14);
    });
  });

  test('calor máximo e frio máximo', () {
    fakeAsync((a) {
      final (c, _) = montar(a);
      c.maxCalor();
      expect(c.progresso?.nome, 'Calor máximo');
      a.elapse(const Duration(seconds: 15));
      expect(c.painel!.esq, Escala.hi);
      expect(c.painel!.dir, Escala.hi);
      expect(c.progresso, isNull);
      c.maxFrio();
      a.elapse(const Duration(seconds: 20));
      expect(c.painel!.esq, Escala.lo);
      expect(c.painel!.dir, Escala.lo);
    });
  });

  test('desligar e ligar', () {
    fakeAsync((a) {
      final (c, _) = montar(a);
      c.desligarClima();
      a.elapse(const Duration(seconds: 10));
      expect(c.painel!.ligado, isFalse);
      c.ligarClima();
      a.elapse(const Duration(seconds: 2));
      expect(c.painel!.ligado, isTrue);
    });
  });

  test('o LED muda logo no ecrã e passa a ser o do painel', () {
    fakeAsync((a) {
      final (c, _) = montar(a);
      c.tecla(Kd.econ);
      expect(c.led(Led.econ), isTrue);
      expect(c.painel!.leds, isNot(contains(Led.econ)));
      a.elapse(const Duration(milliseconds: 1300));
      expect(c.painel!.leds, contains(Led.econ));
      expect(c.ledACaminho(Led.econ), isFalse);
    });
  });

  test('favorito só com bancos não carrega em teclas', () {
    fakeAsync((a) {
      final (c, s) = montar(a);
      final antes = c.painel!;
      c.aplicar(const Favorito(id: 'b', nome: 'Bancos', bancos: {Lado.esq: 3}));
      a.elapse(const Duration(seconds: 3));
      expect(c.painel!.bancos[Lado.esq], const Banco(3, Dono.app));
      expect(c.painel!.esq, antes.esq);
      expect(c.painel!.ventilacao, antes.ventilacao);
      expect(c.painel!.leds, antes.leds);
      expect(s.ultimo!.bancos[Lado.dir], const Banco(0, Dono.comando));
    });
  });

  test('favorito em °C aplicado com o painel em °F usa a mesma posição', () {
    fakeAsync((a) {
      final (c, s) = montar(a);
      s.mudarUnidade();
      a.flushMicrotasks();
      c.aplicar(const Favorito(id: 't', nome: 'T', esq: 15));
      a.elapse(const Duration(seconds: 5));
      expect(c.painel!.unidade, Unidade.f);
      expect(c.painel!.esq, 15);
      expect(rotuloTemp(c.painel!.esq, Unidade.f), '74');
    });
  });

  test('favorito Manhã fria fica todo aplicado', () {
    fakeAsync((a) {
      final (c, _) = montar(a);
      c.aplicar(Favorito.exemplos[1]);
      a.elapse(const Duration(seconds: 30));
      final p = c.painel!;
      expect(p.esq, 15);
      expect(p.dir, 15);
      expect(p.auto, isTrue);
      expect(p.leds, contains(Led.desembTras));
      expect(p.bancos[Lado.esq]!.nivel, 4);
      expect(noRegisto(c, 'Manhã fria aplicado'), isTrue);
    });
  });

  // ------------------------------------------------------------------ arranque (configuração ao ligar o motor)

  test('escolher o arranque grava no carro; ao ligar o motor, o carro aplica sozinho depois da espera', () {
    fakeAsync((a) {
      final (c, s) = montar(a);
      c.escolherArranque('dia-de-calor');
      c.mudarEsperaArranque(5);
      a.elapse(const Duration(seconds: 1));
      expect(s.arranqueGuardado, Arranque.deFavorito(Favorito.exemplos[2], esperaS: 5));
      expect(c.arranquePorEnviar, isFalse);
      s.desligarMotor();
      a.elapse(const Duration(seconds: 2));
      s.ligarMotor();
      a.elapse(const Duration(seconds: 3));
      expect(s.ultimo?.esq ?? 10, isNot(5)); // ainda à espera
      a.elapse(const Duration(seconds: 30));
      expect(c.painel!.esq, 5);
      expect(c.painel!.dir, 5);
      expect(c.painel!.ventilacao, 8);
      expect(c.painel!.leds, contains(Led.recirc));
      expect(c.painel!.arranque, isFalse);
    });
  });

  test('não fazer nada: ao ligar o motor nada muda', () {
    fakeAsync((a) {
      final (c, s) = montar(a);
      c.escolherArranque(null);
      a.elapse(const Duration(seconds: 1));
      expect(s.arranqueGuardado.ativo, isFalse);
      final antes = c.painel!.esq;
      s.desligarMotor();
      a.elapse(const Duration(seconds: 2));
      s.ligarMotor();
      a.elapse(const Duration(seconds: 40));
      expect(c.painel!.esq, antes);
    });
  });

  test('mexer num botão durante a espera cancela o arranque', () {
    fakeAsync((a) {
      final (c, s) = montar(a);
      c.escolherArranque('dia-de-calor');
      a.elapse(const Duration(seconds: 1));
      s.desligarMotor();
      a.elapse(const Duration(seconds: 2));
      s.ligarMotor();
      a.elapse(const Duration(seconds: 2));
      s.carregarFisico(Kd.esqMais); // 10 → 11
      a.elapse(const Duration(seconds: 40));
      expect(c.painel!.esq, 11);
    });
  });

  test('destrancar não aplica o arranque: só o motor', () {
    fakeAsync((a) {
      final (c, s) = montar(a);
      c.escolherArranque('dia-de-calor');
      a.elapse(const Duration(seconds: 1));
      s.trancar();
      a.elapse(const Duration(seconds: 2));
      s.destrancar();
      a.elapse(const Duration(seconds: 40));
      expect(c.ligacao, EstadoLigacao.ligado);
      expect(c.painel!.esq, isNot(5));
      s.ligarMotor();
      a.elapse(const Duration(seconds: 30));
      expect(c.painel!.esq, 5);
    });
  });

  test('desligar o motor a meio cancela o arranque', () {
    fakeAsync((a) {
      final (c, s) = montar(a);
      c.escolherArranque('dia-de-calor');
      a.elapse(const Duration(seconds: 1));
      s.desligarMotor();
      s.ligarMotor();
      a.elapse(const Duration(seconds: 11)); // começou a aplicar
      s.desligarMotor();
      a.elapse(const Duration(seconds: 30));
      expect(c.painel!.arranque, isFalse);
      expect(c.painel!.esq, isNot(5));
    });
  });

  test('escolha feita enquanto a app lê o carro ao ligar não é apagada pela leitura', () {
    fakeAsync((a) {
      final s = PainelSimulado(random: Random(1), probFalha: 0);
      final c = Controlador(link: s, arquivo: ArquivoMemoria());
      c.procurar();
      a.elapse(const Duration(seconds: 2));
      c.ligar(c.dispositivos.first);
      a.elapse(const Duration(milliseconds: 1010)); // ligado; a leitura (60 ms) ainda a meio
      c.escolherArranque('dia-de-calor');
      a.elapse(const Duration(seconds: 2));
      expect(c.arranqueId, 'dia-de-calor');
      expect(s.arranqueGuardado, Arranque.deFavorito(Favorito.exemplos[2]));
      expect(c.arranquePorEnviar, isFalse);
    });
  });

  test('"outra configuração": mudar só a espera depois de reabrir a app não a apaga', () {
    fakeAsync((a) {
      final arq = ArquivoMemoria();
      final (c, s) = montar(a, arquivo: arq);
      const outra = Arranque(ativo: true, esq: 3, dir: 4, esperaS: 10);
      s.guardarArranque(outra); // gravada por outro meio (por exemplo, pela CAN)
      a.elapse(const Duration(seconds: 1));
      s.desligar();
      a.elapse(const Duration(seconds: 1));
      final c2 = Controlador(link: s, arquivo: arq);
      c2.procurar();
      a.elapse(const Duration(seconds: 2));
      c2.ligar(c2.dispositivos.first);
      a.elapse(const Duration(seconds: 2));
      expect(c2.arranqueId, Controlador.arranqueOutro);
      s.desligar();
      a.elapse(const Duration(seconds: 1));
      // A app reabre sem ligação e só muda a espera.
      final c3 = Controlador(link: s, arquivo: arq);
      c3.mudarEsperaArranque(20);
      a.elapse(const Duration(milliseconds: 100));
      c3.procurar();
      a.elapse(const Duration(seconds: 2));
      c3.ligar(c3.dispositivos.first);
      a.elapse(const Duration(seconds: 2));
      expect(s.arranqueGuardado, outra.comEspera(20));
      expect(c.ligacao, isNotNull);
    });
  });

  test('uma escolha por enviar para outro carro não vai para este', () {
    fakeAsync((a) {
      final arq = ArquivoMemoria()
        ..escrever('arranque_favorito', 'dia-de-calor')
        ..escrever('arranque_por_enviar', 'AA:BB:CC:DD:EE:FF');
      final s = PainelSimulado(random: Random(1), probFalha: 0);
      final c = Controlador(link: s, arquivo: arq);
      c.procurar();
      a.elapse(const Duration(seconds: 2));
      c.ligar(c.dispositivos.first);
      a.elapse(const Duration(seconds: 2));
      expect(s.arranqueGuardado.ativo, isFalse);
    });
  });

  test('escolha sem ligação vai na ligação seguinte', () {
    fakeAsync((a) {
      final arq = ArquivoMemoria();
      final s = PainelSimulado(random: Random(1), probFalha: 0);
      final c = Controlador(link: s, arquivo: arq);
      c.escolherArranque('manha-fria');
      a.elapse(const Duration(milliseconds: 100));
      expect(c.arranquePorEnviar, isTrue);
      c.procurar();
      a.elapse(const Duration(seconds: 2));
      c.ligar(c.dispositivos.first);
      a.elapse(const Duration(seconds: 2));
      expect(c.arranquePorEnviar, isFalse);
      expect(s.arranqueGuardado, Arranque.deFavorito(Favorito.exemplos[1]));
    });
  });

  test('ao ligar, mostra o que o carro tem guardado', () {
    fakeAsync((a) {
      final s = PainelSimulado(random: Random(1), probFalha: 0);
      final c1 = Controlador(link: s, arquivo: ArquivoMemoria());
      c1.procurar();
      a.elapse(const Duration(seconds: 2));
      c1.ligar(c1.dispositivos.first);
      a.elapse(const Duration(seconds: 2));
      c1.escolherArranque('dia-de-calor');
      a.elapse(const Duration(seconds: 1));
      s.desligar();
      a.elapse(const Duration(seconds: 1));
      // Outro telemóvel (sem nada guardado) liga ao mesmo carro.
      final c2 = Controlador(link: s, arquivo: ArquivoMemoria());
      c2.procurar();
      a.elapse(const Duration(seconds: 2));
      c2.ligar(c2.dispositivos.first);
      a.elapse(const Duration(seconds: 2));
      expect(c2.arranqueId, 'dia-de-calor');
      expect(c2.nomeArranque, 'Dia de calor');
    });
  });

  test('editar o favorito escolhido reenvia; apagá-lo passa a não fazer nada', () {
    fakeAsync((a) {
      final (c, s) = montar(a);
      c.escolherArranque('dia-de-calor');
      a.elapse(const Duration(seconds: 1));
      final f = Favorito.exemplos[2];
      c.guardarFavorito(Favorito(id: f.id, nome: f.nome, esq: 7, dir: 7, ventilacao: 6));
      a.elapse(const Duration(seconds: 1));
      expect(s.arranqueGuardado.esq, 7);
      c.apagarFavorito(f.id);
      a.elapse(const Duration(seconds: 1));
      expect(c.arranqueId, isNull);
      expect(s.arranqueGuardado.ativo, isFalse);
    });
  });

  test('favorito com bancos no arranque: os bancos ficam de fora e a app avisa', () {
    fakeAsync((a) {
      final (c, s) = montar(a);
      final avisos = <String>[];
      c.avisos.listen(avisos.add);
      c.escolherArranque('manha-fria');
      a.elapse(const Duration(seconds: 1));
      expect(avisos.single, contains('bancos'));
      expect(s.arranqueGuardado.bytes()[1], 15);
    });
  });

  test('temporizador desliga o banco; mexer no comando cancela-o', () {
    fakeAsync((a) {
      final (c, s) = montar(a);
      c.banco(Lado.esq, 5);
      a.elapse(const Duration(milliseconds: 200));
      c.temporizador(Lado.esq, 10);
      a.elapse(const Duration(minutes: 9));
      expect(c.painel!.bancos[Lado.esq]!.nivel, 5);
      a.elapse(const Duration(minutes: 1, seconds: 1));
      expect(c.painel!.bancos[Lado.esq]!.nivel, 0);
      expect(c.fimTemporizador, isEmpty);

      c.banco(Lado.dir, 4);
      a.elapse(const Duration(milliseconds: 200));
      c.temporizador(Lado.dir, 5);
      s.mexerComando(Lado.dir, 2);
      a.flushMicrotasks();
      expect(c.fimTemporizador.containsKey(Lado.dir), isFalse);
    });
  });

  test('favoritos guardam-se e voltam a ler-se', () {
    fakeAsync((a) {
      final arq = ArquivoMemoria();
      final (c, _) = montar(a, arquivo: arq);
      final f = c.atualComoFavorito('meu', 'O meu');
      c.guardarFavorito(f);
      a.flushMicrotasks();
      final c2 = Controlador(link: PainelSimulado(), arquivo: arq);
      final lido = c2.favoritos.firstWhere((x) => x.id == 'meu');
      expect(lido.esq, f.esq);
      expect(lido.auto, isTrue);
      expect(lido.bancos, f.bancos);
      expect(lido.leds, f.leds);
    });
  });

  // ------------------------------------------------------------------ correções da revisão (2026-12-07)

  test('a descer a ventilação até 1, o Climatronic nunca se desliga pelo caminho', () {
    for (var semente = 0; semente < 20; semente++) {
      fakeAsync((a) {
        final (c, s) = montar(a, semente: semente);
        s.probFalha = 0.3;
        var desligou = false;
        s.estado.listen((e) => desligou |= !e.ligado);
        c.definir(Campo.ventilacao, 1);
        a.elapse(const Duration(seconds: 20));
        expect(desligou, isFalse, reason: 'semente $semente');
      });
    }
  });

  test('+ e − rápidos: o toque nosso a caminho não passa por outra mão', () {
    fakeAsync((a) {
      final (c, _) = montar(a);
      c.mudar(Campo.esq, 1);
      a.elapse(const Duration(milliseconds: 20));
      c.mudar(Campo.esq, -1);
      a.elapse(const Duration(seconds: 4));
      expect(c.painel!.esq, 10);
      expect(c.alvos, isEmpty);
      expect(noRegisto(c, 'mudado no painel'), isFalse);
    });
  });

  test('mudar de carro a meio de um favorito não rebenta', () {
    fakeAsync((a) {
      final (c, _) = montar(a);
      c.aplicar(const Favorito(id: 'b2', nome: 'Dois bancos', esq: 20, bancos: {Lado.esq: 3, Lado.dir: 5}));
      a.elapse(const Duration(milliseconds: 500));
      c.esquecer();
      a.elapse(const Duration(seconds: 30));
      expect(c.ligacao, EstadoLigacao.semCarro);
      expect(c.progresso, isNull);
    });
  });

  test('favorito só com a cara, a partir dos pés: fica só a cara', () {
    fakeAsync((a) {
      final (c, s) = montar(a);
      s.carregarFisico(Kd.pes);
      a.elapse(const Duration(seconds: 2));
      expect(c.painel!.leds.intersection(Led.distribuicao), {Led.pes});
      c.aplicar(const Favorito(id: 'f', nome: 'Cara', leds: {Led.face: true, Led.pes: false, Led.paraBrisas: false}));
      a.elapse(const Duration(seconds: 10));
      expect(c.painel!.leds.intersection(Led.distribuicao), {Led.face});
    });
  });

  test('favorito com ventilação manual sai do AUTO, mesmo com o nível igual', () {
    fakeAsync((a) {
      final (c, _) = montar(a);
      expect(c.painel!.auto, isTrue);
      final v = c.painel!.ventilacao;
      c.aplicar(Favorito(id: 'm', nome: 'Manual', ventilacao: v));
      a.elapse(const Duration(seconds: 10));
      expect(c.painel!.auto, isFalse);
      expect(c.painel!.ventilacao, v);
      expect(noRegisto(c, 'Manual aplicado'), isTrue);
    });
  });

  test('favorito que desliga o banco cancela o temporizador desse banco', () {
    fakeAsync((a) {
      final (c, _) = montar(a);
      c.banco(Lado.esq, 5);
      a.elapse(const Duration(milliseconds: 200));
      c.temporizador(Lado.esq, 5);
      c.aplicar(const Favorito(id: 'z', nome: 'Sem bancos', bancos: {Lado.esq: 0}));
      a.elapse(const Duration(seconds: 2));
      expect(c.fimTemporizador.containsKey(Lado.esq), isFalse);
    });
  });

  test('a ligação cai durante o ligar automático: continua a tentar', () {
    fakeAsync((a) {
      final arq = ArquivoMemoria();
      montar(a, arquivo: arq); // fica guardado como último carro
      final s2 = PainelSimulado(random: Random(5), probFalha: 0);
      final c2 = Controlador(link: s2, arquivo: arq);
      c2.iniciar();
      a.elapse(const Duration(milliseconds: 1700)); // procura feita, a ligar
      s2.trancar(); // cai antes de o ligar acabar
      a.elapse(const Duration(seconds: 5));
      expect(c2.ligacao, EstadoLigacao.trancado);
      s2.destrancar();
      a.elapse(const Duration(seconds: 10));
      expect(c2.ligacao, EstadoLigacao.ligado);
    });
  });

  test('carro simulado lembrado liga mesmo com o Bluetooth sem funcionar', () {
    fakeAsync((a) {
      final arq = ArquivoMemoria()..escrever('ultimo_dispositivo', PainelSimulado.id);
      final misto = PainelMisto(simulado: PainelSimulado(random: Random(1), probFalha: 0), real: _SemBluetooth());
      final c = Controlador(link: misto, arquivo: arq);
      c.iniciar();
      a.elapse(const Duration(seconds: 6));
      expect(c.ligacao, EstadoLigacao.ligado);
    });
  });

  test('um estado antigo não confirma um LED pedido antes de o toque acabar', () {
    fakeAsync((a) {
      final (c, s) = montar(a);
      c.tecla(Kd.econ);
      c.tecla(Kd.econ); // o segundo pedido quer o ECON apagado, como já está no painel
      s.carregarFisico(Kd.ventMais); // um estado novo, com o ECON ainda apagado
      a.flushMicrotasks();
      expect(c.ledACaminho(Led.econ), isTrue);
      a.elapse(const Duration(seconds: 3));
      expect(c.painel!.leds, isNot(contains(Led.econ)));
      expect(c.ledACaminho(Led.econ), isFalse);
    });
  });
  test('ventilação de 2 para 1 com o visor atrasado: só um Vent. −', () {
    fakeAsync((a) {
      final l = _LinkRoteiro(ventilacao: 2, atrasoVisor: const Duration(milliseconds: 700));
      final c = Controlador(link: l, arquivo: ArquivoMemoria());
      c.ligar(const Dispositivo('r', 'Roteiro', -50));
      a.elapse(const Duration(milliseconds: 100));
      c.definir(Campo.ventilacao, 1);
      a.elapse(const Duration(seconds: 5));
      expect(l.enviados.where((k) => k == Kd.ventMenos).length, 1);
      expect(l.estadoAtual.ligado, isTrue);
      expect(l.estadoAtual.ventilacao, 1);
    });
  });

  test('ligar à mão e o carro tranca durante o ligar: volta à lista com o aviso', () {
    fakeAsync((a) {
      final sim = PainelSimulado(random: Random(1), probFalha: 0);
      final misto = PainelMisto(simulado: sim, real: _SemBluetooth());
      final c = Controlador(link: misto, arquivo: ArquivoMemoria());
      c.procurar();
      a.elapse(const Duration(seconds: 2));
      c.ligar(c.dispositivos.firstWhere((d) => d.id == PainelSimulado.id));
      a.elapse(const Duration(milliseconds: 300));
      sim.trancar();
      a.elapse(const Duration(seconds: 3));
      expect(c.ligacao, EstadoLigacao.semCarro);
      expect(c.erroProcura, isNotNull);
    });
  });

}

/// Um "Bluetooth" que falha sempre a procurar (para o modo misto).
class _SemBluetooth with SemCarro implements PainelLink {
  @override
  Future<List<Dispositivo>> procurar({void Function(List<Dispositivo>)? aoEncontrar, bool pedirBluetooth = true}) async => throw Exception('sem Bluetooth');
  @override
  Future<void> ligar(String id) async {}
  @override
  Future<void> desligar() async {}
  @override
  Future<bool> toque(int kd) async => false;
  @override
  Future<bool> manter(int kd) async => false;
  @override
  void largar() {}
  @override
  Future<void> banco(Lado lado, int nivel) async {}
  @override
  Future<Arranque?> lerArranque() async => null;
  @override
  Future<bool> guardarArranque(Arranque a) async => false;
  @override
  Stream<EstadoPainel> get estado => const Stream.empty();
  @override
  Stream<Ligacao> get ligacao => const Stream.empty();
  @override
  EstadoPainel? get ultimo => null;
  @override
  void fechar() {}
}

/// Um painel de roteiro: o toque acaba logo (como a fila do ESP32 a esvaziar) e o visor só muda
/// [atrasoVisor] depois. Serve para provar a guarda da ventilação no 1.
class _LinkRoteiro with SemCarro implements PainelLink {
  _LinkRoteiro({required int ventilacao, required this.atrasoVisor})
      : estadoAtual = EstadoPainel(
          esq: 10,
          dir: 10,
          ventilacao: ventilacao,
          ligado: true,
          leds: const {},
          unidade: Unidade.c,
          bancos: const {},
        );

  final Duration atrasoVisor;
  EstadoPainel estadoAtual;
  final List<int> enviados = [];
  final _estado = StreamController<EstadoPainel>.broadcast();
  final _ligacao = StreamController<Ligacao>.broadcast();

  @override
  Future<List<Dispositivo>> procurar({void Function(List<Dispositivo>)? aoEncontrar, bool pedirBluetooth = true}) async => const [];
  @override
  Future<void> ligar(String id) async {
    _ligacao.add(Ligacao.ligado);
    _estado.add(estadoAtual);
  }

  @override
  Future<void> desligar() async {}
  @override
  Future<bool> toque(int kd) async {
    enviados.add(kd);
    if (kd == Kd.ventMenos) {
      Timer(atrasoVisor, () {
        estadoAtual = estadoAtual.ventilacao <= 1
            ? estadoAtual.copyWith(ligado: false)
            : estadoAtual.copyWith(ventilacao: estadoAtual.ventilacao - 1);
        _estado.add(estadoAtual);
      });
    }
    return true;
  }

  @override
  Future<bool> manter(int kd) async => true;
  @override
  void largar() {}
  @override
  Future<void> banco(Lado lado, int nivel) async {}
  @override
  Future<Arranque?> lerArranque() async => null;
  @override
  Future<bool> guardarArranque(Arranque a) async => false;
  @override
  Stream<EstadoPainel> get estado => _estado.stream;
  @override
  Stream<Ligacao> get ligacao => _ligacao.stream;
  @override
  EstadoPainel? get ultimo => estadoAtual;
  @override
  void fechar() {}
}
