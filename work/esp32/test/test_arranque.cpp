// Teste em PC da configuração ao ligar o motor (arranque.h), contra um painel de mentira.
// Compilar (em work/esp32): g++ -std=c++17 -Wall -I ccb_sniffer -o <pasta temporária>/t test/test_arranque.cpp
#include <cstdio>
#include <cstring>
#include <cstdint>
#include <string>
#include <vector>
#include "arranque.h"
#include "painel_mentira.h"

static int falhas = 0;
#define VER(cond, ...) do { if (!(cond)) { falhas++; printf("FALHOU %s:%d: ", __FILE__, __LINE__); printf(__VA_ARGS__); printf("\n"); } } while (0)

static std::vector<std::string> registo;
static void guardarLog(const char *s) { registo.push_back(s); }
static bool noRegisto(const char *t) {
  for (auto &l : registo) if (l.find(t) != std::string::npos) return true;
  return false;
}

// Corre durante [dur] ms; devolve as teclas pedidas pela máquina e os momentos.
static std::vector<std::pair<uint32_t, int>> correr(MaquinaArranque &m, Painel &p, uint32_t &ms, uint32_t dur) {
  std::vector<std::pair<uint32_t, int>> teclas;
  for (uint32_t fim = ms + dur; ms < fim; ms += 20) {
    p.tick(ms);
    int kd = m.passo(p.c, ms, p.filaVazia(ms), p.rpm);
    if (kd) { p.fila.push_back(kd); teclas.push_back({ms, kd}); }
  }
  return teclas;
}

static ConfigArranque cfg(uint8_t esq, uint8_t dir, uint8_t vent, uint8_t mask = 0, uint8_t valor = 0, uint8_t b6 = 0,
                          uint8_t espera = 10) {
  uint8_t b[8] = {1, esq, dir, vent, mask, valor, b6, espera};
  return ConfigArranque::normalizar(b);
}

static MaquinaArranque nova(const ConfigArranque &c) {
  MaquinaArranque m;
  m.log = guardarLog;
  m.configurar(c);
  registo.clear();
  return m;
}

static void aplica_tudo() {
  // 23,0 °C dos dois lados (índice 15), AUTO, desembaciador de trás aceso.
  auto m = nova(cfg(15, 15, 0, 1 << 1, 1 << 1));
  Painel p; uint32_t ms = 1000;
  auto t = correr(m, p, ms, 60000);
  VER(!t.empty() && t.front().first >= 1000 + 10000, "a primeira tecla só depois dos 10 s (foi aos %u ms)", t.empty() ? 0 : t.front().first);
  VER(p.c.esq == 15 && p.c.dir == 15, "temperaturas %d/%d", p.c.esq, p.c.dir);
  VER(p.c.leds12 & P(1), "AUTO aceso");
  VER(p.c.leds12 & P(5), "desembaciador de trás aceso");
  VER(noRegisto("feito"), "registo diz feito");
  VER(!m.emCurso(), "acabou");
}

static void espera_curta() {
  auto m = nova(cfg(12, 255, 255, 0, 0, 0, 5));
  Painel p; uint32_t ms = 1000;
  auto t = correr(m, p, ms, 20000);
  // 2 s para dar o motor como ligado + 5 s de espera.
  VER(!t.empty() && t.front().first >= 8000 && t.front().first < 9000, "espera de 5 s (primeira tecla aos %u ms)",
      t.empty() ? 0 : t.front().first);
}

static void desligado_liga_primeiro() {
  auto m = nova(cfg(5, 255, 255));
  Painel p; p.c.ligado = 0; p.ledsReais = 0; p.c.leds12 = 0;
  uint32_t ms = 1000;
  auto t = correr(m, p, ms, 60000);
  VER(!t.empty() && t.front().second == 28, "primeiro Vent. + para ligar (foi KD%d)", t.empty() ? 0 : t.front().second);
  VER(p.c.ligado == 1, "ligado");
  VER(p.c.esq == 5, "condutor em 18,0 (índice %d)", p.c.esq);
}

static void distribuicao_primeiro_acende() {
  // Só os pés; quer só a cara.
  auto m = nova(cfg(255, 255, 255, (1 << 2) | (1 << 3) | (1 << 4), 1 << 3));
  Painel p; p.ledsReais = P(6); p.c.leds12 = P(6);
  uint32_t ms = 1000;
  auto t = correr(m, p, ms, 60000);
  VER(t.size() >= 2 && t[0].second == 17 && t[1].second == 18, "cara antes de pés");
  VER((p.c.leds12 & DIST) == P(7), "só a cara: %03X", p.c.leds12);
}

static void vent_manual_a_partir_do_auto() {
  auto m = nova(cfg(255, 255, 4));
  Painel p; uint32_t ms = 1000;
  correr(m, p, ms, 60000);
  VER(!(p.c.leds12 & P(1)), "saiu do AUTO");
  VER(p.c.fan == 4, "ventilação 4 (está %d)", p.c.fan);
}

static void vent_ate_1_nunca_desliga() {
  for (uint32_t atraso : {0u, 700u, 1300u, 2500u, 4000u}) {
    auto m = nova(cfg(255, 255, 1));
    Painel p; p.ventReal = 6; p.c.fan = 6; p.ledsReais = P(7); p.c.leds12 = P(7); p.atrasoVent = atraso;
    uint32_t ms = 1000;
    correr(m, p, ms, 60000);
    VER(p.c.ligado == 1, "atraso %u: continua ligado", atraso);
    if (atraso <= 1300) VER(p.c.fan == 1, "atraso %u: ventilação 1 (está %d)", atraso, p.c.fan);
    for (auto &h : p.historico) VER(!(h.first == 23 && h.second <= 1), "atraso %u: Vent. − carregado no nível 1", atraso);
  }
}

static void comando_cancela() {
  auto m = nova(cfg(20, 20, 255));
  Painel p; uint32_t ms = 1000;
  correr(m, p, ms, 11500);                         // já começou a aplicar
  VER(m.emCurso(), "está a aplicar");
  m.cancelar("tecla no painel");
  auto t = correr(m, p, ms, 20000);
  VER(t.empty(), "nada depois de cancelar (%zu teclas)", t.size());
  VER(noRegisto("cancelado: tecla no painel"), "registo diz porquê");
}

static void toques_ignorados_desiste() {
  auto m = nova(cfg(20, 255, 255));
  Painel p; p.lerToques = false;
  uint32_t ms = 1000;
  correr(m, p, ms, 70000);
  VER(!m.emCurso(), "desistiu");
  VER(noRegisto("40 s"), "registo diz que foram os 40 s");
}

static void leitura_255_nao_rearma() {
  auto m = nova(cfg(12, 255, 255));
  Painel p; uint32_t ms = 1000;
  correr(m, p, ms, 30000);
  VER(!m.emCurso() && p.c.esq == 12, "aplicado");
  p.c.esq = ClimaEstado::SEM_LEITURA;
  correr(m, p, ms, 200);
  p.c.esq = 10;                                    // alguém mudou à mão; o visor volta a ler-se
  auto t = correr(m, p, ms, 20000);
  VER(t.empty() && !m.emCurso(), "um 255 a meio não volta a aplicar");
}

static void motor_parado_rearma() {
  auto m = nova(cfg(12, 255, 255));
  Painel p; uint32_t ms = 1000;
  correr(m, p, ms, 30000);
  p.c.esq = 3;
  p.rpm = 0;                                       // motor desligado, ignição ligada
  correr(m, p, ms, 4000);
  VER(p.c.esq == 3, "com o motor parado não aplica");
  p.rpm = 800;                                     // volta a ligar
  correr(m, p, ms, 30000);
  VER(p.c.esq == 12, "voltou a aplicar no arranque seguinte (está %d)", p.c.esq);
}

static void motor_parado_pouco_tempo_nao_rearma() {
  auto m = nova(cfg(12, 255, 255));
  Painel p; uint32_t ms = 1000;
  correr(m, p, ms, 30000);
  p.c.esq = 3;
  p.rpm = 0;
  correr(m, p, ms, 2000);                          // menos de 3 s parado (ex.: o motor foi abaixo e voltou logo)
  p.rpm = 800;
  correr(m, p, ms, 30000);
  VER(p.c.esq == 3, "não volta a aplicar (está %d)", p.c.esq);
}

static void sem_can_nao_faz_nada() {
  auto m = nova(cfg(20, 20, 0));
  Painel p; p.rpm = -1;
  uint32_t ms = 1000;
  auto t = correr(m, p, ms, 60000);
  VER(t.empty() && !m.emCurso(), "sem CAN não aplica (%zu teclas)", t.size());
}

static void ignicao_sem_motor_nao_aplica() {
  auto m = nova(cfg(20, 20, 0));
  Painel p; p.rpm = 0;
  uint32_t ms = 1000;
  auto t = correr(m, p, ms, 60000);
  VER(t.empty(), "só com a ignição não aplica");
}

static void arranque_do_motor() {
  auto m = nova(cfg(20, 255, 255));
  Painel p; p.rpm = 0;
  uint32_t ms = 1000;
  correr(m, p, ms, 5000);                          // ignição ligada
  p.rpm = 250;                                     // motor de arranque
  auto t = correr(m, p, ms, 1000);
  VER(t.empty(), "o motor de arranque não conta");
  p.rpm = 780;                                     // a trabalhar (aos 7000 ms)
  t = correr(m, p, ms, 30000);
  VER(!t.empty() && t.front().first >= 7000 + 2000 + 10000, "2 s + 10 s depois de ligar (foi aos %u ms)",
      t.empty() ? 0 : t.front().first);
  VER(p.c.esq == 20, "aplicado (%d)", p.c.esq);
}

static void motor_desliga_a_meio_cancela() {
  auto m = nova(cfg(20, 20, 255));
  Painel p; uint32_t ms = 1000;
  correr(m, p, ms, 13500);                         // a aplicar
  VER(m.emCurso(), "está a aplicar");
  p.rpm = 0;
  correr(m, p, ms, 4000);
  VER(!m.emCurso() && noRegisto("motor desligado"), "cancelado com o motor desligado");
}

static void can_some_a_meio_continua() {
  auto m = nova(cfg(20, 20, 255));
  Painel p; uint32_t ms = 1000;
  correr(m, p, ms, 13500);
  p.rpm = -1;                                      // a CAN deixa de chegar: não bloqueia nem cancela
  correr(m, p, ms, 40000);
  VER(p.c.esq == 20 && p.c.dir == 20, "acabou sem a CAN (%d/%d)", p.c.esq, p.c.dir);
}

static void repouso_a_meio_cancela() {
  auto m = nova(cfg(20, 20, 255));
  Painel p; uint32_t ms = 1000;
  correr(m, p, ms, 11500);
  p.c.repouso = true;
  auto t = correr(m, p, ms, 1000);
  VER(!m.emCurso() && t.empty(), "o carro trancou: pára");
}

static void inativo_nao_faz_nada() {
  uint8_t b[8] = {0, 20, 20, 0, 0, 0, 0, 10};
  auto m = nova(ConfigArranque::normalizar(b));
  Painel p; uint32_t ms = 1000;
  auto t = correr(m, p, ms, 30000);
  VER(t.empty() && !m.emCurso(), "não fazer nada");
}

static void espera_limites() {
  uint8_t b[8] = {1, 255, 255, 255, 0, 0, 0, 0};
  VER(ConfigArranque::normalizar(b).esperaMs() == 10000, "0 vale 10 s");
  b[7] = 2; VER(ConfigArranque::normalizar(b).esperaMs() == 5000, "mínimo 5 s");
  b[7] = 200; VER(ConfigArranque::normalizar(b).esperaMs() == 60000, "máximo 60 s");
}

static void vent_2_para_1_com_visor_muito_atrasado() {
  // O caso da revisão: do 2 para o 1 com o visor 4 s (e 6 s) atrasado. Nunca um segundo Vent. − (desligava).
  for (uint32_t atraso : {4000u, 6000u}) {
    auto m = nova(cfg(255, 255, 1));
    Painel p; p.ventReal = 2; p.c.fan = 2; p.ledsReais = P(7); p.c.leds12 = P(7); p.atrasoVent = atraso;
    uint32_t ms = 1000;
    correr(m, p, ms, 60000);
    int menos = 0;
    for (auto &h : p.historico) {
      VER(!(h.first == 23 && h.second <= 1), "atraso %u: Vent. − carregado no nível 1", atraso);
      menos += h.first == 23;
    }
    VER(menos == 1, "atraso %u: um só Vent. − (foram %d)", atraso, menos);
    VER(p.c.ligado == 1, "atraso %u: continua ligado", atraso);
  }
}

static void desembaciar_em_todas_as_fases_dos_leds() {
  // Os bytes do favorito "Desembaciar" da app: desemb. frente e trás acesos, recirc. auto e recirculação apagadas.
  for (uint32_t fase : {0u, 200u, 400u, 600u, 800u}) {
    auto m = nova(cfg(255, 255, 255, (1 << 5) | (1 << 1) | (1 << 6), (1 << 5) | (1 << 1), 1));
    Painel p; p.faseLeds = fase;
    uint32_t ms = 1000;
    correr(m, p, ms, 60000);
    VER(p.c.leds12 & P(9), "fase %u: desembaciador da frente aceso", fase);
    VER(p.c.leds12 & P(5), "fase %u: desembaciador de trás aceso", fase);
    VER(noRegisto("feito"), "fase %u: feito sem falhas", fase);
  }
}

static void tecla_antes_do_motor_gasta_o_arranque() {
  auto m = nova(cfg(20, 255, 255));
  Painel p; p.rpm = 0;
  uint32_t ms = 1000;
  correr(m, p, ms, 2000);
  m.cancelar("tecla carregada no painel");        // quem conduz mexeu no painel com a ignição ligada
  p.rpm = 800;
  auto t = correr(m, p, ms, 30000);
  VER(t.empty(), "não aplica depois de o condutor mexer");
}

static void visor_ilegivel_60s_desiste() {
  auto m = nova(cfg(20, 255, 255));
  Painel p; p.c.esq = ClimaEstado::SEM_LEITURA;
  uint32_t ms = 1000;
  correr(m, p, ms, 65000);
  p.c.esq = 10;                                   // o visor só se lê 64 s depois de o motor ligar
  auto t = correr(m, p, ms, 30000);
  VER(t.empty(), "já não aplica");
  VER(noRegisto("o visor não se lê"), "registo diz porquê");
}

static void configuracao_nova_a_meio_cancela() {
  auto m = nova(cfg(20, 20, 255));
  Painel p; uint32_t ms = 1000;
  correr(m, p, ms, 5000);                         // a esperar
  VER(m.emCurso(), "à espera");
  uint32_t g = m.geracao;
  uint8_t nada[8] = {0, 20, 20, 255, 0, 0, 0, 10};
  m.configurar(ConfigArranque::normalizar(nada));
  auto t = correr(m, p, ms, 30000);
  VER(t.empty() && !m.emCurso() && m.geracao != g, "desativar a meio cancela (%zu teclas)", t.size());
}

static void geracao_muda_ao_cancelar_e_ao_acabar() {
  auto m = nova(cfg(12, 255, 255));
  Painel p; uint32_t ms = 1000;
  uint32_t g0 = m.geracao;
  correr(m, p, ms, 4000);
  uint32_t g1 = m.geracao;
  VER(g1 != g0, "novo arranque, nova geração");
  correr(m, p, ms, 30000);
  VER(!m.emCurso() && m.geracao != g1, "ao acabar muda (para os toques que sobrem na fila se deitarem fora)");
}

static void painel_calado_nao_mexe() {
  auto m = nova(cfg(20, 20, 255));
  Painel p; uint32_t ms = 1000;
  correr(m, p, ms, 13500);                        // a aplicar
  p.calado = true;                                // o painel deixa de falar (sem 5 V) e os valores ficam velhos
  correr(m, p, ms, 3500);
  VER(!m.emCurso() && noRegisto("painel sem dados"), "parou sem dados do painel");
  auto t = correr(m, p, ms, 10000);
  VER(t.empty(), "depois disso, nada (%zu)", t.size());
}

static void falhas_no_fim() {
  // ECON aceso pedido, mas o painel não liga o ECON (toques lidos, sem efeito): acaba com falhas, sem mentir.
  auto m = nova(cfg(255, 255, 255, 1 << 7, 1 << 7));
  Painel p; uint32_t ms = 1000;
  p.c.ligado = 1;
  correr(m, p, ms, 2000);
  p.lerToques = false;
  correr(m, p, ms, 60000);
  VER(noRegisto("acabou com falhas (KD12)") || noRegisto("40 s"), "registo diz o que faltou");
  VER(!noRegisto("feito:"), "não diz feito");
}

static void normalizar_bytes() {
  uint8_t a[8] = {7, 40, 26, 13, 0xFF, 0xFF, 6, 0};
  ConfigArranque c = ConfigArranque::normalizar(a);
  uint8_t esperado[8] = {0, 255, 26, 255, 0xFE, 0xFE, 0, 10};
  VER(!memcmp(c.b, esperado, 8), "normalizado: %02X %02X %02X %02X %02X %02X %02X %02X", c.b[0], c.b[1], c.b[2], c.b[3],
      c.b[4], c.b[5], c.b[6], c.b[7]);
  uint8_t b[8] = {1, 15, 15, 0, 2, 2, 3, 200};
  c = ConfigArranque::normalizar(b);
  VER(c.b[6] == 3 && c.b[7] == 60 && c.ativo(), "recirculação e espera máxima");
}

// Um Vent. − perdido (o painel não o leu) não passa para a viagem seguinte: com o motor parado 3 s, a guarda esquece-o.
static void vent_perdido_nao_passa_para_a_viagem_seguinte() {
  auto m = nova(cfg(255, 255, 2));
  Painel p; uint32_t ms = 1000;
  p.ventReal = p.c.fan = 3; p.ledsReais = p.c.leds12 = P(6);
  p.lerToques = false;                             // viagem 1: o único Vent. − (aos 13 s) perde-se: o visor fica no 3
  correr(m, p, ms, 16000);
  p.lerToques = true;
  VER(p.ventReal == 3 && m.guardaPropria.porConfirmar == 1 && !m.emCurso(), "viagem 1: Vent. − por mostrar");
  p.rpm = 0;
  correr(m, p, ms, 4000);                          // 8 s depois do Vent. −: ainda não é a regra dos 10 s
  VER(m.guardaPropria.porConfirmar == 0, "motor parado 3 s: esquecido");
  p.rpm = 800;
  correr(m, p, ms, 60000);
  VER(p.ventReal == 2, "viagem 2: chega ao 2 (está %d)", p.ventReal);
}

int main() {
  const char *nomes[] = {"aplica_tudo", "espera_curta", "desligado_liga_primeiro", "distribuicao_primeiro_acende",
                         "vent_manual_a_partir_do_auto", "vent_ate_1_nunca_desliga", "comando_cancela",
                         "toques_ignorados_desiste", "leitura_255_nao_rearma", "motor_parado_rearma",
                         "motor_parado_pouco_tempo_nao_rearma", "sem_can_nao_faz_nada", "ignicao_sem_motor_nao_aplica",
                         "arranque_do_motor", "motor_desliga_a_meio_cancela", "can_some_a_meio_continua",
                         "repouso_a_meio_cancela", "inativo_nao_faz_nada", "espera_limites",
                         "vent_2_para_1_com_visor_muito_atrasado", "desembaciar_em_todas_as_fases_dos_leds",
                         "tecla_antes_do_motor_gasta_o_arranque", "visor_ilegivel_60s_desiste",
                         "configuracao_nova_a_meio_cancela", "geracao_muda_ao_cancelar_e_ao_acabar",
                         "painel_calado_nao_mexe", "falhas_no_fim", "normalizar_bytes",
                         "vent_perdido_nao_passa_para_a_viagem_seguinte"};
  void (*testes[])() = {aplica_tudo, espera_curta, desligado_liga_primeiro, distribuicao_primeiro_acende,
                        vent_manual_a_partir_do_auto, vent_ate_1_nunca_desliga, comando_cancela,
                        toques_ignorados_desiste, leitura_255_nao_rearma, motor_parado_rearma,
                        motor_parado_pouco_tempo_nao_rearma, sem_can_nao_faz_nada, ignicao_sem_motor_nao_aplica,
                        arranque_do_motor, motor_desliga_a_meio_cancela, can_some_a_meio_continua,
                        repouso_a_meio_cancela, inativo_nao_faz_nada, espera_limites,
                        vent_2_para_1_com_visor_muito_atrasado, desembaciar_em_todas_as_fases_dos_leds,
                        tecla_antes_do_motor_gasta_o_arranque, visor_ilegivel_60s_desiste,
                        configuracao_nova_a_meio_cancela, geracao_muda_ao_cancelar_e_ao_acabar,
                        painel_calado_nao_mexe, falhas_no_fim, normalizar_bytes,
                        vent_perdido_nao_passa_para_a_viagem_seguinte};
  for (size_t i = 0; i < sizeof testes / sizeof *testes; i++) {
    testes[i]();
    printf("%s\n", nomes[i]);
  }
  printf(falhas ? "FALHAS: %d\n" : "OK\n", falhas);
  return falhas ? 1 : 0;
}
