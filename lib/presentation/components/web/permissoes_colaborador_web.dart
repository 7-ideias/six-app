import 'package:sixpos/l10n/acesso_colaborador_text.dart';
import 'package:flutter/material.dart';
import 'package:sixpos/data/models/permissao_colaborador.dart';
import 'package:sixpos/l10n/six_i18n.dart';
import '../../theme/web_theme_tokens.dart';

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
    final visiveis = PermissaoColaborador.filtrar(filtro, (key) => context.t(key));
    if (visiveis.isEmpty) return Text(acessoColaboradorText(context, 'empty'));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        for (final grupo in GrupoPermissao.values.where((g) => visiveis.any((p) => p.grupo == g))) ...[
          Padding(
            padding: const EdgeInsets.only(top: 14, bottom: 6),
            child: Text(
              context.t(grupo.chave),
              style: Theme.of(context).textTheme.titleSmall,
            ),
          ),
          LayoutBuilder(
            builder: (context, constraints) {
              final colunas = (constraints.maxWidth / 300).floor().clamp(1, 4);
              final largura =
                  (constraints.maxWidth - (colunas - 1) * 10) / colunas;
              return Wrap(
                spacing: 10,
                runSpacing: 8,
                children: [
                  for (final p in visiveis.where(
                    (p) => p.grupo == grupo,
                  ))
                    SizedBox(
                      width: largura,
                      child: PermissaoColaboradorWebTile(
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
              );
            },
          ),
        ],
      ],
    );
  }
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
    return DecoratedBox(
      decoration: BoxDecoration(
        color: marcado ? cores.selectedBackground : cores.surfaceMuted,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: cores.cardBorder),
      ),
      child: SwitchListTile.adaptive(
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 2),
        secondary: Icon(icone, size: 20, color: cores.info),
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
