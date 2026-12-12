import '../../../data/services/unidades/catalogo_unidades.dart';
import 'package:flutter/material.dart';
import '../../../l10n/six_i18n.dart';
import '../unidade_selecao_state.dart';
import '../unidades_status.dart';

class CatalogoUnidadesWeb extends StatefulWidget {
  const CatalogoUnidadesWeb({super.key, this.carregar});
  final Future<CatalogoUnidades> Function()? carregar;
  @override
  State<CatalogoUnidadesWeb> createState() => _CatalogoWebState();
}

class _CatalogoWebState extends State<CatalogoUnidadesWeb>
    with UnidadeSelecaoState<CatalogoUnidadesWeb> {
  @override
  Future<CatalogoUnidades> buscarCatalogo() =>
      widget.carregar?.call() ?? super.buscarCatalogo();

  @override
  void initState() {
    super.initState();
    carregarUnidades();
  }

  @override
  Widget build(BuildContext context) {
    final c = catalogo;
    if (c == null || erroUnidades)
      return UnidadesStatus(erro: erroUnidades, recarregar: carregarUnidades);
    final lang = Localizations.localeOf(context).languageCode;
    final inativas = c.inativas;
    Widget grupo(Iterable<Unidade> unidades) => Wrap(
      spacing: 8,
      runSpacing: 6,
      children: [
        for (final u in unidades)
          ActionChip(
            label: Text(u.label(lang)),
            avatar: u.codigo == c.padrao
                ? const Icon(Icons.star_outline, size: 16)
                : null,
            onPressed: c.podeEditar
                ? () => editarOpcao(unidade: u, mobile: false)
                : null,
          ),
      ],
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        grupo(c.disponiveis),
        if (inativas.isNotEmpty && c.podeConfigurar)
          ExpansionTile(
            tilePadding: EdgeInsets.zero,
            expandedAlignment: Alignment.centerLeft,
            title: Text("${context.t('units.inactive')} (${inativas.length})"),
            children: [grupo(inativas)],
          ),
        if (c.podeEditar)
          TextButton.icon(
            icon: const Icon(Icons.add),
            label: Text(context.t('units.add')),
            onPressed: () => editarOpcao(mobile: false),
          ),
      ],
    );
  }
}
