import 'package:flutter/material.dart';
import 'package:sixpos/data/models/permissao_colaborador.dart';
import 'package:sixpos/l10n/six_i18n.dart';

import 'permissoes_frente_caixa_field.dart';
import 'web/six_web_select_field.dart';

typedef _P = PermissaoColaborador;

class PermissoesAssistenciaField extends StatefulWidget {
  const PermissoesAssistenciaField({
    super.key,
    required this.marcadas,
    required this.onChanged,
    required this.tile,
    required this.web,
    required this.filtro,
  });

  final Set<PermissaoColaborador> marcadas;
  final void Function(PermissaoColaborador, bool)? onChanged;
  final CaixaPermissionTile tile;
  final bool web;
  final String filtro;

  static bool corresponde(BuildContext context, String filtro) {
    final busca = _P.normalizarBusca(filtro);
    return [
      _P.assistencia.grupo.chave,
      'staff.os.consulta',
      'staff.os.andamento',
      for (final p in _P.values.where((p) => p.operacaoAssistencia)) p.titulo,
    ].any((k) => _P.normalizarBusca(context.t(k)).contains(busca));
  }

  @override
  State<PermissoesAssistenciaField> createState() =>
      _PermissoesAssistenciaFieldState();
}

class _PermissoesAssistenciaFieldState
    extends State<PermissoesAssistenciaField> {
  bool expandido = true;

  Future<void> _alterarAcesso(bool habilitar) async {
    if (!habilitar) {
      alterar(_P.assistencia, false);
      return;
    }
    List<Widget> opcoes(BuildContext modal) => [
      for (final alcance in ['proprias', 'todas'])
        ListTile(
          title: Text(context.t('staff.os.$alcance')),
          onTap: () => Navigator.of(modal).pop(alcance),
        ),
    ];
    final titulo = Text(context.t('staff.os.consulta'));
    final escolha = widget.web
        ? await showDialog<String>(
            context: context,
            builder: (modal) => SimpleDialog(title: titulo, children: opcoes(modal)),
          )
        : await showModalBottomSheet<String>(
            context: context,
            useSafeArea: true,
            showDragHandle: true,
            builder: (modal) => Column(mainAxisSize: MainAxisSize.min, children: [
              ListTile(title: titulo),
              ...opcoes(modal),
            ]),
          );
    if (!mounted || escolha == null || widget.onChanged == null) return;
    alterar(_P.assistencia, true);
    alterar(_P.consultarTodasOs, escolha == 'todas');
  }

  void alterar(_P permissao, bool valor) {
    widget.onChanged?.call(permissao, valor);
    if (permissao == _P.assistencia && !valor) {
      for (final filha in _P.values.where(
        (p) => p.operacaoAssistencia && p != permissao,
      )) {
        if (widget.marcadas.contains(filha))
          widget.onChanged?.call(filha, false);
      }
    }
    if (permissao == _P.assistencia && valor) setState(() => expandido = true);
  }

  @override
  Widget build(BuildContext context) {
    final ativo = widget.marcadas.contains(_P.assistencia);
    final buscando = widget.filtro.trim().isNotEmpty;
    final aberto = ativo && (expandido || buscando);
    final todos = widget.marcadas.contains(_P.consultarTodasOs);
    final edicao =
        widget.marcadas.contains(_P.atualizarTodasOs) && todos
            ? 'todas'
            : widget.marcadas.contains(_P.atualizarOs)
            ? 'proprias'
            : 'nenhuma';
    return Card(
      elevation: 0,
      color: widget.web ? Colors.transparent : null,
      margin: EdgeInsets.only(bottom: widget.web ? 4 : 8),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          ColoredBox(
            color: widget.web && aberto
                ? Theme.of(context).colorScheme.primary.withValues(alpha: 0.08)
                : Colors.transparent,
            child: Row(
              textDirection: widget.web ? TextDirection.rtl : null,
              children: [
                Expanded(
                  child: widget.tile(
                    icone: _P.assistencia.icone,
                    titulo: context.t(_P.assistencia.titulo),
                    descricao: context.t('staff.os.hint'),
                    marcado: ativo,
                    onChanged:
                        widget.onChanged == null
                            ? null
                            : _alterarAcesso,
                  ),
                ),
                if (ativo)
                  IconButton(
                    tooltip:
                        aberto
                            ? MaterialLocalizations.of(
                              context,
                            ).expandedIconTapHint
                            : MaterialLocalizations.of(
                              context,
                            ).collapsedIconTapHint,
                    onPressed:
                        buscando
                            ? null
                            : () => setState(() => expandido = !expandido),
                    icon: Icon(widget.web
                        ? (aberto ? Icons.expand_more : Icons.chevron_right)
                        : (aberto ? Icons.expand_less : Icons.expand_more)),
                  ),
              ],
            ),
          ),
          AnimatedSize(
            duration: const Duration(milliseconds: 180),
            child:
                !aberto
                    ? const SizedBox.shrink()
                    : Padding(
                      padding: const EdgeInsets.all(10),
                      child: LayoutBuilder(
                        builder: (context, bounds) {
                          final acoes = [
                            for (final p in [
                              _P.criarOs,
                              _P.tecnicoOs,
                              _P.atribuirOs,
                              _P.entregarOs,
                              _P.receberOs,
                              _P.cancelarOs,
                              _P.restaurarOs,
                            ])
                              SwitchListTile.adaptive(
                                dense: widget.web ? true : null,
                                controlAffinity: widget.web
                                    ? ListTileControlAffinity.leading
                                    : ListTileControlAffinity.platform,
                                contentPadding: widget.web
                                    ? const EdgeInsets.symmetric(horizontal: 4)
                                    : null,
                                title: Text(context.t(p.titulo)),
                                subtitle:
                                    p == _P.receberOs
                                        ? Text(
                                          context.t('staff.os.receberHint'),
                                        )
                                        : null,
                                value: widget.marcadas.contains(p),
                                onChanged:
                                    widget.onChanged == null ||
                                            (p == _P.receberOs &&
                                                !widget.marcadas.contains(
                                                  _P.receber,
                                                ))
                                        ? null
                                        : (v) => alterar(p, v),
                              ),
                          ];
                          final escopos = [
                            _escopo(
                              'consulta',
                              todos ? 'todas' : 'proprias',
                              ['proprias', 'todas'],
                              (v) {
                                alterar(_P.consultarTodasOs, v == 'todas');
                                if (v != 'todas' &&
                                    widget.marcadas.contains(
                                      _P.atualizarTodasOs,
                                    )) {
                                  alterar(_P.atualizarTodasOs, false);
                                  alterar(_P.atualizarOs, true);
                                }
                              },
                            ),
                            _escopo(
                              'andamento',
                              edicao,
                              ['nenhuma', 'proprias', if (todos) 'todas'],
                              (v) {
                                alterar(_P.atualizarOs, v == 'proprias');
                                alterar(_P.atualizarTodasOs, v == 'todas');
                              },
                            ),
                          ];
                          if (widget.web) {
                            Widget grupo(String titulo, List<Widget> itens) =>
                                Column(
                                  crossAxisAlignment: CrossAxisAlignment.stretch,
                                  children: [
                                    Text(context.t(titulo),
                                        style: Theme.of(context).textTheme.titleSmall),
                                    for (final item in itens)
                                      Padding(
                                        padding: const EdgeInsets.only(top: 4),
                                        child: item,
                                      ),
                                  ],
                                );
                            final esquerda = grupo('staff.os.actions', acoes);
                            final direita = grupo('staff.os.scope', escopos);
                            return Container(
                              padding: const EdgeInsetsDirectional.only(start: 12),
                              decoration: BoxDecoration(
                                border: BorderDirectional(start: BorderSide(
                                  width: 3, color: Theme.of(context).colorScheme.primary,
                                )),
                              ),
                              child: bounds.maxWidth >= 700
                                  ? Row(
                                      crossAxisAlignment: CrossAxisAlignment.start,
                                      children: [
                                        Expanded(flex: 3, child: esquerda),
                                        const SizedBox(width: 20),
                                        Expanded(flex: 2, child: direita),
                                      ],
                                    )
                                  : Column(children: [esquerda, const SizedBox(height: 12), direita]),
                            );
                          }
                          return Wrap(
                            spacing: 10,
                            runSpacing: 8,
                            children: [
                              for (final controle in [...acoes, ...escopos])
                                SizedBox(width: bounds.maxWidth, child: controle),
                            ],
                          );
                        },
                      ),
                    ),
          ),
        ],
      ),
    );
  }

  Widget _escopo(
    String label,
    String value,
    List<String> options,
    ValueChanged<String> change,
  ) {
    String texto(String k) => context.t('staff.os.$k');
    if (widget.web) {
      return SixWebSelectField(
        label: texto(label),
        value: value,
        items: options,
        displayValue: texto(value),
        itemLabel: texto,
        enabled: widget.onChanged != null,
        onSelected: change,
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(texto(label), style: Theme.of(context).textTheme.titleSmall),
        Wrap(
          spacing: 6,
          children: [
            for (final k in options)
              ChoiceChip(
                label: Text(texto(k)),
                selected: value == k,
                onSelected: widget.onChanged == null ? null : (_) => change(k),
              ),
          ],
        ),
      ],
    );
  }
}
