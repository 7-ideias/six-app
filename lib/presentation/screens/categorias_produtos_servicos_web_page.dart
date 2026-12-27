import 'package:sixpos/core/utils/limite_entrada.dart';
import 'package:sixpos/core/utils/entrada_produto.dart';
import 'package:sixpos/core/utils/entrada_pessoa.dart';
import 'package:sixpos/presentation/components/gestao_catalogo_six.dart';
import 'package:sixpos/core/utils/catalogo_comercial.dart';
import 'package:sixpos/providers/colaborador_autorizacoes_provider.dart';
import 'package:provider/provider.dart';
import 'package:sixpos/presentation/layouts/six_web_page_scrollbar.dart';
import 'package:sixpos/presentation/theme/six_web_action_styles.dart';
import 'package:sixpos/presentation/components/web/six_web_modal_header.dart';
import 'package:sixpos/presentation/components/web/six_web_modal_route.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:sixpos/l10n/six_i18n.dart';
import 'package:sixpos/presentation/components/web/six_web_empty_state_card.dart';
import 'package:sixpos/data/models/categoria_catalogo_model.dart';
import 'package:sixpos/data/services/categoria_catalogo/categoria_catalogo_api_client.dart';
import 'package:sixpos/presentation/components/web_dashboard_widgets.dart';
import 'package:sixpos/presentation/theme/web_theme_tokens.dart';

class CategoriasProdutosServicosWebPage extends StatefulWidget {
  const CategoriasProdutosServicosWebPage({
    super.key,
    this.embedded = false,
    this.onBack,
    this.apiClient,
  });

  final bool embedded;
  final VoidCallback? onBack;
  final CategoriaCatalogoApiClient? apiClient;

  @override
  State<CategoriasProdutosServicosWebPage> createState() =>
      _CategoriasProdutosServicosWebPageState();
}

class _CategoriasProdutosServicosWebPageState
    extends State<CategoriasProdutosServicosWebPage> {
  late final CategoriaCatalogoApiClient _api;
  final TextEditingController _buscaController = TextEditingController();

  List<CategoriaCatalogoModel> _categorias = const <CategoriaCatalogoModel>[];
  String _busca = '';
  String? _filtroTipo;
  bool _somenteAtivas = false;
  bool _loading = false;
  String? _erro;

  List<CategoriaCatalogoModel> get _categoriasFiltradas {
    final String termo = _normalizarBusca(_busca);
    return _categorias
        .where((CategoriaCatalogoModel categoria) {
          final bool combinaTexto =
              termo.isEmpty ||
              _normalizarBusca(
                '${categoria.nome} ${categoria.descricao} ${_tipoLabel(categoria.tipo)}',
              ).contains(termo);
          final bool combinaTipo =
              _filtroTipo == null || categoria.tipo == _filtroTipo;
          final bool combinaStatus = !_somenteAtivas || categoria.ativo;
          return combinaTexto && combinaTipo && combinaStatus;
        })
        .toList(growable: false);
  }

  int get _ativas =>
      _categorias.where((CategoriaCatalogoModel item) => item.ativo).length;

  int get _produtos =>
      _categorias.where((CategoriaCatalogoModel item) {
        return item.tipo == 'PRODUTO' || item.tipo == 'AMBOS';
      }).length;

  int get _servicos =>
      _categorias.where((CategoriaCatalogoModel item) {
        return item.tipo == 'SERVICO' || item.tipo == 'AMBOS';
      }).length;

  @override
  void initState() {
    super.initState();
    _api = widget.apiClient ?? HttpCategoriaCatalogoApiClient();
    _recarregar();
  }

  @override
  void dispose() {
    _buscaController.dispose();
    super.dispose();
  }

  Future<void> _recarregar() async {
    setState(() {
      _loading = true;
      _erro = null;
    });

    try {
      final CategoriaCatalogoListResponse response =
          await _api.listarCategorias();
      if (!mounted) return;
      setState(() {
        _categorias = response.categorias;
        _loading = false;
      });
    } on CategoriaCatalogoApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _erro = _mensagemErro(error.statusCode);
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _loading = false;
        _erro = 'Não foi possível carregar as categorias.';
      });
    }
  }

  String _mensagemErro(int statusCode) {
    switch (statusCode) {
      case 400:
        return 'Dados inválidos ou empresa não informada.';
      case 401:
        return 'Sessão expirada. Faça login novamente.';
      case 403:
        return 'Usuário sem vínculo com a empresa.';
      case 409:
        return 'Esta categoria possui vínculo ou nome duplicado.';
      default:
        return 'Erro ao carregar categorias (HTTP $statusCode).';
    }
  }

  String _normalizarBusca(String value) {
    return value.trim().toLowerCase().replaceAll(RegExp(r'\s+'), ' ');
  }

  void _limparFiltros() {
    setState(() {
      _busca = '';
      _filtroTipo = null;
      _somenteAtivas = false;
      _buscaController.clear();
    });
  }

  Future<void> _abrirFormulario({CategoriaCatalogoModel? categoria}) async {
    final CategoriaCatalogoRequest? request =
        await showSixWebDialog<CategoriaCatalogoRequest>(
          context: context,
          barrierDismissible: true,
          builder:
              (BuildContext context) => _EscCloseScope(
                child: _CategoriaCatalogoDialog(categoria: categoria),
              ),
        );

    if (request == null) return;

    setState(() => _loading = true);
    try {
      if (categoria == null) {
        await _api.cadastrarCategoria(request);
      } else {
        await _api.atualizarCategoria(categoria.id, request);
      }
      if (!mounted) return;
      await _recarregar();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            categoria == null
                ? 'Categoria cadastrada com sucesso.'
                : 'Categoria atualizada com sucesso.',
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } on CategoriaCatalogoApiException catch (error) {
      if (!mounted) return;
      setState(() => _loading = false);
      _mostrarErro(_mensagemErro(error.statusCode));
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
      _mostrarErro('Não foi possível salvar a categoria.');
    }
  }

  Future<void> _confirmarExclusao(CategoriaCatalogoModel categoria) async {
    final bool confirmou =
        await showSixWebDialog<bool>(
          context: context,
          barrierDismissible: true,
          builder: (BuildContext dialogContext) {
            return _EscCloseScope(
              child: AlertDialog(
                icon: const Icon(Icons.delete_outline_rounded),
                title: SixWebAlertTitle(
                  onClose: () => Navigator.of(dialogContext).pop(false),
                  child: Text(context.t('interface.excluirCategoria', fallback: 'Excluir categoria')),
                ),
                content: Text(
                  categoria.itensVinculados > 0
                      ? 'Esta categoria possui ${categoria.itensVinculados} item(ns) vinculado(s). O backend bloqueará a exclusão para preservar a referência dos produtos/serviços.'
                      : 'Deseja remover a categoria "${categoria.nome}"?',
                ),
                actions: <Widget>[
                  TextButton(
                    onPressed: () => Navigator.of(dialogContext).pop(false),
                    child: Text(context.t('interface.cancelar', fallback: 'Cancelar')),
                  ),
                  FilledButton.icon(
                    onPressed: () => Navigator.of(dialogContext).pop(true),
                    icon: const Icon(Icons.delete_outline_rounded),
                    label: Text(context.t('interface.excluir', fallback: 'Excluir')),
                  ),
                ],
              ),
            );
          },
        ) ??
        false;

    if (!confirmou) return;

    setState(() => _loading = true);
    try {
      await _api.apagarCategoria(categoria.id);
      if (!mounted) return;
      await _recarregar();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(context.t('interface.categoriaExcluidaComSucesso', fallback: 'Categoria excluída com sucesso.')),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } on CategoriaCatalogoApiException catch (error) {
      if (!mounted) return;
      setState(() => _loading = false);
      _mostrarErro(_mensagemErro(error.statusCode));
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
      _mostrarErro('Não foi possível excluir a categoria.');
    }
  }

  Future<void> _alternarStatus(CategoriaCatalogoModel categoria) async {
    if(categoria.ativo && categoria.itensVinculados>0 &&
        !await confirmarCatalogo(context,'${categoria.nome} · ${context.t("six.impact")} · ${categoria.itensVinculados}')) return;
    if(!mounted)return;
    final CategoriaCatalogoRequest request = CategoriaCatalogoRequest(
      nome: categoria.nome,
      descricao: categoria.descricao,
      tipo: categoria.tipo,
      ativo: !categoria.ativo,
    );

    setState(() => _loading = true);
    try {
      await _api.atualizarCategoria(categoria.id, request);
      if (!mounted) return;
      await _recarregar();
    } on CategoriaCatalogoApiException catch (error) {
      if (!mounted) return;
      setState(() => _loading = false);
      _mostrarErro(_mensagemErro(error.statusCode));
    } catch (_) {
      if (!mounted) return;
      setState(() => _loading = false);
      _mostrarErro('Não foi possível alterar o status da categoria.');
    }
  }

  void _mostrarErro(String mensagem) {
    showSixWebDialog<void>(
      context: context,
      barrierDismissible: true,
      builder: (BuildContext context) {
        return _EscCloseScope(
          child: AlertDialog(
            icon: const Icon(Icons.error_outline_rounded),
            title: SixWebAlertTitle(
              onClose: () => Navigator.of(context).pop(),
              child: Text(context.t('interface.atencao', fallback: 'Atenção')),
            ),
            content: Text(mensagem),
            actions: <Widget>[
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: Text(context.t('interface.fechar', fallback: 'Fechar')),
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final Widget content = Column(
      children: <Widget>[SixWebPageInset(child: _header()), Expanded(child: _body())],
    );
    final Widget closeAwareContent =
        widget.onBack == null
            ? content
            : _EscCloseScope(onEscape: widget.onBack, child: content);

    if (widget.embedded) {
      return Material(
        color: WebThemeTokens.of(context).workspaceBackground,
        child: closeAwareContent,
      );
    }

    return Scaffold(
      backgroundColor: WebThemeTokens.of(context).workspaceBackground,
      appBar: AppBar(title: Text(context.t('interface.categorias', fallback: 'Categorias'))),
      body: SafeArea(child: closeAwareContent),
    );
  }

  Widget _header() {
    return SixWebDashboardHeader(
      icon: Icons.category_outlined,
      title: 'Categorias',
      subtitle:
          'Organize produtos e serviços por grupos comerciais, operacionais e de atendimento.',
      onBack: widget.onBack,
      actions: <Widget>[
        if (_categorias.isNotEmpty || _erro != null)
          OutlinedButton.icon(
            onPressed: _loading ? null : _recarregar,
            icon: const Icon(Icons.refresh_rounded),
            label: Text(context.t('interface.atualizar', fallback: 'Atualizar')),
            style: SixWebActionStyles.secondary(context),
          ),
        if (_categorias.isNotEmpty) _novaCategoria(),
      ],
    );
  }

  Widget _novaCategoria() => FilledButton.icon(
    onPressed: _loading || !permiteCatalogo(context,'CATEGORIA_CRIAR') ? null : () => _abrirFormulario(),
    icon: const Icon(Icons.add_rounded),
    label: Text(context.t('agenda.category.create')),
    style: SixWebActionStyles.primary(context),
  );

  Widget _body() {
    final WebThemeTokens tokens = WebThemeTokens.of(context);
    if (_loading && _categorias.isEmpty) {
      return const Center(
        child: Padding(
          padding: EdgeInsets.all(16),
          child: SizedBox(width: 360, child: SixWebLoadingBlock(height: 150)),
        ),
      );
    }

    if (_categorias.isEmpty) {
      return Padding(
        padding: const EdgeInsets.all(16),
        child: _erro != null
            ? Center(child: _inlineError(_erro!))
            : SixWebEmptyStateCard(
                icon: Icons.category_outlined,
                title: context.t('web.navigation.catalog.categories'),
                description: context.t('agenda.category.empty'),
                action: _novaCategoria(),
              ),
      );
    }

    return RefreshIndicator(
      onRefresh: _recarregar,
      child: LayoutBuilder(
        builder: (BuildContext context, BoxConstraints constraints) {
          final bool compact = SixWebPageInsets.contentWidth(context, constraints) < 900;
          return SixWebPageScrollArea(child: ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: EdgeInsets.fromLTRB(
              widget.embedded ? 24 : 16,
              widget.embedded ? 24 : 16,
              widget.embedded ? 24 : 16,
              widget.embedded ? 28 : 96,
            ),
            children: <Widget>[
              if (_erro != null) ...<Widget>[
                _inlineError(_erro!),
                const SizedBox(height: 18),
              ],
              SixWebEntry(order: 0, child: _kpis(compact)),
              const SizedBox(height: 18),
              SixWebEntry(order: 2, child: _filtros(compact)),
              const SizedBox(height: 18),
              Row(
                children: <Widget>[
                  Expanded(
                    child: Text(
                      context.t('interface.categoriasEncontradas', fallback: 'Categorias encontradas'),
                      style: Theme.of(context).textTheme.titleMedium?.copyWith(
                        color: tokens.primaryText,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                  _countChip('${_categoriasFiltradas.length}'),
                ],
              ),
              const SizedBox(height: 12),
              if (_categoriasFiltradas.isEmpty)
                const SixWebNoData(text: 'Nenhuma categoria encontrada.')
              else
                ...List<Widget>.generate(_categoriasFiltradas.length, (
                  int index,
                ) {
                  final CategoriaCatalogoModel categoria =
                      _categoriasFiltradas[index];
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 12),
                    child: SixWebEntry(
                      order: 3 + index,
                      child: _categoriaCard(categoria, compact: compact),
                    ),
                  );
                }),
            ],
          ));
        },
      ),
    );
  }

  Widget _inlineError(String mensagem) {
    final WebThemeTokens tokens = WebThemeTokens.of(context);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: tokens.danger.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: tokens.danger.withValues(alpha: 0.18)),
      ),
      child: Row(
        children: <Widget>[
          Icon(Icons.error_outline_rounded, color: tokens.danger),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              mensagem,
              style: TextStyle(
                color: tokens.danger,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _kpis(bool compact) {
    final List<_CategoriaMetric> metrics = <_CategoriaMetric>[
      _CategoriaMetric(
        icon: Icons.category_outlined,
        label: 'Categorias',
        value: _categorias.length.toDouble(),
      ),
      _CategoriaMetric(
        icon: Icons.verified_outlined,
        label: 'Ativas',
        value: _ativas.toDouble(),
      ),
      _CategoriaMetric(
        icon: Icons.inventory_2_outlined,
        label: 'Para produtos',
        value: _produtos.toDouble(),
      ),
      _CategoriaMetric(
        icon: Icons.design_services_outlined,
        label: 'Para serviços',
        value: _servicos.toDouble(),
        highlight: true,
      ),
    ];

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: metrics.length,
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: compact ? 2 : 4,
        crossAxisSpacing: 14,
        mainAxisSpacing: 14,
        mainAxisExtent: 118,
      ),
      itemBuilder: (BuildContext context, int index) {
        final _CategoriaMetric metric = metrics[index];
        return SixWebKpiCard(
          icon: metric.icon,
          label: metric.label,
          value: metric.value,
          formatter: (double value) => value.round().toString(),
          highlight: metric.highlight,
        );
      },
    );
  }

  Widget _filtros(bool compact) {
    final WebThemeTokens tokens = WebThemeTokens.of(context);
    return SixWebSectionCard(
      title: 'Busca e filtros',
      subtitle:
          'Encontre categorias por nome, descrição ou tipo de uso no catálogo.',
      icon: Icons.search_rounded,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Wrap(
            spacing: 12,
            runSpacing: 12,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: <Widget>[
              SizedBox(
                width: compact ? double.infinity : 420,
                child: TextField(
                  inputFormatters: [const LimiteEntrada(LimiteEntrada.busca)],
                  controller: _buscaController,
                  onChanged: (String value) => setState(() => _busca = value),
                  decoration: InputDecoration(
                    prefixIcon: Icon(Icons.search_rounded, color: tokens.info),
                    labelText: context.t('interface.buscarCategoria', fallback: 'Buscar categoria'),
                    hintText: context.t('interface.exPecasAssistenciaAcessorios', fallback: 'Ex.: peças, assistência, acessórios...'),
                    filled: true,
                    fillColor: tokens.inputBackground,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: BorderSide(color: tokens.cardBorder),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                      borderSide: BorderSide(color: tokens.selectedBorder),
                    ),
                    labelStyle: TextStyle(color: tokens.secondaryText),
                    hintStyle: TextStyle(color: tokens.mutedText),
                    isDense: true,
                  ),
                  style: TextStyle(color: tokens.primaryText),
                ),
              ),
              FilterChip(
                selected: _somenteAtivas,
                label: Text(context.t('interface.somenteAtivas', fallback: 'Somente ativas')),
                avatar: Icon(
                  Icons.check_circle_outline,
                  size: 18,
                  color: _somenteAtivas ? tokens.primaryText : tokens.info,
                ),
                labelStyle: TextStyle(
                  color:
                      _somenteAtivas
                          ? tokens.primaryText
                          : tokens.secondaryText,
                  fontWeight: FontWeight.w700,
                ),
                selectedColor: tokens.selectedBackground,
                backgroundColor: tokens.cardBackground,
                side: BorderSide(
                  color:
                      _somenteAtivas
                          ? tokens.selectedBorder
                          : tokens.cardBorder,
                ),
                checkmarkColor: tokens.primaryText,
                onSelected:
                    (bool value) => setState(() => _somenteAtivas = value),
              ),
              OutlinedButton.icon(
                onPressed: _limparFiltros,
                icon: const Icon(Icons.filter_alt_off_outlined),
                label: Text(context.t('interface.limparFiltros', fallback: 'Limpar filtros')),
                style: SixWebActionStyles.secondary(context),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: <Widget>[
              ChoiceChip(
                selected: _filtroTipo == null,
                label: Text(context.t('interface.todas', fallback: 'Todas')),
                labelStyle: _choiceChipLabelStyle(_filtroTipo == null),
                selectedColor: tokens.selectedBackground,
                backgroundColor: tokens.cardBackground,
                side: BorderSide(
                  color:
                      _filtroTipo == null
                          ? tokens.selectedBorder
                          : tokens.cardBorder,
                ),
                checkmarkColor: tokens.primaryText,
                onSelected: (_) => setState(() => _filtroTipo = null),
              ),
              ...<String>['PRODUTO', 'SERVICO', 'AMBOS'].map(
                (String tipo) => ChoiceChip(
                  selected: _filtroTipo == tipo,
                  avatar: Icon(
                    _tipoIcon(tipo),
                    size: 18,
                    color:
                        _filtroTipo == tipo ? tokens.primaryText : tokens.info,
                  ),
                  label: Text(_tipoLabel(tipo)),
                  labelStyle: _choiceChipLabelStyle(_filtroTipo == tipo),
                  selectedColor: tokens.selectedBackground,
                  backgroundColor: tokens.cardBackground,
                  side: BorderSide(
                    color:
                        _filtroTipo == tipo
                            ? tokens.selectedBorder
                            : tokens.cardBorder,
                  ),
                  checkmarkColor: tokens.primaryText,
                  onSelected: (_) => setState(() => _filtroTipo = tipo),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _categoriaCard(
    CategoriaCatalogoModel categoria, {
    required bool compact,
  }) {
    final ThemeData theme = Theme.of(context);
    final WebThemeTokens tokens = WebThemeTokens.of(context);
    final Widget leading = Container(
      width: 52,
      height: 52,
      decoration: BoxDecoration(
        color: tokens.info.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Icon(_tipoIcon(categoria.tipo), color: tokens.info),
    );

    final Widget details = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          children: <Widget>[
            Expanded(
              child: Text(
                categoria.nome,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.titleMedium?.copyWith(
                  color: tokens.primaryText,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
            if (!compact) ...<Widget>[
              const SizedBox(width: 12),
              _statusChip(categoria.ativo),
            ],
          ],
        ),
        const SizedBox(height: 6),
        Text(
          categoria.descricao.isEmpty
              ? 'Sem descrição cadastrada.'
              : categoria.descricao,
          maxLines: compact ? 3 : 2,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: tokens.secondaryText,
            height: 1.35,
          ),
        ),
        const SizedBox(height: 12),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: <Widget>[
            _tipoChip(categoria.tipo),
            _infoPill(
              icon: Icons.link_rounded,
              label: '${categoria.itensVinculados} item(ns)',
            ),
            if (categoria.atualizadoEm != null)
              _infoPill(
                icon: Icons.schedule_outlined,
                label: _formatarData(categoria.atualizadoEm!),
              ),
            if (compact) _statusChip(categoria.ativo),
          ],
        ),
      ],
    );

    final Widget actions = Wrap(
      spacing: 8,
      runSpacing: 8,
      alignment: WrapAlignment.end,
      children: <Widget>[
        OutlinedButton.icon(
          onPressed: _loading || !permiteCatalogo(context,'CATEGORIA_INATIVAR') ? null : () => _alternarStatus(categoria),
          icon: Icon(
            categoria.ativo
                ? Icons.visibility_off_outlined
                : Icons.visibility_outlined,
          ),
          label: Text(categoria.ativo ? 'Desativar' : 'Ativar'),
          style: SixWebActionStyles.secondary(context),
        ),
        OutlinedButton.icon(
          onPressed:
              _loading || !permiteCatalogo(context,'CATEGORIA_EDITAR') ? null : () => _abrirFormulario(categoria: categoria),
          icon: const Icon(Icons.edit_outlined),
          label: Text(context.t('interface.editar', fallback: 'Editar')),
          style: SixWebActionStyles.secondary(context),
        ),
        IconButton.outlined(
          onPressed: _loading || context.read<ColaboradorAutorizacoesProvider?>()?.ehAdministrador!=true ? null : () => _confirmarExclusao(categoria),
          tooltip: context.t('interface.excluir', fallback: 'Excluir'),
          icon: const Icon(Icons.delete_outline_rounded),
          style: _iconDangerStyle(),
        ),
      ],
    );

    return _HoverableCategoriaCard(
      child:
          compact
              ? Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      leading,
                      const SizedBox(width: 14),
                      Expanded(child: details),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Align(alignment: Alignment.centerRight, child: actions),
                ],
              )
              : Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: <Widget>[
                  leading,
                  const SizedBox(width: 16),
                  Expanded(child: details),
                  const SizedBox(width: 18),
                  actions,
                ],
              ),
    );
  }

  Widget _statusChip(bool ativo) {
    final WebThemeTokens tokens = WebThemeTokens.of(context);
    final Color color = ativo ? tokens.success : tokens.statusNeutral;
    return Chip(
      avatar: Icon(
        ativo ? Icons.check_circle_outline : Icons.pause_circle_outline,
        size: 18,
        color: color,
      ),
      label: Text(ativo ? 'Ativa' : 'Inativa'),
      labelStyle: TextStyle(color: color, fontWeight: FontWeight.w800),
      side: BorderSide(color: color.withValues(alpha: 0.22)),
      backgroundColor: color.withValues(alpha: 0.08),
    );
  }

  Widget _tipoChip(String tipo) {
    final WebThemeTokens tokens = WebThemeTokens.of(context);
    return Chip(
      avatar: Icon(_tipoIcon(tipo), size: 18, color: tokens.info),
      label: Text(_tipoLabel(tipo)),
      labelStyle: TextStyle(color: tokens.info, fontWeight: FontWeight.w800),
      side: BorderSide(color: tokens.info.withValues(alpha: 0.18)),
      backgroundColor: tokens.info.withValues(alpha: 0.08),
    );
  }

  Widget _infoPill({required IconData icon, required String label}) {
    final ThemeData theme = Theme.of(context);
    final WebThemeTokens tokens = WebThemeTokens.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
      decoration: BoxDecoration(
        color: tokens.inputBackground,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: tokens.cardBorder),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(icon, size: 15, color: tokens.secondaryText),
          const SizedBox(width: 6),
          Text(
            label,
            style: theme.textTheme.bodySmall?.copyWith(
              color: tokens.secondaryText,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }

  String _tipoLabel(String tipo) {
    switch (tipo) {
      case 'SERVICO':
        return 'Serviços';
      case 'AMBOS':
        return 'Produtos e serviços';
      case 'PRODUTO':
      default:
        return 'Produtos';
    }
  }

  IconData _tipoIcon(String tipo) {
    switch (tipo) {
      case 'SERVICO':
        return Icons.design_services_outlined;
      case 'AMBOS':
        return Icons.category_outlined;
      case 'PRODUTO':
      default:
        return Icons.inventory_2_outlined;
    }
  }

  String _formatarData(DateTime data) {
    final String dia = data.day.toString().padLeft(2, '0');
    final String mes = data.month.toString().padLeft(2, '0');
    final String ano = data.year.toString();
    return '$dia/$mes/$ano';
  }

  Widget _countChip(String label) {
    final WebThemeTokens tokens = WebThemeTokens.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: tokens.surfaceMuted,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: tokens.cardBorder),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: tokens.primaryText,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }

  TextStyle _choiceChipLabelStyle(bool selected) {
    final WebThemeTokens tokens = WebThemeTokens.of(context);
    return TextStyle(
      color: selected ? tokens.primaryText : tokens.secondaryText,
      fontWeight: FontWeight.w700,
    );
  }



  ButtonStyle _iconDangerStyle() {
    final WebThemeTokens tokens = WebThemeTokens.of(context);
    return IconButton.styleFrom(
      foregroundColor: tokens.danger,
      disabledForegroundColor: tokens.disabledForeground,
      side: BorderSide(color: tokens.danger.withValues(alpha: 0.26)),
      backgroundColor: Colors.transparent,
    ).copyWith(
      backgroundColor: WidgetStateProperty.resolveWith<Color?>((states) {
        if (states.contains(WidgetState.hovered) ||
            states.contains(WidgetState.pressed)) {
          return tokens.danger.withValues(alpha: 0.08);
        }
        return Colors.transparent;
      }),
    );
  }
}

class _HoverableCategoriaCard extends StatefulWidget {
  const _HoverableCategoriaCard({required this.child});

  final Widget child;

  @override
  State<_HoverableCategoriaCard> createState() =>
      _HoverableCategoriaCardState();
}

class _HoverableCategoriaCardState extends State<_HoverableCategoriaCard> {
  bool _hovered = false;

  @override
  Widget build(BuildContext context) {
    final WebThemeTokens tokens = WebThemeTokens.of(context);
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hovered = true),
      onExit: (_) => setState(() => _hovered = false),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 160),
        curve: Curves.easeOutCubic,
        transform: Matrix4.translationValues(0, _hovered ? -2 : 0, 0),
        width: double.infinity,
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: _hovered ? tokens.hoverBackground : tokens.cardBackground,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(
            color: _hovered ? tokens.selectedBorder : tokens.cardBorder,
          ),
        ),
        child: widget.child,
      ),
    );
  }
}

class _CloseDialogIntent extends Intent {
  const _CloseDialogIntent();
}

class _EscCloseScope extends StatelessWidget {
  const _EscCloseScope({required this.child, this.onEscape});

  final Widget child;
  final VoidCallback? onEscape;

  @override
  Widget build(BuildContext context) {
    return Shortcuts(
      shortcuts: const <ShortcutActivator, Intent>{
        SingleActivator(LogicalKeyboardKey.escape): _CloseDialogIntent(),
      },
      child: Actions(
        actions: <Type, Action<Intent>>{
          _CloseDialogIntent: CallbackAction<_CloseDialogIntent>(
            onInvoke: (_) {
              final VoidCallback? handler = onEscape;
              if (handler != null) {
                handler();
              } else {
                Navigator.of(context).maybePop();
              }
              return null;
            },
          ),
        },
        child: Focus(autofocus: true, child: child),
      ),
    );
  }
}

class _CategoriaCatalogoDialog extends StatefulWidget {
  const _CategoriaCatalogoDialog({this.categoria});

  final CategoriaCatalogoModel? categoria;

  @override
  State<_CategoriaCatalogoDialog> createState() =>
      _CategoriaCatalogoDialogState();
}

class _CategoriaCatalogoDialogState extends State<_CategoriaCatalogoDialog> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final TextEditingController _nomeController;
  late final TextEditingController _descricaoController;
  late String _tipo;
  late bool _ativo;

  @override
  void initState() {
    super.initState();
    final CategoriaCatalogoModel? categoria = widget.categoria;
    _nomeController = TextEditingController(text: categoria?.nome ?? '');
    _descricaoController = TextEditingController(
      text: categoria?.descricao ?? '',
    );
    _tipo = categoria?.tipo ?? 'PRODUTO';
    _ativo = categoria?.ativo ?? true;
  }

  @override
  void dispose() {
    _nomeController.dispose();
    _descricaoController.dispose();
    super.dispose();
  }

  void _salvar() {
    if (_formKey.currentState?.validate() != true) return;
    Navigator.of(context).pop(
      CategoriaCatalogoRequest(
        nome: _nomeController.text.trim(),
        descricao: _descricaoController.text.trim(),
        tipo: _tipo,
        ativo: _ativo,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final WebThemeTokens tokens = WebThemeTokens.of(context);
    final bool editando = widget.categoria != null;
    return AlertDialog(
      icon: Icon(
        editando ? Icons.edit_outlined : Icons.add_circle_outline_rounded,
        color: tokens.info,
      ),
      title: SixWebAlertTitle(
        onClose: () => Navigator.of(context).pop(),
        child: Text(editando ? 'Editar categoria' : 'Nova categoria'),
      ),
      content: SizedBox(
        width: 520,
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              TextFormField(
                controller: _nomeController,
                maxLength: EntradaProduto.categoria.limite,
                buildCounter: EntradaPessoa.contador,
                decoration: InputDecoration(
                  labelText: context.t('interface.nomeDaCategoria', fallback: 'Nome da categoria'),
                  hintText: context.t('interface.exPecasDeReposicao', fallback: 'Ex.: Peças de reposição'),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                validator: (String? value) {
                  if (value == null || value.trim().isEmpty) {
                    return 'Informe o nome da categoria.';
                  }
                  if (value.trim().length < 3) {
                    return 'Use pelo menos 3 caracteres.';
                  }
                  return null;
                },
              ),
              const SizedBox(height: 14),
              TextFormField(
                maxLength: 500,
                maxLengthEnforcement: LimiteEntrada.controlePorFormatador,
                inputFormatters: [const LimiteEntrada(500)],
                controller: _descricaoController,
                maxLines: 3,
                decoration: InputDecoration(
                  labelText: context.t('interface.descricao', fallback: 'Descrição'),
                  hintText: context.t('interface.descrevaQuandoEstaCategoriaDeveSerUsada', fallback: 'Descreva quando esta categoria deve ser usada.'),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
              ),
              const SizedBox(height: 14),
              DropdownButtonFormField<String>(
                value: _tipo,
                decoration: InputDecoration(
                  labelText: context.t('interface.usoDaCategoria', fallback: 'Uso da categoria'),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(16),
                  ),
                ),
                items: <DropdownMenuItem<String>>[
                  DropdownMenuItem(value: 'PRODUTO', child: Text(context.t('interface.produtosAlternativo', fallback: 'Produtos'))),
                  DropdownMenuItem(value: 'SERVICO', child: Text(context.t('interface.servicosAlternativo', fallback: 'Serviços'))),
                  DropdownMenuItem(
                    value: 'AMBOS',
                    child: Text(context.t('interface.produtosEServicos', fallback: 'Produtos e serviços')),
                  ),
                ],
                onChanged: (String? value) {
                  if (value == null) return;
                  setState(() => _tipo = value);
                },
              ),
              const SizedBox(height: 8),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                value: _ativo,
                title: Text(context.t('interface.categoriaAtiva', fallback: 'Categoria ativa')),
                subtitle: Text(
                  context.t('interface.categoriasInativasPodemContinuarVisiveisParaHistorico', fallback: 'Categorias inativas podem continuar visíveis para histórico.'),
                ),
                onChanged: permiteCatalogo(context,'CATEGORIA_INATIVAR')?(bool value) => setState(() => _ativo = value):null,
              ),
            ],
          ),
        ),
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: Text(context.t('interface.cancelar', fallback: 'Cancelar')),
        ),
        FilledButton.icon(
          onPressed: _salvar,
          icon: const Icon(Icons.check_rounded),
          label: Text(context.t('interface.salvar', fallback: 'Salvar')),
        ),
      ],
    );
  }
}

class _CategoriaMetric {
  const _CategoriaMetric({
    required this.icon,
    required this.label,
    required this.value,
    this.highlight = false,
  });

  final IconData icon;
  final String label;
  final double value;
  final bool highlight;
}
