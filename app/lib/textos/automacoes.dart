// Os textos das automações, do "carro" e das estatísticas que dependem do modelo.
// As frases estão nos ARB (lib/l10n/app_*.arb: chaves auto*, aCorrer*, carro*, est*, sim* e reg*).

import '../controlo/automacoes.dart';
import '../l10n/textos.dart';
import '../painel/carro.dart';

extension TextosAutomacoes on AppLocalizations {
  /// Número com o separador da língua, sem ",0" no fim.
  String num1(double v) {
    final s = dec(v == 0 ? 0 : v); // sem "-0"
    if (s == '-0${decimal}0') return '0';
    return s.endsWith('${decimal}0') ? s.substring(0, s.length - 2) : s;
  }

  String grausCurto(double? c) => c == null ? '—' : '${num1(c)}°';

  String nomeACorrer(ACorrer a) => switch (a) {
        ACorrer.arranque => aCorrerNomeArranque,
        ACorrer.aquecimento => aCorrerNomeAquecimento,
        ACorrer.desembaciador => aCorrerNomeDesemb,
        ACorrer.compressorPausado => aCorrerNomeCompressor,
        ACorrer.arejar => aCorrerNomeArejar,
      };

  /// O aviso discreto do clima (o arranque e o arejar têm os seus).
  String? avisoACorrer(ACorrer a) => switch (a) {
        ACorrer.aquecimento => aCorrerAquecimento,
        ACorrer.desembaciador => aCorrerDesemb,
        ACorrer.compressorPausado => aCorrerCompressor,
        ACorrer.arranque || ACorrer.arejar => null,
      };

  String regACorrer(ACorrer a, bool comecou) => comecou ? regACorrerComecou(nomeACorrer(a)) : regACorrerAcabou(nomeACorrer(a));

  String nomeAutomacao(Automacao a) => switch (a) {
        Automacao.arejar => autoNomeArejar,
        Automacao.favoritoTemp => autoNomeFavoritoTemp,
        Automacao.aquecimento => autoNomeAquecimento,
        Automacao.desembaciador => autoNomeDesemb,
        Automacao.compressor => autoNomeCompressor,
      };

  /// A frase do que faz, com os valores escolhidos.
  String fraseAutomacao(Automacao a, Automacoes c) => switch (a) {
        Automacao.arejar => autoFraseArejar('${c.arejarAcima}'),
        Automacao.favoritoTemp => autoFraseFavoritoTemp('${c.frioAbaixo}', '${c.quenteAcima}'),
        Automacao.aquecimento => autoFraseAquecimento('${c.aguaLiberta}'),
        Automacao.desembaciador => autoFraseDesemb('${c.desembAbaixo}', '${c.desembMin}'),
        Automacao.compressor => autoFraseCompressor('${c.portaSeg}'),
      };

  String favTemp(ArranqueTemp t) => t == ArranqueTemp.frio ? autoFavFrio : autoFavQuente;

  String regAutoTemp(ArranqueTemp t, String? nome) =>
      t == ArranqueTemp.frio ? regAutoFrio(nome ?? autoNada) : regAutoQuente(nome ?? autoNada);

  String faixaExterior(int? de, int? ate) => de == null
      ? estFaixaAbaixo('$ate')
      : ate == null
          ? estFaixaAcima('$de')
          : estFaixaEntre('$de', '$ate');

  String percentagem(double p) => estPercent('${(p * 100).round()}');

  String duracao(Duration d) => d.inMinutes < 60
      ? estMinutos('${d.inMinutes}')
      : estHoras('${d.inHours}', (d.inMinutes % 60).toString().padLeft(2, '0'));

  String aquecer(double? m) => m == null ? estMotorQuente : estAquecer(num1(m));
}
