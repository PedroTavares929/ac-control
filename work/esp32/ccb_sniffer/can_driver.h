// Reinstalar o driver TWAI (CAN) a partir de qualquer estado, sem a biblioteca ESP32-TWAI-CAN: o TwaiCAN::end() dela
// chama twai_stop(), que falha em bus-off, devolve false e deixa a marca "instalado" presa; daí em diante o begin()
// falha sempre e o CAN fica morto até reiniciar. O .ino só usa da biblioteca o readFrame/writeFrame (que chamam
// diretamente o twai_receive/twai_transmit).
// Sem Arduino: o .ino dá um D com as funções twai_*; o teste em PC (test/test_fecho.cpp) dá um driver de mentira.
//   D::estado(uint8_t &e) -> false sem driver instalado (twai_get_status_info)
//   D::parar() (twai_stop: só a correr)   D::desinstalar() (twai_driver_uninstall: parado ou em bus-off)
//   D::instalar(bool normal) (twai_driver_install)   D::comecar() (twai_start: só parado)   D::esperar(ms)
#pragma once
#include <stdint.h>

enum EstadoCan : uint8_t { CAN_PARADO, CAN_A_CORRER, CAN_BUS_OFF, CAN_A_RECUPERAR };   // a ordem do twai_state_t
static constexpr int CAN_SEM_DRIVER = -1;

// Desinstala (se houver driver) e instala de novo, a correr no modo pedido. antes = o estado em que estava (ou
// CAN_SEM_DRIVER). Se falhar, fica sem driver sempre que possível (um estado conhecido para a tentativa seguinte).
template <class D> bool canReinstalar(D &d, bool normal, int &antes) {
  uint8_t e;
  antes = d.estado(e) ? e : CAN_SEM_DRIVER;
  if (antes != CAN_SEM_DRIVER) {
    // A recuperar (de um bus-off): acaba parado ao fim de 128 × 11 bits recessivos; espera até 200 ms.
    for (int i = 0; i < 20 && e == CAN_A_RECUPERAR; i++) {
      d.esperar(10);
      if (!d.estado(e)) e = CAN_PARADO;
    }
    if (e == CAN_A_CORRER) d.parar();
    // Parado ou em bus-off: o twai_driver_uninstall aceita os dois (em bus-off não se passa pelo twai_stop).
    if (d.estado(e) && !d.desinstalar()) return false;
  }
  if (!d.instalar(normal)) return false;
  if (d.comecar()) return true;
  d.desinstalar();
  return false;
}

// Sem driver, em bus-off ou parado (canUp falso ou a instalação falhou): o .ino reinstala no modo pedido, no máximo a
// cada ESPERA_MS.
struct RetomaCan {
  static constexpr uint32_t ESPERA_MS = 3000;
  bool houve = false; uint32_t ultima = 0;

  bool precisa(int estado, uint32_t ms) const {
    return estado != CAN_A_CORRER && (!houve || ms - ultima >= ESPERA_MS);
  }
  void tentou(uint32_t ms) { houve = true; ultima = ms; }
};
