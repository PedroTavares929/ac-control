// Revisão final das correções do f7fc799.
import 'dart:math';

import 'package:climatronic/controlo/automacoes.dart';
import 'package:climatronic/controlo/controlador.dart';
import 'package:climatronic/controlo/favoritos.dart';
import 'package:climatronic/painel/simulado.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  for (final ms in const [1100, 1300]) { // 1300 ms: controlo (a escolha sem carro já tinha chegado ao carro)
    test('escolha sem carro a caminho do carro e outra feita a meio (ligado há ${ms - 1000} ms): a mais nova não se perde', () {
      fakeAsync((a) {
        final s = PainelSimulado(random: Random(1), probFalha: 0);
        final c = Controlador(link: s, arquivo: ArquivoMemoria());
        // Antes da primeira ligação (ou depois de esquecer o carro): escolha sem carro.
        c.auto.ligar(Automacao.compressor, true);
        a.elapse(const Duration(milliseconds: 100));
        expect(c.auto.porEnviar, isTrue);
        c.procurar();
        a.elapse(const Duration(seconds: 2));
        c.ligar(c.dispositivos.first); // ligado 1 s depois
        a.elapse(Duration(milliseconds: ms)); // a escolha sem carro está a ser escrita/lida
        expect(c.ligacao, EstadoLigacao.ligado);
        c.auto.ligar(Automacao.arejar, true); // mais uma, já com o carro
        a.elapse(const Duration(seconds: 3));
        expect(c.auto.config.ligadas, {Automacao.compressor, Automacao.arejar});
        expect(s.automacoesGuardadas.ligadas, {Automacao.compressor, Automacao.arejar},
            reason: 'o carro ficou com a escolha sem carro; porEnviar=${c.auto.porEnviar}; '
                'registo: ${c.registo.map((e) => e.texto).toList()}');
        c.dispose();
        s.fechar();
      });
    });
  }
}
