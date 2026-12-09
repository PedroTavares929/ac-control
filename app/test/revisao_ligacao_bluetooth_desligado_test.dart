// Revisão da ligação: o Bluetooth do telemóvel desligado, com um carro conhecido. A religação automática
// (Controlador._procurarDeNovo, de 3 em 3 s) chama PainelBle.procurar, que chama FlutterBluePlus.turnOn: no Android
// isso abre o pedido do sistema "Permitir que a app ligue o Bluetooth?". Recusado, volta a abrir 3 s depois.
// ignore_for_file: depend_on_referenced_packages
import 'dart:async';
import 'dart:math';

import 'package:climatronic/controlo/controlador.dart';
import 'package:climatronic/controlo/favoritos.dart';
import 'package:climatronic/painel/ble.dart';
import 'package:climatronic/painel/misto.dart';
import 'package:climatronic/painel/simulado.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_blue_plus_platform_interface/flutter_blue_plus_platform_interface.dart';
import 'package:flutter_test/flutter_test.dart';

/// O Bluetooth do telemóvel desligado; quem usa a app recusa sempre o pedido para o ligar.
final class _BluetoothDesligado extends FlutterBluePlusPlatform {
  int pedidosParaLigar = 0;
  final _adaptador = StreamController<BmBluetoothAdapterState>.broadcast();
  final _respostaLigar = StreamController<BmTurnOnResponse>.broadcast();

  @override
  Stream<BmBluetoothAdapterState> get onAdapterStateChanged => _adaptador.stream;
  @override
  Stream<BmTurnOnResponse> get onTurnOnResponse => _respostaLigar.stream;
  @override
  Future<bool> isSupported(BmIsSupportedRequest request) async => true;
  @override
  Future<BmBluetoothAdapterState> getAdapterState(BmBluetoothAdapterStateRequest request) async =>
      BmBluetoothAdapterState(adapterState: BmAdapterStateEnum.off);
  @override
  Future<bool> turnOn(BmTurnOnRequest request) async {
    pedidosParaLigar++; // no Android: startActivityForResult(ACTION_REQUEST_ENABLE), o diálogo do sistema
    Timer(const Duration(seconds: 1), () => _respostaLigar.add(BmTurnOnResponse(userAccepted: false)));
    return true;
  }
}

void main() {
  test('Bluetooth desligado: o pedido para o ligar não se repete de 3 em 3 s depois de recusado', () {
    fakeAsync((a) {
      final p = _BluetoothDesligado();
      FlutterBluePlusPlatform.instance = p;
      final arq = ArquivoMemoria()..escrever('ultimo_dispositivo', 'AA:BB:CC:DD:EE:FF');
      final c = Controlador(link: PainelBle(), arquivo: arq);
      c.iniciar();
      a.elapse(const Duration(seconds: 60));
      expect(c.ligacao, EstadoLigacao.trancado);
      // Recusado uma vez, devia ficar à espera (por exemplo, do adapterState a "on") em vez de voltar a pedir.
      expect(p.pedidosParaLigar, lessThanOrEqualTo(1), reason: 'diálogos do sistema abertos num minuto');
    });
  });

  test('carro simulado trancado: a religação pede para ligar o Bluetooth do telemóvel', () {
    fakeAsync((a) {
      final p = _BluetoothDesligado();
      FlutterBluePlusPlatform.instance = p;
      final sim = PainelSimulado(random: Random(1), probFalha: 0)..trancar();
      final arq = ArquivoMemoria()..escrever('ultimo_dispositivo', PainelSimulado.id);
      final c = Controlador(link: PainelMisto(simulado: sim, real: PainelBle()), arquivo: arq);
      c.iniciar();
      a.elapse(const Duration(seconds: 30));
      expect(c.ligacao, EstadoLigacao.trancado);
      // O último carro é o simulado: o Bluetooth do telemóvel não faz falta para o encontrar.
      expect(p.pedidosParaLigar, 0, reason: 'diálogos do sistema abertos em 30 s');
    });
  });
}
