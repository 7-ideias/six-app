import 'package:flutter/material.dart';
import 'package:sixpos/data/models/permissao_colaborador.dart';
import 'package:sixpos/l10n/six_i18n.dart';

typedef CaixaPermissionTile =
    Widget Function({
      required IconData icone,
      required String titulo,
      required String descricao,
      required bool marcado,
      required ValueChanged<bool>? onChanged,
    });

class PermissoesFrenteCaixaField extends StatefulWidget {
  const PermissoesFrenteCaixaField({
    super.key,
    required this.marcadas,
    required this.onChanged,
    required this.visivel,
    this.buscando = false,
    required this.tile,
    required this.indisponiveis,
    required this.ladoALado,
  });

  final Set<PermissaoColaborador> marcadas;
  final void Function(PermissaoColaborador, bool)? onChanged;
  final bool visivel;
  final bool buscando;
  final bool ladoALado;
  final CaixaPermissionTile tile;
  final Map<PermissaoColaborador, String> indisponiveis;

  static const operacoes = [
    PermissaoColaborador.vendas,
    PermissaoColaborador.receber,
    PermissaoColaborador.estornar,
    PermissaoColaborador.perdas,
  ];
  static bool corresponde(BuildContext context, String filtro) {
    final busca = PermissaoColaborador.normalizarBusca(filtro);
    return [
      'web.navigation.operations.pos',
      'staff.groups.atendimento',
      'staff.permission.vendas',
      for (final p in operacoes) p.titulo,
    ].any(
      (key) =>
          PermissaoColaborador.normalizarBusca(context.t(key)).contains(busca),
    );
  }

  @override
  State<PermissoesFrenteCaixaField> createState() =>
      _PermissoesFrenteCaixaFieldState();
}

class _PermissoesFrenteCaixaFieldState
    extends State<PermissoesFrenteCaixaField> {
  bool expandido = true;
  @override
  Widget build(BuildContext context) {
    final marcadas = widget.marcadas;
    final onChanged = widget.onChanged;
    final tile = widget.tile;
    final indisponiveis = widget.indisponiveis;
    const operacoes = PermissoesFrenteCaixaField.operacoes;
    final temOperacao = operacoes.any(marcadas.contains);
    return FormField<bool>(
      initialValue: temOperacao,
      validator:
          (aberto) =>
              aberto == true && !operacoes.any(marcadas.contains)
                  ? context.t('staff.pos.chooseOperation')
                  : null,
      builder: (field) {
        if (!widget.visivel && !field.hasError) return const SizedBox.shrink();
        final aberto = field.value == true || temOperacao;
        final nome = context.t('web.navigation.operations.pos');
        final principal = tile(
          icone: Icons.point_of_sale_outlined,
          titulo: nome,
          descricao: context
              .t('staff.pos.accessDescription')
              .replaceAll('{module}', nome.toLowerCase()),
          marcado: aberto,
          onChanged:
              onChanged == null
                  ? null
                  : (valor) {
                    field.didChange(valor);
                    if (valor) setState(() => expandido = true);
                    if (!valor) {
                      for (final p
                          in operacoes.where(marcadas.contains).toList()) {
                        onChanged(p, false);
                        if (p == PermissaoColaborador.receber &&
                            marcadas.contains(PermissaoColaborador.receberOs))
                          onChanged(PermissaoColaborador.receberOs, false);
                      }
                    }
                    if (field.hasError) field.validate();
                  },
        );
        return Card(
          elevation: 0,
          color: widget.ladoALado ? Colors.transparent : null,
          margin: EdgeInsets.only(bottom: widget.ladoALado ? 4 : 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              ColoredBox(
                color: widget.ladoALado && aberto && (expandido || field.hasError || widget.buscando)
                    ? Theme.of(context).colorScheme.primary.withValues(alpha: 0.08)
                    : Colors.transparent,
                child: Row(
                  textDirection: widget.ladoALado ? TextDirection.rtl : null,
                  children: [
                    Expanded(child: principal),
                    if (aberto)
                      IconButton(
                        tooltip:
                            expandido
                                ? MaterialLocalizations.of(
                                  context,
                                ).expandedIconTapHint
                                : MaterialLocalizations.of(
                                  context,
                                ).collapsedIconTapHint,
                        onPressed: () => setState(() => expandido = !expandido),
                        icon: Icon(
                          widget.ladoALado
                              ? (expandido || field.hasError || widget.buscando ? Icons.expand_more : Icons.chevron_right)
                              : (expandido ? Icons.expand_less : Icons.expand_more),
                        ),
                      ),
                  ],
                ),
              ),
              if (aberto && (expandido || field.hasError || widget.buscando))
                Padding(
                  padding: const EdgeInsetsDirectional.only(start: 16, top: 6),
                  child: LayoutBuilder(
                    builder: (context, bounds) {
                      final width =
                          widget.ladoALado && bounds.maxWidth >= 620
                              ? (bounds.maxWidth - 10) / 2
                              : bounds.maxWidth;
                      return Wrap(
                        spacing: 10,
                        runSpacing: 6,
                        children: [
                          for (final p in operacoes)
                            SizedBox(
                              width: width,
                              child: tile(
                                icone: p.icone,
                                titulo: context.t(p.titulo),
                                descricao: context.t(
                                  indisponiveis[p] ?? p.descricao,
                                ),
                                marcado: marcadas.contains(p),
                                onChanged:
                                    onChanged == null ||
                                            indisponiveis.containsKey(p)
                                        ? null
                                        : (valor) {
                                          field.didChange(true);
                                          onChanged(p, valor);
                                          if (!valor &&
                                              p ==
                                                  PermissaoColaborador
                                                      .receber &&
                                              marcadas.contains(
                                                PermissaoColaborador.receberOs,
                                              ))
                                            onChanged(
                                              PermissaoColaborador.receberOs,
                                              false,
                                            );
                                          if (field.hasError) field.validate();
                                        },
                              ),
                            ),
                        ],
                      );
                    },
                  ),
                ),
              if (field.hasError)
                Text(
                  field.errorText!,
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              if (!widget.ladoALado) const SizedBox(height: 8),
            ],
          ),
        );
      },
    );
  }
}
