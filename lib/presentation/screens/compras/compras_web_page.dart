import 'compra_error.dart';
import 'package:sixpos/core/services/session_recovery.dart';
import 'package:sixpos/core/utils/limite_entrada.dart';
import 'package:sixpos/presentation/components/novo_acesso.dart';
import 'package:sixpos/presentation/components/six_visual_asset_shimmer.dart';
import 'package:sixpos/presentation/components/web_dashboard_widgets.dart' show SixWebLoadingBlock;
import 'package:sixpos/presentation/components/web/six_web_modal_header.dart';
import 'package:sixpos/presentation/components/web/six_web_modal_route.dart';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import '../../theme/six_web_action_styles.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:sixpos/data/models/web_header_assets_model.dart';
import 'package:sixpos/presentation/components/web/six_managed_web_hero.dart';
import 'package:sixpos/presentation/layouts/six_web_page_shell.dart';
import 'package:sixpos/l10n/six_i18n.dart';
import 'package:sixpos/presentation/components/web/six_web_select_field.dart';
import 'package:sixpos/presentation/theme/web_theme_tokens.dart';
import 'package:sixpos/providers/locale_settings_provider.dart';
import 'package:sixpos/providers/empresa_provider.dart';
import 'package:sixpos/data/models/empresa_model.dart';
import 'package:sixpos/data/models/fornecedor_usuario_model.dart';
import 'package:sixpos/data/services/fornecedor_usuario/fornecedor_usuario_api_client.dart';
import 'package:sixpos/data/services/compras/compra_api_client.dart';
import 'package:sixpos/presentation/screens/compras/compras_recebimento_page.dart';
import 'package:sixpos/presentation/screens/compras/compras_permissoes_page.dart';
import 'package:sixpos/providers/colaborador_autorizacoes_provider.dart';
import 'package:sixpos/core/services/produto_service.dart';
import 'package:sixpos/data/models/produto_model.dart';

part 'compras_demo_models.dart';
part 'compras_demo_store.dart';
part 'compras_web_i18n.dart';
part 'compras_web_i18n_en.dart';
part 'compras_web_i18n_es.dart';
part 'compras_web_editor.dart';
part 'compras_web_widgets.dart';
part 'compras_web_persistencia.dart';

/// Compras por comércio com contas a pagar na confirmação e estoque no recebimento.
class ComprasWebPage extends StatefulWidget {
  const ComprasWebPage({super.key, this.onBack});

  final VoidCallback? onBack;

  @override
  State<ComprasWebPage> createState() => _ComprasWebPageState();
}

class _ComprasWebPageState extends State<ComprasWebPage> {
  final _ComprasDemoStore _store = _ComprasDemoStore.instance;
  final CompraApiClient _comprasApi = CompraApiClient();
  CompraAcesso _acesso = CompraAcesso.negado;
  final HttpFornecedorUsuarioApiClient _fornecedoresApi = HttpFornecedorUsuarioApiClient();
  final ProdutoService _produtosApi = ProdutoService();
  late final EmpresaProvider _empresaProvider;
  EmpresaModel? _empresaAnterior;
  int _geracao = 0;
  bool _carregando = true;
  bool _executando = false;

  void _definirExecucao(bool valor) {
    if (mounted) setState(() => _executando = valor);
  }
  String? _erroCarga;
  final TextEditingController _buscaController = TextEditingController();

  _CompraDemo? _compraSelecionada;
  _CompraDemoStep _etapaAtual = _CompraDemoStep.dados;
  _CompraFiltroStatus _filtroStatus = _CompraFiltroStatus.todos;
  _CompraOrdenacao _ordenacao = _CompraOrdenacao.maisRecentes;
  _CompraPeriodo _periodo = _CompraPeriodo.todos;

  void _rebuild(VoidCallback mutation) {
    if (!mounted) {
      return;
    }
    setState(mutation);
  }

  @override
  void initState() {
    super.initState();
    SessionRecovery.instance.resumed.addListener(_onSessionResumed);
    _empresaProvider = EmpresaProvider();
    _empresaAnterior = _empresaProvider.empresa;
    _empresaProvider.addListener(_empresaMudou);
    _store.reset();
    _carregar();
  }

  void _empresaMudou() {
    final atual = _empresaProvider.empresa;
    if (identical(atual, _empresaAnterior)) return;
    _empresaAnterior = atual;
    _carregar();
  }

  void _onSessionResumed() {
    if (mounted && _erroCarga != null && _compraSelecionada == null) _carregar();
  }

  Future<void> _carregar() async {
    final geracao = ++_geracao;
    setState(() {
      _carregando = true;
      _erroCarga = null;
      _compraSelecionada = null;
      _store.reset();
      _acesso = CompraAcesso.negado;
    });
    try {
      final acesso = await _comprasApi.consultarAcesso();
      if (!mounted || geracao != _geracao) return;
      if (!acesso.consultar) {
        setState(() {
          _carregando = false;
          _erroCarga = 'Sem permissão para consultar compras neste comércio.';
        });
        return;
      }
      final compras = await _comprasApi.listar();
      // Usa autorizacao de Compras; nao requer acesso ao cadastro geral de fornecedores.
      final fornecedores = (await _comprasApi.listarFornecedores())
          .map(FornecedorUsuario.fromJson).toList(growable: false);
      List<ProdutoModel> produtos = [];
      try {
        produtos = await _produtosApi.buscarProdutosAtivosParaEstoque();
      } catch (_) {
        produtos = [];
      }
      if (!mounted || geracao != _geracao) return;
      setState(() {
        _acesso = acesso;
        _store.compras.addAll(compras.map(_compraDaApi));
        _store.fornecedores.addAll(fornecedores.where((f) => f.ativo).map(
          (f) => _FornecedorDemo(
            id: f.id, nome: f.nome, documento: f.documento,
            email: f.email, telefone: f.telefone,
          ),
        ),);
        _store.produtos.addAll(produtos
            .where((p) => p.ativo && p.id != null && p.id!.isNotEmpty)
            .map((p) {
          double custo = 0;
          for (final m in p.objEntradaSaidaProduto ?? []) {
            if (m.valorCusto > 0) custo = m.valorCusto;
          }
          final double saldo = (p.objEntradaSaidaProduto ?? [])
              .fold<double>(0, (total, movimento) => total + movimento.quantidade,);
          return _ProdutoCompraDemo(
            id: p.id!, nome: p.nomeProduto, codigo: p.codigoDeBarras,
            unidade: p.regrasOperacionais?.unidadeMedida ?? 'UN',
            ultimoCusto: custo, estoqueAtual: saldo,
          );
        }),);
        _carregando = false;
      });
    } catch (e) {
      if (!mounted || geracao != _geracao) return;
      setState(() {
        _carregando = false;
        _erroCarga = compraError(context, e);
      });
    }
  }

  Future<void> _receberCompra(_CompraDemo compra) async {
    if (!_acesso.receber) return;
    try {
      final atual = await _comprasApi.buscar(compra.id);
      if (!mounted) return;
      final bool? ok = await showSixWebDialog<bool>(
        context: context,
        builder: (_) => Dialog(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720, maxHeight: 790,),
            child: ComprasRecebimentoPage(api: _comprasApi, compra: atual),
          ),
        ),
      );
      if (ok == true && mounted) await _carregar();
    } catch (e) {
      if (mounted) _mostrarMensagem(compraError(context, e), erro: true);
    }
  }

  Future<void> _reconciliarFinanceiro(_CompraDemo compra) async {
    if (_executando || !_acesso.confirmar) return;
    _definirExecucao(true);
    try {
      final data = await _comprasApi.reconciliarFinanceiro(compra.id);
      if (!mounted) return;
      _marcarSalva(compra, data);
      if (data['integracaoFinanceiraStatus'] == 'CONCLUIDA') {
        _mostrarMensagem('Parcelas sincronizadas com a Agenda Financeira.');
      } else {
        _mostrarMensagem('Sincronização financeira pendente. Nova tentativa será feita automaticamente.', erro: true,);
      }
    } catch (e) {
      if (mounted) _mostrarMensagem(compraError(context, e), erro: true);
    } finally {
      if (mounted) setState(() => _executando = false);
    }
  }

  void _marcarSalva(_CompraDemo anterior, Map<String, dynamic> dados) {
    final salva = _compraDaApi(dados);
    _store.compras.removeWhere((c) => c.id == anterior.id || c.id == salva.id);
    _store.compras.insert(0, salva);
    _rebuild(() => _compraSelecionada = salva);
  }

  Future<_CompraDemo?> _salvarRascunho(_CompraDemo compra) async {
    if (_executando || !compra.editavel ||
        (compra.id.startsWith('compra-') ? !_acesso.criar : !_acesso.editar)) return null;
    _definirExecucao(true);
    try {
      final dados = compra.id.startsWith('compra-')
          ? await _comprasApi.criar(_compraParaApi(compra))
          : await _comprasApi.atualizar(compra.id, _compraParaApi(compra));
      if (!mounted) return null;
      _marcarSalva(compra, dados);
      _mostrarMensagem('Rascunho salvo neste comércio.');
      return _compraDaApi(dados);
    } catch (e) {
      if (mounted) _mostrarMensagem(compraError(context, e), erro: true);
      return null;
    } finally {
      if (mounted) setState(() => _executando = false);
    }
  }

  @override
  void dispose() {
    SessionRecovery.instance.resumed.removeListener(_onSessionResumed);
    _geracao++;
    _empresaProvider.removeListener(_empresaMudou);
    _buscaController.dispose();
    super.dispose();
  }

  String _formatarMoeda(double valor, {String? codigoMoeda}) {
    final LocaleSettingsProvider regionalizacao =
        context.read<LocaleSettingsProvider>();
    final String codigo = codigoMoeda ?? regionalizacao.currencyCode;
    return regionalizacao.formatMoneyFor(valor, codigo);
  }

  String _formatarData(DateTime data) {
    return context.read<LocaleSettingsProvider>().formatDate(data);
  }

  String _formatarDataHora(DateTime data) {
    final LocaleSettingsProvider regionalizacao =
        context.read<LocaleSettingsProvider>();
    return '${regionalizacao.formatDate(data)} • ${regionalizacao.formatTime(data)}';
  }

  double _parseNumero(String value) =>
      context.read<LocaleSettingsProvider>().tryParseAmount(value) ?? 0;

  String _numeroEditavel(num value) =>
      context.read<LocaleSettingsProvider>().editableNumber(value);

  List<_CompraDemo> get _comprasFiltradas {
    final String query = _buscaController.text.trim().toLowerCase();
    final DateTime agora = context.read<LocaleSettingsProvider>().calendarNow;
    final List<_CompraDemo> resultado = _store.compras
        .where((_CompraDemo compra) {
          final bool statusValido = switch (_filtroStatus) {
            _CompraFiltroStatus.todos => true,
            _CompraFiltroStatus.rascunho =>
              compra.status == _CompraDemoStatus.rascunho,
            _CompraFiltroStatus.confirmada =>
              compra.status == _CompraDemoStatus.confirmada,
            _CompraFiltroStatus.cancelada =>
              compra.status == _CompraDemoStatus.cancelada,
          };
          if (!statusValido) {
            return false;
          }

          final bool periodoValido = switch (_periodo) {
            _CompraPeriodo.todos => true,
            _CompraPeriodo.seteDias => compra.atualizadaEm.isAfter(
              agora.subtract(const Duration(days: 7)),
            ),
            _CompraPeriodo.trintaDias => compra.atualizadaEm.isAfter(
              agora.subtract(const Duration(days: 30)),
            ),
            _CompraPeriodo.mesAtual =>
              compra.atualizadaEm.year == agora.year &&
                  compra.atualizadaEm.month == agora.month,
          };
          if (!periodoValido) {
            return false;
          }

          if (query.isEmpty) {
            return true;
          }
          final String searchable =
              <String>[
                compra.identificadorVisual,
                compra.fornecedorNome,
                compra.fornecedorDocumento,
                compra.numeroDocumento,
                compra.tipoDocumento,
                ...compra.itens.map((_CompraDemoItem item) => item.descricao),
              ].join(' ').toLowerCase();
          return searchable.contains(query);
        })
        .toList(growable: false);

    resultado.sort((_CompraDemo a, _CompraDemo b) {
      return switch (_ordenacao) {
        _CompraOrdenacao.maisRecentes => b.atualizadaEm.compareTo(
          a.atualizadaEm,
        ),
        _CompraOrdenacao.maisAntigas => a.atualizadaEm.compareTo(
          b.atualizadaEm,
        ),
        _CompraOrdenacao.maiorValor => b.totalCompra.compareTo(a.totalCompra),
        _CompraOrdenacao.menorValor => a.totalCompra.compareTo(b.totalCompra),
      };
    });
    return resultado;
  }

  double get _totalConfirmado {
    return _store.compras
        .where(
          (_CompraDemo compra) => compra.status == _CompraDemoStatus.confirmada,
        )
        .fold<double>(
          0,
          (double sum, _CompraDemo compra) => sum + compra.totalCompra,
        );
  }

  double get _totalContasPagar {
    return _store.compras
        .where(
          (_CompraDemo compra) =>
              compra.status == _CompraDemoStatus.confirmada &&
              compra.gerarContaPagar &&
              !compra.jaPago,
        )
        .fold<double>(
          0,
          (double sum, _CompraDemo compra) => sum + compra.totalCompra,
        );
  }

  int get _quantidadeRascunhos =>
      _store.compras
          .where(
            (_CompraDemo compra) => compra.status == _CompraDemoStatus.rascunho,
          )
          .length;

  int get _itensComEntrada => _store.compras
      .expand((c) => c.recebimentos)
      .where((r) => r['status'] == 'CONCLUIDO')
      .expand((r) => (r['itens'] as List? ?? const []))
      .whereType<Map<String, dynamic>>()
      .length;


  void _novaCompra() {
    if (!_acesso.criar) return;
    final String moeda = context.read<LocaleSettingsProvider>().currencyCode;
    final _CompraDemo compra = _store.criarRascunho(moeda: moeda,
      agora: context.read<LocaleSettingsProvider>().calendarNow,)
      ..moedaContabil = moeda;
    setState(() {
      _compraSelecionada = compra;
      registrarAcessoAberto(context, PermissaoColaborador.comprasCreate);
      _etapaAtual = _CompraDemoStep.dados;
    });
  }

  void _abrirCompra(_CompraDemo compra) {
    if (compra.editavel && _acesso.editar) registrarAcessoAberto(context, PermissaoColaborador.comprasEdit);
    setState(() {
      _compraSelecionada = compra;
      _etapaAtual =
          compra.editavel ? _CompraDemoStep.dados : _CompraDemoStep.resumo;
    });
  }

  void _voltarParaLista() {
    setState(() {
      _compraSelecionada = null;
      _etapaAtual = _CompraDemoStep.dados;
    });
  }

  void _duplicarCompra(_CompraDemo compra) {
    if (!_acesso.criar) return;
    final _CompraDemo copia = _store.duplicar(compra,
      agora: context.read<LocaleSettingsProvider>().calendarNow,);
    setState(() {
      _compraSelecionada = copia;
      _etapaAtual = _CompraDemoStep.dados;
    });
    _mostrarMensagem(context.comprasT('compras.message.duplicated'));
  }

  Future<void> _redefinirDemonstracao() async => _carregar();

  void _mostrarMensagem(String mensagem, {bool erro = false}) {
    final WebThemeTokens tokens = WebThemeTokens.of(context);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          behavior: SnackBarBehavior.floating,
          backgroundColor: erro ? tokens.danger : tokens.primaryText,
          content: Text(mensagem),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    context.watch<LocaleSettingsProvider>();
    final WebThemeTokens tokens = WebThemeTokens.of(context);
    final ThemeData theme = Theme.of(context);
    return Theme(
      data: theme.copyWith(
        outlinedButtonTheme: OutlinedButtonThemeData(
          style: SixWebActionStyles.secondary(context),
        ),
        filledButtonTheme: FilledButtonThemeData(
          style: SixWebActionStyles.primary(context),
        ),
        textButtonTheme: TextButtonThemeData(
          style: SixWebActionStyles.text(context),
        ),
      ),
      child: ColoredBox(
        color: tokens.workspaceBackground,
        child: AnimatedSwitcher(
          duration: WebThemeTokens.transitionDuration,
          switchInCurve: Curves.easeOutCubic,
          switchOutCurve: Curves.easeInCubic,
          child: _carregando
              ? _buildCarregamentoCompras()
              : _erroCarga != null
                ? Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
                    Text(_erroCarga!, textAlign: TextAlign.center),
                    const SizedBox(height: 12),
                    OutlinedButton(onPressed: _carregar, child: Text(context.t('interface.tentarNovamente', fallback: 'Tentar novamente')),),
                  ],),)
                : _compraSelecionada == null
                    ? _buildListaCompras()
                    : _buildEditorCompra(_compraSelecionada!),
        ),
      ),
    );
  }

  Widget _buildCarregamentoCompras() {
    return SixWebPageShell.scrollable(
      key: const ValueKey('compras-loading'),
      child: Semantics(
        liveRegion: true,
        label: context.t('common.loading'),
        excludeSemantics: true,
        child: LayoutBuilder(
          builder: (context, constraints) {
            final compacto = SixWebPageInsets.contentWidth(context, constraints) < 840;
            final heroHeight = compacto ? 180.0 : 196.0;
            return SixWebPageScrollArea(child: ListView(
              padding: SixWebPageShell.scrollPadding,
              children: [
                if (MediaQuery.disableAnimationsOf(context))
                  SixWebLoadingBlock(height: heroHeight, highlight: true)
                else
                  SixVisualAssetShimmer(height: heroHeight),
                SixWebPageShell.sectionGap,
                _buildIndicadores(compacto),
                SixWebPageShell.sectionGap,
                SixWebLoadingBlock(height: compacto ? 160 : 96),
                SixWebPageShell.sectionGap,
                for (var row = 0; row < 3; row++)
                  const Padding(
                    padding: EdgeInsets.only(bottom: 10),
                    child: SixWebLoadingBlock(height: 88),
                  ),
              ],
            ));
          },
        ),
      ),
    );
  }

  Widget _buildListaCompras() {
    final ThemeData theme = Theme.of(context);
    final WebThemeTokens tokens = WebThemeTokens.of(context);
    final List<_CompraDemo> compras = _comprasFiltradas;
    return SixWebPageShell.scrollable(
      child: LayoutBuilder(
        key: const ValueKey<String>('compras-lista'),
        builder: (BuildContext context, BoxConstraints constraints) {
          final bool compacto = SixWebPageInsets.contentWidth(context, constraints) < 840;
          const EdgeInsets padding = SixWebPageShell.scrollPadding;
          return Column(
            children: <Widget>[
              Expanded(
                child: SixWebPageScrollArea(child: CustomScrollView(
                  slivers: <Widget>[
                    SliverPadding(
                      padding: padding,
                      sliver: SliverList(
                        delegate: SliverChildListDelegate(<Widget>[
                          _buildCabecalhoLista(compacto),
                          SixWebPageShell.sectionGap,
                          _buildIndicadores(compacto),
                          SixWebPageShell.sectionGap,
                          _buildFiltros(compacto),
                          SixWebPageShell.sectionGap,
                          if (compras.isEmpty)
                            _CompraSurfaceCard(
                              child: _CompraEmptyState(
                                icon: Icons.search_off_outlined,
                                title: context.comprasT(
                                  'compras.empty.filtered.title',
                                ),
                                description: context.comprasT(
                                  'compras.empty.filtered.description',
                                ),
                                action: OutlinedButton.icon(
                                  onPressed: () {
                                    setState(() {
                                      _buscaController.clear();
                                      _filtroStatus = _CompraFiltroStatus.todos;
                                      _periodo = _CompraPeriodo.todos;
                                    });
                                  },
                                  icon: const Icon(
                                    Icons.filter_alt_off_outlined,
                                  ),
                                  label: Text(
                                    context.comprasT('compras.filters.clear'),
                                  ),
                                ),
                              ),
                            )
                          else
                            ...compras.indexed.map(
                              (entry) => Padding(
                                padding: const EdgeInsets.only(bottom: 10),
                                child: _buildCompraCard(
                                  compra: entry.$2,
                                  compacto: compacto,
                                ),
                              ),
                            ),
                        ]),
                      ),
                    ),
                  ],
                )),
              ),
              SixWebPageInset(child: Container(
                width: double.infinity,
                padding: EdgeInsets.symmetric(
                  horizontal: compacto ? 16 : 26,
                  vertical: 10,
                ),
                decoration: BoxDecoration(
                  color: tokens.surface,
                  border: Border(top: BorderSide(color: tokens.cardBorder)),
                ),
                child: Wrap(
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 12,
                  runSpacing: 8,
                  children: <Widget>[
                    Text(
                      context
                          .comprasT('compras.footer.count')
                          .replaceAll('{count}', compras.length.toString()),
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: tokens.secondaryText,
                      ),
                    ),
                    TextButton.icon(
                      onPressed: _redefinirDemonstracao,
                      icon: const Icon(Icons.restart_alt_rounded, size: 18),
                      label: Text(context.t('interface.atualizarCompras', fallback: 'Atualizar compras')),
                    ),
                  ],
                ),
              )),
            ],
          );
        },
      ),
    );
  }

  Future<void> _editarPermissoesCompras() async {
    final page = ComprasPermissoesPage(api: _comprasApi);
    final bool compacto = MediaQuery.sizeOf(context).width < 700;
    if (compacto) {
      await showSixWebModalSheet<void>(
        context: context, useSafeArea: true, isScrollControlled: true,
        showDragHandle: true,
        builder: (_) => FractionallySizedBox(heightFactor: .90, child: page),
      );
    } else {
      await showSixWebDialog<void>(
        context: context,
        builder: (_) => Dialog(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 690, maxHeight: 700,),
            child: page,
          ),
        ),
      );
    }
  }

  Widget _buildCabecalhoLista(bool compacto) {
    return SixManagedWebHero(
      page: WebHeaderAssetPage.compras,
      icon: Icons.shopping_cart_outlined,
      title: context.comprasT('compras.title'),
      subtitle: context.comprasT('compras.subtitle'),
      onBack: widget.onBack,
      actions: <Widget>[
        if (context.watch<ColaboradorAutorizacoesProvider?>()?.ehAdministrador == true)
          OutlinedButton.icon(
            onPressed: _editarPermissoesCompras,
            icon: const Icon(Icons.admin_panel_settings_outlined),
            label: Text(context.t('interface.permissoes', fallback: 'Permissões')),
          ),
        if (_acesso.criar)
        FilledButton.icon(
          onPressed: _executando ? null : _novaCompra,
          icon: const Icon(Icons.add_rounded),
          label: NovoAcesso(PermissaoColaborador.comprasCreate, child: Text(context.comprasT('compras.new'))),
        ),
      ],
    );
  }

  Widget _buildIndicadores(bool compacto) {
    final WebThemeTokens tokens = WebThemeTokens.of(context);
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final double largura = constraints.maxWidth;
        final int colunas =
            largura >= 1100
                ? 4
                : largura >= 580
                ? 2
                : 1;
        final double itemWidth =
            (largura - ((colunas - 1) * SixWebPageShell.sectionSpacing)) /
            colunas;
        return Wrap(
          spacing: SixWebPageShell.sectionSpacing,
          runSpacing: SixWebPageShell.sectionSpacing,
          children: _carregando
              ? List.generate(4, (_) => SizedBox(
                  width: itemWidth,
                  child: const SixWebLoadingBlock(height: 100),
                ))
              : <Widget>[
            SizedBox(
              width: itemWidth,
              child: _CompraKpiCard(
                icon: Icons.receipt_long_outlined,
                label: context.comprasT('compras.kpi.confirmedValue'),
                value: _formatarMoeda(_totalConfirmado),
                helper: context.comprasT('compras.kpi.confirmedValue.helper'),
                accent: tokens.success,
              ),
            ),
            SizedBox(
              width: itemWidth,
              child: _CompraKpiCard(
                icon: Icons.account_balance_wallet_outlined,
                label: context.comprasT('compras.kpi.payables'),
                value: _formatarMoeda(_totalContasPagar),
                helper: context.comprasT('compras.kpi.payables.helper'),
                accent: tokens.info,
              ),
            ),
            SizedBox(
              width: itemWidth,
              child: _CompraKpiCard(
                icon: Icons.edit_note_outlined,
                label: context.comprasT('compras.kpi.drafts'),
                value: _quantidadeRascunhos.toString(),
                helper: context.comprasT('compras.kpi.drafts.helper'),
                accent: tokens.warning,
              ),
            ),
            SizedBox(
              width: itemWidth,
              child: _CompraKpiCard(
                icon: Icons.inventory_2_outlined,
                label: context.comprasT('compras.kpi.stockItems'),
                value: _itensComEntrada.toString(),
                helper: context.comprasT('compras.kpi.stockItems.helper'),
                accent: tokens.financialPositive,
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _buildFiltros(bool compacto) {
    final WebThemeTokens tokens = WebThemeTokens.of(context);
    return _CompraSurfaceCard(
      padding: const EdgeInsets.all(14),
      child: LayoutBuilder(
        builder: (BuildContext context, BoxConstraints constraints) {
          final bool narrow = constraints.maxWidth < 760;
          final Widget busca = TextField(
            inputFormatters: [const LimiteEntrada(LimiteEntrada.busca)],
            controller: _buscaController,
            onChanged: (_) => setState(() {}),
            decoration: InputDecoration(
              labelText: context.comprasT('compras.filters.search'),
              hintText: context.comprasT('compras.filters.searchHint'),
              prefixIcon: const Icon(Icons.search_rounded),
              suffixIcon:
                  _buscaController.text.isEmpty
                      ? null
                      : IconButton(
                        tooltip: context.comprasT('common.clear'),
                        onPressed: () {
                          _buscaController.clear();
                          setState(() {});
                        },
                        icon: const Icon(Icons.close_rounded),
                      ),
              filled: true,
              fillColor: tokens.inputBackground,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
              ),
            ),
          );
          final List<String> statusOptions = <String>[
            context.comprasT('common.all'),
            context.comprasT('compras.status.draft'),
            context.comprasT('compras.status.confirmed'),
            context.comprasT('compras.status.cancelled'),
          ];
          final Widget status = SixWebSelectField(
            label: context.comprasT('compras.filters.status'),
            value: _labelFiltroStatus(_filtroStatus),
            items: statusOptions,
            icon: Icons.flag_outlined,
            width: double.infinity,
            onSelected: (String selected) {
              setState(() => _filtroStatus = _statusPorLabel(selected));
            },
          );
          final List<String> periodoOptions = <String>[
            context.comprasT('compras.period.all'),
            context.comprasT('compras.period.7days'),
            context.comprasT('compras.period.30days'),
            context.comprasT('compras.period.currentMonth'),
          ];
          final Widget periodo = SixWebSelectField(
            label: context.comprasT('compras.filters.period'),
            value: _labelPeriodo(_periodo),
            items: periodoOptions,
            icon: Icons.calendar_today_outlined,
            width: double.infinity,
            onSelected: (String selected) {
              setState(() => _periodo = _periodoPorLabel(selected));
            },
          );
          final List<String> ordenacaoOptions = <String>[
            context.comprasT('compras.sort.recent'),
            context.comprasT('compras.sort.oldest'),
            context.comprasT('compras.sort.highest'),
            context.comprasT('compras.sort.lowest'),
          ];
          final Widget ordenacao = SixWebSelectField(
            label: context.comprasT('compras.filters.sort'),
            value: _labelOrdenacao(_ordenacao),
            items: ordenacaoOptions,
            icon: Icons.swap_vert_rounded,
            width: double.infinity,
            onSelected: (String selected) {
              setState(() => _ordenacao = _ordenacaoPorLabel(selected));
            },
          );
          if (narrow) {
            return Column(
              children: <Widget>[
                busca,
                const SizedBox(height: 10),
                Row(
                  children: <Widget>[
                    Expanded(child: status),
                    const SizedBox(width: 10),
                    Expanded(child: periodo),
                  ],
                ),
                const SizedBox(height: 10),
                ordenacao,
              ],
            );
          }
          return Row(
            children: <Widget>[
              Expanded(flex: 3, child: busca),
              const SizedBox(width: 10),
              Expanded(child: status),
              const SizedBox(width: 10),
              Expanded(child: periodo),
              const SizedBox(width: 10),
              Expanded(child: ordenacao),
            ],
          );
        },
      ),
    );
  }

  Widget _buildCompraCard({
    required _CompraDemo compra,
    required bool compacto,
  }) {
    final ThemeData theme = Theme.of(context);
    final WebThemeTokens tokens = WebThemeTokens.of(context);
    final String fornecedor =
        compra.fornecedorNome.trim().isEmpty
            ? context.comprasT('compras.supplier.notSelected')
            : compra.fornecedorNome;
    final String documento =
        compra.numeroDocumento.trim().isEmpty
            ? context.comprasT('compras.document.notInformed')
            : '${compra.tipoDocumento} ${compra.numeroDocumento}';

    final Widget resumo = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Wrap(
          spacing: 8,
          runSpacing: 7,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: <Widget>[
            Text(
              compra.identificadorVisual,
              style: theme.textTheme.titleMedium?.copyWith(
                color: tokens.primaryText,
                fontWeight: FontWeight.w900,
              ),
            ),
            _CompraStatusBadge(status: compra.status),
            if (compra.status == _CompraDemoStatus.confirmada) ...[
              Text('Estoque: ${compra.statusRecebimento ?? 'PENDENTE'}',
                  style: theme.textTheme.labelSmall,),
              Text('Financeiro: ${compra.integracaoFinanceiraStatus ?? 'LEGADO'}',
                  style: theme.textTheme.labelSmall,),
            ],
          ],
        ),
        const SizedBox(height: 8),
        Text(
          fornecedor,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.bodyLarge?.copyWith(
            color: tokens.primaryText,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 6),
        Wrap(
          spacing: 12,
          runSpacing: 6,
          children: <Widget>[
            _metadataCard(Icons.receipt_long_outlined, documento),
            _metadataCard(
              Icons.inventory_2_outlined,
              context
                  .comprasT('compras.list.itemsCount')
                  .replaceAll('{count}', compra.itens.length.toString()),
            ),
            _metadataCard(
              Icons.event_outlined,
              _formatarData(compra.dataEntrada),
            ),
            if (compra.gerarContaPagar &&
                compra.status != _CompraDemoStatus.cancelada)
              _metadataCard(
                Icons.account_balance_wallet_outlined,
                context
                    .comprasT('compras.list.installments')
                    .replaceAll(
                      '{count}',
                      compra.quantidadeParcelas.toString(),
                    ),
              ),
          ],
        ),
      ],
    );

    final Widget valores = ConstrainedBox(
      constraints: const BoxConstraints(minWidth: 185),
      child: Container(
        padding: const EdgeInsets.all(13),
        decoration: BoxDecoration(
          color: tokens.surfaceMuted,
          borderRadius: BorderRadius.circular(13),
          border: Border.all(color: tokens.cardBorder),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: <Widget>[
            Text(
              context.comprasT('compras.list.total'),
              style: theme.textTheme.labelMedium?.copyWith(
                color: tokens.secondaryText,
              ),
            ),
            const SizedBox(height: 3),
            Text(
              _formatarMoeda(compra.totalCompra, codigoMoeda: compra.moeda),
              style: theme.textTheme.titleLarge?.copyWith(
                color: tokens.primaryText,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 5),
            Text(
              context
                  .comprasT('compras.list.updated')
                  .replaceAll('{date}', _formatarDataHora(compra.atualizadaEm)),
              textAlign: TextAlign.right,
              style: theme.textTheme.bodySmall?.copyWith(
                color: tokens.mutedText,
              ),
            ),
          ],
        ),
      ),
    );

    final Widget acoes = Wrap(
      spacing: 7,
      runSpacing: 7,
      alignment: WrapAlignment.end,
      children: <Widget>[
        OutlinedButton.icon(
          onPressed: () => _abrirCompra(compra),
          icon: Icon(
            compra.editavel ? Icons.edit_outlined : Icons.visibility_outlined,
            size: 18,
          ),
          label: NovoAcesso(compra.editavel && _acesso.editar ? PermissaoColaborador.comprasEdit : null, child: Text(
            compra.editavel
                ? context.comprasT('common.edit')
                : context.comprasT('compras.action.view'),
          )),
        ),
        PopupMenuButton<String>(
          tooltip: context.comprasT('compras.action.more'),
          onSelected: (String action) {
            switch (action) {
              case 'duplicate':
                _duplicarCompra(compra);
                return;
              case 'cancel':
                _solicitarCancelamento(compra);
                return;
            }
          },
          itemBuilder:
              (BuildContext context) => <PopupMenuEntry<String>>[
                PopupMenuItem<String>(
                  value: 'duplicate',
                  child: ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.copy_outlined),
                    title: Text(context.comprasT('compras.action.duplicate')),
                  ),
                ),
                if (compra.status != _CompraDemoStatus.cancelada)
                  PopupMenuItem<String>(
                    value: 'cancel',
                    child: ListTile(
                      dense: true,
                      contentPadding: EdgeInsets.zero,
                      leading: Icon(
                        Icons.cancel_outlined,
                        color: tokens.danger,
                      ),
                      title: Text(
                        context.comprasT('compras.action.cancel'),
                        style: TextStyle(color: tokens.danger),
                      ),
                    ),
                  ),
              ],
          child: Container(
            height: 40,
            padding: const EdgeInsets.symmetric(horizontal: 11),
            decoration: BoxDecoration(
              color: tokens.surfaceMuted,
              border: Border.all(color: tokens.cardBorder),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              Icons.more_horiz_rounded,
              size: 20,
              color: tokens.secondaryText,
            ),
          ),
        ),
      ],
    );

    return _CompraSurfaceCard(
      padding: const EdgeInsets.all(16),
      child:
          compacto
              ? Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: <Widget>[
                  resumo,
                  const SizedBox(height: 14),
                  valores,
                  const SizedBox(height: 12),
                  acoes,
                ],
              )
              : Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: <Widget>[
                  Container(
                    width: 42,
                    height: 42,
                    decoration: BoxDecoration(
                      color: tokens.surfaceMuted,
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: tokens.cardBorder),
                    ),
                    child: Icon(
                      Icons.local_shipping_outlined,
                      color: tokens.secondaryText,
                      size: 21,
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(child: resumo),
                  const SizedBox(width: 16),
                  valores,
                  const SizedBox(width: 14),
                  acoes,
                ],
              ),
    );
  }

  Widget _metadataCard(IconData icon, String text) {
    final WebThemeTokens tokens = WebThemeTokens.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Icon(icon, size: 15, color: tokens.mutedText),
        const SizedBox(width: 5),
        Text(
          text,
          style: Theme.of(
            context,
          ).textTheme.bodySmall?.copyWith(color: tokens.secondaryText),
        ),
      ],
    );
  }

  String _labelFiltroStatus(_CompraFiltroStatus status) {
    switch (status) {
      case _CompraFiltroStatus.todos:
        return context.comprasT('common.all');
      case _CompraFiltroStatus.rascunho:
        return context.comprasT('compras.status.draft');
      case _CompraFiltroStatus.confirmada:
        return context.comprasT('compras.status.confirmed');
      case _CompraFiltroStatus.cancelada:
        return context.comprasT('compras.status.cancelled');
    }
  }

  _CompraFiltroStatus _statusPorLabel(String label) {
    if (label == context.comprasT('compras.status.draft')) {
      return _CompraFiltroStatus.rascunho;
    }
    if (label == context.comprasT('compras.status.confirmed')) {
      return _CompraFiltroStatus.confirmada;
    }
    if (label == context.comprasT('compras.status.cancelled')) {
      return _CompraFiltroStatus.cancelada;
    }
    return _CompraFiltroStatus.todos;
  }

  String _labelPeriodo(_CompraPeriodo periodo) {
    switch (periodo) {
      case _CompraPeriodo.todos:
        return context.comprasT('compras.period.all');
      case _CompraPeriodo.seteDias:
        return context.comprasT('compras.period.7days');
      case _CompraPeriodo.trintaDias:
        return context.comprasT('compras.period.30days');
      case _CompraPeriodo.mesAtual:
        return context.comprasT('compras.period.currentMonth');
    }
  }

  _CompraPeriodo _periodoPorLabel(String label) {
    if (label == context.comprasT('compras.period.7days')) {
      return _CompraPeriodo.seteDias;
    }
    if (label == context.comprasT('compras.period.30days')) {
      return _CompraPeriodo.trintaDias;
    }
    if (label == context.comprasT('compras.period.currentMonth')) {
      return _CompraPeriodo.mesAtual;
    }
    return _CompraPeriodo.todos;
  }

  String _labelOrdenacao(_CompraOrdenacao ordenacao) {
    switch (ordenacao) {
      case _CompraOrdenacao.maisRecentes:
        return context.comprasT('compras.sort.recent');
      case _CompraOrdenacao.maisAntigas:
        return context.comprasT('compras.sort.oldest');
      case _CompraOrdenacao.maiorValor:
        return context.comprasT('compras.sort.highest');
      case _CompraOrdenacao.menorValor:
        return context.comprasT('compras.sort.lowest');
    }
  }

  _CompraOrdenacao _ordenacaoPorLabel(String label) {
    if (label == context.comprasT('compras.sort.oldest')) {
      return _CompraOrdenacao.maisAntigas;
    }
    if (label == context.comprasT('compras.sort.highest')) {
      return _CompraOrdenacao.maiorValor;
    }
    if (label == context.comprasT('compras.sort.lowest')) {
      return _CompraOrdenacao.menorValor;
    }
    return _CompraOrdenacao.maisRecentes;
  }
}
