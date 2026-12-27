part of 'produto_lista_sub_painel_web.dart';

const _padraoProdutos = {'category', 'code', 'price', 'status'};
const _camposProdutos = [
  'product',
  'category',
  'code',
  'sku',
  'group',
  'model',
  'price',
  'status',
];

extension _TabelaProdutos on _ProdutoListaBodyState {
  Future<void> _restaurarTabela() async {
    try {
      await _preferenciasTabela!.restore((data) {
        if (!mounted || data['columns'] is! List) return;
        final visible =
            _camposProdutos
                .skip(1)
                .where((data['columns'] as List).contains)
                .toSet();
        _atualizarCatalogo(() {
          _visiveis = visible;
          _coluna = visible.contains(data['sort']) ? data['sort'] : 'product';
          _desc = data['desc'] == true;
          if (_ProdutoListaBodyState._opcoesItensPorPagina.contains(
            data['size'],
          )) {
            _itensPorPagina = data['size'];
          }
        }, resetPagination: false);
      });
    } catch (error) {
      debugPrint(
        'Produtos Web: restauração indisponível (${error.runtimeType})',
      );
    }
  }

  Future<void> _salvarTabela() async {
    try {
      await _preferenciasTabela?.save({
        'columns': _visiveis.toList(),
        'sort': _coluna,
        'desc': _desc,
        'size': _itensPorPagina,
      });
    } catch (error) {
      debugPrint(
        'Produtos Web: sincronização indisponível (${error.runtimeType})',
      );
    }
  }

  String _tituloCampo(String id) => switch (id) {
    'status' => context.t('atendimentoTecnico.status', fallback: 'Status'),
    'model' => context.t('atendimentoTecnico.mobile.model'),
    'sku' => 'SKU',
    _ => context.t('produto.webList.table.$id'),
  };

  String _valorCampo(ProdutoModel p, String id) => switch (id) {
    'category' => _categoriaOuTipoLabel(context, p),
    'code' => p.codigoDeBarras.trim(),
    'sku' => p.sku,
    'model' => p.modeloProduto.trim(),
    'group' => _grupoLabel(p),
    'price' => _precoComercial(p),
    'status' => context.t(p.ativo ? 'common.active' : 'common.inactive'),
    _ =>
      p.nomeProduto.trim().isEmpty
          ? context.t('produto.webList.itemWithoutName')
          : p.nomeProduto,
  };

  List<ProdutoModel> _ordenarTabela(List<ProdutoModel> items) {
    final values =
        _coluna == 'price'
            ? null
            : {for (final p in items) p: _valorCampo(p, _coluna).toLowerCase()};
    return items..sort((a, b) {
      final result =
          values == null
              ? a.precoVenda.compareTo(b.precoVenda)
              : values[a]!.compareTo(values[b]!);
      if (result != 0) return _desc ? -result : result;
      final name = a.nomeProduto.compareTo(b.nomeProduto);
      return name != 0 ? name : _chaveProduto(a).compareTo(_chaveProduto(b));
    });
  }

  Widget _barraTabela(Widget busca, List<Widget> campos) => LayoutBuilder(
    builder: (_, box) {
      final compacto = box.maxWidth < 800;
      final width =
          compacto
              ? (box.maxWidth - 20) / 3
              : math.min(226.0, box.maxWidth * .21);
      final filtros = [
        for (final campo in campos) SizedBox(width: width, child: campo),
      ];
      if (compacto) {
        return Column(
          children: [
            busca,
            const SizedBox(height: 8),
            Wrap(spacing: 10, runSpacing: 8, children: filtros),
          ],
        );
      }
      return Row(
        children: [
          Expanded(child: busca),
          for (final filtro in filtros) ...[const SizedBox(width: 10), filtro],
        ],
      );
    },
  );

  Widget _opcoesTabela(Widget resumo) => LayoutBuilder(
    builder: (_, box) {
      final controls = Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          SizedBox(
            width: 210,
            child: _buildModoExibicaoSelector(context, expand: true),
          ),
          if (!_usarGrade) ...[
            const SizedBox(width: 10),
            OutlinedButton.icon(
              onPressed: _escolherColunas,
              icon: const Icon(Icons.view_column_outlined, size: 19),
              label: Text(context.pessoas('columns')),
            ),
          ],
        ],
      );
      if (box.maxWidth < 940) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [resumo, const SizedBox(height: 6), controls],
        );
      }
      return Row(children: [Expanded(child: resumo), controls]);
    },
  );

  Future<void> _escolherColunas() async {
    var campos = {..._visiveis};
    final selected = await showSixWebDialog<Set<String>>(
      context: context,
      builder:
          (ctx) => StatefulBuilder(
            builder:
                (_, update) => AlertDialog(
                  backgroundColor: WebThemeTokens.of(ctx).surfaceElevated,
                  title: Row(
                    children: [
                      Expanded(child: Text(ctx.pessoas('columns'))),
                      IconButton(
                        tooltip: ctx.t('common.close'),
                        onPressed: () => Navigator.pop(ctx),
                        icon: const Icon(Icons.close),
                      ),
                    ],
                  ),
                  content: SizedBox(
                    width: 350,
                    child: SingleChildScrollView(
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          for (final id in _camposProdutos)
                            CheckboxListTile(
                              key: ValueKey('campo-$id'),
                              dense: true,
                              controlAffinity: ListTileControlAffinity.leading,
                              title: Text(_tituloCampo(id)),
                              value: id == 'product' || campos.contains(id),
                              onChanged:
                                  id == 'product'
                                      ? null
                                      : (v) => update(() {
                                        if (v == true) {
                                          campos.add(id);
                                        } else {
                                          campos.remove(id);
                                        }
                                      }),
                            ),
                        ],
                      ),
                    ),
                  ),
                  actions: [
                    TextButton(
                      onPressed:
                          () => update(() {
                            campos = {..._padraoProdutos};
                          }),
                      child: Text(ctx.pessoas('reset')),
                    ),
                    FilledButton(
                      onPressed: () => Navigator.pop(ctx, campos),
                      child: Text(ctx.t('common.apply')),
                    ),
                  ],
                ),
          ),
    );
    if (!mounted || selected == null) return;
    _atualizarCatalogo(() {
      _visiveis = selected;
      if (_coluna != 'product' && !selected.contains(_coluna)) {
        _coluna = 'product';
        _desc = false;
      }
    });
    await _salvarTabela();
  }

  bool _podeEditar(BuildContext ctx, {bool watch = false}) {
    final auth = Provider.of<ColaboradorAutorizacoesProvider?>(
      ctx,
      listen: watch,
    );
    return auth != null && (auth.ehAdministrador || auth.podeEditarProduto);
  }

  Widget _acoesProduto(ProdutoModel p) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      if (_podeEditar(context, watch: true))
        IconButton(
          tooltip: context.t('common.edit'),
          color: WebThemeTokens.of(context).info,
          icon: const Icon(Icons.edit_outlined, size: 19),
          onPressed: () {
            if (_podeEditar(context)) _abrirCadastroParaEdicao(p);
          },
        ),
      IconButton(
        tooltip: context.pessoas('details'),
        icon: const Icon(Icons.chevron_right, size: 21),
        onPressed: () => _detalhesProduto(p),
      ),
    ],
  );

  Future<void> _detalhesProduto(ProdutoModel p) async {
    final canEdit = _podeEditar(context);
    final fields = {
      for (final id in _camposProdutos.skip(1))
        _tituloCampo(id): _valorCampo(p, id),
    };
    final nome = _valorCampo(p, 'product');
    final edit = await showSixWebDialog<bool>(
      context: context,
      builder: (ctx) {
        final tokens = WebThemeTokens.of(ctx);
        return AlertDialog(
          backgroundColor: tokens.surfaceElevated,
          title: Row(
            children: [
              Expanded(child: Text(ctx.pessoas('details'))),
              IconButton(
                tooltip: ctx.t('common.close'),
                onPressed: () => Navigator.pop(ctx),
                icon: const Icon(Icons.close),
              ),
            ],
          ),
          content: SizedBox(
            width: 480,
            child: SingleChildScrollView(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Row(
                    children: [
                      _thumbnail(ctx, p, size: 60),
                      const SizedBox(width: 14),
                      Expanded(
                        child: SelectableText(
                          nome,
                          style: Theme.of(ctx).textTheme.titleMedium,
                        ),
                      ),
                    ],
                  ),
                  const Divider(height: 28),
                  for (final e in fields.entries)
                    if (e.value.isNotEmpty)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 8),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              flex: 2,
                              child: Text(
                                e.key,
                                style: TextStyle(color: tokens.secondaryText),
                              ),
                            ),
                            Expanded(flex: 3, child: SelectableText(e.value)),
                          ],
                        ),
                      ),
                ],
              ),
            ),
          ),
          actions: [
            if (canEdit)
              FilledButton.icon(
                onPressed: () => Navigator.pop(ctx, true),
                icon: const Icon(Icons.edit_outlined, size: 18),
                label: Text(ctx.t('common.edit')),
              ),
          ],
        );
      },
    );
    if (mounted && edit == true && _podeEditar(context)) {
      await _abrirCadastroParaEdicao(p);
    }
  }

  Widget _tabelaProdutos(List<ProdutoModel> itens, double largura) {
    final tokens = WebThemeTokens.of(context);
    final columns = ['product', ..._camposProdutos.where(_visiveis.contains)];
    final width = math.max(largura, 370.0 + _visiveis.length * 148);
    Widget header(String id) {
      final active = _coluna == id;
      final color = active ? tokens.info : tokens.primaryText;
      return InkWell(
        key: ValueKey('ordenar-$id'),
        onTap: () {
          _atualizarCatalogo(() {
            _desc = active && !_desc;
            _coluna = id;
          });
          _salvarTabela();
        },
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 13),
          child: Row(
            mainAxisAlignment:
                id == 'price' ? MainAxisAlignment.end : MainAxisAlignment.start,
            children: [
              Flexible(
                child: Text(
                  _tituloCampo(id),
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(color: color, fontWeight: FontWeight.w600),
                ),
              ),
              Icon(
                active
                    ? (_desc ? Icons.arrow_downward : Icons.arrow_upward)
                    : Icons.unfold_more,
                size: 16,
                color: color,
              ),
            ],
          ),
        ),
      );
    }

    Widget cell(ProdutoModel p, String id) {
      if (id == 'status') {
        return Align(
          alignment: Alignment.centerLeft,
          child: _statusPill(context, p.ativo),
        );
      }
      final value = _valorCampo(p, id);
      final label = Tooltip(
        message: value,
        child: Text(
          value.isEmpty ? '—' : value,
          maxLines: id == 'price' ? 2 : 1,
          overflow: TextOverflow.ellipsis,
          textAlign: id == 'price' ? TextAlign.end : TextAlign.start,
          style: TextStyle(
            color: tokens.primaryText,
            fontWeight: id == 'product' ? FontWeight.w600 : FontWeight.normal,
          ),
        ),
      );
      if (id != 'product') return label;
      return Row(
        children: [
          _thumbnail(context, p, size: 42),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                label,
                Text(
                  _tipoLabel(p),
                  style: TextStyle(color: tokens.secondaryText, fontSize: 12),
                ),
              ],
            ),
          ),
        ],
      );
    }

    Widget line(ProdutoModel? p) => Row(
      children: [
        for (final id in columns)
          Expanded(
            flex: id == 'product' ? 2 : 1,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 10),
              child: p == null ? header(id) : cell(p, id),
            ),
          ),
        SizedBox(
          width: 110,
          child:
              p == null
                  ? null
                  : Align(
                    alignment: Alignment.centerRight,
                    child: _acoesProduto(p),
                  ),
        ),
      ],
    );
    return Scrollbar(
      controller: _horizontalCatalogo,
      thumbVisibility: width > largura,
      notificationPredicate: (n) => n.metrics.axis == Axis.horizontal,
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        controller: _horizontalCatalogo,
        child: SizedBox(
          width: width,
          child: Material(
            color: tokens.cardBackground,
            child: Column(
              children: [
                line(null),
                Divider(height: 1, color: tokens.cardBorder),
                Expanded(
                  child: Scrollbar(
                    controller: _verticalScrollController,
                    child: ListView.separated(
                      controller: _verticalScrollController,
                      padding: const EdgeInsets.only(bottom: 12),
                      itemCount: itens.length,
                      separatorBuilder:
                          (_, __) =>
                              Divider(height: 1, color: tokens.cardBorder),
                      itemBuilder: (_, index) {
                        final p = itens[index];
                        return InkWell(
                          onTap: () => _detalhesProduto(p),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            child: line(p),
                          ),
                        );
                      },
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
