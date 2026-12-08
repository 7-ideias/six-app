import 'package:flutter/material.dart';
import 'package:sixpos/data/models/permissao_colaborador.dart';
import 'package:sixpos/l10n/six_i18n.dart';

import 'permissoes_frente_caixa_field.dart';

enum GrupoConsultaCompras {
  consulta('web.navigation.operations.sales', Icons.search),
  compras('web.navigation.operations.purchases', Icons.shopping_cart_outlined);

  const GrupoConsultaCompras(this.titulo, this.icone);
  final String titulo;
  final IconData icone;

  bool inclui(PermissaoColaborador p) => this == consulta
      ? p == PermissaoColaborador.resumo
      : p.grupo == GrupoPermissao.compras;

  List<PermissaoColaborador> filtrar(BuildContext context, String filtro) {
    final busca = PermissaoColaborador.normalizarBusca(filtro);
    bool corresponde(String chave) =>
        PermissaoColaborador.normalizarBusca(context.t(chave)).contains(busca);
    final todoGrupo = corresponde(titulo) ||
        corresponde(GrupoPermissao.atendimento.chave);
    return PermissaoColaborador.values.where((p) =>
        inclui(p) && (todoGrupo || corresponde(p.titulo))).toList();
  }
}

class PermissoesConsultaComprasField extends StatelessWidget {
  const PermissoesConsultaComprasField({
    super.key,
    required this.grupo,
    required this.itens,
    required this.marcadas,
    required this.indisponiveis,
    required this.onChanged,
    required this.buscando,
    required this.tile,
  });

  final GrupoConsultaCompras grupo;
  final List<PermissaoColaborador> itens;
  final Set<PermissaoColaborador> marcadas;
  final Map<PermissaoColaborador, String> indisponiveis;
  final void Function(PermissaoColaborador, bool)? onChanged;
  final bool buscando;
  final CaixaPermissionTile tile;

  @override
  Widget build(BuildContext context) => ExpansionTile(
    key: ValueKey((grupo, buscando)),
    initiallyExpanded: buscando,
    controlAffinity: ListTileControlAffinity.leading,
    title: Row(children: [
      Icon(grupo.icone, size: 20),
      const SizedBox(width: 12),
      Flexible(child: Text(context.t(grupo.titulo))),
    ]),
    childrenPadding: const EdgeInsetsDirectional.only(start: 24),
    children: [
      for (final p in itens)
        tile(
          icone: p.icone,
          titulo: context.t(p.titulo),
          descricao: context.t(indisponiveis[p] ?? p.descricao),
          marcado: marcadas.contains(p),
          onChanged: onChanged == null || indisponiveis.containsKey(p)
              ? null
              : (valor) => onChanged!(p, valor),
        ),
    ],
  );
}
