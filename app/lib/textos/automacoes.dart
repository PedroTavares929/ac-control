// Os textos das automações, do "carro" e das estatísticas, todos juntos para a tradução.

import '../controlo/automacoes.dart';
import '../painel/carro.dart';

String _n(num v, {int casas = 1}) {
  final s = v.toStringAsFixed(casas).replaceAll('.', ',');
  return casas > 0 && s.endsWith(',0') ? s.substring(0, s.length - 2) : s;
}

abstract final class TxAuto {
  // ------------------------------------------------------------------ avisos e registo
  static const naoTemAutomacoes = 'O ESP32 ainda não tem as automações: precisa de firmware novo.';
  static const naoConfirmouAutomacoes = 'O carro não confirmou as automações. Vão outra vez na próxima ligação.';
  static const naoConfirmouTemp = 'O carro não confirmou o favorito frio ou quente. Vai outra vez na próxima ligação.';
  static String registoAutomacoes(int ligadas) =>
      ligadas == 0 ? 'Automações: todas desligadas' : 'Automações: $ligadas ${ligadas == 1 ? 'ligada' : 'ligadas'}';
  static String registoTemp(ArranqueTemp t, String? nome) => 'Favorito ${nomeTemp(t)}: ${nome ?? 'não fazer nada'}';
  static String registoACorrer(ACorrer a, bool comecou) => '${comecou ? 'O carro começou' : 'O carro acabou'}: ${nomeACorrer(a)}';

  // ------------------------------------------------------------------ clima
  static const lado = 'lá fora';
  static const dentro = 'dentro';
  static const agua = 'água';
  static const bancoDoCarro = 'Banco aquecido, nível que vem do carro';
  static const bancoDoCarroCurto = 'no carro';
  static const abreVidros = 'Abre os vidros um minuto para sair o ar quente.';
  static String aCorrer(ACorrer a) => 'O carro está a ${switch (a) {
        ACorrer.arranque => 'aplicar o arranque',
        ACorrer.aquecimento => 'aquecer à espera do motor',
        ACorrer.desembaciador => 'desembaciar o vidro de trás',
        ACorrer.compressorPausado => 'poupar o compressor (porta ou vidro aberto)',
        ACorrer.arejar => 'arejar o carro quente',
      }}. Mexer num botão pára.';
  static String nomeACorrer(ACorrer a) => switch (a) {
        ACorrer.arranque => 'arranque',
        ACorrer.aquecimento => 'aquecimento à espera do motor',
        ACorrer.desembaciador => 'desembaciador automático',
        ACorrer.compressorPausado => 'compressor pausado',
        ACorrer.arejar => 'arejar',
      };
  static const menuAutomacoes = 'Automações';
  static const menuEstatisticas = 'Estatísticas';

  // ------------------------------------------------------------------ ecrã das automações
  static const titulo = 'Automações';
  static const intro = 'O carro faz isto sozinho, mesmo sem o telemóvel, com os sinais da rede CAN. '
      'Sem CAN, não faz nada. Mexer num botão ou na app pára tudo até voltares a ligar o motor.';
  static const guardadas = 'Guardadas no carro.';
  static const porEnviar = 'Vão para o carro na próxima vez que a app ligar.';
  static const semLigacao = 'Liga ao carro para ver o que ele tem guardado.';
  static const semFirmware = 'O ESP32 ligado ainda não tem automações: precisa de firmware novo.';

  static String nome(Automacao a) => switch (a) {
        Automacao.arejar => 'Arejar o carro quente',
        Automacao.favoritoTemp => 'Favorito pela temperatura',
        Automacao.aquecimento => 'Aquecimento à espera do motor',
        Automacao.desembaciador => 'Desembaciador automático',
        Automacao.compressor => 'Porta ou vidro aberto',
      };

  /// A frase do que faz, com os valores escolhidos.
  static String frase(Automacao a, Automacoes c) => switch (a) {
        Automacao.arejar => 'Ao ligar o motor com mais de ${c.arejarAcima} °C dentro, põe a ventilação no 12, '
            'sem recirculação e com o compressor, até 90 s ou até andares com os vidros fechados. Depois segue o arranque.',
        Automacao.favoritoTemp => 'Ao ligar o motor, com menos de ${c.frioAbaixo} °C dentro usa o favorito frio, '
            'com mais de ${c.quenteAcima} °C o quente, e entre os dois o de «Quando ligas o motor».',
        Automacao.aquecimento => 'Com o motor frio (água abaixo de ${c.aguaLiberta} °C) e menos de 15 °C lá fora, '
            'põe a ventilação no 2 e o ar aos pés. Quando a água chega aos ${c.aguaLiberta} °C, carrega no AUTO. Desiste aos 20 min.',
        Automacao.desembaciador => 'Com menos de ${c.desembAbaixo} °C lá fora, liga o desembaciador de trás ao ligar o motor '
            'e desliga-o ${c.desembMin} min depois.',
        Automacao.compressor => 'Com uma porta ou um vidro aberto mais de ${c.portaSeg} s, carrega no ECON. '
            'Volta a ligar o compressor 5 s depois de fechares tudo.',
      };

  static const seccaoAoLigar = 'Ao ligar o motor, por esta ordem';
  static const seccaoSempre = 'Com o motor a trabalhar';
  static const zonaFrio = 'frio';
  static const zonaNormal = 'normal';
  static const zonaQuente = 'quente';
  static const vArejar = 'Dentro acima de';
  static const vFrio = 'Frio abaixo de';
  static const vQuente = 'Quente acima de';
  static const vAgua = 'Água liberta aos';
  static const vDesembAbaixo = 'Lá fora abaixo de';
  static const vDesembMin = 'Desligar ao fim de';
  static const vPortaSeg = 'Aberta durante';
  static const graus = '°C';
  static const minutos = 'min';
  static const segundos = 's';
  static String menos(String v) => 'Baixar $v';
  static String mais(String v) => 'Subir $v';

  static String nomeTemp(ArranqueTemp t) => t == ArranqueTemp.frio ? 'frio' : 'quente';
  static String usaTemp(ArranqueTemp t) => t == ArranqueTemp.frio ? 'Favorito frio' : 'Favorito quente';
  static const naoFazerNada = 'Não fazer nada';
  static const outraConfig = 'Outra configuração (guardada no carro)';
  static String entreOsDois(String? nome) => 'Entre os dois: ${nome ?? 'não fazer nada'} (em Favoritos).';

  // ------------------------------------------------------------------ estatísticas
  static const tituloEst = 'Estatísticas';
  static const introEst = 'Cada viagem é o tempo em que a app esteve ligada ao carro. Fica só neste telemóvel: '
      'as últimas 300 viagens, no máximo de 12 meses.';
  static const semViagens = 'Ainda não há viagens. Contam a partir de 2 minutos com a app ligada ao carro.';
  static const viagens = 'viagens';
  static const tempoTotal = 'ao volante';
  static const compressor = 'com o compressor';
  static const recirculacao = 'com recirculação';
  static const porFaixa = 'Pela temperatura lá fora';
  static const aAquecer = 'a aquecer';
  static const ultimas = 'Últimas viagens';
  static const apagar = 'Apagar as estatísticas';
  static const apagarPergunta = 'Apagar todas as viagens deste carro?';
  static const cancelar = 'Cancelar';
  static String faixa(int? de, int? ate) => de == null
      ? 'abaixo de $ate °C'
      : ate == null
          ? '$de °C ou mais'
          : '$de a $ate °C';
  static String nViagens(int n) => '$n ${n == 1 ? 'viagem' : 'viagens'}';
  static String minAquecer(double? m) => m == null ? 'motor já quente' : '${_n(m)} min a aquecer';
  static String percentagem(double p) => '${(p * 100).round()} %';
  static String horas(Duration d) =>
      d.inMinutes < 60 ? '${d.inMinutes} min' : '${d.inHours} h ${(d.inMinutes % 60).toString().padLeft(2, '0')}';
  static String temp(double? c) => c == null ? '—' : '${_n(c)}°';
  static String interior(double? de, double? ate) => de == null || ate == null ? '' : 'dentro ${temp(de)} → ${temp(ate)}';
  static String compressorDe(double p) => '${percentagem(p)} compressor';

  // ------------------------------------------------------------------ simulador
  static const simCarro = 'Sinais do carro (CAN)';
  static String simExterior(double c) => 'Lá fora: ${_n(c)} °C';
  static String simInterior(double c) => 'Dentro: ${_n(c)} °C';
  static String simAgua(int c) => 'Água do motor: $c °C';
  static const simPorta = 'Porta aberta';
  static const simVidro = 'Vidro aberto';
  static const simAndar = 'A andar a 50 km/h';
  static const simBancosEsp = 'ESP32 com os bancos';
  static const simViagens = 'Inventar 40 viagens (estatísticas)';
}
