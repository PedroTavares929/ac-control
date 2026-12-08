import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../controlo/arranque.dart';
import '../controlo/controlador.dart';
import '../controlo/favoritos.dart';
import '../painel/modelo.dart';
import 'tema.dart';

class EcraFavoritos extends StatelessWidget {
  const EcraFavoritos({super.key, required this.c, required this.editar});

  final Controlador c;
  final void Function(Favorito? f) editar;

  @override
  Widget build(BuildContext context) {
    final u = c.painel?.unidade ?? Unidade.c;
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 20, 20, 28),
      children: [
        Text('Favoritos', style: archivo(28, largura: 115, peso: 700)),
        const SizedBox(height: 6),
        Text('Um toque deixa o painel como guardaste. Só mexe no que o favorito tem marcado.',
            style: archivo(15, largura: 95, cor: Cor.nevoa, altura: 1.35)),
        const SizedBox(height: 18),
        for (final f in c.favoritos)
          _Cartao(
            f: f,
            resumo: f.resumo(u),
            aoLigar: c.arranqueId == f.id,
            aplicar: c.ligado && c.progresso == null ? () => c.aplicar(f) : null,
            editar: () => editar(f),
          ),
        const SizedBox(height: 6),
        SizedBox(
          height: 56,
          child: OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              foregroundColor: Cor.tinta,
              side: const BorderSide(color: Cor.linha),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
              textStyle: archivo(16, peso: 600),
            ),
            onPressed: c.ligado ? () => editar(null) : null,
            icon: const Icon(Icons.add),
            label: const Text('Guardar o estado atual'),
          ),
        ),
        const SizedBox(height: 30),
        _AoLigarMotor(c: c),
      ],
    );
  }
}

/// O que o ESP32 faz sozinho quando o motor arranca: nada, ou aplicar um favorito.
class _AoLigarMotor extends StatelessWidget {
  const _AoLigarMotor({required this.c});

  final Controlador c;

  @override
  Widget build(BuildContext context) {
    final nada = c.arranqueId == null;
    final (estado, corEstado) = !c.arranqueSuportado && c.ligado
        ? ('O ESP32 ligado ainda não tem esta função: precisa do firmware v11.', Cor.brasa)
        : c.arranquePorEnviar
            ? ('Vai para o carro na próxima vez que a app ligar.', Cor.nevoa)
            : c.arranqueNoCarro != null
                ? ('Guardado no carro.', Cor.gelo)
                : ('Liga ao carro para ver o que ele tem guardado.', Cor.nevoa);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text('Quando ligas o motor', style: archivo(17, largura: 100, peso: 650)),
        const SizedBox(height: 4),
        Text('O próprio carro aplica isto sozinho, mesmo sem o telemóvel, uns segundos depois de o motor arrancar. '
            'Sabe que o motor arrancou pela rede CAN; sem ela, não faz nada. Mexer num botão cancela.',
            style: archivo(14.5, largura: 95, cor: Cor.nevoa, altura: 1.35)),
        const SizedBox(height: 8),
        RadioGroup<String?>(
          groupValue: c.arranqueId,
          onChanged: c.escolherArranque,
          child: Column(
            children: [
              const _Escolha(valor: null, texto: 'Não fazer nada'),
              for (final f in c.favoritos) _Escolha(valor: f.id, texto: f.nome),
              if (c.arranqueId == Controlador.arranqueOutro)
                const _Escolha(valor: Controlador.arranqueOutro, texto: 'Outra configuração (guardada no carro)'),
            ],
          ),
        ),
        const SizedBox(height: 10),
        Text('Esperar depois de o motor arrancar', style: archivo(14, largura: 90, peso: 500, cor: Cor.nevoa)),
        const SizedBox(height: 8),
        Wrap(
          spacing: 8,
          children: [
            // As esperas de sempre, mais a que estiver guardada se for outra (por exemplo, gravada pela CAN).
            for (final s in ({...Arranque.esperas, c.arranqueEspera}.toList()..sort()))
              ChoiceChip(
                label: Text('$s s', style: archivo(14, peso: 550, cor: nada ? Cor.nevoa : Cor.tinta)),
                selected: c.arranqueEspera == s,
                onSelected: nada ? null : (_) => c.mudarEsperaArranque(s),
                showCheckmark: false,
                selectedColor: Cor.consolaAlta,
                backgroundColor: Cor.cabine,
                side: const BorderSide(color: Cor.linha),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
          ],
        ),
        const SizedBox(height: 10),
        Text(estado, style: archivo(13.5, largura: 92, cor: corEstado, altura: 1.35)),
      ],
    );
  }
}

class _Escolha extends StatelessWidget {
  const _Escolha({required this.valor, required this.texto});

  final String? valor;
  final String texto;

  @override
  Widget build(BuildContext context) => RadioListTile<String?>(
        value: valor,
        title: Text(texto, style: archivo(16)),
        contentPadding: EdgeInsets.zero,
        activeColor: Cor.tinta,
      );
}

class _Cartao extends StatelessWidget {
  const _Cartao({required this.f, required this.resumo, required this.aoLigar, required this.aplicar, required this.editar});

  final Favorito f;
  final String resumo;
  final bool aoLigar;
  final VoidCallback? aplicar;
  final VoidCallback editar;

  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Material(
          color: Cor.consola,
          borderRadius: BorderRadius.circular(22),
          child: InkWell(
            borderRadius: BorderRadius.circular(22),
            onTap: editar,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(18, 14, 10, 14),
              child: Row(
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Flexible(child: Text(f.nome, style: archivo(17, peso: 650))),
                            if (aoLigar) ...[
                              const SizedBox(width: 8),
                              Text('ao ligar o motor', style: archivo(12.5, largura: 90, cor: Cor.gelo)),
                            ],
                          ],
                        ),
                        const SizedBox(height: 3),
                        Text(resumo, style: archivo(13.5, largura: 92, cor: Cor.nevoa, altura: 1.3)),
                      ],
                    ),
                  ),
                  TextButton(
                    onPressed: aplicar == null
                        ? null
                        : () {
                            HapticFeedback.lightImpact();
                            aplicar!();
                          },
                    child: Text('Aplicar', style: archivo(15, peso: 650, cor: aplicar == null ? Cor.nevoa : Cor.tinta)),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
}

/// Editor de favorito: nome e os grupos de campos a guardar. Novo = estado atual com tudo marcado.
Future<void> abrirEditorFavorito(BuildContext context, Controlador c, Favorito? f) {
  if (f == null && !c.ligado) return Future.value();
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    builder: (_) => Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: _Editor(c: c, original: f),
    ),
  );
}

class _Editor extends StatefulWidget {
  const _Editor({required this.c, required this.original});

  final Controlador c;
  final Favorito? original;

  @override
  State<_Editor> createState() => _EditorState();
}

class _EditorState extends State<_Editor> {
  late final _nome = TextEditingController(text: widget.original?.nome ?? '');
  late Favorito _base;
  late bool _temps, _vent, _luzes, _bancos;

  @override
  void initState() {
    super.initState();
    final o = widget.original;
    final atual = widget.c.painel == null ? null : widget.c.atualComoFavorito('atual', '');
    _base = o ?? atual!;
    _temps = o == null || o.esq != null || o.dir != null;
    _vent = o == null || o.ventilacao != null;
    _luzes = o == null || o.leds.isNotEmpty;
    _bancos = o == null || o.bancos.isNotEmpty;
  }

  @override
  void dispose() {
    _nome.dispose();
    super.dispose();
  }

  void _usarAtual() {
    if (widget.c.painel == null) return;
    setState(() => _base = widget.c.atualComoFavorito('atual', ''));
  }

  Future<void> _guardar() async {
    final nome = _nome.text.trim();
    if (nome.isEmpty) return;
    final atual = widget.c.painel == null ? _base : widget.c.atualComoFavorito('atual', '');
    // Um grupo marcado que o favorito ainda não tinha vem do estado atual.
    Favorito b(bool Function(Favorito) tem) => tem(_base) ? _base : atual;
    final t = b((x) => x.esq != null), v = b((x) => x.ventilacao != null), l = b((x) => x.leds.isNotEmpty), s = b((x) => x.bancos.isNotEmpty);
    final f = Favorito(
      id: widget.original?.id ?? 'f${DateTime.now().millisecondsSinceEpoch}',
      nome: nome,
      esq: _temps ? t.esq : null,
      dir: _temps ? t.dir : null,
      ventilacao: _vent ? v.ventilacao : null,
      leds: _luzes ? l.leds : const {},
      bancos: _bancos ? s.bancos : const {},
    );
    if (f.vazio) return;
    await widget.c.guardarFavorito(f);
    if (mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final u = widget.c.painel?.unidade ?? Unidade.c;
    final b = _base;
    final temps = b.esq == null ? 'como estão agora' : '${rotuloTemp(b.esq!, u)}° e ${rotuloTemp(b.dir ?? b.esq!, u)}°';
    final vent = b.ventilacao == null ? 'como está agora' : (b.auto ? 'AUTO' : 'nível ${b.ventilacao}');
    final acesos = b.leds.entries.where((e) => e.value).map((e) => nomeCurtoLed(e.key)).join(', ');
    final luzes = b.leds.isEmpty ? 'como estão agora' : (acesos.isEmpty ? 'tudo apagado' : acesos);
    final bancos = b.bancos.isEmpty ? 'como estão agora' : '${b.bancos[Lado.esq] ?? '–'} e ${b.bancos[Lado.dir] ?? '–'}';
    final podeGuardar = _nome.text.trim().isNotEmpty && (_temps || _vent || _luzes || _bancos);
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(widget.original == null ? 'Novo favorito' : 'Editar favorito', style: archivo(22, largura: 105, peso: 650)),
            const SizedBox(height: 16),
            TextField(
              controller: _nome,
              autofocus: widget.original == null,
              textCapitalization: TextCapitalization.sentences,
              onChanged: (_) => setState(() {}),
              style: archivo(17),
              decoration: InputDecoration(
                labelText: 'Nome',
                hintText: 'Por exemplo: Ida para o trabalho',
                filled: true,
                fillColor: Cor.cabine,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(14), borderSide: BorderSide.none),
              ),
            ),
            const SizedBox(height: 14),
            Text('O que guardar', style: archivo(15, largura: 85, peso: 500, cor: Cor.nevoa)),
            _Grupo(titulo: 'Temperaturas', valor: temps, marcado: _temps, aoMudar: (v) => setState(() => _temps = v)),
            _Grupo(titulo: 'Ventilação', valor: vent, marcado: _vent, aoMudar: (v) => setState(() => _vent = v)),
            _Grupo(titulo: 'Ar, recirculação e desembaciadores', valor: luzes, marcado: _luzes, aoMudar: (v) => setState(() => _luzes = v)),
            if (widget.c.painel?.temBancos ?? false)
              _Grupo(titulo: 'Bancos', valor: bancos, marcado: _bancos, aoMudar: (v) => setState(() => _bancos = v)),
            if (widget.original != null && widget.c.painel != null)
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                  onPressed: _usarAtual,
                  icon: const Icon(Icons.refresh, size: 20),
                  label: Text('Trocar pelos valores de agora', style: archivo(15, peso: 600)),
                ),
              ),
            const SizedBox(height: 14),
            Row(
              children: [
                if (widget.original != null)
                  TextButton(
                    onPressed: () async {
                      await widget.c.apagarFavorito(widget.original!.id);
                      if (context.mounted) Navigator.pop(context);
                    },
                    child: Text('Apagar', style: archivo(15, peso: 600, cor: Cor.brasa)),
                  ),
                const Spacer(),
                FilledButton(
                  style: FilledButton.styleFrom(
                    backgroundColor: Cor.tinta,
                    foregroundColor: Cor.cabine,
                    minimumSize: const Size(140, 52),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                    textStyle: archivo(16, peso: 650),
                  ),
                  onPressed: podeGuardar ? _guardar : null,
                  child: const Text('Guardar'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _Grupo extends StatelessWidget {
  const _Grupo({required this.titulo, required this.valor, required this.marcado, required this.aoMudar});

  final String titulo;
  final String valor;
  final bool marcado;
  final ValueChanged<bool> aoMudar;

  @override
  Widget build(BuildContext context) => SwitchListTile(
        contentPadding: EdgeInsets.zero,
        value: marcado,
        onChanged: aoMudar,
        activeThumbColor: Cor.cabine,
        activeTrackColor: Cor.tinta,
        title: Text(titulo, style: archivo(16, peso: 550)),
        subtitle: Text(marcado ? valor : 'fica como estiver', style: archivo(13.5, largura: 92, cor: Cor.nevoa)),
      );
}
