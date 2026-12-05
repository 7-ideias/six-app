import 'package:flutter/material.dart';
import 'package:sixpos/data/models/permissao_colaborador.dart';
import 'package:sixpos/l10n/six_i18n.dart';

typedef CaixaPermissionTile = Widget Function({
  required IconData icone,
  required String titulo,
  required String descricao,
  required bool marcado,
  required ValueChanged<bool>? onChanged,
});

class PermissoesFrenteCaixaField extends StatelessWidget {
  const PermissoesFrenteCaixaField({
    super.key,
    required this.marcadas,
    required this.onChanged,
    required this.visivel,
    required this.tile,
    required this.indisponiveis,
    required this.ladoALado,
  });

  final Set<PermissaoColaborador> marcadas;
  final void Function(PermissaoColaborador, bool)? onChanged;
  final bool visivel;
  final bool ladoALado;
  final CaixaPermissionTile tile;
  final Map<PermissaoColaborador, String> indisponiveis;

  static const operacoes = [PermissaoColaborador.vendas, PermissaoColaborador.receber];
  static bool corresponde(BuildContext context, String filtro) {
    final busca = PermissaoColaborador.normalizarBusca(filtro);
    return [
      'web.navigation.operations.pos',
      'staff.groups.atendimento',
      'staff.permission.vendas',
      for (final p in operacoes) p.titulo,
    ].any((key) => PermissaoColaborador.normalizarBusca(context.t(key)).contains(busca));
  }

  @override
  Widget build(BuildContext context) {
    final temOperacao = operacoes.any(marcadas.contains);
    return FormField<bool>(
      initialValue: temOperacao,
      validator: (aberto) => aberto == true && !operacoes.any(marcadas.contains)
          ? context.t('staff.pos.chooseOperation')
          : null,
      builder: (field) {
        if (!visivel && !field.hasError) return const SizedBox.shrink();
        final aberto = field.value == true || temOperacao;
        final nome = context.t('web.navigation.operations.pos');
        final principal = tile(
          icone: Icons.point_of_sale_outlined,
          titulo: nome,
          descricao: context.t('staff.pos.accessDescription').replaceAll('{module}', nome.toLowerCase()),
          marcado: aberto,
          onChanged: onChanged == null ? null : (valor) {
            field.didChange(valor);
            if (!valor) {
              for (final p in operacoes.where(marcadas.contains).toList()) {
                onChanged!(p, false);
              }
            }
            if (field.hasError) field.validate();
          },
        );
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            principal,
            if (aberto) Padding(
              padding: const EdgeInsetsDirectional.only(start: 16, top: 6),
              child: LayoutBuilder(builder: (context, bounds) {
                final width = ladoALado && bounds.maxWidth >= 620
                    ? (bounds.maxWidth - 10) / 2 : bounds.maxWidth;
                return Wrap(spacing: 10, runSpacing: 6, children: [
                  for (final p in operacoes)
                    SizedBox(width: width, child: tile(
                      icone: p.icone,
                      titulo: context.t(p.titulo),
                      descricao: context.t(indisponiveis[p] ?? p.descricao),
                      marcado: marcadas.contains(p),
                      onChanged: onChanged == null || indisponiveis.containsKey(p)
                          ? null : (valor) {
                              field.didChange(true);
                              onChanged!(p, valor);
                              if (field.hasError) field.validate();
                            },
                    )),
                ]);
              }),
            ),
            if (field.hasError) Text(field.errorText!,
                style: TextStyle(color: Theme.of(context).colorScheme.error)),
            const SizedBox(height: 8),
          ],
        );
      },
    );
  }
}
