import '../permissoes_consulta_compras_field.dart';
import '../permissoes_assistencia_field.dart';
import '../permissoes_frente_caixa_field.dart';
import 'package:sixpos/l10n/acesso_colaborador_text.dart';
import 'package:flutter/material.dart';
import 'package:sixpos/data/models/permissao_colaborador.dart';
import 'package:sixpos/l10n/six_i18n.dart';
import '../../theme/web_theme_tokens.dart';

enum _Area {
  atendimento('staff.groups.atendimento', Icons.storefront_outlined),
  catalogo('staff.groups.catalogo', Icons.inventory_2_outlined),
  pessoas('web.navigation.people', Icons.people_alt_outlined),
  financeiro('staff.groups.financeiro', Icons.account_balance_wallet_outlined),
  relatorios('web.navigation.reports', Icons.analytics_outlined),
  administracao('staff.groups.administracao', Icons.settings_outlined);

  const _Area(this.chave, this.icone);
  final String chave;
  final IconData icone;

  static _Area daPermissao(PermissaoColaborador permissao) {
    if (permissao == PermissaoColaborador.clientes) return pessoas;
    if (permissao == PermissaoColaborador.relatorios) return relatorios;
    return switch (permissao.grupo) {
      GrupoPermissao.atendimento || GrupoPermissao.compras => atendimento,
      GrupoPermissao.catalogo => catalogo,
      GrupoPermissao.pessoas || GrupoPermissao.fornecedores => pessoas,
      GrupoPermissao.financeiro => financeiro,
      GrupoPermissao.administracao => administracao,
    };
  }
}

class PermissoesColaboradorWeb extends StatelessWidget {
  const PermissoesColaboradorWeb({
    super.key,
    required this.marcadas,
    required this.onChanged,
    this.filtro = '',
    this.indisponiveis = const {},
  });
  final String filtro;
  final Map<PermissaoColaborador, String> indisponiveis;
  final Set<PermissaoColaborador> marcadas;
  final void Function(PermissaoColaborador, bool)? onChanged;

  @override
  Widget build(BuildContext context) {
    final cores = WebThemeTokens.of(context);
    final busca = PermissaoColaborador.normalizarBusca(filtro);
    bool corresponde(String chave) =>
        PermissaoColaborador.normalizarBusca(context.t(chave)).contains(busca);

    final gruposConsultaCompras = {
      for (final grupo in GrupoConsultaCompras.values)
        grupo: grupo.filtrar(context, filtro),
    }..removeWhere((_, itens) => itens.isEmpty);
    final mostraAssistencia = PermissoesAssistenciaField.corresponde(context, filtro);
    final mostraCaixa = PermissoesFrenteCaixaField.corresponde(context, filtro);

    final grupos = <_Area, List<PermissaoColaborador>>{};
    for (final permissao in PermissaoColaborador.values) {
      if (permissao.operacaoFrenteCaixa || permissao.operacaoAssistencia ||
          GrupoConsultaCompras.values.any((grupo) => grupo.inclui(permissao))) continue;
      final area = _Area.daPermissao(permissao);
      if (busca.isEmpty ||
          corresponde(area.chave) ||
          corresponde(permissao.titulo) ||
          (permissao.grupo == GrupoPermissao.compras &&
              corresponde(permissao.grupo.chave)) ||
          ((permissao.grupo == GrupoPermissao.pessoas || permissao.grupo == GrupoPermissao.fornecedores) &&
              corresponde(permissao.grupo.chave))) {
        (grupos[area] ??= []).add(permissao);
      }
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        const espaco = 10.0;
        final colunas = ((constraints.maxWidth + espaco) / (300 + espaco))
            .floor()
            .clamp(1, 4);
        final largura = (constraints.maxWidth - (colunas - 1) * espaco) / colunas;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final area in _Area.values) ...[
                if (grupos.containsKey(area) || (area == _Area.atendimento && (mostraCaixa || mostraAssistencia || gruposConsultaCompras.isNotEmpty)))
                Padding(
                  padding: const EdgeInsets.only(top: 12, bottom: 4),
                  child: Row(
                    children: [
                      Icon(area.icone, size: 18, color: cores.secondaryText),
                      const SizedBox(width: 8),
                      Flexible(
                        child: Semantics(
                          header: true,
                          child: Text(
                            context.t(area.chave),
                            style: Theme.of(context).textTheme.titleSmall
                                ?.copyWith(fontWeight: FontWeight.w700),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(child: Divider(color: cores.divider)),
                    ],
                  ),
                ),
                if (area == _Area.atendimento)
                  _RamoPermissao(child: PermissoesFrenteCaixaField(
                    key: const ValueKey('permissoes-frente-caixa'),
                    marcadas: marcadas,
                    indisponiveis: indisponiveis,
                    onChanged: onChanged,
                    visivel: mostraCaixa,
              buscando: filtro.trim().isNotEmpty,
                    ladoALado: true,
                    tile: PermissaoColaboradorWebTile.new,
                  )),
          if (area == _Area.atendimento && mostraAssistencia)
            _RamoPermissao(child: PermissoesAssistenciaField(
              marcadas: marcadas, onChanged: onChanged, filtro: filtro,
              tile: PermissaoColaboradorWebTile.new, web: true,
            )),
                if (area == _Area.atendimento)
                  for (final entrada in gruposConsultaCompras.entries)
                    _RamoPermissao(child: PermissoesConsultaComprasField(
                      key: ValueKey(entrada.key),
                      grupo: entrada.key,
                      itens: entrada.value,
                      marcadas: marcadas,
                      indisponiveis: indisponiveis,
                      onChanged: onChanged,
                      buscando: filtro.trim().isNotEmpty,
                      tile: PermissaoColaboradorWebTile.new,
                    )),
                if (grupos.containsKey(area)) Wrap(
                  spacing: espaco,
                  runSpacing: 8,
                  children: [
                    for (final permissao in grupos[area]!)
                      SizedBox(
                        width: largura,
                        child: PermissaoColaboradorWebTile(
                          icone: permissao.icone,
                          titulo: context.t(permissao.titulo),
                          descricao: context.t(
                            indisponiveis[permissao] ?? permissao.descricao,
                          ),
                          marcado: marcadas.contains(permissao),
                          onChanged: onChanged == null ||
                                  indisponiveis.containsKey(permissao)
                              ? null
                              : (valor) => onChanged!(permissao, valor),
                        ),
                      ),
                  ],
                ),
              ],
            if (grupos.isEmpty && !mostraCaixa && !mostraAssistencia && gruposConsultaCompras.isEmpty) Text(acessoColaboradorText(context, 'empty')),
          ],
        );
      },
    );
  }
}

class _RamoPermissao extends StatelessWidget {
  const _RamoPermissao({required this.child});
  final Widget child;

  @override
  Widget build(BuildContext context) => Container(
    margin: const EdgeInsetsDirectional.only(start: 8),
    padding: const EdgeInsetsDirectional.only(start: 12),
    decoration: BoxDecoration(border: BorderDirectional(
      start: BorderSide(color: WebThemeTokens.of(context).divider),
    )),
    child: child,
  );
}

class PermissaoColaboradorWebTile extends StatelessWidget {
  const PermissaoColaboradorWebTile({
    super.key,
    required this.icone,
    required this.titulo,
    required this.descricao,
    required this.marcado,
    required this.onChanged,
  });

  final IconData icone;
  final String titulo;
  final String descricao;
  final bool marcado;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    final cores = WebThemeTokens.of(context);
    return SwitchListTile.adaptive(
        dense: true,
        visualDensity: VisualDensity.compact,
        contentPadding: const EdgeInsets.symmetric(horizontal: 8),
        secondary: Icon(icone, size: 20, color: cores.info),
        title: Text(
          titulo,
          style: Theme.of(context).textTheme.titleSmall,
        ),
        subtitle: Text(descricao),
        value: marcado,
        onChanged: onChanged,
    );
  }
}
