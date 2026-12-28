import 'package:sixpos/presentation/components/data_venda.dart';
import 'package:sixpos/presentation/components/regras_frente_caixa.dart';
import 'package:sixpos/presentation/components/receivable_count_badge.dart';
import 'package:sixpos/core/services/lote_vendas_service.dart';
import 'package:sixpos/data/models/plano_recebimento.dart';
import 'package:sixpos/core/utils/limite_entrada.dart';
import 'package:sixpos/presentation/components/nomes_atuais.dart';
import 'core/services/controle_recebimento.dart';
import 'presentation/components/web/six_web_recebimento_caixa_dialog.dart';
import 'package:sixpos/presentation/components/web/web_realtime_status.dart';
import 'package:sixpos/core/utils/sale_amounts.dart';
import 'package:sixpos/data/models/today_query.dart';
import 'package:sixpos/data/models/workspace_home_model.dart';
import 'package:sixpos/data/models/recebimento_forma_input.dart';
import 'package:sixpos/core/services/operator_lock.dart';
import 'package:sixpos/presentation/components/operator_lock_gate.dart';
import 'package:sixpos/presentation/components/gestao_catalogo_six.dart' show confirmarCatalogo;
import 'package:sixpos/presentation/components/central_autorizacoes.dart';
import 'presentation/components/web/web_commerce_switch_dialog.dart';
import 'core/utils/browser_location.dart';
import 'core/services/billing_http_client.dart';
import 'data/models/colaborador_convite_model.dart';
import 'domain/services/usuario/login_company_notice.dart';
import 'domain/services/usuario/usuario_service.dart';
import 'l10n/login_company_texts.dart';
import 'presentation/components/login_company_web_dialog.dart';
import 'presentation/components/web/web_commerce_selector.dart';
import 'presentation/components/frente_caixa_cards.dart';
import 'package:sixpos/core/utils/codigo_produto.dart';
import 'package:sixpos/core/services/visibilidade_chat_suporte.dart';
import 'package:sixpos/presentation/components/novo_acesso.dart';
import 'package:sixpos/presentation/layouts/six_web_page_scrollbar.dart';
import 'package:sixpos/presentation/theme/six_web_action_styles.dart';
import 'package:sixpos/presentation/components/web/six_web_modal_header.dart';
import 'package:sixpos/presentation/components/web/six_web_modal_route.dart';
import 'presentation/components/web/six_web_catalog_dialog.dart';
import 'presentation/components/web/six_web_animated_dialog.dart';
import 'package:sixpos/presentation/components/web/six_web_sale_processing.dart';
import 'package:flutter/foundation.dart';
import 'presentation/navigation/web_app_router.dart';
import 'presentation/navigation/web_destination_routes.dart';
import 'core/services/push_navigation_service.dart';
import 'core/services/notificacao_service.dart';
import 'core/services/push_destination_resolver.dart';
import 'l10n/billing_texts.dart';
import 'dart:async';

import 'package:sixpos/presentation/components/ai_assistant/ai_assistant_button.dart';
import 'package:sixpos/presentation/components/ai_assistant/ai_assistant_panel.dart';
import 'package:sixpos/presentation/components/user_profile_avatar_image.dart';
import 'package:sixpos/presentation/layouts/authenticated_web_shell.dart';
import 'package:sixpos/presentation/navigation/web_navigation_destination_mapper.dart';
import 'package:sixpos/presentation/navigation/modulo_central_pdv.dart';
import 'package:sixpos/presentation/navigation/pagina_principal_web_navigation_actions.dart';
import 'package:sixpos/presentation/navigation/web_navigation_destination_resolver.dart';
import 'package:sixpos/presentation/navigation/web_navigation_item.dart';
import 'package:sixpos/presentation/navigation/web_navigation_permission_adapter.dart';
import 'package:sixpos/presentation/navigation/web_navigation_registry.dart';
import 'package:sixpos/presentation/screens/agenda_financeira_web.dart';
import 'package:sixpos/presentation/screens/atendimentos_tecnicos_lista_web_page.dart';
import 'package:sixpos/presentation/screens/atendimentos_tecnicos_web_page.dart';
import 'package:sixpos/presentation/screens/catalogo_reservas_web.dart';
import 'package:sixpos/presentation/screens/catalogo_publico_personalizacao_web.dart';
import 'package:sixpos/presentation/screens/chat_suporte_web_page.dart';
import 'package:sixpos/presentation/screens/clientes_usuario_list_page.dart';
import 'package:sixpos/presentation/screens/fornecedores_web_page.dart';
import 'package:sixpos/presentation/screens/colaboradores_usuario_web_page.dart';
import 'package:sixpos/presentation/screens/compras/compras_web_page.dart';
import 'package:sixpos/presentation/screens/configuracoes_six_web_page.dart';
import 'package:sixpos/presentation/screens/desempenho_colaborador_web_page.dart';
import 'package:sixpos/presentation/screens/estoque_dashboard_web_page.dart';
import 'package:sixpos/presentation/screens/etiquetas_web_page.dart';
import 'package:sixpos/presentation/screens/meu_perfil_web_screen.dart';
import 'package:sixpos/presentation/screens/operacoes_caixa_web_page.dart';
import 'package:sixpos/presentation/screens/pdv_cliente_identificacao_dialog.dart';
import 'package:sixpos/presentation/screens/pdv_page_web_orcamento.dart';
import 'package:sixpos/presentation/screens/produto_dashboard_web_page.dart';
import 'package:sixpos/presentation/screens/produto_lista_sub_painel_web.dart';
import 'package:sixpos/presentation/screens/categorias_produtos_servicos_web_page.dart';
import 'package:sixpos/presentation/screens/recebimento_pagamento_web.dart';
import 'presentation/screens/subscription_web_page.dart';
import 'package:sixpos/presentation/navigation/web_logout.dart';
import 'package:sixpos/presentation/components/web/six_web_pdv_clear_sale_dialog.dart';
import 'package:sixpos/presentation/components/web/six_web_pdv_quantity_dialog.dart';
import 'package:sixpos/presentation/components/web/six_web_recebimento_dialog.dart';
import 'package:sixpos/presentation/components/web/six_web_theme_menu_entry.dart';
import 'package:sixpos/presentation/components/web/venda_em_andamento_fab_web.dart';
import 'package:sixpos/presentation/screens/servico_dashboard_web_page.dart';
import 'package:sixpos/presentation/screens/workspace_home_web.dart';
import 'package:sixpos/presentation/theme/web_pdv_theme.dart';
import 'package:sixpos/presentation/theme/web_theme_tokens.dart';
import 'package:sixpos/sub_painel_cadastro_produto.dart';
import 'package:sixpos/domain/models/pdv_visual_theme.dart';
import 'package:sixpos/design_system/helpers/six_theme_resolver.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:sixpos/l10n/six_i18n.dart';
import 'package:sixpos/data/models/operational_procedure_flow_models.dart';
import 'package:sixpos/data/models/operational_procedure_models.dart';
import 'package:sixpos/presentation/coordinators/operational_procedure_flow_coordinator.dart';

import 'package:syncfusion_flutter_gauges/gauges.dart';
import 'package:sixpos/l10n/app_localizations.dart';

import 'data/models/cliente_usuario_model.dart';
import 'data/services/cliente_usuario/cliente_usuario_api_client.dart';
import 'data/models/caixa_models.dart';
import 'data/models/produto_model.dart';
import 'data/models/produto_imagem_model.dart';
import 'core/utils/produto_helper.dart';
import 'providers/produtos_list_provider.dart';
import 'presentation/components/produto_web_image.dart';
import 'data/models/operacao_models.dart';
import 'data/models/streak_models.dart';
import 'data/models/venda_nao_liquidada_models.dart';
import 'data/services/caixa/venda_nao_liquidada_api_client.dart';
import 'core/config/app_config.dart';
import 'core/di/caixa_module.dart';
import 'core/di/operacao_module.dart';
import 'core/services/auth_service.dart';
import 'core/services/websocket_service.dart';
import 'core/services/pdv_pending_refresh.dart';
import 'design_system/themes/zebra_list_item.dart';
import 'domain/services/caixa/caixa_service.dart';
import 'domain/services/operacao/operacao_service.dart';
import 'providers/locale_settings_provider.dart';
import 'providers/colaborador_autorizacoes_provider.dart';
import 'providers/empresa_provider.dart';
import 'providers/streak_provider.dart';
import 'providers/usuario_provider.dart';

part 'pdv_page_web_cockpit_section.dart';
part 'presentation/screens/pdv_web.dart';

class PaginaPrincipalWeb extends StatefulWidget {
  const PaginaPrincipalWeb({super.key, this.initialDestination, this.caixaService, this.procedureCoordinator});
  final OperationalProcedureFlowCoordinator? procedureCoordinator;
  final CaixaService? caixaService;
  final WebNavigationDestination? initialDestination;

  @override
  State<PaginaPrincipalWeb> createState() => _PaginaPrincipalWebState();
}

enum StatusComunicacaoBackend { conectando, conectado, desconectado }

enum _PdvItemVisualFeedback { itemAdded, quantityIncreased, quantityDecreased }

enum _WebHeaderUserAction { profile, switchProfile, subscription, support, logout }

class _PdvItemMutationResult {
  const _PdvItemMutationResult({
    required this.itemKey,
    required this.isNewItem,
  });

  final String itemKey;
  final bool isNewItem;
}

class _PaginaPrincipalWebState extends State<PaginaPrincipalWeb>
    with TickerProviderStateMixin, NomesAtuais<PaginaPrincipalWeb>, RegrasPdvAtivas<PaginaPrincipalWeb> {
  String? _dataEfetivaVenda;
  void _selecionarDataVenda(String? dia) => setState(() => _dataEfetivaVenda = dia);

  @override
  Future<void> atualizarNomes(CadastroAlterado tipo) async {
    if (tipo != CadastroAlterado.colaborador) await _revalidarClientePdv();
    if (mounted && tipo != CadastroAlterado.cliente && _moduloAtual == ModuloCentralPDV.vendas &&
        _podeReceberPdv && !_recebendoVendaNaoLiquidada) {
      await _carregarSessaoCaixaPdv();
    }
  }

  StatusComunicacaoBackend _statusComunicacaoBackend =
      StatusComunicacaoBackend.conectando;
  Timer? _monitoramentoComunicacaoTimer;
  DateTime? _ultimaTentativaReconexao;

  late final AnimationController _iaPulseController;
  late final Animation<double> _iaPulseAnimation;
  bool _assistenteIAMinimizado = false;

  late final AnimationController _bellAnimationController;
  late final Animation<double> _bellRotationAnimation;

  final SixThemeResolver _themeResolver = SixThemeResolver();
  late PdvVisualTheme _pdvTheme;

  final OperacaoService _operacaoService = OperacaoModule.operacaoService;
  CaixaService get _caixaService =>
      widget.caixaService ?? CaixaModule.caixaService;
  final VendaNaoLiquidadaApiClient _vendaNaoLiquidadaApiClient =
      VendaNaoLiquidadaApiClient();
  late final OperationalProcedureFlowCoordinator _procedureCoordinator =
      widget.procedureCoordinator ?? OperationalProcedureFlowCoordinator();

  late final WebNavigationDestinationResolver _webNavigationResolver;
  WebAppRouter? _browserRouter;
  Route<dynamic>? _browserShellRoute;
  WebNavigationDestination? _routeDestination;
  bool _initialWebRouteApplied = false;
  int _webRouteRevision = 0;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final acesso = Provider.of<ColaboradorAutorizacoesProvider>(context);
    final escopo = (acesso.empresaIdCarregada, acesso.idUnicoDoUsuarioCarregado, acesso.podeReceberVendaPdv, acesso.recebeTodas);
    if (_escopoContador != escopo) {
      _escopoContador = escopo;
      _totalVendasAReceberPendentes = null;
      _configurarContadorPdv();
    }
    final router = WebAppRouter.maybeOf(context);
    final route = ModalRoute.of(context);
    if (router != null && route != null) {
      _browserRouter = router;
      _browserShellRoute = route;
      router.registerShell(route, _restoreWebDestination);
    }
  }

  Future<void> _restoreWebDestination(
    WebNavigationDestination destination,
  ) async {
    if (!mounted) return;
    final permissions = context.read<ColaboradorAutorizacoesProvider>();
    if (WebNavigationPermissionAdapter.canApplySidebarFiltering(permissions) &&
        destination != WebNavigationDestination.home &&
        !_navigationItemsContainDestination(
          _webNavigationItemsPermitidos(permissions),
          destination,
        )) {
      destination = WebNavigationDestination.home;
    }
    final module = webModuleForDestination(destination);
    if (destination == WebNavigationDestination.cash) {
      await _abrirOperacoesCaixa();
      if (!mounted) return;
      if (_moduloAtual != ModuloCentralPDV.operacoesCaixa) {
        setState(() => _initialWebRouteApplied = true);
        return;
      }
    } else if (destination == WebNavigationDestination.operationsPointOfSale) {
      await _iniciarVenda();
    } else {
      setState(() {
        _moduloRetornoOperacoesCaixa = null;
        _moduloAtual = module ?? ModuloCentralPDV.seletor;
      });
    }
    if (!mounted) return;
    setState(() {
      _webRouteRevision++;
      _routeDestination = destination;
      _initialWebRouteApplied = true;
    });
  }

  bool _vendaEscolhida = false;
  bool _abrindoAssistenciaPdv = false;
  TodayQuery? _today;
  ModuloCentralPDV _currentModule = ModuloCentralPDV.seletor;
  ModuloCentralPDV get _moduloAtual => _currentModule;
  set _moduloAtual(ModuloCentralPDV value) {
    _today?.dispose();
    _today = null;
    final estavaNoPdv = _contadorVisivel;
    _currentModule = value;
    if (estavaNoPdv != _contadorVisivel) _configurarContadorPdv();
  }

  Future<void> _openMetric(WorkspaceHomeSection section, String key) async {
    if (section == WorkspaceHomeSection.cash && key == 'today') {
      final access = context.read<ColaboradorAutorizacoesProvider>();
      if (WebNavigationPermissionAdapter.canApplySidebarFiltering(access) &&
          !_navigationItemsContainDestination(_webNavigationItemsPermitidos(access), WebNavigationDestination.cash)) return;
      await _abrirOperacoesCaixa(todayOnly: true);
      return;
    }
    final query = TodayQuery(section, key);
    if (section == WorkspaceHomeSection.stock) {
      try {
        await _abrirListaProdutosParaEdicao(exibirInformacoesEstoque: true, today: query);
      } finally {
        query.dispose();
      }
      return;
    }
    final destination = switch (section) {
      WorkspaceHomeSection.financial => WebNavigationDestination.financialAgenda,
      WorkspaceHomeSection.technicalServices => WebNavigationDestination.operationsTechnicalServices,
      WorkspaceHomeSection.reservations => WebNavigationDestination.operationsReservations,
      _ => null,
    };
    if (destination == null || !_webNavigationResolver.resolve(destination).handled ||
        _moduloAtual != webModuleForDestination(destination)) {
      query.dispose();
      return;
    }
    // The menu resolver has selected the module and scheduled the shell rebuild.
    _today = query;
  }

  ModuloCentralPDV? _moduloRetornoOperacoesCaixa;
  bool _abrindoCaixaParaVenda = false;
  bool _cashTodayOnly = false;

  final _autorizada = VendaAutorizada();
  final List<Map<String, dynamic>> _produtosSelecionados =
      <Map<String, dynamic>>[];
  List<FormaPagamentoSelecionada> _formasPagamentoConfirmadas =
      <FormaPagamentoSelecionada>[];
  Map<String, String> _descricoesFormaPagamentoPorCodigo = <String, String>{};
  DetalhesPagamentoPdv _detalhesPagamento = const DetalhesPagamentoPdv();
  bool _pagamentoParcialConfirmado = false;
  bool _registrandoReceberDepois = false;
  bool _recebendoVendaNaoLiquidada = false;
  bool _overlayRecebimentoAberto = false;
  bool _procedimentoVendaWebJaAvaliado = false;
  final _consultaVendas = ReceivableQuery();
  bool _modoExpandidoFrenteCaixa = false;
  bool _carregandoSessaoCaixaPdv = false;

  bool _erroSessaoCaixaPdv = false;
  CaixaSessao? _sessaoCaixaPdv;
  Timer? _sessaoCaixaPdvTempoAtivoTimer;
  late final _contadorPdv = PdvPendingRefresh(
    _sincronizarTotalVendasAReceber,
    stompMessages,
    () => WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed,
  );
  DateTime _referenciaTempoSessaoCaixaPdv = DateTime.now().toUtc();
  ClienteUsuario? _clienteIdentificado;
  VendaNaoLiquidadaModel? _vendaNaoLiquidadaEmConsulta;
  int? _totalVendasAReceberPendentes;
  (String?, String?, bool, bool)? _escopoContador;
  int _geracaoContador = 0;

  bool _consultandoCodigoProduto = false;
  final TextEditingController _codigoBarrasController = TextEditingController();
  final TextEditingController _itensTotalController = TextEditingController(
    text: '0',
  );
  final TextEditingController _clienteIdentificadoController =
      TextEditingController();

  final FocusNode _atalhosFocusNode = FocusNode(debugLabel: 'pdv-shortcuts');
  final _focoCarrinho = FocusNode(debugLabel: 'pdv-items', skipTraversal: true);
  String? _linhaPdv;
  static const _maxQuantidadePdv = 2147483647;
  final FocusNode _codigoBarrasFocusNode = FocusNode(
    debugLabel: 'barcode-field',
  );
  final FocusScopeNode _barcodeInteractionFocusScopeNode = FocusScopeNode(
    debugLabel: 'barcode-interaction-scope',
  );
  bool _barcodeInteractionActive = false;

  final Map<String, _PdvItemVisualFeedback> _itemVisualFeedbackByItemKey =
      <String, _PdvItemVisualFeedback>{};
  final Map<String, Timer> _itemVisualFeedbackTimersByItemKey =
      <String, Timer>{};
  final Map<String, GlobalKey> _itemRowKeysByItemKey = <String, GlobalKey>{};

  final ScrollController _gradeItensScrollController = ScrollController();
  final ScrollController _resumoVendaScrollController = ScrollController();
  final ScrollController _areaVendaScrollController = ScrollController();

  void _onThemeChanged() {
    if (!mounted) {
      return;
    }

    setState(() {});
  }

  // void _limparFiltrosCockpit() {
  //   setState(() {
  //     _opcaoCockpitSelecionada = 0;
  //   });
  // }
  //
  // void _selecionarOpcaoCockpit(int index) {
  //   setState(() {
  //     _opcaoCockpitSelecionada = index;
  //   });
  // }
  //
  // void _voltarParaSeletor() {
  //   if (_cockpitAbertoEmDialog) {
  //     Navigator.of(context).pop();
  //     return;
  //   }
  //
  //   setState(() {
  //     _moduloAtual = ModuloCentralPDV.seletor;
  //   });
  // }
  //
  // Future<void> _abrirCockpitEstrategico() async {
  //   setState(() {
  //     _opcaoCockpitSelecionada = 0;
  //     _cockpitAbertoEmDialog = true;
  //   });
  //
  //   await showDialog<void>(
  //     context: context,
  //     barrierDismissible: true,
  //     builder: (BuildContext dialogContext) {
  //       final Size size = MediaQuery.of(dialogContext).size;
  //
  //       return Dialog(
  //         insetPadding: const EdgeInsets.symmetric(
  //           horizontal: 24,
  //           vertical: 24,
  //         ),
  //         backgroundColor: Colors.transparent,
  //         child: ClipRRect(
  //           borderRadius: BorderRadius.circular(22),
  //           child: SizedBox(
  //             width: size.width * 0.94,
  //             height: size.height * 0.90,
  //             child: Column(children: <Widget>[_buildCockpitEstrategico()]),
  //           ),
  //         ),
  //       );
  //     },
  //   );
  //
  //   if (!mounted) {
  //     return;
  //   }
  //
  //   setState(() {
  //     _cockpitAbertoEmDialog = false;
  //   });
  // }

  late final PushNavigationExecutor _campaignPushExecutor = (navigation) async {
    if (!mounted) return;
    if (navigation.destination == PushNavigationDestination.notificationsInbox) {
      _abrirPainelNotificacoes();
      return;
    }
    if (navigation.destination != PushNavigationDestination.subscription) return;
    final campaignId = navigation.payload['campaignId']?.toString();
    if (campaignId == null || campaignId.isEmpty) return;
    await Navigator.of(context).pushNamed(
      Uri(
        path: '/app/assinatura',
        queryParameters: {'campaignId': campaignId},
      ).toString(),
    );
  };

  @override
  void initState() {
    super.initState();
    OperatorLock.instance.capture = _capturarVenda;
    OperatorLock.instance.restore = _restaurarVenda;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) OperatorLock.instance.restoreIfReady();
    });
    unawaited(_loadMemberships());
    NotificacaoService().addListener(_atualizarCentral);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) PushNavigationService().bindExecutor(_campaignPushExecutor);
    });

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _restoreWebDestination(
          widget.initialDestination ?? WebNavigationDestination.home,
        );
      }
    });

    _webNavigationResolver = WebNavigationDestinationResolver(
      actions: PaginaPrincipalWebNavigationActions(
        abrirModuloCentral: _abrirModuloCentralPelaNavegacaoWeb,
        abrirFrenteCaixa: _iniciarVenda,
        abrirCaixa: () => _abrirOperacoesCaixa(),
      ),
    );

    _iaPulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    );

    _iaPulseAnimation = Tween<double>(begin: 1.0, end: 1.22).animate(
      CurvedAnimation(parent: _iaPulseController, curve: Curves.easeInOut),
    );

    _iaPulseController.repeat(reverse: true);

    _pdvTheme = PdvVisualTheme.defaultTheme();
    _themeResolver.addListener(_onThemeChanged);
    _atualizarCamposDerivados();

    _bellAnimationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    );

    _bellRotationAnimation = TweenSequence<double>([
      TweenSequenceItem<double>(
        tween: Tween<double>(begin: 0, end: -0.10),
        weight: 1,
      ),
      TweenSequenceItem<double>(
        tween: Tween<double>(begin: -0.10, end: 0.10),
        weight: 2,
      ),
      TweenSequenceItem<double>(
        tween: Tween<double>(begin: 0.10, end: -0.08),
        weight: 2,
      ),
      TweenSequenceItem<double>(
        tween: Tween<double>(begin: -0.08, end: 0.08),
        weight: 2,
      ),
      TweenSequenceItem<double>(
        tween: Tween<double>(begin: 0.08, end: 0),
        weight: 1,
      ),
    ]).animate(
      CurvedAnimation(
        parent: _bellAnimationController,
        curve: Curves.easeInOut,
      ),
    );

    _barcodeInteractionFocusScopeNode.addListener(
      _onBarcodeInteractionFocusChanged,
    );

    _configurarWebSocket();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _registrarOfensivaWeb();
    });
  }

  @override
  void dispose() {
    _today?.dispose();
    if (OperatorLock.instance.capture == _capturarVenda) {
      OperatorLock.instance.capture = null;
      OperatorLock.instance.restore = null;
    }
    NotificacaoService().removeListener(_atualizarCentral);
    final shellRoute = _browserShellRoute;
    if (shellRoute != null) _browserRouter?.unregisterShell(shellRoute);
    PushNavigationService().unbindExecutor(_campaignPushExecutor);
    _iaPulseController.dispose();
    _themeResolver.removeListener(_onThemeChanged);
    onMensagemRecebida = null;
    onStompConectado = null;
    onStompDesconectado = null;
    onStompErro = null;
    _monitoramentoComunicacaoTimer?.cancel();
    _sessaoCaixaPdvTempoAtivoTimer?.cancel();
    _pararContadorPdv();
    _consultaVendas.dispose();
    disconnectStomp();
    _bellAnimationController.dispose();
    _focoCarrinho.dispose();
    _atalhosFocusNode.dispose();
    _codigoBarrasFocusNode.dispose();
    _barcodeInteractionFocusScopeNode
      ..removeListener(_onBarcodeInteractionFocusChanged)
      ..dispose();
    _clearAllItemVisualState();
    _codigoBarrasController.dispose();
    _itensTotalController.dispose();
    _clienteIdentificadoController.dispose();
    _gradeItensScrollController.dispose();
    _resumoVendaScrollController.dispose();
    _areaVendaScrollController.dispose();
    super.dispose();
  }

  bool get _contadorVisivel => _moduloAtual == ModuloCentralPDV.vendas ||
      _moduloAtual == ModuloCentralPDV.recebimento;

  void _pararContadorPdv() {
    _contadorPdv.stop();
    _geracaoContador++;
    _consultaVendas.finish();
  }

  void _configurarContadorPdv() {
    _pararContadorPdv();
    if (!_contadorVisivel || !_podeReceberPdv) return;
    _contadorPdv.start();
  }

  Future<void> _sincronizarTotalVendasAReceber() async {
    if (!mounted || !_contadorVisivel || !_podeReceberPdv || _consultaVendas.pending) {
      return;
    }

    final geracao = _geracaoContador;
    _consultaVendas.start();
    try {
      final List<VendaNaoLiquidadaModel> vendas =
          await _vendaNaoLiquidadaApiClient.listar();
      if (!mounted || geracao != _geracaoContador) {
        return;
      }

      final aberta = _vendaNaoLiquidadaEmConsulta;
      if (aberta != null) _aplicarNomeVendaAberta(aberta, vendas);
      final int total = vendas.length;
      if (_totalVendasAReceberPendentes != total) {
        setState(() {
          _totalVendasAReceberPendentes = total;
        });
      }
    } catch (_) {
      // Polling silencioso: manter o último total conhecido é preferível
      // a poluir o fluxo do PDV com mensagens transitórias.
    } finally {
      if (geracao == _geracaoContador) _consultaVendas.finish();
    }
  }

  void _configurarWebSocket() {
    onStompConectado = () {
      if (!mounted) {
        return;
      }
      setState(() {
        _statusComunicacaoBackend = StatusComunicacaoBackend.conectado;
      });
    };

    onStompDesconectado = () {
      if (!mounted) {
        return;
      }
      setState(() {
        _statusComunicacaoBackend = StatusComunicacaoBackend.desconectado;
      });
    };

    onStompErro = (_) {
      if (!mounted) {
        return;
      }
      setState(() {
        _statusComunicacaoBackend = StatusComunicacaoBackend.desconectado;
      });
    };

    onMensagemRecebida = (json) {
      if (!mounted || ehAvisoPermissoes(json)) return;

      setState(() {
        _statusComunicacaoBackend = StatusComunicacaoBackend.conectado;
      });

      _bellAnimationController.forward(from: 0);

      final tipo = json['tipoDeEvento'];
      final noPdv = _moduloAtual == ModuloCentralPDV.vendas ||
          _moduloAtual == ModuloCentralPDV.recebimento;
      if (noPdv && (tipo == 'NOVA_OPERACAO' || tipo == 'NOVA_VENDA')) {
        return;
      }

      final mensagem = json['mensagem']?.toString().trim();
      if (mensagem == null || mensagem.isEmpty) return;

      final conversaId = idConversaDoAviso(json);
      if (VisibilidadeChatSuporte.exibindo(conversaId)) return;
      final nome = json['nomeRemetente']?.toString();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(conversaId != null && nome != null
              ? context.t('chatSupport.newMessageFrom', fallback: 'Nova mensagem de {name}')
                  .replaceAll('{name}', nome)
              : mensagem),
          behavior: SnackBarBehavior.floating,
        action: pedidoDoAviso(json) != null
            ? SnackBarAction(
                label: context.t('inbox.open'),
                onPressed: () => _abrirPainelNotificacoes(pedido: pedidoDoAviso(json)),
              )
            : conversaId == null ? null : SnackBarAction(
            label: context.t('chatSupport.openChat', fallback: 'Abrir conversa'),
            onPressed: () => _abrirConversaDoAviso(json),
          ),
        ),
      );
    };

    connectStomp();
    _iniciarMonitoramentoComunicacaoBackend();
  }

  Future<void> _registrarOfensivaWeb() async {
    if (!mounted) {
      return;
    }
    final String timezone = context.read<LocaleSettingsProvider>().timeZone;
    await context.read<StreakProvider>().registerActivity(
      platform: StreakPlatform.web,
      timezone: timezone,
    );
  }

  void _iniciarMonitoramentoComunicacaoBackend() {
    _monitoramentoComunicacaoTimer?.cancel();
    _monitoramentoComunicacaoTimer = Timer.periodic(
      const Duration(seconds: 10),
      (_) => _validarComunicacaoBackend(),
    );
  }

  void _validarComunicacaoBackend() {
    if (!mounted) {
      return;
    }

    final bool conectado = isStompConnected();

    if (conectado) {
      if (_statusComunicacaoBackend != StatusComunicacaoBackend.conectado) {
        setState(() {
          _statusComunicacaoBackend = StatusComunicacaoBackend.conectado;
        });
      }
      return;
    }

    final DateTime agora = DateTime.now().toUtc();
    final bool podeReconectar =
        _ultimaTentativaReconexao == null ||
        agora.difference(_ultimaTentativaReconexao!) >=
            const Duration(seconds: 20);

    if (podeReconectar) {
      _ultimaTentativaReconexao = agora;
      setState(() {
        _statusComunicacaoBackend = StatusComunicacaoBackend.conectando;
      });
      connectStomp();
      return;
    }

    if (_statusComunicacaoBackend != StatusComunicacaoBackend.desconectado) {
      setState(() {
        _statusComunicacaoBackend = StatusComunicacaoBackend.desconectado;
      });
    }
  }

  Color _webHeaderAccentColor(ColorScheme colorScheme, WebThemeTokens tokens) {
    return colorScheme.brightness == Brightness.dark
        ? tokens.info
        : colorScheme.primary;
  }

  Color _foregroundForBackground(Color background) {
    return ThemeData.estimateBrightnessForColor(background) == Brightness.dark
        ? const Color(0xFFF8FAFC)
        : const Color(0xFF0F172A);
  }

  WidgetStateProperty<Color?> _webHeaderActionOverlay(WebThemeTokens tokens) {
    return WidgetStateProperty.resolveWith((Set<WidgetState> states) {
      if (states.contains(WidgetState.pressed)) {
        return tokens.selectedBackground;
      }
      if (states.contains(WidgetState.hovered) ||
          states.contains(WidgetState.focused)) {
        return tokens.hoverBackground;
      }
      return null;
    });
  }

  List<Widget> _buildWebShellHeaderActions() {
    return <Widget>[
      _buildIAAssistente(),
      WebRealtimeStatus(
        connected: _statusComunicacaoBackend == StatusComunicacaoBackend.conectado,
      ),
      _buildNotificationBellButton(),
      _buildUserMenuButton(),
    ];
  }

  Widget _buildIAAssistente() {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colorScheme = theme.colorScheme;
    final WebThemeTokens tokens = WebThemeTokens.of(context);
    final Color accent = _webHeaderAccentColor(colorScheme, tokens);
    final AppLocalizations? l10n = AppLocalizations.of(context);
    final String tooltip = l10n?.aiAssistantAsk ?? 'Central de ajuda';

    return Tooltip(
      message: tooltip,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(999),
          overlayColor: _webHeaderActionOverlay(tokens),
          onTap: _abrirAssistenteIA,
          child: Container(
            key: const Key('web-header-ai-action'),
            height: 36,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              color: tokens.surfaceMuted,
              borderRadius: BorderRadius.circular(999),
              border: Border.all(color: tokens.cardBorder),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                ScaleTransition(
                  scale: _iaPulseAnimation,
                  child: Icon(
                    Icons.auto_awesome_outlined,
                    size: 16,
                    color: accent,
                  ),
                ),
                const SizedBox(width: 6),
                Text(
                  'CIDA',
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: tokens.primaryText,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _abrirAssistenteIA() async {
    final String barrierLabel =
        MaterialLocalizations.of(context).modalBarrierDismissLabel;
    bool expanded = false;
    bool minimizarSolicitado = false;
    bool abrirSuporteSolicitado = false;
    final ColaboradorAutorizacoesProvider autorizacoes =
        context.read<ColaboradorAutorizacoesProvider>();
    final bool ehSuper = autorizacoes.ehSuperUsuario;
    final bool podeAcessarSuporte =
        ehSuper || autorizacoes.ehAdministrador || autorizacoes.ehColaborador;

    if (_assistenteIAMinimizado) {
      setState(() => _assistenteIAMinimizado = false);
    }

    await showGeneralDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: barrierLabel,
      barrierColor: Colors.black.withValues(alpha: 0.20),
      transitionDuration: const Duration(milliseconds: 300),
      pageBuilder: (
        BuildContext dialogContext,
        Animation<double> _,
        Animation<double> __,
      ) {
        return StatefulBuilder(
          builder: (
            BuildContext context,
            void Function(VoidCallback fn) setDialogState,
          ) {
            return SafeArea(
              minimum: const EdgeInsets.all(14),
              child: Center(
                child: AiAssistantPanel(
                  modulo: _moduloAtualParaIA(),
                  telaAtual: _telaAtualParaIA(),
                  expanded: expanded,
                  onClose: () {
                    minimizarSolicitado = false;
                    Navigator.of(dialogContext).pop();
                  },
                  onMinimize: () {
                    minimizarSolicitado = true;
                    Navigator.of(dialogContext).pop();
                  },
                  onOpenSupport:
                      podeAcessarSuporte && ehSuper
                          ? () {
                            abrirSuporteSolicitado = true;
                            minimizarSolicitado = false;
                            Navigator.of(dialogContext).pop();
                          }
                          : null,
                  supportContentBuilder:
                      podeAcessarSuporte && !ehSuper
                          ? (_) => const ChatSuporteWebPage(embedded: true)
                          : null,
                  onToggleExpanded:
                      () => setDialogState(() => expanded = !expanded),
                ),
              ),
            );
          },
        );
      },
      transitionBuilder: (
        BuildContext transitionContext,
        Animation<double> animation,
        Animation<double> __,
        Widget child,
      ) {
        final Animation<Offset> slideAnimation = Tween<Offset>(
          begin: const Offset(0, 0.04),
          end: Offset.zero,
        ).animate(
          CurvedAnimation(
            parent: animation,
            curve: Curves.easeOutCubic,
            reverseCurve: Curves.easeInCubic,
          ),
        );

        return sixWebModalBackdrop(transitionContext, FadeTransition(
          opacity: animation,
          child: SlideTransition(position: slideAnimation, child: child),
        ));
      },
    );

    if (!mounted) return;
    setState(() => _assistenteIAMinimizado = minimizarSolicitado);
    if (abrirSuporteSolicitado) {
      await abrirChatSuporteWeb(context);
    }
  }

  Widget _buildAssistenteIAMinimizado() {
    final AppLocalizations? l10n = AppLocalizations.of(context);

    return Positioned(
      right: 24,
      bottom: 24,
      child: SafeArea(
        minimum: const EdgeInsets.only(right: 4, bottom: 4),
        child: AiAssistantButton(
          onTap: _abrirAssistenteIA,
          label: l10n?.aiAssistantMinimizedLabel ?? 'CIDA minimizada',
          tooltip:
              l10n?.aiAssistantMinimizedTooltip ??
              'Abrir assistente minimizado',
          extended: true,
          highlighted: true,
        ),
      ),
    );
  }

  LockData? _capturarVenda() {
    if (!_possuiVendaEmAndamentoParaRetomar || _registrandoReceberDepois || _recebendoVendaNaoLiquidada) return null;
    final cliente = _clienteIdentificado;
    final aberta = _vendaNaoLiquidadaEmConsulta;
    return {
      'venda': _autorizada.snapshotBloqueio(),
      'itens': [for (final item in _produtosSelecionados)
        Map<String, dynamic>.of(item)..remove('imagem')..remove('produtoOriginal')],
      if (cliente != null) 'cliente': {
        ...cliente.toRequest().toJson(), 'id': cliente.id, 'idUsuario': cliente.idUsuario,
        'idUnicoDaEmpresa': cliente.idUnicoDaEmpresa, 'ativo': cliente.ativo,
        'saldoFiado': cliente.saldoFiado, 'bloqueadoFiado': cliente.bloqueadoFiado,
      },
      'nome': _clienteIdentificadoController.text,
      ..._detalhesPagamento.toJson(),
      'parcial': _pagamentoParcialConfirmado,
      'descricoes': _descricoesFormaPagamentoPorCodigo,
      'pagamentos': [for (final f in _formasPagamentoConfirmadas) {
        'codigo': f.codigo, 'valor': f.valor, 'financeiro': f.financeiro?.toJson(),
      }],
      if (aberta != null) 'aberta': {
        'idRecebimento': aberta.idRecebimento, 'idOperacaoApp': aberta.idOperacaoApp,
        'idOperacaoFinanceira': aberta.idOperacaoFinanceira, 'codigoOperacao': aberta.codigoOperacao,
        'descricao': aberta.descricao, 'status': aberta.status, 'permiteRevisao': aberta.permiteRevisao,
        'valorOriginal': aberta.valorOriginal, 'valorAberto': aberta.valorAberto,
        'idCliente': aberta.idCliente, 'nomeCliente': _clienteIdentificadoController.text,
        'codigoTipoRecebimento': aberta.codigoTipoRecebimento,
        'formaPagamentoRealizada': aberta.formaPagamentoRealizada,
        'nomeColaboradorCriacao': aberta.nomeColaboradorCriacao,
        'idColaboradorCriacao': aberta.idColaboradorCriacao,
        'itens': aberta.itens.map((i) => i.toJson()).toList(),
        'recebimentos': [for (final r in aberta.recebimentos) {
          'id': r.id, 'valorLiquidado': r.valorLiquidado, 'tipoLiquidacao': r.tipoLiquidacao,
          'valorRestanteAntes': r.valorRestanteAntes, 'valorRestanteDepois': r.valorRestanteDepois,
          'codigoTipoRecebimento': r.codigoTipoRecebimento, 'formaPagamentoRealizada': r.formaPagamentoRealizada,
          'descricaoTipoRecebimento': r.descricaoTipoRecebimento,
        }],
      },
    };
  }

  void _restaurarVenda(LockData draft) {
    if (!mounted || _possuiVendaEmAndamentoParaRetomar) return;
    setState(() {
      _autorizada.restaurarBloqueio(draft['venda'] as LockData);
      _produtosSelecionados.addAll((draft['itens'] as List).cast<LockData>());
      _clienteIdentificadoController.text = draft['nome'] as String;
      if (draft['cliente'] != null) _clienteIdentificado = ClienteUsuario.fromJson(draft['cliente']);
      if (draft['aberta'] != null) _vendaNaoLiquidadaEmConsulta = VendaNaoLiquidadaModel.fromJson(draft['aberta']);
      _detalhesPagamento = DetalhesPagamentoPdv.fromJson(draft);
      _pagamentoParcialConfirmado = draft['parcial'] == true;
      _descricoesFormaPagamentoPorCodigo = Map<String, String>.from(draft['descricoes']);
      for (final item in draft['pagamentos'] as List) {
        final f = item['financeiro'];
        _formasPagamentoConfirmadas.add(FormaPagamentoSelecionada(
          codigo: item['codigo'], valor: (item['valor'] as num).toDouble(),
          financeiro: f == null ? null : RecebimentoFormaInput(
            codigo: f['codigo'], valor: (f['valor'] as num).toDouble(), descricao: f['descricao'],
            contaFinanceiraId: f['contaFinanceiraId'], maquininhaId: f['maquininhaId'],
            dataPrevista: f['dataPrevista'], contaCaixa: f['contaCaixa'] == true,
            taxa: (f['taxa'] as num).toDouble(), recebimentoFuturo: f['recebimentoFuturo'] == true,
          ),
        ));
      }
      _vendaEscolhida = true;
      _procedimentoVendaWebJaAvaliado = _produtosSelecionados.isNotEmpty;
      _atualizarCamposDerivados();
    });
    unawaited(_revalidarClientePdv());
  }

  int _consultaNomePdv = 0;

  Future<void> _revalidarClientePdv() async {
    final escopo = _escopoContador;
    final cliente = _clienteIdentificado;
    final aberta = _vendaNaoLiquidadaEmConsulta;
    if (escopo == null || (cliente == null && aberta == null)) return;
    final versao = ++_consultaNomePdv;
    try {
      if (aberta != null && _podeReceberPdv) {
        final vendas = await _vendaNaoLiquidadaApiClient.listar();
        if (!mounted || versao != _consultaNomePdv || escopo != _escopoContador) return;
        _aplicarNomeVendaAberta(aberta, vendas);
      } else if (cliente != null && cliente.id.isNotEmpty &&
          cliente.idUnicoDaEmpresa == escopo.$1 &&
          context.read<ColaboradorAutorizacoesProvider>().podeAcessarClientes) {
        final lista = await HttpClienteUsuarioApiClient().listarClientesUsuario();
        if (!mounted || versao != _consultaNomePdv || escopo != _escopoContador ||
            !identical(cliente, _clienteIdentificado) || lista.idUnicoDaEmpresa != escopo.$1) return;
        final atual = lista.clientes.where((c) => c.id == cliente.id &&
            c.idUnicoDaEmpresa == escopo.$1 && c.nome.trim().isNotEmpty).firstOrNull;
        if (atual != null) {
          setState(() {
            _clienteIdentificado = atual;
            _clienteIdentificadoController.text = atual.nome.trim();
          });
        }
      }
    } on Exception {
      // Mantém o carrinho e a identificação anterior se a leitura falhar.
    }
  }

  void _aplicarNomeVendaAberta(VendaNaoLiquidadaModel aberta, List<VendaNaoLiquidadaModel> vendas) {
    if (!identical(aberta, _vendaNaoLiquidadaEmConsulta)) return;
    final nome = aberta.nomeClienteRevalidado(vendas);
    if (nome != null && nome != _clienteIdentificadoController.text) {
      setState(() => _clienteIdentificadoController.text = nome);
    }
  }

  bool get _possuiVendaEmAndamentoParaRetomar {
    return _vendaNaoLiquidadaEmConsulta != null ||
        _produtosSelecionados.isNotEmpty ||
        _formasPagamentoConfirmadas.isNotEmpty ||
        _clienteIdentificado != null ||
        _clienteIdentificadoController.text.trim().isNotEmpty;
  }

  bool get _deveExibirVendaEmAndamentoFlutuante {
    return _moduloAtual != ModuloCentralPDV.vendas &&
        _possuiVendaEmAndamentoParaRetomar;
  }

  bool get _deveExecutarProcedimentoNaPrimeiraInclusaoNoCarrinho {
    return _vendaNaoLiquidadaEmConsulta == null &&
        !_procedimentoVendaWebJaAvaliado &&
        _produtosSelecionados.isEmpty;
  }

  double _totalVendaEmAndamentoFlutuante(double totalAtual) {
    final VendaNaoLiquidadaModel? venda = _vendaNaoLiquidadaEmConsulta;
    if (venda == null) {
      return totalAtual;
    }

    final bool possuiRecebimentoAnterior =
        venda.recebimentos.isNotEmpty ||
        (venda.valorOriginal - venda.valorAberto).abs() > 0.009;
    return possuiRecebimentoAnterior ? venda.valorAberto : totalAtual;
  }

  String _resumoVendaEmAndamentoFlutuante(
    LocaleSettingsProvider regionalizacao,
    double totalAtual,
  ) {
    final int quantidadeItens = _calcularQuantidadeItens();
    if (quantidadeItens > 0) {
      final AppLocalizations? l10n = AppLocalizations.of(context);
      final String itens = l10n?.pdvWebItemsCounterLabel ?? 'itens';
      final String totalFormatado = regionalizacao.formatCurrency(
        _totalVendaEmAndamentoFlutuante(totalAtual),
      );
      return '$quantidadeItens $itens  •  $totalFormatado';
    }

    if (_clienteIdentificado != null ||
        _clienteIdentificadoController.text.trim().isNotEmpty) {
      final AppLocalizations? l10n = AppLocalizations.of(context);
      return l10n?.pdvWebCustomerIdentifiedStatus ?? 'Cliente identificado';
    }

    final AppLocalizations? l10n = AppLocalizations.of(context);
    return l10n?.pdvWebPaymentDefinedLabel ?? 'Pagamento definido';
  }

  Widget _buildVendaEmAndamentoFlutuante(
    LocaleSettingsProvider regionalizacao,
    double totalAtual,
  ) {
    final AppLocalizations? l10n = AppLocalizations.of(context);
    return Positioned(
      right: 24,
      bottom: _assistenteIAMinimizado ? 96 : 24,
      child: SafeArea(
        minimum: const EdgeInsets.only(right: 4, bottom: 4),
        child: VendaEmAndamentoFabWeb(
          titulo: context.t('pdv.openSale.status', fallback: 'Venda em aberto'),
          resumo: _resumoVendaEmAndamentoFlutuante(regionalizacao, totalAtual),
          tooltip: l10n?.pdvWebContinueSaleAction ?? 'Continuar venda',
          onPressed: _iniciarVenda,
        ),
      ),
    );
  }

  String _moduloAtualParaIA() {
    switch (_moduloAtual) {
      case ModuloCentralPDV.seletor:
      case ModuloCentralPDV.cockpit:
        return 'geral';
      case ModuloCentralPDV.vendas:
      case ModuloCentralPDV.orcamento:
        return 'pdv';
      case ModuloCentralPDV.recebimento:
      case ModuloCentralPDV.agendaFinanceiraPessoal:
      case ModuloCentralPDV.agendaFinanceira:
        return 'financeiro';
      case ModuloCentralPDV.clientesList:
        return 'clientes';
      case ModuloCentralPDV.fornecedoresList:
        return 'fornecedores';
      case ModuloCentralPDV.colaboradoresList:
        return 'colaboradores';
      case ModuloCentralPDV.desempenho:
        return 'colaboradores';
      case ModuloCentralPDV.operacoesCaixa:
        return 'caixa';
      case ModuloCentralPDV.atendimentoTecnico:
        return 'assistencia_tecnica';
      case ModuloCentralPDV.compras:
        return 'compras';
      case ModuloCentralPDV.reservas:
        return 'reservas';
      case ModuloCentralPDV.catalogoPublico:
      case ModuloCentralPDV.categorias:
      case ModuloCentralPDV.produtos:
      case ModuloCentralPDV.servicos:
      case ModuloCentralPDV.estoque:
        return 'produtos';
      case ModuloCentralPDV.configuracoes:
        return 'configuracoes';
    }
  }

  String _telaAtualParaIA() {
    switch (_moduloAtual) {
      case ModuloCentralPDV.seletor:
        return 'inicio_web';
      case ModuloCentralPDV.cockpit:
        return 'cockpit_web';
      case ModuloCentralPDV.vendas:
        return 'vendas_web';
      case ModuloCentralPDV.recebimento:
        return 'recebimento_web';
      case ModuloCentralPDV.clientesList:
        return 'clientes_lista_web';
      case ModuloCentralPDV.fornecedoresList:
        return 'fornecedores_lista_web';
      case ModuloCentralPDV.colaboradoresList:
        return 'colaboradores_lista_web';
      case ModuloCentralPDV.desempenho:
        return 'desempenho_colaborador_web';
      case ModuloCentralPDV.orcamento:
        return 'orcamento_web';
      case ModuloCentralPDV.operacoesCaixa:
        return 'operacoes_caixa_web';
      case ModuloCentralPDV.agendaFinanceiraPessoal:
      case ModuloCentralPDV.agendaFinanceira:
        return 'agenda_financeira_web';
      case ModuloCentralPDV.atendimentoTecnico:
        return 'atendimentos_tecnicos_web';
      case ModuloCentralPDV.compras:
        return 'compras_web';
      case ModuloCentralPDV.reservas:
        return 'reservas_catalogo_web';
      case ModuloCentralPDV.catalogoPublico:
        return 'catalogo_publico_personalizacao_web';
      case ModuloCentralPDV.produtos:
        return 'produtos_dashboard_web';
      case ModuloCentralPDV.servicos:
        return 'servicos_dashboard_web';
      case ModuloCentralPDV.estoque:
        return 'estoque_dashboard_web';
      case ModuloCentralPDV.categorias:
        return 'categorias_web';
      case ModuloCentralPDV.configuracoes:
        return 'configuracoes_web';
    }
  }

  List<EmpresaVinculoWebModel> _memberships = const [];
  bool _switchingCommerce = false;
  bool _confirmingCommerce = false;

  Future<void> _loadMemberships() async {
    try {
      final memberships = await UsuarioService().listarEmpresasVinculadas(
        incluirLogos: true,
      );
      if (mounted) {
        setState(
          () => _memberships = companiesForLoginNotice(const [], memberships),
        );
      }
    } on Exception catch (error) {
      debugPrint(
        'Falha ao carregar os vínculos do cabeçalho: ${error.runtimeType}',
      );
    }
  }

  Future<void> _switchCommerce(String id) async {
    if (_confirmingCommerce || _switchingCommerce ||
        _gravandoVendaPdv ||
        !_memberships.any((company) => company.idUnicoDaEmpresa == id)) {
      return;
    }
    _confirmingCommerce = true;
    try {
      final destination = _memberships.firstWhere((c) => c.idUnicoDaEmpresa == id);
      final confirmed = await confirmWebCommerceSwitch(context, destination.nomeFantasia,
          hasSale: _possuiVendaEmAndamentoParaRetomar);
      if (!mounted || !confirmed) return;
      setState(() => _switchingCommerce = true);
      await selectLoginCompany(id);
      if (paymentRequiredCompany.value == null &&
          !replaceBrowserLocation('/app') &&
          mounted) {
        Navigator.of(
          context,
          rootNavigator: true,
        ).pushNamedAndRemoveUntil('/app', (_) => false);
      }
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(billingText(context, 'gateSwitchError'))),
        );
      }
    } finally {
      _confirmingCommerce = false;
      if (mounted && _switchingCommerce) setState(() => _switchingCommerce = false);
    }
  }

  Widget _buildUserMenuButton() {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colorScheme = theme.colorScheme;
    final WebThemeTokens tokens = WebThemeTokens.of(context);
    final Color accent = _webHeaderAccentColor(colorScheme, tokens);
    final ColaboradorAutorizacoesProvider autorizacoes =
        context.watch<ColaboradorAutorizacoesProvider>();
    final bool podeAcessarSuporte =
        autorizacoes.ehSuperUsuario ||
        autorizacoes.ehAdministrador ||
        autorizacoes.ehColaborador;

    return AnimatedBuilder(
      animation: UsuarioProvider(),
      builder: (BuildContext context, Widget? child) {
        final String fotoUsuario = UsuarioProvider().usuario?.foto.trim() ?? '';

        return Tooltip(
          message: context.t('web.header.userMenu', fallback: 'Usuário'),
          child: PopupMenuButton<_WebHeaderUserAction>(
            tooltip: '',
            position: PopupMenuPosition.under,
            color: tokens.menuBackground,
            constraints: const BoxConstraints(minWidth: 228, maxWidth: 248),
            onSelected: (_WebHeaderUserAction action) {
              switch (action) {
                case _WebHeaderUserAction.subscription:
                  showSubscriptionWebDialog(context);
                  return;
                case _WebHeaderUserAction.switchProfile:
                  showLoginCompanyWebDialog(context,
                    currentId: autorizacoes.empresaIdCarregada,
                    load: () async => _memberships,
                    select: _switchCommerce,
                  );
                  return;
                case _WebHeaderUserAction.profile:
                  showMeuPerfilWebDialog(context);
                  return;
                case _WebHeaderUserAction.support:
                  abrirChatSuporteWeb(context);
                  return;
                case _WebHeaderUserAction.logout:
                  confirmWebLogout(context);
                  return;
              }
            },
            itemBuilder:
                (
                  BuildContext context,
                ) => <PopupMenuEntry<_WebHeaderUserAction>>[
                  PopupMenuItem<_WebHeaderUserAction>(
                    value: _WebHeaderUserAction.profile,
                    child: Row(
                      children: <Widget>[
                        Icon(
                          Icons.person_outline_rounded,
                          size: 18,
                          color: accent,
                        ),
                        const SizedBox(width: 10),
                        Text(
                          context.t(
                            'web.header.myProfile',
                            fallback: 'Meu perfil',
                          ),
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: tokens.primaryText,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (_memberships.length > 1 && autorizacoes.empresaIdCarregada != null)
                    PopupMenuItem<_WebHeaderUserAction>(
                      value: _WebHeaderUserAction.switchProfile,
                      enabled: !_switchingCommerce && !_gravandoVendaPdv,
                      child: Row(children: [
                        Icon(Icons.switch_account_outlined, size: 18, color: accent),
                        const SizedBox(width: 10),
                        Text(LoginCompanyTexts(context).switchProfile),
                      ]),
                    ),
                  if (podeAcessarSuporte)
                    PopupMenuItem<_WebHeaderUserAction>(
                      value: _WebHeaderUserAction.support,
                      child: Row(
                        children: <Widget>[
                          Icon(
                            Icons.support_agent_rounded,
                            size: 18,
                            color: accent,
                          ),
                          const SizedBox(width: 10),
                          Text(
                            context.t('chatSupport.title', fallback: 'Suporte'),
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: tokens.primaryText,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                  if (autorizacoes.podeConsultarPlanoEConsumo)
                    PopupMenuItem<_WebHeaderUserAction>(
                      value: _WebHeaderUserAction.subscription,
                      child: Row(
                        children: <Widget>[
                          Icon(
                            Icons.credit_card_rounded,
                            size: 18,
                            color: accent,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              billingText(context, 'plans'),
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: tokens.primaryText,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  const SixWebThemeMenuEntry<_WebHeaderUserAction>(),
                  PopupMenuItem<_WebHeaderUserAction>(
                    value: _WebHeaderUserAction.logout,
                    child: Row(
                      children: <Widget>[
                        Icon(Icons.logout_rounded, size: 18, color: accent),
                        const SizedBox(width: 10),
                        Text(
                          context.t('web.header.logout', fallback: 'Sair'),
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: tokens.primaryText,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
            child: Container(
              key: const Key('web-header-user-action'),
              height: 46,
              padding: const EdgeInsets.fromLTRB(8, 4, 9, 4),
              decoration: BoxDecoration(
                color: tokens.surfaceMuted,
                borderRadius: BorderRadius.circular(999),
                border: Border.all(color: tokens.cardBorder),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: <Widget>[
                  Container(
                    width: 30,
                    height: 30,
                    clipBehavior: Clip.antiAlias,
                    decoration: BoxDecoration(
                      color: tokens.surfaceElevated,
                      shape: BoxShape.circle,
                      border: Border.all(color: tokens.cardBorder),
                    ),
                    child: UserProfileAvatarImage(
                      imageValue: fotoUsuario,
                      fallbackIcon: Icons.account_circle_outlined,
                      fallbackColor: accent,
                      fallbackIconSize: 20,
                      size: 30,
                      circle: true,
                    ),
                  ),
                  const SizedBox(width: 6),
                  Icon(
                    Icons.keyboard_arrow_down_rounded,
                    size: 16,
                    color: tokens.secondaryText,
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  void _atualizarCentral() {
    if (mounted) setState(() {});
  }

  int get _totalNaoLidas => NotificacaoService().naoLidas;

  String _badgeNotificacaoTexto() {
    if (_totalNaoLidas <= 0) {
      return '';
    }

    if (_totalNaoLidas > 9) {
      return '+9';
    }

    return '+$_totalNaoLidas';
  }

  void _abrirConversaDoAviso(Map<String, dynamic> item) {
    abrirChatSuporteWeb(
      context,
      idConversaInicial: idConversaDoAviso(item),
      idEmpresaInicial: item['idUnicoDaEmpresa']?.toString(),
    );
  }

  void _abrirPainelNotificacoes({String? pedido}) {
    abrirAutorizacoes(context, pedido: pedido, mensagens: pedido == null,
        venda: _autorizada, incluir: _incluirProdutoAutorizado);
  }

  Widget _buildNotificationBellButton() {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colorScheme = theme.colorScheme;
    final WebThemeTokens tokens = WebThemeTokens.of(context);
    final Color accent = _webHeaderAccentColor(colorScheme, tokens);
    final bool temNaoLidas = _totalNaoLidas > 0;
    final String badgeTexto = _badgeNotificacaoTexto();
    final Color badgeForeground = _foregroundForBackground(tokens.warning);

    return AnimatedBuilder(
      animation: _bellRotationAnimation,
      builder: (BuildContext context, Widget? child) {
        return Transform.rotate(
          angle: _bellRotationAnimation.value,
          child: child,
        );
      },
      child: Stack(
        clipBehavior: Clip.none,
        children: <Widget>[
          Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: BorderRadius.circular(999),
              overlayColor: _webHeaderActionOverlay(tokens),
              onTap: _abrirPainelNotificacoes,
              child: Container(
                key: const Key('web-header-notification-action'),
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: tokens.surfaceMuted,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(color: tokens.cardBorder),
                ),
                child: Icon(
                  temNaoLidas
                      ? Icons.notifications_active_rounded
                      : Icons.notifications_none_rounded,
                  color: temNaoLidas ? tokens.warning : accent,
                ),
              ),
            ),
          ),
          if (temNaoLidas)
            Positioned(
              top: -6,
              right: -8,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: tokens.warning,
                  borderRadius: BorderRadius.circular(999),
                  boxShadow: <BoxShadow>[
                    BoxShadow(
                      color: tokens.warning.withValues(alpha: 0.35),
                      blurRadius: 10,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                child: Text(
                  badgeTexto,
                  style: theme.textTheme.labelSmall?.copyWith(
                    color: badgeForeground,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Future<void> _lerCodigoProduto(String entrada) async {
    var codigo = entrada.trim();
    var lote = 1;
    if (codigo.isEmpty || !_pdvPodeEditarVenda || _consultandoCodigoProduto) return;
    void avisar(String chave) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(context.t(chave))));
    }
    final separador = codigo.indexOf('*');
    if (separador >= 0) {
      final prefixo = codigo.substring(0, separador).trim();
      final quantidade = RegExp(r'^[0-9]+$').hasMatch(prefixo) ? int.tryParse(prefixo) : null;
      codigo = codigo.substring(separador + 1).trim();
      if (quantidade == null || quantidade < 1 || quantidade > _maxQuantidadePdv ||
          codigo.isEmpty || codigo.contains('*')) {
        avisar('pdv.keys.invalid');
        _codigoBarrasController.selection = TextSelection(
          baseOffset: 0, extentOffset: _codigoBarrasController.text.length,
        );
        _restaurarFocoLeituraRapidaSeCabivel();
        return;
      }
      lote = quantidade;
    }
    if (CodigoProduto.excedeLimite(codigo)) {
      avisar('productCode.tooLong');
      return;
    }
    setState(() => _consultandoCodigoProduto = true);
    try {
      final catalogo = context.read<ProdutosListProvider<ProdutoModel>>();
      final produtos = await catalogo.consultar(await ProdutoHelper.headersListagem('PRODUTO', true));
      if (!mounted || _moduloAtual != ModuloCentralPDV.vendas || !_pdvPodeEditarVenda) return;
      for (final produto in produtos) {
        if (produto.correspondeCodigo(codigo)) {
          await _adicionarProdutoSelecionado(produto, lote: lote);
          if (mounted) _codigoBarrasController.clear();
          return;
        }
      }
      final servicos=await catalogo.consultar(await ProdutoHelper.headersListagem('SERVICO',true));
      if (!mounted || _moduloAtual != ModuloCentralPDV.vendas || !_pdvPodeEditarVenda) return;
      for(final s in servicos){
        if(s.correspondeCodigo(codigo)){
          await _adicionarProdutoSelecionado(s, lote: lote);
          if(mounted)_codigoBarrasController.clear();
          return;
        }
      }
      avisar('productCode.notFound');
    } catch (_) {
      if (mounted) avisar('productCode.lookupError');
    } finally {
      if (mounted) {
        setState(() => _consultandoCodigoProduto = false);
        _restaurarFocoLeituraRapidaSeCabivel();
      }
    }
  }

  Future<void> _abrirSelecaoProdutoWeb({String tipoInicial = 'PRODUTO'}) async {
    if (_vendaNaoLiquidadaEmConsulta != null &&
        !_vendaNaoLiquidadaPermiteEdicaoItens) {
      return;
    }
    if (!_pdvPodeLancarVenda) {
      return;
    }
    if (!mounted) {
      return;
    }

    final result = await showProdutoListaSelecaoWebDialog<List<LoteProdutoPdvWeb>>(
      context: context,
      permitirSelecaoMultipla: true,
      retornarLotesPdv: true,
      tipoInicial: tipoInicial,
      apenasAtivosNoBackend: true,
      widthFactor: 1,
      heightFactor: 0.94,
      maxWidth: 1040,
      padding: const EdgeInsets.all(12),
    );

    if (!mounted) {
      return;
    }

    if (result != null) {
      for (final item in result) {
        if (!mounted) return;
        await _adicionarProdutoSelecionado(item.produto, lote: item.quantidade);
      }
    }
    if (!mounted) return;
    _restaurarFocoLeituraRapidaSeCabivel();
  }

  Future<void> _abrirListaProdutosParaEdicao({
    TodayQuery? today,
    String tipoInicial = 'PRODUTO',
    bool exibirInformacoesEstoque = false,
  }) async {
    await showSixWebDialog<void>(
      context: context,
      builder: (BuildContext context) {
        return Dialog(
          child: SizedBox(
            width: MediaQuery.of(context).size.width * 0.92,
            height: MediaQuery.of(context).size.height * 0.9,
            child: SubPainelWebProdutoLista(
              today: today,
              isSelecao: false,
              modoEdicao: true,
              tipoInicial: tipoInicial,
              exibirInformacoesEstoque: exibirInformacoesEstoque,
            ),
          ),
        );
      },
    );
  }

  Future<void> _abrirCategoriasDoCatalogo() async {
    await showSixWebDialog<void>(
      context: context,
      builder: (BuildContext dialogContext) {
        return Dialog(
          clipBehavior: Clip.antiAlias,
          child: SizedBox(
            width: MediaQuery.sizeOf(dialogContext).width * 0.92,
            height: MediaQuery.sizeOf(dialogContext).height * 0.9,
            child: CategoriasProdutosServicosWebPage(
              embedded: true,
              onBack: () => Navigator.of(dialogContext).pop(),
            ),
          ),
        );
      },
    );
  }

  Future<void> _abrirEtiquetasDoCatalogo() async {
    await showSixWebDialog<void>(
      context: context,
      builder: (BuildContext dialogContext) {
        return Dialog(
          clipBehavior: Clip.antiAlias,
          child: SizedBox(
            width: MediaQuery.sizeOf(dialogContext).width * 0.92,
            height: MediaQuery.sizeOf(dialogContext).height * 0.9,
            child: EtiquetasWebPage(
              onBack: () => Navigator.of(dialogContext).pop(),
            ),
          ),
        );
      },
    );
  }

  Future<void> _iniciarVenda() async {
    final acesso = context.read<ColaboradorAutorizacoesProvider>();
    if (!acesso.podeAcessarFrenteCaixa) return;
    if (!_vendaTemDadosTemporariosPreenchidos()) _vendaEscolhida = false;
    setState(() {
      _moduloAtual = ModuloCentralPDV.vendas;
    });
    _carregarSessaoCaixaPdv();
  }

  void _cancelarNovaVenda() {
    if (_vendaTemDadosTemporariosPreenchidos()) {
      _confirmarLimparVendaAtual();
    } else {
      setState(() => _vendaEscolhida = false);
    }
  }

  void _escolherNovaVenda() {
    setState(() {
      _dataEfetivaVenda = null;
      _vendaEscolhida = true;
    });
    _restaurarFocoLeituraRapidaSeCabivel();
  }

  Future<void> _abrirAssistenciaPdv() async {
    if (_abrindoAssistenciaPdv || !context.read<ColaboradorAutorizacoesProvider>().podeLancarAssistenciaTecnica) return;
    _abrindoAssistenciaPdv = true;
    try {
      await _abrirNovoAtendimentoTecnico();
    } finally {
      _abrindoAssistenciaPdv = false;
    }
  }

  Future<void> _abrirNovoAtendimentoTecnico() async {
    if (!mounted) {
      return;
    }

    final ProcedureFlowResult procedureResult = await _procedureCoordinator
        .execute(
          context: context,
          operationPoint: ProcedureOperationPoint.technicalServiceStartBefore,
        );
    if (!mounted || !procedureResult.shouldContinue ||
        !context.read<ColaboradorAutorizacoesProvider>().podeLancarAssistenciaTecnica) {
      return;
    }

    final criado = await showSixWebDialog<AtendimentoCriadoWeb>(
      context: context,
      barrierDismissible: true,
      builder: (BuildContext dialogContext) {
        final Size size = MediaQuery.of(dialogContext).size;

        return Dialog(
          insetPadding: const EdgeInsets.symmetric(
            horizontal: 24,
            vertical: 24,
          ),
          clipBehavior: Clip.antiAlias,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(28),
          ),
          child: SizedBox(
            width: size.width * 0.96,
            height: size.height * 0.92,
            child: AtendimentosTecnicosWebPage(
              embedded: true,
              onBack: () => Navigator.of(dialogContext).pop(),
              onCriado: (resultado) => Navigator.of(dialogContext).pop(resultado),
            ),
          ),
        );
      },
    );
    if (mounted && criado != null) {
      Navigator.of(context).pushNamed('/app/atendimentos-tecnicos/criados', arguments: criado);
    }
  }

  void _abrirModuloCentralPelaNavegacaoWeb(ModuloCentralPDV modulo) {
    if (!mounted) {
      return;
    }

    setState(() {
      _moduloRetornoOperacoesCaixa = null;
      _moduloAtual = modulo;
    });
  }

  Future<void> _abrirOperacoesCaixa({
    ModuloCentralPDV retorno = ModuloCentralPDV.seletor,
    bool abrirParaVenda = false,
    bool todayOnly = false,
  }) async {
    final ProcedureFlowResult result = await _procedureCoordinator.execute(
      context: context,
      operationPoint: ProcedureOperationPoint.cashRegisterStartBefore,
    );
    if (!mounted || !result.shouldContinue) return;
    setState(() {
      _abrindoCaixaParaVenda = abrirParaVenda;
      _cashTodayOnly = todayOnly;
      _moduloRetornoOperacoesCaixa = retorno;
      _moduloAtual = ModuloCentralPDV.operacoesCaixa;
    });
  }

  void _voltarDeOperacoesCaixa() {
    final ModuloCentralPDV retorno =
        _moduloRetornoOperacoesCaixa ?? ModuloCentralPDV.seletor;

    setState(() {
      _moduloRetornoOperacoesCaixa = null;
      _moduloAtual = retorno;
    });

    if (retorno == ModuloCentralPDV.vendas) {
      _carregarSessaoCaixaPdv();
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _focarCodigoBarras();
        }
      });
    }
  }

  Future<void> _carregarSessaoCaixaPdv() async {
    if (_carregandoSessaoCaixaPdv) {
      return;
    }

    setState(() {
      _carregandoSessaoCaixaPdv = true;
      _erroSessaoCaixaPdv = false;
    });

    try {
      final CaixaSessao? sessao = await _caixaService.buscarSessaoAtual();
      if (!mounted) {
        return;
      }

      setState(() {
        _sessaoCaixaPdv = sessao;
        _erroSessaoCaixaPdv = false;
        _referenciaTempoSessaoCaixaPdv = DateTime.now().toUtc();
      });
      _sincronizarTimerTempoAtivoSessaoCaixaPdv();
    } catch (_) {
      if (!mounted) {
        return;
      }

      setState(() {
        _sessaoCaixaPdv = null;
        _erroSessaoCaixaPdv = true;
      });
      _sincronizarTimerTempoAtivoSessaoCaixaPdv();
    } finally {
      if (mounted) {
        setState(() {
          _carregandoSessaoCaixaPdv = false;
        });
        if (_podeReceberPdv && _pdvTemSessaoCaixaAberta) {
          _restaurarFocoLeituraRapidaSeCabivel();
        }
      }
    }
  }

  bool _sessaoCaixaPdvAberta(CaixaSessao sessao) {
    final String status = sessao.status.trim().toLowerCase();
    return status == 'aberta' ||
        status == 'open' ||
        status == 'active' ||
        status == 'ativa' ||
        status == 'true';
  }

  void _sincronizarTimerTempoAtivoSessaoCaixaPdv() {
    final CaixaSessao? sessao = _sessaoCaixaPdv;
    final bool deveAtualizarTempo =
        sessao != null && _sessaoCaixaPdvAberta(sessao);

    if (!deveAtualizarTempo) {
      _sessaoCaixaPdvTempoAtivoTimer?.cancel();
      _sessaoCaixaPdvTempoAtivoTimer = null;
      return;
    }

    if (_sessaoCaixaPdvTempoAtivoTimer != null) {
      return;
    }

    _sessaoCaixaPdvTempoAtivoTimer = Timer.periodic(
      const Duration(minutes: 1),
      (_) {
        if (!mounted) {
          return;
        }

        setState(() {
          _referenciaTempoSessaoCaixaPdv = DateTime.now().toUtc();
        });
      },
    );
  }

  bool get _pdvTemSessaoCaixaAberta {
    final CaixaSessao? sessao = _sessaoCaixaPdv;
    return sessao != null && _sessaoCaixaPdvAberta(sessao);
  }

  String get _nomeVendedorPdv {
    final usuario = UsuarioProvider().usuario;
    if (usuario == null) return '';
    return usuario.nomeDeGuerra.trim().isNotEmpty
        ? usuario.nomeDeGuerra.trim()
        : '${usuario.nome} ${usuario.sobrenome}'.trim();
  }

  bool get _pdvPodeLancarVenda {
    return context.read<ColaboradorAutorizacoesProvider>().podeRegistrarVendaPdv &&
        !_aguardandoCaixaParaVenda;
  }

  bool get _aguardandoCaixaParaVenda =>
      _podeReceberPdv &&
      (_carregandoSessaoCaixaPdv || !_pdvTemSessaoCaixaAberta);

  bool get _podeReceberPdv =>
      context.read<ColaboradorAutorizacoesProvider>().podeReceberVendaPdv;

  Future<bool> _garantirSessaoCaixaParaRecebimento() async {
    if (_pdvTemSessaoCaixaAberta) {
      return true;
    }

    if (!_carregandoSessaoCaixaPdv) {
      await _carregarSessaoCaixaPdv();
      if (_pdvTemSessaoCaixaAberta) {
        return true;
      }
    }

    if(!mounted||_erroSessaoCaixaPdv)return false;
    final fluxo=fluxoWeb(context,consultar:()async=>(await _caixaService.buscarSessaoAtual())?.idSessaoCaixa);
    if(!await fluxo.preparar()||!mounted)return false;
    await _carregarSessaoCaixaPdv();
    return mounted&&_podeReceberPdv&&_pdvTemSessaoCaixaAberta;

  }

  bool get _atalhosContextuaisDisponiveis {
    return _moduloAtual == ModuloCentralPDV.vendas &&
        (_vendaNaoLiquidadaEmConsulta == null ||
            _vendaNaoLiquidadaPermiteEdicaoItens) &&
        !_overlayRecebimentoAberto &&
        _barcodeInteractionActive;
  }

  bool get _prefereReducaoDeMovimento {
    final MediaQueryData? mediaQuery = MediaQuery.maybeOf(context);
    if (mediaQuery == null) {
      return false;
    }
    return mediaQuery.disableAnimations || mediaQuery.accessibleNavigation;
  }

  void _onBarcodeInteractionFocusChanged() {
    if (!mounted) {
      return;
    }

    final bool isActive = _barcodeInteractionFocusScopeNode.hasFocus;
    if (_barcodeInteractionActive == isActive) {
      return;
    }

    setState(() {
      _barcodeInteractionActive = isActive;
    });
  }

  void _restaurarFocoLeituraRapidaSeCabivel() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted ||
          _moduloAtual != ModuloCentralPDV.vendas ||
          _overlayRecebimentoAberto) {
        return;
      }
      _focarCodigoBarras();
    });
  }

  void _alternarModoExpandidoFrenteCaixa() {
    if (_moduloAtual != ModuloCentralPDV.vendas) {
      return;
    }

    setState(() {
      _modoExpandidoFrenteCaixa = !_modoExpandidoFrenteCaixa;
    });
  }

  Future<void> _confirmarFecharFrenteCaixa() async {
    if (_moduloAtual != ModuloCentralPDV.vendas) {
      return;
    }

    if (!_vendaTemDadosTemporariosPreenchidos()) {
      _fecharFrenteCaixa();
      return;
    }

    final AppLocalizations? l10n = AppLocalizations.of(context);
    final bool confirmar =
        await showSixWebDialog<bool>(
          context: context,
          builder: (BuildContext dialogContext) {
            return AlertDialog(
              title: SixWebAlertTitle(
                child: Text(
                l10n?.pdvWebCloseFrontDeskConfirmTitle ??
                    'Fechar frente de caixa?',
              ),
              ),
              content: Text(
                l10n?.pdvWebCloseFrontDeskConfirmMessage ??
                    'Existe uma venda em andamento. Ao fechar esta tela, você poderá continuar esta venda depois.',
              ),
              actions: <Widget>[
                TextButton(
                  onPressed: () => Navigator.of(dialogContext).pop(false),
                  child: Text(
                    l10n?.pdvWebContinueSaleAction ?? 'Continuar venda',
                  ),
                ),
                FilledButton(
                  onPressed: () => Navigator.of(dialogContext).pop(true),
                  child: Text(
                    l10n?.pdvWebCloseFrontDeskAction ??
                        'Fechar frente de caixa',
                  ),
                ),
              ],
            );
          },
        ) ??
        false;

    if (confirmar) {
      _fecharFrenteCaixa();
    }
  }

  void _fecharFrenteCaixa() {
    setState(() {
      _modoExpandidoFrenteCaixa = false;
      _moduloAtual = ModuloCentralPDV.seletor;
      _barcodeInteractionActive = false;
    });
  }

  bool _vendaTemDadosTemporariosPreenchidos() {
    return _vendaNaoLiquidadaEmConsulta != null ||
        _produtosSelecionados.isNotEmpty ||
        _formasPagamentoConfirmadas.isNotEmpty ||
        _clienteIdentificado != null ||
        _clienteIdentificadoController.text.trim().isNotEmpty ||
        _codigoBarrasController.text.trim().isNotEmpty;
  }

  String _itemVisualKey(Map<String, dynamic> item) {
    final String key = item['chaveItem']?.toString().trim() ?? '';
    if (key.isNotEmpty) {
      return key;
    }

    final String tipo = _normalizarTipoProdutoWeb(
      item['tipoProduto']?.toString() ??
          ((item['ehServico'] ?? false) == true ? 'SERVICO' : 'PRODUTO'),
    );
    final String id = item['id']?.toString().trim() ?? '';
    if (id.isNotEmpty) {
      return '$tipo:id:$id';
    }

    final String codigo = item['codigo']?.toString().trim() ?? '';
    if (codigo.isNotEmpty) {
      return '$tipo:codigo:$codigo';
    }

    final String nome = item['nome']?.toString().trim().toLowerCase() ?? '';
    final double preco = ((item['preco'] ?? 0) as num).toDouble();
    return '$tipo:nome:$nome|preco:${preco.toString()}';
  }

  GlobalKey _itemRowKey(String itemKey) {
    return _itemRowKeysByItemKey.putIfAbsent(
      itemKey,
      () => GlobalKey(debugLabel: 'pdv-item-row-$itemKey'),
    );
  }

  _PdvItemVisualFeedback? _itemVisualFeedbackForKey(String itemKey) {
    return _itemVisualFeedbackByItemKey[itemKey];
  }

  Color _itemFeedbackHighlightColor(_PdvItemVisualFeedback feedback) {
    switch (feedback) {
      case _PdvItemVisualFeedback.itemAdded:
      case _PdvItemVisualFeedback.quantityIncreased:
        return _pdvTheme.successColor.withValues(alpha: 0.16);
      case _PdvItemVisualFeedback.quantityDecreased:
        return _pdvTheme.warningColor.withValues(alpha: 0.18);
    }
  }

  Duration _itemFeedbackDuration(_PdvItemVisualFeedback feedback) {
    if (_prefereReducaoDeMovimento) {
      return const Duration(milliseconds: 120);
    }

    switch (feedback) {
      case _PdvItemVisualFeedback.itemAdded:
      case _PdvItemVisualFeedback.quantityIncreased:
        return const Duration(milliseconds: 820);
      case _PdvItemVisualFeedback.quantityDecreased:
        return const Duration(milliseconds: 700);
    }
  }

  void _clearAllItemVisualState() {
    _linhaPdv = null;
    for (final Timer timer in _itemVisualFeedbackTimersByItemKey.values) {
      timer.cancel();
    }
    _itemVisualFeedbackTimersByItemKey.clear();
    _itemVisualFeedbackByItemKey.clear();
    _itemRowKeysByItemKey.clear();
  }

  void _clearItemVisualStateForKey(String itemKey) {
    if (_linhaPdv == itemKey) _linhaPdv = null;
    _itemVisualFeedbackTimersByItemKey.remove(itemKey)?.cancel();
    _itemVisualFeedbackByItemKey.remove(itemKey);
    _itemRowKeysByItemKey.remove(itemKey);
  }

  void _scheduleItemFeedbackClear(
    String itemKey,
    _PdvItemVisualFeedback value,
  ) {
    _itemVisualFeedbackTimersByItemKey[itemKey]?.cancel();
    _itemVisualFeedbackTimersByItemKey[itemKey] = Timer(
      _itemFeedbackDuration(value),
      () {
        if (!mounted) {
          return;
        }
        final _PdvItemVisualFeedback? current =
            _itemVisualFeedbackByItemKey[itemKey];
        if (current != value) {
          return;
        }
        setState(() {
          _itemVisualFeedbackByItemKey.remove(itemKey);
        });
        _itemVisualFeedbackTimersByItemKey.remove(itemKey)?.cancel();
      },
    );
  }

  void _registerItemFeedbackWithoutSetState(
    String itemKey,
    _PdvItemVisualFeedback value,
  ) {
    _itemVisualFeedbackByItemKey[itemKey] = value;
    _scheduleItemFeedbackClear(itemKey, value);
  }

  void _scrollToItemIfNeeded(String itemKey) {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted ||
          _moduloAtual != ModuloCentralPDV.vendas ||
          !_gradeItensScrollController.hasClients) {
        return;
      }

      final GlobalKey? rowKey = _itemRowKeysByItemKey[itemKey];
      final BuildContext? rowContext = rowKey?.currentContext;
      if (rowContext == null) {
        // A lista é virtualizada. Materializa o trecho que contém a linha.
        final index = _produtosSelecionados.indexWhere(
          (item) => _itemVisualKey(item) == itemKey,
        );
        if (index >= 0 && _produtosSelecionados.length > 1) {
          final max = _gradeItensScrollController.position.maxScrollExtent;
          _gradeItensScrollController.jumpTo(max * index / (_produtosSelecionados.length - 1));
        }
        return;
      }

      final RenderObject? renderObject = rowContext.findRenderObject();
      if (renderObject is! RenderBox) {
        return;
      }

      final RenderAbstractViewport? viewport = RenderAbstractViewport.maybeOf(
        renderObject,
      );
      if (viewport == null) {
        return;
      }

      final ScrollPosition position = _gradeItensScrollController.position;
      final RevealedOffset revealStart = viewport.getOffsetToReveal(
        renderObject,
        0.0,
      );
      final RevealedOffset revealEnd = viewport.getOffsetToReveal(
        renderObject,
        1.0,
      );
      final double currentOffset = position.pixels;
      final double viewportEnd = currentOffset + position.viewportDimension;
      final bool fullyVisible =
          revealStart.offset >= currentOffset &&
          revealEnd.offset <= viewportEnd;

      if (fullyVisible) {
        return;
      }

      final double targetOffset =
          revealStart.offset
              .clamp(position.minScrollExtent, position.maxScrollExtent)
              .toDouble();
      _gradeItensScrollController.animateTo(
        targetOffset,
        duration:
            _prefereReducaoDeMovimento
                ? const Duration(milliseconds: 120)
                : const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
      );
    });
  }

  void _limparDadosTemporariosVenda({required ModuloCentralPDV moduloDestino}) {
    _dataEfetivaVenda = null;
    setState(() {
      _vendaEscolhida = false;
      _autorizada.encerrar();
      _produtosSelecionados.clear();
      _detalhesPagamento = const DetalhesPagamentoPdv();
      _formasPagamentoConfirmadas = <FormaPagamentoSelecionada>[];
      _descricoesFormaPagamentoPorCodigo = <String, String>{};
      _pagamentoParcialConfirmado = false;
      _codigoBarrasController.clear();
      _itensTotalController.text = '0';
      _clienteIdentificado = null;
      _clienteIdentificadoController.clear();
      _vendaNaoLiquidadaEmConsulta = null;
      _procedimentoVendaWebJaAvaliado = false;
      _recebendoVendaNaoLiquidada = false;
      _clearAllItemVisualState();
      _moduloAtual = moduloDestino;
    });

    if (moduloDestino == ModuloCentralPDV.vendas) {
      _carregarSessaoCaixaPdv();
    }
  }

  Future<void> _confirmarLimparVendaAtual() async {
    if (!_vendaTemDadosTemporariosPreenchidos()) {
      return;
    }

    if (_vendaNaoLiquidadaEmConsulta != null) {
      await _confirmarSairDaConsultaVendaNaoLiquidada();
      return;
    }

    final AppLocalizations? l10n = AppLocalizations.of(context);
    final bool confirmar = await showSixWebPdvClearSaleDialog(
      context: context,
      itemCount: _produtosSelecionados.length,
      totalLabel: _formatCurrency(_calcularTotal()),
      customerLabel:
          _clienteSelecionadoNaVenda
              ? _clienteAtualLabel()
              : (l10n?.pdvWebCustomerNotInformedStatus ??
                  'Cliente não identificado'),
      onConfirm: () async {
        _limparDadosTemporariosVenda(moduloDestino: ModuloCentralPDV.vendas);
      },
    );

    if (confirmar) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) {
          _focarCodigoBarras();
        }
      });
    }
  }

  Future<void> _confirmarSairDaConsultaVendaNaoLiquidada() async {
    final bool possuiAlteracoes = _vendaNaoLiquidadaPossuiAlteracoesNosItens;
    final bool sair =
        await showSixWebDialog<bool>(
          context: context,
          builder: (BuildContext dialogContext) {
            return AlertDialog(
              title: SixWebAlertTitle(
                onClose: () => Navigator.of(dialogContext).pop(false),
                child: Text(
                context.t(
                  possuiAlteracoes
                      ? 'pdv.openSale.discardTitle'
                      : 'pdv.openSale.exitTitle',
                  fallback:
                      possuiAlteracoes
                          ? 'Descartar alterações?'
                          : 'Sair da consulta?',
                ),
              ),
              ),
              content: Text(
                context.t(
                  possuiAlteracoes
                      ? 'pdv.openSale.discardMessage'
                      : 'pdv.openSale.exitMessage',
                  fallback:
                      possuiAlteracoes
                          ? 'As alterações feitas no PDV não serão salvas. A venda continuará em aberto com os dados anteriores.'
                          : 'A venda continuará em aberto. Nenhum item, preço ou recebimento será alterado.',
                ),
              ),
              actions: <Widget>[
                TextButton(
                  onPressed: () => Navigator.of(dialogContext).pop(false),
                  child: Text(context.t('common.back', fallback: 'Voltar')),
                ),
                FilledButton(
                  onPressed: () => Navigator.of(dialogContext).pop(true),
                  child: Text(
                    context.t(
                      possuiAlteracoes
                          ? 'pdv.openSale.discardAction'
                          : 'pdv.openSale.exitAction',
                      fallback:
                          possuiAlteracoes
                              ? 'Descartar e sair'
                              : 'Sair da consulta',
                    ),
                  ),
                ),
              ],
            );
          },
        ) ??
        false;

    if (!sair || !mounted) {
      return;
    }

    _limparDadosTemporariosVenda(moduloDestino: ModuloCentralPDV.vendas);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _focarCodigoBarras();
      }
    });
  }

  Future<void> _incluirProdutoAutorizado(ProdutoModel produto) =>
      _adicionarProdutoSelecionado(produto, lote: _autorizada.loteAprovado(produto));

  Future<void> _adicionarProdutoSelecionado(ProdutoModel produto, {int lote = 1}) async {
    if (_vendaNaoLiquidadaEmConsulta != null &&
        !_vendaNaoLiquidadaPermiteEdicaoItens) {
      return;
    }
    final atual = _produtosSelecionados.indexWhere((item)=>_mesmoProduto(item,produto));
    final anterior = atual < 0 ? 0 : (_produtosSelecionados[atual]['quantidade'] as int);
    final total = anterior + lote;
    if (lote <= 0 || total > _maxQuantidadePdv) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(context.t('pdv.keys.invalid'))));
      return;
    }
    final venda = _autorizada.id;
    final autorizado = await _autorizada.preparar(context, produto, total, lote: lote);
    if (!mounted || autorizado == null || venda != _autorizada.id ||
        !_autorizada.cabe(context, produto.id ?? produto.codigoDeBarras, total)) return;
    final indice = _produtosSelecionados.indexWhere((item) => _mesmoProduto(item, produto));
    if ((indice < 0 ? 0 : _produtosSelecionados[indice]['quantidade']) != anterior) return;
    produto=autorizado;
    final bool deveExecutarProcedimento =
        _deveExecutarProcedimentoNaPrimeiraInclusaoNoCarrinho;
    late final _PdvItemMutationResult mutation;
    setState(() {
      mutation = _adicionarProdutoNaListaSemSetState(produto, total);
      _linhaPdv = mutation.itemKey;
      _atualizarCamposDerivados();
      _registerItemFeedbackWithoutSetState(
        mutation.itemKey,
        mutation.isNewItem
            ? _PdvItemVisualFeedback.itemAdded
            : _PdvItemVisualFeedback.quantityIncreased,
      );
    });

    _scrollToItemIfNeeded(mutation.itemKey);

    await _executarProcedimentoAposPrimeiroItemSeNecessario(
      deveExecutarProcedimento,
    );
  }

  Future<void> _executarProcedimentoAposPrimeiroItemSeNecessario(
    bool deveExecutarProcedimento,
  ) async {
    if (!deveExecutarProcedimento || !mounted) {
      return;
    }

    final ProcedureFlowResult result = await _procedureCoordinator.execute(
      context: context,
      operationPoint: ProcedureOperationPoint.saleStartBefore,
    );
    if (!mounted) {
      return;
    }

    if (result.shouldContinue) {
      setState(() {
        _procedimentoVendaWebJaAvaliado = true;
      });
      _restaurarFocoLeituraRapidaSeCabivel();
      return;
    }

    setState(() {
      _autorizada.encerrar();
      _produtosSelecionados.clear();
      _detalhesPagamento = const DetalhesPagamentoPdv();
      _formasPagamentoConfirmadas = <FormaPagamentoSelecionada>[];
      _descricoesFormaPagamentoPorCodigo = <String, String>{};
      _pagamentoParcialConfirmado = false;
      _clearAllItemVisualState();
      _atualizarCamposDerivados();
    });
    _restaurarFocoLeituraRapidaSeCabivel();
  }

  Future<void> _carregarFotosDaVendaAberta(VendaNaoLiquidadaModel venda) async {
    final catalogo = context.read<ProdutosListProvider<ProdutoModel>?>();
    if (catalogo == null) return;
    final tipos = venda.itens.where((item) => item.idProduto.trim().isNotEmpty)
        .map((item) => item.ehServico ? 'SERVICO' : 'PRODUTO').toSet();
    for (final tipo in tipos) {
      if (!mounted || !identical(_vendaNaoLiquidadaEmConsulta, venda)) return;
      try {
        final produtos = await catalogo.consultar(await ProdutoHelper.headersListagem(tipo));
        if (!mounted || !identical(_vendaNaoLiquidadaEmConsulta, venda)) return;
        final porId = {for (final produto in produtos) produto.id: produto};
        setState(() {
          for (final item in _produtosSelecionados) {
            if (item['vendaNaoLiquidadaSnapshot'] == true && item['tipoProduto'] == tipo) {
              item['imagem'] = ProdutoWebImageResolver.imagemPrincipal(porId[item['id']]?.imagens);
            }
          }
        });
      } catch (error) {
        debugPrint('Falha ao carregar fotos do catálogo do PDV: ${error.runtimeType}');
      }
    }
  }

  _PdvItemMutationResult _adicionarProdutoNaListaSemSetState(
    ProdutoModel produto,
    int quantidadeTotal,
  ) {
    final String tipoNormalizado = _normalizarTipoProdutoWeb(
      produto.tipoProduto,
    );
    final String chaveProduto = _chaveProdutoVenda(produto);

    final int indexExistente = _produtosSelecionados.indexWhere(
      (Map<String, dynamic> item) => _mesmoProduto(item, produto),
    );

    if (indexExistente >= 0) {
      if(_autorizada.especiais.containsKey(produto.id)) _produtosSelecionados[indexExistente]['preco']=produto.precoVenda;
      _produtosSelecionados[indexExistente]['quantidade'] = quantidadeTotal;
      return _PdvItemMutationResult(
        itemKey: _itemVisualKey(_produtosSelecionados[indexExistente]),
        isNewItem: false,
      );
    }

    _vendaEscolhida = true;
    _produtosSelecionados.add(<String, dynamic>{
      'id': _extrairIdProduto(produto),
      'codigo': produto.codigoDeBarras,
      'nome': produto.nomeProduto,
      'preco': produto.precoVenda,
      'quantidade': quantidadeTotal,
      'tipoProduto': tipoNormalizado,
      'ehServico': _ehServicoTipoWeb(tipoNormalizado),
      'chaveItem': chaveProduto,
      'produtoOriginal': produto,
      'imagem': ProdutoWebImageResolver.imagemPrincipal(produto.imagens),
    });

    return _PdvItemMutationResult(itemKey: chaveProduto, isNewItem: true);
  }

  bool _mesmoProduto(Map<String, dynamic> item, ProdutoModel produto) {
    final String chaveItem = item['chaveItem']?.toString() ?? '';
    final String chaveProduto = _chaveProdutoVenda(produto);
    if (chaveItem.isNotEmpty && chaveItem == chaveProduto) {
      return true;
    }

    final String tipoItem = _normalizarTipoProdutoWeb(
      item['tipoProduto']?.toString() ??
          ((item['ehServico'] ?? false) == true ? 'SERVICO' : 'PRODUTO'),
    );
    final String tipoProduto = _normalizarTipoProdutoWeb(produto.tipoProduto);
    if (tipoItem != tipoProduto) return false;

    final dynamic idItem = item['id'];
    final dynamic idProduto = _extrairIdProduto(produto);

    if (idItem != null && idProduto != null) {
      return idItem.toString() == idProduto.toString();
    }

    final String codigoItem = item['codigo']?.toString().trim() ?? '';
    final String codigoProduto = produto.codigoDeBarras.trim();

    if (codigoItem.isNotEmpty && codigoProduto.isNotEmpty) {
      return codigoItem == codigoProduto;
    }

    return item['nome'] == produto.nomeProduto;
  }

  dynamic _extrairIdProduto(ProdutoModel produto) {
    final String? id = produto.id;
    if (id != null && id.trim().isNotEmpty) {
      return id.trim();
    }
    return null;
  }

  String _normalizarTipoProdutoWeb(String tipo) {
    final String normalizado = tipo.trim().toUpperCase();
    if (normalizado == 'SERVICO' || normalizado == 'SERVIÇO') {
      return 'SERVICO';
    }
    return 'PRODUTO';
  }

  bool _ehServicoTipoWeb(String tipo) {
    return _normalizarTipoProdutoWeb(tipo) == 'SERVICO';
  }

  bool _ehServicoItem(Map<String, dynamic> item) {
    final Object? valor = item['ehServico'];
    if (valor == true) return true;
    return _ehServicoTipoWeb(item['tipoProduto']?.toString() ?? '');
  }

  String _chaveProdutoVenda(ProdutoModel produto) {
    final String tipo = _normalizarTipoProdutoWeb(produto.tipoProduto);
    final dynamic id = _extrairIdProduto(produto);
    if (id != null && id.toString().trim().isNotEmpty) {
      return '$tipo:id:${id.toString().trim()}';
    }

    final String codigo = produto.codigoDeBarras.trim();
    if (codigo.isNotEmpty) {
      return '$tipo:codigo:$codigo';
    }

    final String nome = produto.nomeProduto.trim().toLowerCase();
    return '$tipo:nome:$nome|preco:${produto.precoVenda.toString()}';
  }

  void _alterarQuantidade(Map<String, dynamic> produto, int delta) {
    final int quantidadeAtual = (produto['quantidade'] ?? 1) as int;
    _definirQuantidadeProduto(produto, quantidadeAtual + delta);
  }

  void _definirQuantidadeProduto(
    Map<String, dynamic> produto,
    int novaQuantidade,
  ) {
    if (_vendaNaoLiquidadaEmConsulta != null &&
        !_vendaNaoLiquidadaPermiteEdicaoItens) {
      return;
    }

    if (novaQuantidade > _maxQuantidadePdv) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(context.t('pdv.keys.invalid'))));
      return;
    }
    if(!_autorizada.cabe(context,produto['id'].toString(),novaQuantidade)) return;
    final int quantidadeAtual = (produto['quantidade'] ?? 1) as int;
    if (quantidadeAtual == novaQuantidade) {
      _restaurarFocoLeituraRapidaSeCabivel();
      return;
    }

    final String itemKey = _itemVisualKey(produto);
    setState(() {
      if (novaQuantidade <= 0) {
        _produtosSelecionados.remove(produto);
        _clearItemVisualStateForKey(itemKey);
      } else {
        produto['quantidade'] = novaQuantidade;
        _registerItemFeedbackWithoutSetState(
          itemKey,
          novaQuantidade > quantidadeAtual
              ? _PdvItemVisualFeedback.quantityIncreased
              : _PdvItemVisualFeedback.quantityDecreased,
        );
      }

      _atualizarCamposDerivados();
    });

    if (!_focoCarrinho.hasPrimaryFocus || novaQuantidade <= 0) {
      _restaurarFocoLeituraRapidaSeCabivel();
    }
  }

  void _removerProduto(Map<String, dynamic> produto) {
    if (_vendaNaoLiquidadaEmConsulta != null &&
        !_vendaNaoLiquidadaPermiteEdicaoItens) {
      return;
    }
    final String itemKey = _itemVisualKey(produto);
    setState(() {
      _produtosSelecionados.remove(produto);
      _clearItemVisualStateForKey(itemKey);
      _atualizarCamposDerivados();
    });

    _restaurarFocoLeituraRapidaSeCabivel();
  }

  void _atualizarCamposDerivados() {
    _itensTotalController.text = _calcularQuantidadeItens().toString();
  }

  SaleAmounts get _saleAmounts =>
      SaleAmounts(context.read<LocaleSettingsProvider?>()?.applyFinancialRounding ?? true);

  double _calcularTotal() => _saleAmounts.total(_produtosSelecionados.map(
    (item) => ((item['preco'] ?? 0) as num, (item['quantidade'] ?? 1) as int),
  ));

  int _calcularQuantidadeItens() {
    return _produtosSelecionados.fold<int>(
      0,
      (int soma, Map<String, dynamic> item) =>
          soma + ((item['quantidade'] ?? 1) as int),
    );
  }

  double _calcularSubtotal(Map<String, dynamic> produto) {
    final double preco = ((produto['preco'] ?? 0) as num).toDouble();
    final int quantidade = (produto['quantidade'] ?? 1) as int;
    return _saleAmounts.subtotal(preco, quantidade);
  }

  void _mostrarDialogMensagem(String titulo, String mensagem) {
    showSixWebDialog<void>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: SixWebAlertTitle(
            onClose: () => Navigator.of(context).pop(),
            child: Text(titulo),
          ),
          content: Text(mensagem),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text(context.t('interface.fechar', fallback: 'Fechar')),
            ),
          ],
        );
      },
    );
  }

  void _focarCodigoBarras() {
    if (!_pdvPodeLancarVenda) return;
    if (_vendaNaoLiquidadaEmConsulta != null &&
        !_vendaNaoLiquidadaPermiteEdicaoItens) {
      return;
    }
    _codigoBarrasFocusNode.requestFocus();
  }

  Future<void> _abrirDialogClienteRapido() async {
    if (!_pdvPodeLancarVenda) return;
    if (_vendaNaoLiquidadaEmConsulta != null) {
      return;
    }
    final ClienteIdentificacaoVendaResult? result =
        await showSixWebCustomerIdentificationDialog(
          context: context,
          clienteAtual: _clienteIdentificado,
          barrierDismissible: true,
        );
    if (!mounted) return;
    if (result == null) {
      _restaurarFocoLeituraRapidaSeCabivel();
      return;
    }

    setState(() {
      if (result.limpar) {
        _clienteIdentificado = null;
        _clienteIdentificadoController.clear();
        return;
      }

      final ClienteUsuario? cliente = result.cliente;
      _clienteIdentificado = cliente;
      _clienteIdentificadoController.text =
          cliente?.nome.trim().isNotEmpty == true
              ? cliente!.nome.trim()
              : cliente?.documento.trim() ?? '';
    });

    _restaurarFocoLeituraRapidaSeCabivel();
  }

  int get _indiceDoCarrinho =>
      _produtosSelecionados.indexWhere((item) => _itemVisualKey(item) == _linhaPdv);

  void _selecionarLinhaPdv(int index) {
    if (!_pdvPodeEditarVenda || _produtosSelecionados.isEmpty) return;
    final pos = index.clamp(0, _produtosSelecionados.length - 1).toInt();
    final key = _itemVisualKey(_produtosSelecionados[pos]);
    setState(() => _linhaPdv = key);
    _focoCarrinho.requestFocus();
    _scrollToItemIfNeeded(key);
  }

  KeyEventResult _handleAtalhoPdv(FocusNode node, KeyEvent event) {
    if (OperatorLock.instance.blocked) return KeyEventResult.handled;
    const ignorar = KeyEventResult.ignored;
    const tratar = KeyEventResult.handled;
    if (event is! KeyDownEvent || _moduloAtual != ModuloCentralPDV.vendas ||
        ModalRoute.isCurrentOf(context) == false || _overlayRecebimentoAberto ||
        _aguardandoCaixaParaVenda || _consultandoCodigoProduto ||
        _registrandoReceberDepois || _recebendoVendaNaoLiquidada) return ignorar;

    final kb = HardwareKeyboard.instance;
    final key = event.logicalKey;
    final leitor = _codigoBarrasFocusNode.hasFocus;
    final editando = FocusManager.instance.primaryFocus?.context
        ?.findAncestorWidgetOfExactType<EditableText>() != null;
    if (kb.isAltPressed || kb.isMetaPressed || (editando && !leitor)) return ignorar;
    final digitando = leitor && _codigoBarrasController.text.isNotEmpty;
    final grade = _focoCarrinho.hasPrimaryFocus;

    if (kb.isControlPressed) { // Preserva Ctrl+Del durante a edição do código.
      if (key != LogicalKeyboardKey.delete || kb.isShiftPressed || digitando ||
          _consultandoVendaNaoLiquidada || !_pdvPodeEditarVenda) return ignorar;
      _confirmarLimparVendaAtual();
      return tratar;
    }
    if (kb.isShiftPressed) {
      if (key == LogicalKeyboardKey.f2 && _pdvPodeEditarVenda) {
        _focarCodigoBarras();
        return tratar;
      }
      if (key == LogicalKeyboardKey.f8) {
        if (_pdvPodeEditarVenda && (_vendaPossuiItens || _consultandoVendaNaoLiquidada)) {
          if (_consultandoVendaNaoLiquidada) {
            _continuarVendaDepois();
          } else {
            _pausarVenda();
          }
        }
        return tratar;
      }
      if (key == LogicalKeyboardKey.f9 && _podeReceberPdv) {
        _abrirVendasAReceberWeb();
        return tratar;
      }
      if (!grade || event.character != '+') return ignorar;
    }

    if (key == LogicalKeyboardKey.escape) {
      if (grade) {
        _focarCodigoBarras();
      } else if (digitando) {
        _codigoBarrasController.clear();
        _focarCodigoBarras();
      } else if (_consultandoVendaNaoLiquidada) {
        _confirmarSairDaConsultaVendaNaoLiquidada();
      } else if (!_vendaTemDadosTemporariosPreenchidos()) {
        _cancelarNovaVenda();
      } else {
        _focarCodigoBarras();
      }
      return tratar;
    }
    if (key == LogicalKeyboardKey.f8 && _podeReceberPdv &&
        (_consultandoVendaNaoLiquidada || _pdvPodeLancarVenda) &&
        (_vendaPossuiItens || (_consultandoVendaNaoLiquidada && !_vendaNaoLiquidadaPermiteEdicaoItens))) {
      _acionarRecebimentoPrincipal();
      return tratar;
    }
    if (!_pdvPodeEditarVenda) return ignorar;
    if (key == LogicalKeyboardKey.f2) {
      _abrirSelecaoProdutoWeb();
      return tratar;
    }
    if (key == LogicalKeyboardKey.f4 && _pdvPodeEditarCliente) {
      _abrirDialogClienteRapido();
      return tratar;
    }
    if (!_vendaPossuiItens || digitando) return ignorar;
    final index = _indiceDoCarrinho;
    if ((grade || leitor) &&
        (key == LogicalKeyboardKey.arrowUp || key == LogicalKeyboardKey.arrowDown)) {
      final up = key == LogicalKeyboardKey.arrowUp;
      _selecionarLinhaPdv(grade && index >= 0
          ? index + (up ? -1 : 1)
          : (index >= 0 ? index : (up ? _produtosSelecionados.length - 1 : 0)));
      return tratar;
    }
    if (!grade || index < 0) return ignorar;
    final item = _produtosSelecionados[index];
    if (key == LogicalKeyboardKey.enter || key == LogicalKeyboardKey.numpadEnter) {
      _abrirEditorQuantidadeProduto(item);
    } else if (key == LogicalKeyboardKey.delete) {
      _removerProduto(item);
    } else if (key == LogicalKeyboardKey.numpadAdd || event.character == '+') {
      _alterarQuantidade(item, 1);
    } else if (key == LogicalKeyboardKey.minus || key == LogicalKeyboardKey.numpadSubtract) {
      _alterarQuantidade(item, -1);
    } else {
      return ignorar;
    }
    return tratar;
  }

  Future<void> _continuarVendaDepois() async {
    final venda = _vendaNaoLiquidadaEmConsulta;
    if (venda == null || !_vendaNaoLiquidadaPermiteEdicaoItens || _registrandoReceberDepois || _recebendoVendaNaoLiquidada) return;
    setState(() => _registrandoReceberDepois = true);
    try {
      if (_vendaNaoLiquidadaPossuiAlteracoesNosItens) {
        if (!await conferirSaldoVenda(context,cestaRevisada(venda.idOperacaoApp,
            _montarItensDaVendaParaOperacao())) || !mounted) { return; }
        await _vendaNaoLiquidadaApiClient.salvarItens(venda, _montarItensVendaNaoLiquidadaDoPdv());
      }
      if (!mounted) return;
      _limparVendaAposSucessoRecebimento();
      await _abrirVendasAReceberWeb();
    } catch (erro) {
      if (mounted) _mostrarMensagemVendaNaoLiquidada(context.t('sale.resume.failed'),
          context.t(erro is VendaNaoLiquidadaApiException && erro.statusCode == 409 ? 'sale.resume.conflict' : 'sale.resume.retry'));
    } finally {
      if (mounted) setState(() => _registrandoReceberDepois = false);
    }
  }

  Future<void> _pausarVenda() => _registrarVendaParaReceberDepoisWeb();

  List<ItemVendaAtual> _montarItensDaVendaParaOperacao() {
    return _produtosSelecionados
        .map((Map<String, dynamic> produto) {
          final String idProduto =
              (produto['id'] ?? produto['codigo'] ?? '').toString();

          return ItemVendaAtual(
            idProduto: idProduto,
            nome: (produto['nome'] ?? '').toString(),
            quantidade: (produto['quantidade'] ?? 1) as int,
            valorUnitario: ((produto['preco'] ?? 0) as num).toDouble(),
            ehServico: _ehServicoItem(produto),
          );
        })
        .toList(growable: false);
  }

  Future<void> _registrarVendaParaReceberDepoisWeb() async {
    if (!regrasPdv.depois || _registrandoReceberDepois) {
      return;
    }

    if (!_pdvPodeLancarVenda) {
      return;
    }
    if (!mounted) {
      return;
    }

    if (_produtosSelecionados.isEmpty) {
      _mostrarDialogMensagem(
        'Venda vazia',
        'Adicione pelo menos um item antes de registrar para receber depois.',
      );
      return;
    }

    final double total = _calcularTotal();
    final int quantidadeItens = _calcularQuantidadeItens();

    String? dataEscolhida = _dataEfetivaVenda;
    final bool confirmou =
        await showSixWebDialog<bool>(
          context: context,
          builder: (BuildContext dialogContext) {
            return AlertDialog(
              scrollable: true,
              icon: Icon(
                Icons.schedule_send_outlined,
                color: _pdvTheme.actionButtonBackground,
                size: 34,
              ),
              title: SixWebAlertTitle(
                onClose: () => Navigator.of(dialogContext).pop(false),
                child: Text(context.t('sale.resume.later')),
              ),
              content: SizedBox(
                width: 420,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      context.t('interface.aVendaFicaraEmAbertoParaLiquidacaoPosteriorNo', fallback: 'A venda ficará em aberto para liquidação posterior no caixa.'),
                    ),
                    const SizedBox(height: 16),
                    OfertaDataNoRecebimento(inicial:dataEscolhida,selecionar:(dia) => dataEscolhida=dia),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: _pdvTheme.iconColor.withValues(alpha: 0.07),
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: _pdvTheme.cardBorder),
                      ),
                      child: Row(
                        children: <Widget>[
                          Expanded(
                            child: Text(
                              '$quantidadeItens item(ns)',
                              style: TextStyle(
                                color: _pdvTheme.primaryText,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          Text(
                            _formatCurrency(total),
                            style: TextStyle(
                              color: _pdvTheme.primaryText,
                              fontSize: 18,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              actions: <Widget>[
                TextButton(
                  onPressed: () => Navigator.of(dialogContext).pop(false),
                  child: Text(context.t('interface.voltar', fallback: 'Voltar')),
                ),
                FilledButton.icon(
                  onPressed: () => Navigator.of(dialogContext).pop(true),
                  icon: const Icon(Icons.check_circle_outline),
                  label: Text(context.t('sale.resume.confirm')),
                ),
              ],
            );
          },
        ) ??
        false;

    if (!confirmou || !mounted) {
      return;
    }

    if (_registrandoReceberDepois || !regrasPdv.depois) return;
    _dataEfetivaVenda = dataEscolhida;
    setState(() => _registrandoReceberDepois = true);
    try {
      if (!await _executarProcedimentoAntesDeFinalizarVendaWeb() || !mounted) {
        return;
      }

      final DateTime dataOperacao = DateTime.now().toUtc();
      final String idColaborador = await AuthService().getUserId() ?? '';

      final OperacaoVendaInput input = OperacaoVendaInput(
        idCliente: _clienteIdentificado?.id,
        vendaLocal: _autorizada.id,
        descricao:
            'Venda web para receber depois ${dataOperacao.toIso8601String()}',
        idColaborador: idColaborador,
        nomeColaborador: _nomeVendedorPdv,
        itens: _montarItensDaVendaParaOperacao(),
        formasPagamento: const <FormaPagamentoSelecionada>[],
        dataEfetivaVenda: _dataEfetivaVenda,
        dataOperacao: dataOperacao,
        receberDepois: true,
      );

      if (!mounted || !await conferirSaldoVenda(context,input) || !mounted) return;
      await _operacaoService.finalizarVenda(input);
      _autorizada.encerrar(manter:true);

      if (!mounted) {
        return;
      }

      await _sincronizarTotalVendasAReceber();
      if (!mounted) {
        return;
      }

      _limparVendaAposSucessoRecebimento();
    } catch (e) {
      if (!mounted) {
        return;
      }

      _mostrarDialogMensagem(
        'Erro ao registrar venda',
        e.toString().replaceAll('Exception: ', ''),
      );
    } finally {
      if (mounted) {
        setState(() => _registrandoReceberDepois = false);
      }
    }
  }

  bool _temPagamentoConfirmado() {
    return _formasPagamentoConfirmadas.any(
      (FormaPagamentoSelecionada forma) => forma.valor > 0,
    );
  }

  double _totalPagamentoConfirmado() {
    return _formasPagamentoConfirmadas.fold<double>(
      0,
      (double soma, FormaPagamentoSelecionada forma) => soma + forma.valor,
    );
  }

  double _restantePagamentoConfirmado() {
    final double total =
        _vendaNaoLiquidadaEmConsulta?.valorAberto ?? _calcularTotal();
    return total - _totalPagamentoConfirmado();
  }

  bool _pagamentoConfirmadoCompleto() {
    if (!_temPagamentoConfirmado()) {
      return false;
    }

    return _restantePagamentoConfirmado().abs() <= 0.009;
  }

  bool _pagamentoConfirmadoParcial() {
    if (!_pagamentoParcialConfirmado || !_temPagamentoConfirmado()) {
      return false;
    }

    return _totalPagamentoConfirmado() > 0.009 &&
        _restantePagamentoConfirmado() > 0.009;
  }

  bool _pagamentoConfirmadoPrecisaRevisao() {
    return _temPagamentoConfirmado() &&
        !_pagamentoConfirmadoCompleto() &&
        !_pagamentoConfirmadoParcial();
  }

  Future<void> _abrirOverlayRecebimento({required bool somenteSelecao}) async {
    if (_overlayRecebimentoAberto) return;
    if (_produtosSelecionados.isEmpty) {
      _mostrarDialogMensagem(
        'Venda vazia',
        'Adicione pelo menos um item antes de finalizar.',
      );
      return;
    }

    if (!_podeReceberPdv) return;
    if (!somenteSelecao &&
        !await _garantirSessaoCaixaParaRecebimento()) return;
    if (!mounted) return;

    if(!somenteSelecao && _calcularTotal()==0 && _vendaNaoLiquidadaEmConsulta==null){
      if(!await confirmarCatalogo(context,context.t('six.freeSale'))||!mounted)return;
      setState(()=>_overlayRecebimentoAberto=true);
      try{
        final usuario=await AuthService().getUserId()??'';
        if(!mounted)return;
        await _operacaoService.finalizarVenda(OperacaoVendaInput(
          dataEfetivaVenda: _dataEfetivaVenda, idCliente:_clienteIdentificado?.id,vendaLocal:_autorizada.id,
          descricao:'Venda',idColaborador:usuario,nomeColaborador:_nomeVendedorPdv,
          itens:_montarItensDaVendaParaOperacao(),formasPagamento:const <FormaPagamentoSelecionada>[],
          dataOperacao:DateTime.now().toUtc()));
        if(mounted)_limparVendaAposSucessoRecebimento();
      } catch(_){if(mounted)_mostrarDialogMensagem(context.t('six.free'),context.t('six.retry'));}
      finally{if(mounted)setState(()=>_overlayRecebimentoAberto=false);}
      return;
    }
    setState(() {
      _overlayRecebimentoAberto = true;
    });

    try {
      final vendedorId = await AuthService().getUserId();
      if (!mounted || !_podeReceberPdv) return;
      final escopo = _escopoContador;
      final clienteId = _clienteIdentificado?.id;
      if (somenteSelecao && _calcularTotal() > 0) {
        final total = _calcularTotal();
        final vendaLocal = _autorizada.id;
        String? dataEscolhida = _dataEfetivaVenda;
        final selecao = await SixWebRecebimentoDialog.show(
          context,
          comercial: true,
          permitirParcial: regrasPdv.parcial,
          ofertaData: OfertaDataNoRecebimento(inicial: dataEscolhida, selecionar: (dia) => dataEscolhida = dia),
          destinosFinanceiros: true,
          titulo: context.t('receiptFlow.newSale'),
          descricao: context.t('receiptFlow.how'),
          contato: _clienteIdentificado?.nome,
          valorAberto: total,
          detalhesPdv: _detalhesPagamento,
          pagamentosPdv: {
            for (final f in _formasPagamentoConfirmadas)
              f.codigo.toLowerCase(): (f.valor * 100).round(),
          },
        );
        if (!mounted || selecao == null || !_podeReceberPdv || !_pdvPodeLancarVenda ||
            escopo != _escopoContador || vendaLocal != _autorizada.id ||
            clienteId != _clienteIdentificado?.id || total != _calcularTotal()) return;
        _selecionarDataVenda(dataEscolhida);
        setState(() {
          _formasPagamentoConfirmadas = [
            for (final f in selecao.recebimentos)
              FormaPagamentoSelecionada(codigo: f.codigo.toUpperCase(), valor: f.valor, financeiro: f),
          ];
          _descricoesFormaPagamentoPorCodigo = {
            for (final f in selecao.recebimentos) f.codigo.toUpperCase(): f.descricao ?? f.codigo,
          };
          _detalhesPagamento = DetalhesPagamentoPdv(
            nota: selecao.observacao, publicar: selecao.publicar, troco: selecao.troco,
          );
          _pagamentoParcialConfirmado = selecao.parcial;
        });
        return;
      }
      final editarDivisao = await showRecebimentoPagamentoWebDialog(
        dataEfetivaVenda: _dataEfetivaVenda,
        detalhesPagamento: _detalhesPagamento,
        idCliente: clienteId,
        relerCliente: () async {
          if (!mounted || escopo != _escopoContador || clienteId == null) return null;
          await _revalidarClientePdv();
          if (!mounted || escopo != _escopoContador || clienteId != _clienteIdentificado?.id) return null;
          return _clienteIdentificado?.nome.trim();
        },
        context: context,
        somenteSelecao: somenteSelecao,
        formasPagamentoIniciais: _formasPagamentoConfirmadas,
        descricoesFormasIniciais: _descricoesFormaPagamentoPorCodigo,
        recebimentoParcialInicial: _pagamentoConfirmadoParcial(),
        onSelecaoConfirmada: (RecebimentoPagamentoSelecaoResultado resultado) {
          setState(() {
            _formasPagamentoConfirmadas = resultado.formasPagamento
                .where((FormaPagamentoSelecionada forma) => forma.valor > 0)
                .toList(growable: false);
            _descricoesFormaPagamentoPorCodigo = Map<String, String>.from(
              resultado.descricaoPorCodigo,
            );
            _pagamentoParcialConfirmado = resultado.parcial;
          });
        },
        onSuccess: _limparVendaAposSucessoRecebimento,
        valorTotalVenda: _calcularTotal(),
        itensResumo: _montarItensResumoPagamento(),
        clienteNome:
            _clienteIdentificado?.nome.trim().isNotEmpty == true
                ? _clienteIdentificado!.nome.trim()
                : _clienteIdentificadoController.text.trim(),
        numeroVenda: '',
        idColaborador: vendedorId ?? '',
        nomeColaborador: _nomeVendedorPdv,
        operacaoService: _operacaoService,
        procedureCoordinator: _procedureCoordinator,
      );
      if (editarDivisao == true && mounted && escopo == _escopoContador &&
          clienteId == _clienteIdentificado?.id && _podeReceberPdv) {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && _moduloAtual == ModuloCentralPDV.vendas &&
              escopo == _escopoContador && clienteId == _clienteIdentificado?.id) {
            _editarPagamentoConfirmado();
          }
        });
      }
    } finally {
      if (mounted) {
        setState(() {
          _overlayRecebimentoAberto = false;
        });
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted && _moduloAtual == ModuloCentralPDV.vendas) {
            _focarCodigoBarras();
          }
        });
      }
    }
  }

  void _abrirTelaRecebimento() {
    if (_vendaNaoLiquidadaEmConsulta != null) {
      _receberVendaNaoLiquidadaEmConsulta();
      return;
    }
    _abrirOverlayRecebimento(somenteSelecao: true);
  }

  void _editarPagamentoConfirmado() {
    if (_vendaNaoLiquidadaEmConsulta != null) {
      _receberVendaNaoLiquidadaEmConsulta();
      return;
    }
    _abrirOverlayRecebimento(somenteSelecao: true);
  }

  void _acionarRecebimentoPrincipal() {
    if (!_podeReceberPdv) return;
    if (_vendaNaoLiquidadaEmConsulta != null) {
      _receberVendaNaoLiquidadaEmConsulta();
      return;
    }
    if (_pagamentoConfirmadoCompleto() || _pagamentoConfirmadoParcial()) {
      _abrirOverlayRecebimento(somenteSelecao: false);
      return;
    }

    _abrirOverlayRecebimento(somenteSelecao: true);
  }

  List<Map<String, dynamic>> _montarItensResumoPagamento() {
    return _produtosSelecionados.map((Map<String, dynamic> produto) {
      final int quantidade = (produto['quantidade'] ?? 1) as int;
      final double precoUnitario = ((produto['preco'] ?? 0) as num).toDouble();

      return <String, dynamic>{
        'vendaLocal':_autorizada.id,
        'digital': produto['produtoOriginal'] is ProdutoModel &&
            (produto['produtoOriginal'] as ProdutoModel).detalhes?.estrutura=='DIGITAL',
        'id': produto['id'],
        'codigo': produto['codigo'],
        'nome': produto['nome'] ?? '',
        'quantidade': quantidade,
        'valor': precoUnitario,
        'subtotal': precoUnitario * quantidade,
        'ehServico': _ehServicoItem(produto),
      };
    }).toList();
  }

  String _formatCurrency(double value) {
    try {
      return context.read<LocaleSettingsProvider>().formatCurrency(value);
    } catch (_) {
      return value.toStringAsFixed(2);
    }
  }

  String? _nomeEmpresaAtualParaHeader() {
    try {
      final EmpresaProvider empresaProvider = context.watch<EmpresaProvider>();
      final empresa = empresaProvider.empresa;
      final String nomeFantasia = empresa?.nomeFantasia.trim() ?? '';
      if (nomeFantasia.isNotEmpty) {
        return nomeFantasia;
      }

      final String nomeEmpresa = empresa?.nomeEmpresa.trim() ?? '';
      if (nomeEmpresa.isNotEmpty) {
        return nomeEmpresa;
      }
    } catch (_) {
      return null;
    }

    return null;
  }

  String _clienteAtualLabel() {
    final ClienteUsuario? cliente = _clienteIdentificado;
    if (cliente != null) {
      final String nome = cliente.nome.trim();
      if (nome.isNotEmpty) {
        return nome;
      }

      final String documento = cliente.documento.trim();
      if (documento.isNotEmpty) {
        return documento;
      }
    }

    final String nome = _clienteIdentificadoController.text.trim();
    return nome.isEmpty ? 'Não identificado' : nome;
  }

  Widget _buildConteudoCentral(double total) {
    const VoidCallback? voltarParaInicio = null;
    switch (_moduloAtual) {
      case ModuloCentralPDV.cockpit:
        return _buildCockpitEstrategico();

      case ModuloCentralPDV.vendas:
        return _buildAreaVenda(total);

      case ModuloCentralPDV.recebimento:
        return Expanded(
          child: RecebimentoPagamentoWeb(
            dataEfetivaVenda: _dataEfetivaVenda,
            idCliente: _clienteIdentificado?.id,
            embedded: true,
            onBack: () {
              setState(() {
                _moduloAtual = ModuloCentralPDV.vendas;
              });

              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (mounted) {
                  _focarCodigoBarras();
                }
              });
            },
            onSuccess: _limparVendaAposSucessoRecebimento,
            valorTotalVenda: _calcularTotal(),
            itensResumo: _montarItensResumoPagamento(),
            clienteNome:
                _clienteIdentificado?.nome.trim().isNotEmpty == true
                    ? _clienteIdentificado!.nome.trim()
                    : _clienteIdentificadoController.text.trim(),
            numeroVenda: '',
            idColaborador: context.read<ColaboradorAutorizacoesProvider>().idUnicoDoUsuarioCarregado ?? '',
            nomeColaborador: _nomeVendedorPdv,
            operacaoService: _operacaoService,
            procedureCoordinator: _procedureCoordinator,
          ),
        );

      case ModuloCentralPDV.fornecedoresList:
        return Expanded(
          child: FornecedoresWebPage(embedded: true, onBack: voltarParaInicio),
        );

      case ModuloCentralPDV.clientesList:
        return Expanded(
          child: ClientesUsuarioListPage(
            embedded: true,
            onBack: voltarParaInicio,
          ),
        );

      case ModuloCentralPDV.colaboradoresList:
        return Expanded(
          child: ColaboradoresUsuarioListPage(
            embedded: true,
            onBack: voltarParaInicio,
          ),
        );

      case ModuloCentralPDV.operacoesCaixa:
        final aberturaPdv = _abrindoCaixaParaVenda &&
            _moduloRetornoOperacoesCaixa == ModuloCentralPDV.vendas;
        return Expanded(
          child: OperacoesCaixaWebPage(
            key: ValueKey(aberturaPdv),
            todayOnly: _cashTodayOnly,
            caixaService: _caixaService,
            onCaixaDisponivelParaVenda: aberturaPdv ? _voltarDeOperacoesCaixa : null,
            embedded: true,
            onBack: _voltarDeOperacoesCaixaSeNecessario(),
          ),
        );

      case ModuloCentralPDV.orcamento:
        return Expanded(
          child: OrcamentoWeb(
            embedded: true,
            onBack: () {
              setState(() {
                _moduloAtual = ModuloCentralPDV.seletor;
              });
            },
          ),
        );

      case ModuloCentralPDV.agendaFinanceiraPessoal:
      case ModuloCentralPDV.agendaFinanceira:
        return Expanded(
          child: AgendaFinanceiraWeb(
            today: _today,
            key: ValueKey((_moduloAtual, _today, context.read<ColaboradorAutorizacoesProvider>().empresaIdCarregada)),
            espacoInicial: _moduloAtual == ModuloCentralPDV.agendaFinanceiraPessoal ? 'PESSOAL' : 'EMPRESA',
            embedded: true,
            onEspacoChanged: (espaco) => _abrirModuloCentralPelaNavegacaoWeb(
              espaco == 'PESSOAL' ? ModuloCentralPDV.agendaFinanceiraPessoal : ModuloCentralPDV.agendaFinanceira,
            ),
          ),
        );

      case ModuloCentralPDV.atendimentoTecnico:
        return Expanded(
          child: AtendimentosTecnicosListaWebPage(
            key: ObjectKey(_today),
            today: _today,
            embedded: true,
            onBack: voltarParaInicio,
            procedureCoordinator: _procedureCoordinator,
          ),
        );

      case ModuloCentralPDV.compras:
        return Expanded(child: ComprasWebPage(onBack: voltarParaInicio));

      case ModuloCentralPDV.reservas:
        return Expanded(child: CatalogoReservasWebPage(key: ObjectKey(_today), today: _today));

      case ModuloCentralPDV.catalogoPublico:
        return const Expanded(child: CatalogoPublicoPersonalizacaoWebPage());

      case ModuloCentralPDV.produtos:
        return Expanded(
          child: ProdutoDashboardWebPage(
            onBack: voltarParaInicio,
            onNovoProduto: () {
              showSubPainelCadastroProduto(context, 'Cadastro de Produtos');
            },
            onNovoServico: () {
              showSubPainelCadastroProduto(
                context,
                'Cadastro de Serviços',
                tipoInicial: 'SERVICO',
              );
            },
            onOpenListaCompleta: () => _abrirListaProdutosParaEdicao(),
            onOpenListaServicos:
                () => _abrirListaProdutosParaEdicao(tipoInicial: 'SERVICO'),
            onOpenCategorias: _abrirCategoriasDoCatalogo,
            onOpenEtiquetas: _abrirEtiquetasDoCatalogo,
            onOpenCatalogoVirtual: () => showCatalogoVirtualWebDialog(context),
            onOpenEstoque: () {
              setState(() {
                _moduloAtual = ModuloCentralPDV.estoque;
              });
            },
          ),
        );

      case ModuloCentralPDV.servicos:
        return Expanded(
          child: ServicoDashboardWebPage(
            onBack: voltarParaInicio,
            onNovoServico:
                context
                        .watch<ColaboradorAutorizacoesProvider>()
                        .podeCadastrarServico
                    ? () => showSubPainelCadastroProduto(
                      context,
                      'Cadastro de Serviços',
                      tipoInicial: 'SERVICO',
                    )
                    : null,
            onOpenListaCompleta: () => _abrirListaProdutosParaEdicao(),
          ),
        );

      case ModuloCentralPDV.estoque:
        return Expanded(
          child: EstoqueDashboardWebPage(
            onCreateProduct: context.watch<ColaboradorAutorizacoesProvider>().podeCadastrarProduto
                ? () => showSubPainelCadastroProduto(context, 'Cadastro de Produtos')
                : null,
            onBack: voltarParaInicio,
            onOpenListaCompleta:
                () => _abrirListaProdutosParaEdicao(
                  exibirInformacoesEstoque: true,
                ),
          ),
        );

      case ModuloCentralPDV.desempenho:
        return Expanded(
          child: DesempenhoColaboradorWebPage(onBack: voltarParaInicio),
        );

      case ModuloCentralPDV.configuracoes:
        return Expanded(
          child: ConfiguracoesSixWebPage(
            embedded: true,
            onBack: voltarParaInicio,
          ),
        );

      case ModuloCentralPDV.categorias:
        return Expanded(
          child: CategoriasProdutosServicosWebPage(
            embedded: true,
            onBack: voltarParaInicio,
          ),
        );

      case ModuloCentralPDV.seletor:
        return _buildSeletorModoOperacao();
    }
  }

  VoidCallback? _voltarDeOperacoesCaixaSeNecessario() {
    final ModuloCentralPDV? retorno = _moduloRetornoOperacoesCaixa;
    if (retorno == null || retorno == ModuloCentralPDV.seletor) {
      return null;
    }

    return _voltarDeOperacoesCaixa;
  }

  List<WebNavigationItem> _webNavigationItemsPermitidos(
    ColaboradorAutorizacoesProvider autorizacoesProvider,
  ) {
    final Set<WebNavigationPermission> permissions =
        WebNavigationPermissionAdapter.permissionsFor(autorizacoesProvider);

    return WebNavigationRegistry.activeItemsForPermissions(
      permissions,
      onApprovals: () {
        if (mounted) abrirAutorizacoes(context, venda: _autorizada, incluir: _incluirProdutoAutorizado);
      },
      includeUnresolved: WebNavigationPermissionAdapter.includeUnresolvedFor(
        autorizacoesProvider,
      ),
    );
  }

  void _garantirModuloAtualPermitido(List<WebNavigationItem> navigationItems) {
    final WebNavigationDestination? destinoAtual =
        webNavigationDestinationForModuloCentralPdv(_moduloAtual);

    if (destinoAtual == null ||
        destinoAtual == WebNavigationDestination.home ||
        _navigationItemsContainDestination(navigationItems, destinoAtual)) {
      return;
    }

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;

      final ColaboradorAutorizacoesProvider autorizacoesProvider =
          context.read<ColaboradorAutorizacoesProvider>();
      final List<WebNavigationItem> currentNavigationItems =
          _webNavigationItemsPermitidos(autorizacoesProvider);
      final WebNavigationDestination? destinoAindaAtual =
          webNavigationDestinationForModuloCentralPdv(_moduloAtual);
      if (destinoAindaAtual == WebNavigationDestination.home ||
          _navigationItemsContainDestination(
            currentNavigationItems,
            destinoAindaAtual,
          )) {
        return;
      }

      setState(() {
        _moduloRetornoOperacoesCaixa = null;
        _moduloAtual = ModuloCentralPDV.seletor;
      });
    });
  }

  Future<bool> _executarProcedimentoAntesDeFinalizarVendaWeb() async {
    final ProcedureFlowResult result = await _procedureCoordinator.execute(
      context: context,
      operationPoint: ProcedureOperationPoint.saleFinishBefore,
    );
    if (!mounted) {
      return false;
    }
    if (!result.shouldContinue) {
      _restaurarFocoLeituraRapidaSeCabivel();
      return false;
    }
    return true;
  }

  bool _navigationItemsContainDestination(
    List<WebNavigationItem> navigationItems,
    WebNavigationDestination? destination,
  ) {
    if (destination == null) return false;

    for (final WebNavigationItem item in navigationItems) {
      for (final WebNavigationItem flattenedItem in item.flatten()) {
        if (flattenedItem.destination == destination) {
          return true;
        }
      }
    }

    return false;
  }

  // Widget _buildModoOperacaoButton({
  //   required IconData icon,
  //   required String label,
  //   required VoidCallback onPressed,
  // }) {
  //   String badge;
  //   String descricao;
  //   final l10n = AppLocalizations.of(context);
  //
  //   switch (label) {
  //     case 'Cockpit':
  //       badge = 'Gestão visionária';
  //       descricao =
  //           'Antecipe riscos de margem, vendas e atendimento com foco em resultado sustentável.';
  //       break;
  //     case 'Vendas':
  //       badge = 'Fluxo principal';
  //       descricao =
  //           l10n?.pdvQuickServiceDescription ??
  //           'Atendimento rápido no caixa, inclusão de itens e fechamento da venda.';
  //       break;
  //     case 'Atendimento Técnico':
  //       badge = 'Assistência técnica';
  //       descricao =
  //           'Acompanhe atendimentos criados, status, assinaturas e recebimentos da assistência.';
  //       break;
  //     case 'Orçamento':
  //       badge = 'Assistência comercial';
  //       descricao =
  //           'Monte propostas com organização, clareza e continuidade do atendimento.';
  //       break;
  //     default:
  //       badge = 'Operação interna';
  //       descricao = 'Controle operacional e financeiro da rotina do balcão.';
  //   }
  //
  //   return SizedBox(
  //     width: 300,
  //     height: 304,
  //     child: Material(
  //       color: Colors.transparent,
  //       child: InkWell(
  //         borderRadius: BorderRadius.circular(28),
  //         onTap: onPressed,
  //         child: Ink(
  //           decoration: BoxDecoration(
  //             color: _pdvTheme.cardBackground,
  //             borderRadius: BorderRadius.circular(28),
  //             border: Border.all(color: _pdvTheme.cardBorder),
  //             boxShadow: <BoxShadow>[
  //               BoxShadow(
  //                 color: _pdvTheme.cardShadow,
  //                 blurRadius: 16,
  //                 offset: const Offset(0, 8),
  //               ),
  //             ],
  //           ),
  //           child: Padding(
  //             padding: const EdgeInsets.all(22),
  //             child: Column(
  //               crossAxisAlignment: CrossAxisAlignment.start,
  //               children: <Widget>[
  //                 Row(
  //                   children: <Widget>[
  //                     Container(
  //                       padding: const EdgeInsets.symmetric(
  //                         horizontal: 14,
  //                         vertical: 8,
  //                       ),
  //                       decoration: BoxDecoration(
  //                         color: _pdvTheme.badgeBackground.withValues(
  //                           alpha: 0.10,
  //                         ),
  //                         borderRadius: BorderRadius.circular(999),
  //                         border: Border.all(
  //                           color: _pdvTheme.badgeBackground.withValues(
  //                             alpha: 0.20,
  //                           ),
  //                         ),
  //                       ),
  //                       child: Row(
  //                         mainAxisSize: MainAxisSize.min,
  //                         children: <Widget>[
  //                           Icon(
  //                             label == 'Vendas'
  //                                 ? Icons.flash_on_rounded
  //                                 : label == 'Cockpit'
  //                                 ? Icons.visibility_rounded
  //                                 : label == 'Orçamento'
  //                                 ? Icons.auto_awesome
  //                                 : label == 'Atendimento Técnico'
  //                                 ? Icons.handyman_rounded
  //                                 : Icons.settings_outlined,
  //                             size: 16,
  //                             color: _pdvTheme.iconColor,
  //                           ),
  //                           const SizedBox(width: 8),
  //                           Text(
  //                             badge,
  //                             style: TextStyle(
  //                               fontSize: 13,
  //                               fontWeight: FontWeight.w700,
  //                               color: _pdvTheme.iconColor,
  //                             ),
  //                           ),
  //                         ],
  //                       ),
  //                     ),
  //                     const Spacer(),
  //                     Icon(
  //                       Icons.north_east_rounded,
  //                       size: 22,
  //                       color: _pdvTheme.iconColor,
  //                     ),
  //                   ],
  //                 ),
  //                 const SizedBox(height: 18),
  //                 Container(
  //                   width: 72,
  //                   height: 72,
  //                   decoration: BoxDecoration(
  //                     color: _pdvTheme.iconColor.withValues(alpha: 0.10),
  //                     borderRadius: BorderRadius.circular(22),
  //                     border: Border.all(
  //                       color: _pdvTheme.iconColor.withValues(alpha: 0.20),
  //                     ),
  //                   ),
  //                   child: Icon(icon, size: 34, color: _pdvTheme.iconColor),
  //                 ),
  //                 const SizedBox(height: 22),
  //                 Text(
  //                   label,
  //                   style: TextStyle(
  //                     fontSize: 22,
  //                     fontWeight: FontWeight.w800,
  //                     color: _pdvTheme.iconColor,
  //                     height: 1.10,
  //                   ),
  //                 ),
  //                 const SizedBox(height: 12),
  //                 Expanded(
  //                   child: Text(
  //                     descricao,
  //                     maxLines: 4,
  //                     overflow: TextOverflow.ellipsis,
  //                     style: TextStyle(
  //                       fontSize: 14,
  //                       height: 1.45,
  //                       color: _pdvTheme.secondaryText,
  //                       fontWeight: FontWeight.w500,
  //                     ),
  //                   ),
  //                 ),
  //               ],
  //             ),
  //           ),
  //         ),
  //       ),
  //     ),
  //   );
  // }

  Widget _buildSeletorModoOperacao() {
    return Expanded(
      child: LayoutBuilder(
        builder: (BuildContext context, BoxConstraints constraints) {
          final bool compact = constraints.maxWidth < 1040;
          final EdgeInsets padding = EdgeInsets.fromLTRB(
            compact ? 12 : 24,
            compact ? 12 : 18,
            compact ? 12 : 24,
            compact ? 12 : 24,
          );

          return Padding(
            padding: EdgeInsets.only(top: padding.top, bottom: padding.bottom),
            child: SixWebPageInsets(
              horizontal: padding.left,
              child: WorkspaceHomeWeb(
                onMetric: _openMetric,
                compact: compact,
                resolver: _webNavigationResolver,
                onNovoAtendimentoTecnico: _abrirNovoAtendimentoTecnico,
              ),
            ),
          );
        },
      ),
    );
  }

  Widget _buildConteudoPrincipalWeb(double total) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final bool inicio = _moduloAtual == ModuloCentralPDV.seletor;
        final bool compact = constraints.maxWidth < 760;
        final EdgeInsets padding =
            inicio ? EdgeInsets.zero : EdgeInsets.all(compact ? 12 : 16);

        const pageScrollModules = {
          ModuloCentralPDV.cockpit,
          ModuloCentralPDV.fornecedoresList,
          ModuloCentralPDV.clientesList,
          ModuloCentralPDV.colaboradoresList,
          ModuloCentralPDV.operacoesCaixa,
          ModuloCentralPDV.atendimentoTecnico,
          ModuloCentralPDV.compras,
          ModuloCentralPDV.produtos,
          ModuloCentralPDV.servicos,
          ModuloCentralPDV.estoque,
          ModuloCentralPDV.desempenho,
          ModuloCentralPDV.configuracoes,
          ModuloCentralPDV.categorias,
        };
        if (pageScrollModules.contains(_moduloAtual)) {
          return Padding(
            padding: EdgeInsets.only(top: padding.top, bottom: padding.bottom),
            child: SixWebPageInsets(
              horizontal: padding.left,
              child: Column(children: [_buildConteudoCentral(total)]),
            ),
          );
        }

        return Padding(
          padding: padding,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(compact ? 16 : 22),
            child: Column(children: <Widget>[_buildConteudoCentral(total)]),
          ),
        );
      },
    );
  }

  Widget _buildModoExpandidoFrenteCaixaWeb(double total) {
    return ColoredBox(
      key: const Key('pdv-expanded-front-desk-overlay'),
      color: _pdvTheme.backgroundPage,
      child: SafeArea(
        child: LayoutBuilder(
          builder: (BuildContext context, BoxConstraints constraints) {
            final bool compact = constraints.maxWidth < 760;
            final EdgeInsets padding = EdgeInsets.all(compact ? 10 : 16);

            return Padding(
              padding: padding,
              child: ClipRRect(
                borderRadius: BorderRadius.circular(compact ? 16 : 22),
                child: Material(
                  color: _pdvTheme.backgroundPage,
                  child: SizedBox.expand(
                    child: Column(children: <Widget>[_buildAreaVenda(total)]),
                  ),
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  String labelAgendaFinanceira() => 'Agenda Financeira';

  @override
  Widget build(BuildContext context) {
    registrarAcessoVisivel(context, switch (webNavigationDestinationForModuloCentralPdv(_moduloAtual)) {
      WebNavigationDestination.operationsSales => PermissaoColaborador.resumo,
      WebNavigationDestination.operationsPurchases => PermissaoColaborador.comprasRead,
      WebNavigationDestination.peopleSuppliers => PermissaoColaborador.fornecedoresRead,
      WebNavigationDestination.cash => PermissaoColaborador.receber,
      WebNavigationDestination.reports => PermissaoColaborador.relatorios,
      WebNavigationDestination.operationsPointOfSale when _moduloAtual == ModuloCentralPDV.vendas => PermissaoColaborador.vendas,
      _ => null,
    });
    final ThemeData theme = Theme.of(context);
    _pdvTheme = WebPdvTheme.resolve(theme);
    final double total = _calcularTotal();
    final LocaleSettingsProvider regionalizacao =
        context.watch<LocaleSettingsProvider>();
    final bool modoExpandidoAtivo =
        _moduloAtual == ModuloCentralPDV.vendas &&
        _modoExpandidoFrenteCaixa &&
        _pdvPodeLancarVenda;
    final WebThemeTokens webTokens = WebThemeTokens.of(context);

    if (modoExpandidoAtivo) {
      return PopScope(
        canPop: kIsWeb && !_gravandoVendaPdv,
        child: Scaffold(
          backgroundColor: _pdvTheme.backgroundPage,
          body: _comProgressoVenda(_buildModoExpandidoFrenteCaixaWeb(total)),
        ),
      );
    }

    final ColaboradorAutorizacoesProvider autorizacoesProvider =
        context.watch<ColaboradorAutorizacoesProvider>();
    final List<WebNavigationItem> webNavigationItems =
        _webNavigationItemsPermitidos(autorizacoesProvider);

    if (WebNavigationPermissionAdapter.canApplySidebarFiltering(
      autorizacoesProvider,
    )) {
      _garantirModuloAtualPermitido(webNavigationItems);
    }

    final Widget webShell = AuthenticatedWebShell(
      initialDestination: _routeDestination,
      routeRevision: _webRouteRevision,
      syncBrowserLocation: _initialWebRouteApplied,
      navigationItems: webNavigationItems,
      resolver: _webNavigationResolver,
      activeDestination: webNavigationDestinationForModuloCentralPdv(
        _moduloAtual,
      ),
      appVersion: AppConfig.appVersion,
      currentCommerceName: _nomeEmpresaAtualParaHeader(),
      commerceSelector: buildWebCommerceSelector(
        context: context,
        id: autorizacoesProvider.empresaIdCarregada,
        administrator: autorizacoesProvider.ehAdministrador,
        memberships: _memberships,
        enabled: !_switchingCommerce && !_gravandoVendaPdv,
        onSelected: _switchCommerce,
      ),
      headerActions: _buildWebShellHeaderActions(),
      child: _buildConteudoPrincipalWeb(total),
    );

    return PopScope(
      canPop: kIsWeb && !_gravandoVendaPdv,
      child: Scaffold(
        backgroundColor: webTokens.workspaceBackground,
        body: _comProgressoVenda(
          Stack(
            children: <Widget>[
              Positioned.fill(child: webShell),
              if (_deveExibirVendaEmAndamentoFlutuante)
                _buildVendaEmAndamentoFlutuante(regionalizacao, total),
              if (_assistenteIAMinimizado) _buildAssistenteIAMinimizado(),
              if (_switchingCommerce) ...[
                const ModalBarrier(dismissible: false),
                const Center(child: CircularProgressIndicator()),
              ],
            ],
          ),
        ),
      ),
    );
  }

  bool get _gravandoVendaPdv =>
      _registrandoReceberDepois || _recebendoVendaNaoLiquidada;

  Widget _comProgressoVenda(Widget child) {
    final l10n = AppLocalizations.of(context);
    return SixWebSaleProcessing(
      processing: _gravandoVendaPdv,
      label: _registrandoReceberDepois
          ? (l10n?.pdvWebRegisteringAction ?? 'Registrando...')
          : (l10n?.pdvWebProcessingReceiveAction ?? 'Processando...'),
      child: child,
    );
  }

  void _limparVendaAposSucessoRecebimento() {
    _limparDadosTemporariosVenda(moduloDestino: ModuloCentralPDV.vendas);

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) {
        _focarCodigoBarras();
      }
    });
  }
}
