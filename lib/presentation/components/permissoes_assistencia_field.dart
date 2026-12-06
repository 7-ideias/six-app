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
      margin: const EdgeInsets.only(bottom: 8),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          Row(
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
                          : (v) => alterar(_P.assistencia, v),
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
                  icon: Icon(aberto ? Icons.expand_less : Icons.expand_more),
                ),
            ],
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
                          final width =
                              widget.web && bounds.maxWidth >= 620
                                  ? (bounds.maxWidth - 10) / 2
                                  : bounds.maxWidth;
                          final controles = [
                            for (final p in [
                              _P.criarOs,
                              _P.tecnicoOs,
                              _P.atribuirOs,
                              _P.entregarOs,
                              _P.receberOs,
                            ])
                              SwitchListTile.adaptive(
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
                          return Wrap(
                            spacing: 10,
                            runSpacing: 8,
                            children: [
                              for (final controle in controles)
                                SizedBox(width: width, child: controle),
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
