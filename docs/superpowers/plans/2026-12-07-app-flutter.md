# App Flutter do Climatronic (simulada): plano de implementação

> **For agentic workers:** REQUIRED SUB-SKILL: Use superpowers:subagent-driven-development (recommended) or superpowers:executing-plans to implement this plan task-by-task. Steps use checkbox (`- [ ]`) syntax for tracking.

**Goal:** app Android em Flutter que procura, "liga" e comanda um Climatronic simulado, com o design "cabine vista de cima" e todas as funções do spec.

**Architecture:** três camadas: `PainelLink` (interface; `PainelSimulado` agora), `Controlador` (`ChangeNotifier`: alvos, atalhos, favoritos, temporizadores, registo) e ecrãs. O tempo passa sempre por `Timer` e `clock.now()`, para os testes correrem com `fake_async`.

**Tech Stack:** Flutter 3.50.2 / Dart 3.14, Android, `shared_preferences`, `clock`; dev: `fake_async`. Fonte Archivo (variável, OFL) em assets.

**Spec:** `docs/superpowers/specs/2026-12-07-app-flutter-design.md`

## Global Constraints

- **Pasta e ids:** `app/`, `--platforms=android`, nome "Climatronic", id `pt.accontrol.climatronic`.
- **Pacotes:** só os de cima; gestão de estado com `ChangeNotifier`.
- **Escala:** índice 0–26 (0 = LO, 1–25 = 16,0–28,0 °C em passos de 0,5 ou 60–84 °F, 26 = HI); ventilação 1–12; bancos 0–6.
- **Teclas (KD):**
  - 11 Recirc., 12 ECON, 13 Recirc. auto, 14 Desemb. frente;
  - 16 Para-brisas, 17 Face, 18 Pés, 19 Desemb. trás;
  - 21/22 Esq. +/−, 23 Vent. −, 24 AUTO esq.;
  - 26/27 Dir. +/−, 28 Vent. +, 29 AUTO dir.
- **LEDs (posição 1–12):** 1 e 4 AUTO, 5 Desemb. trás, 6 Pés, 7 Face, 8 Para-brisas, 9 Desemb. frente, 10 Recirc. auto, 11 ECON, 12 Recirc.
- **Tempos:** toque = manter 80–120 ms + 160 ms de pausa; fila de 16; LEDs publicados a cada 1 s; procura 1,5 s; ligação 1 s.
- **Alvos:** no máximo 4 toques por volta; desiste ao fim de 2 voltas sem avançar ou de 5 s; nunca carrega em Vent. − no nível 1 ao perseguir; o LED pedido vale no máximo 2 s.
- **Paleta:** Cabine `#18202B`, Consola `#222C3A`, Gelo `#5AB8FF`, Morno `#E9E4DA`, Brasa `#FF7A3D`, Tinta `#F2F4F7`, Névoa `#8C99AB`.
- **Texto e toque:** pt-PT, sem maiúsculas nas etiquetas, alvos ≥ 48 dp, respeitar a opção de reduzir animações.
- **Verificação:** `flutter analyze` limpo e `flutter test` verde. Sem commits até o dono pedir.

## Review Focus

1. **Cliques rápidos em − / + e arrastar sem parar:** os pedidos somam-se, o ecrã nunca fica preso num valor que o painel não vai mostrar, e cada pedido é limitado a LO/HI.
2. **Ligação perdida a meio de uma perseguição ou de um favorito:** os alvos caem, aparece "Carro trancado" e, ao voltar a ligar, a app recomeça limpa.
3. **Outra mão a mexer enquanto a app persegue um valor:** ganha o painel.
4. **Ventilação a descer até 1 com toques não lidos:** nunca desliga o Climatronic sem querer.
5. **Favorito em °C com o painel em °F, e favorito com campos desmarcados:** mostra o valor na unidade do painel e só mexe no que está marcado.

---

### Task 1: projeto, modelo e escala

**Files:**
- Create: `app/` (`flutter create`), `app/lib/painel/modelo.dart`, `app/assets/fonts/Archivo.ttf`, `app/test/modelo_test.dart`

**Interfaces:**
- Produces:
  - `enum Lado {esq, dir}`, `enum Campo {esq, dir, ventilacao}`, `enum Unidade {c, f}`, `enum Dono {comando, app}`;
  - `abstract final class Kd` com as constantes das teclas; `enum Led` com `posicao`;
  - `String rotuloTemp(int i, Unidade u)` → "LO", "21,5", "70", "HI";
  - `class Banco {int nivel; Dono dono}`;
  - `class EstadoPainel` (imutável, `copyWith`): `esq`, `dir`, `ventilacao`, `ligado`, `Set<Led> leds`, `unidade`, `Map<Lado, Banco> bancos`, `repouso`.

- [ ] **Step 1:** criar o projeto, juntar `shared_preferences` e `clock` (e `fake_async` como dev), e declarar a Archivo variável em `pubspec.yaml`.
- [ ] **Step 2:** escrever os testes de `rotuloTemp`: 0→LO, 1→16,0, 12→21,5, 25→28,0, 26→HI; em °F 1→60, 25→84.
- [ ] **Step 3:** implementar e confirmar que os testes passam.

### Task 2: PainelLink e PainelSimulado

**Files:**
- Create: `app/lib/painel/link.dart`, `app/lib/painel/simulado.dart`, `app/test/simulado_test.dart`

**Interfaces:**
- Produces:
  - `abstract class PainelLink`:
    - `Future<List<Dispositivo>> procurar()`, `Future<void> ligar(String id)`, `Future<void> desligar()`;
    - `Future<bool> toque(int kd)` (true = o painel leu); `Future<void> manter(int kd)`, `Future<void> largar()`;
    - `Future<void> banco(Lado l, int nivel)`;
    - `Stream<EstadoPainel> get estado`, `Stream<Ligacao> get ligacao` (`enum Ligacao {desligado, aLigar, ligado, perdida}`);
    - `void fechar()`.
  - `class PainelSimulado implements PainelLink` com `double probFalha`, `trancar()`, `destrancar()`, `carregarFisico(int kd)`, `mexerComando(Lado l, int nivel)`, `mudarUnidade()`.

- [ ] **Step 1:** escrever os testes (`fakeAsync`):
  - temperatura limitada a 0 e 26;
  - Vent. − no 1 desliga e apaga os LEDs, mantendo o visor; Vent. + e AUTO ligam;
  - AUTO acende os LEDs 1 e 4 e apaga a distribuição; distribuição e ventilação ± apagam o AUTO;
  - Desemb. frente guarda e repõe o estado anterior;
  - recirculação e recirc. auto apagam-se uma à outra;
  - AUTO mantido 3 s iguala o outro lado;
  - o LED só aparece no `estado` publicado no ciclo de 1 s;
  - o toque leva 240–280 ms, com fila de 16;
  - `probFalha = 1` devolve false e não muda nada;
  - `trancar()` emite `perdida`;
  - `mexerComando` põe o banco com dono `comando`.
- [ ] **Step 2:** implementar o simulador. As regras assumidas são as do spec. Com o Climatronic desligado, só AUTO, Vent. +, Desemb. frente e temperatura ± fazem alguma coisa. O último botão de distribuição aceso não se apaga. Em AUTO, a ventilação deriva ±1 a cada ~8 s para 3 + |média − 12| / 3 (limitada a 2–8).
- [ ] **Step 3:** correr `flutter test`: tem de passar.

### Task 3: Controlador

**Files:**
- Create: `app/lib/controlo/controlador.dart`, `app/lib/controlo/favoritos.dart`, `app/test/controlador_test.dart`

**Interfaces:**
- Consumes: `PainelLink`, `EstadoPainel`.
- Produces: `class Controlador extends ChangeNotifier`:
  - estado: `ligacao`, `dispositivos`, `painel`, `Map<Campo,int> alvos`, `int valor(Campo)` (alvo ou painel), `bool aCaminho(Campo)`, `bool led(Led)` (pedido ou painel), `Progresso? progresso`, `String? aviso`, `List<EntradaRegisto> registo`, `Map<Lado, DateTime> fimTemporizador`, `List<Favorito> favoritos`, `String? favoritoAoLigar`;
  - ações: `procurar()`, `ligar(Dispositivo)`, `mudar(Campo, int delta)`, `definir(Campo, int indice)`, `tecla(int kd)`, `manter(int kd)`, `largar()`, `banco(Lado, int)`, `temporizador(Lado, int? minutos)`, `igualar()`, `maxCalor()`, `maxFrio()`, `ligarClima()`, `desligarClima()`, `aplicar(Favorito)`, `guardarFavorito(Favorito)`, `apagarFavorito(String id)`.
  - `class Favorito` com campos opcionais `esq`, `dir`, `ventilacao` (int? ou `auto`), `Set<Led>? leds`, `Map<Lado,int>? bancos`, e `toJson`/`fromJson`.

- [ ] **Step 1:** escrever os testes (`fakeAsync` + simulador com `probFalha = 0`, salvo indicação):
  - 3 cliques rápidos em + somam 3 e o painel chega lá;
  - com `probFalha = 1`, desiste e mostra o aviso "O painel não chegou a …";
  - `carregarFisico(21)` a meio de uma perseguição de `esq` larga o alvo;
  - descer a ventilação de 5 para 1 nunca desliga, mesmo com `probFalha = 0.3`;
  - `trancar()` limpa os alvos e passa a `perdida`, e `destrancar()` volta a ligar sozinho;
  - `igualar()` põe `dir` = `esq`;
  - favorito só com `bancos` não toca em teclas;
  - favorito em °C aplicado com o painel em °F usa o mesmo índice;
  - o temporizador desliga o banco aos N min e cancela com `mexerComando`.
- [ ] **Step 2:** implementar, passando para Dart `mudar_alvo`, `volta`, `executar`, `largar_alvo` e `on_key_press` do `painel_live.py`.
- [ ] **Step 3:** correr `flutter test`: tem de passar.

### Task 4: ecrã principal e ligação (ponto de controlo com o dono)

**Files:**
- Create: `app/lib/ui/tema.dart`, `app/lib/ui/ecra_ligar.dart`, `app/lib/ui/ecra_clima.dart`, `app/lib/ui/cabine.dart`, `app/lib/ui/ventilacao.dart`, `app/lib/ui/distribuicao.dart`, `app/lib/main.dart`

- [ ] **Step 1:** construir o tema, a cabine (duas metades com a cor da temperatura, arrastar e − / +, banco desenhado de cima com 6 fios que acendem em brasa), a ventilação, a distribuição (figura sentada com setas), os interruptores e o ligar/desligar.
- [ ] **Step 2:** `flutter analyze` limpo; `flutter run` no Pixel; captura com `adb exec-out screencap -p`, autocrítica, e mostrar ao dono.

### Task 5: favoritos, registo, temporizador e simulador

**Files:**
- Create: `app/lib/ui/ecra_favoritos.dart`, `app/lib/ui/ecra_registo.dart`, `app/lib/ui/folha_banco.dart`, `app/lib/ui/folha_simulador.dart`; Modify: `ecra_clima.dart`

- [ ] **Step 1:** construir os ecrãs e as folhas: editor de favorito com campos marcáveis, "aplicar ao ligar", o registo, o temporizador por banco e o simulador (toque longo no estado da ligação).
- [ ] **Step 2:** `flutter analyze`, `flutter test`, instalar no Pixel e capturar cada ecrã.

### Task 6: revisão final

- [ ] Revisão independente (codex review), corrigir o que for real e voltar a correr as verificações.
