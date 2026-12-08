import '../permissoes_consulta_compras_field.dart';
import '../permissoes_assistencia_field.dart';
import '../permissoes_frente_caixa_field.dart';
import 'package:sixpos/l10n/acesso_colaborador_text.dart';
import 'package:flutter/material.dart';
import 'package:sixpos/data/models/permissao_colaborador.dart';
import 'package:sixpos/l10n/six_i18n.dart';
import 'package:sixpos/design_system/themes/six_mobile_color_scheme.dart';

class PermissoesColaboradorMobile extends StatelessWidget {
  const PermissoesColaboradorMobile({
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
    final visiveis = PermissaoColaborador.filtrar(filtro, (key) => context.t(key));
    visiveis.removeWhere((p) => p.operacaoFrenteCaixa || p.operacaoAssistencia ||
          GrupoConsultaCompras.values.any((grupo) => grupo.inclui(p)));
    final gruposConsultaCompras = {
      for (final grupo in GrupoConsultaCompras.values)
        grupo: grupo.filtrar(context, filtro),
    }..removeWhere((_, itens) => itens.isEmpty);
    final mostraAssistencia = PermissoesAssistenciaField.corresponde(context, filtro);
    final mostraCaixa = PermissoesFrenteCaixaField.corresponde(context, filtro);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final grupo in GrupoPermissao.values) ...[
          if (visiveis.any((p) => p.grupo == grupo) || (grupo == GrupoPermissao.atendimento && (mostraCaixa || mostraAssistencia || gruposConsultaCompras.isNotEmpty))) Padding(
            padding: const EdgeInsets.only(top: 14, bottom: 6),
            child: Text(
              context.t(grupo.chave),
              style: Theme.of(context).textTheme.titleSmall,
            ),
          ),
          if (grupo == GrupoPermissao.atendimento)
            PermissoesFrenteCaixaField(
              key: const ValueKey('permissoes-frente-caixa'),
              marcadas: marcadas,
              indisponiveis: indisponiveis,
              onChanged: onChanged,
              visivel: mostraCaixa,
              buscando: filtro.trim().isNotEmpty,
              ladoALado: false,
              tile: PermissaoColaboradorMobileTile.new,
            ),
          if (grupo == GrupoPermissao.atendimento && mostraAssistencia)
            PermissoesAssistenciaField(
              marcadas: marcadas, onChanged: onChanged, filtro: filtro,
              tile: PermissaoColaboradorMobileTile.new, web: false,
            ),
          if (grupo == GrupoPermissao.atendimento)
            for (final entrada in gruposConsultaCompras.entries)
              PermissoesConsultaComprasField(
                key: ValueKey(entrada.key),
                grupo: entrada.key,
                itens: entrada.value,
                marcadas: marcadas,
                indisponiveis: indisponiveis,
                onChanged: onChanged,
                buscando: filtro.trim().isNotEmpty,
                tile: PermissaoColaboradorMobileTile.new,
              ),
          for (final p in visiveis.where(
            (p) => p.grupo == grupo,
          ))
            Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: PermissaoColaboradorMobileTile(
                icone: p.icone,
                titulo: context.t(p.titulo),
                descricao: context.t(indisponiveis[p] ?? p.descricao),
                marcado: marcadas.contains(p),
                onChanged: onChanged == null || indisponiveis.containsKey(p)
                    ? null
                    : (v) => onChanged!(p, v),
              ),
            ),
        ],
        if (visiveis.isEmpty && !mostraCaixa && !mostraAssistencia && gruposConsultaCompras.isEmpty) Text(acessoColaboradorText(context, 'empty')),
      ],
    );
  }
}

class PermissaoColaboradorMobileTile extends StatelessWidget {
  const PermissaoColaboradorMobileTile({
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
    final cores = context.sixMobileColors;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: marcado ? cores.softAccentSurface : cores.surfaceElevated,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: cores.border),
      ),
      child: SwitchListTile.adaptive(
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
        secondary: Icon(icone, size: 20, color: cores.accent),
        title: Text(
          titulo,
          style: Theme.of(context).textTheme.titleSmall,
        ),
        subtitle: Text(descricao),
        value: marcado,
        onChanged: onChanged,
      ),
    );
  }
}
