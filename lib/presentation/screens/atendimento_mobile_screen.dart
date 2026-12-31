import '../components/onboarding_shortcuts.dart';
import '../../data/models/onboarding_feature_catalog.dart';
import 'package:sixpos/presentation/images/image_center.dart';
import 'package:sixpos/presentation/controllers/atendimento_mobile_assets_context_controller.dart';
import 'package:sixpos/presentation/components/central_autorizacoes.dart';
import '../components/mobile/six_mobile_action_card.dart';
import '../navigation/mobile_navigation_controller.dart';
import 'package:provider/provider.dart';
import 'package:sixpos/providers/colaborador_autorizacoes_provider.dart';
import 'dart:async';

import 'package:flutter/foundation.dart' show kIsWeb, visibleForTesting;
import 'package:flutter/material.dart';
import 'package:sixpos/core/services/notificacao_service.dart';
import 'package:sixpos/data/models/atendimento_mobile_assets_model.dart';
import 'package:sixpos/data/models/usuario_model.dart';
import 'package:sixpos/data/models/operational_procedure_flow_models.dart';
import 'package:sixpos/data/models/operational_procedure_models.dart';
import 'package:sixpos/design_system/themes/six_mobile_color_scheme.dart';
import 'package:sixpos/design_system/themes/six_mobile_palette.dart';
import 'package:sixpos/domain/services/usuario/usuario_service.dart';
import 'package:sixpos/l10n/six_i18n.dart';
import 'package:sixpos/presentation/components/mobile_motion.dart';
import 'package:sixpos/presentation/components/mobile/six_mobile_app_bar_profile_action.dart';
import 'package:sixpos/presentation/components/mobile/six_mobile_page_shell.dart';
import 'package:sixpos/presentation/components/mobile/six_mobile_reorderable_card.dart';
import 'package:sixpos/presentation/controllers/mobile_card_order_preference_controller.dart';
import 'package:sixpos/presentation/coordinators/operational_procedure_flow_coordinator.dart';
import 'package:sixpos/presentation/screens/devolucoes_produtos_mobile_screen.dart';
import 'package:sixpos/presentation/screens/notificacoes_mobile_screen.dart';
import 'consulta_vendas_mobile_screen.dart';
import 'pdv_mobile_screen.dart';
import 'package:sixpos/presentation/screens/operacoes_caixa_mobile_screen.dart';
import 'package:sixpos/presentation/screens/atendimentos_tecnicos_mobile_screen.dart';

import '../components/nav_bar_mobile.dart';

typedef AtendimentoMobileNavigate =
    void Function(BuildContext context, Widget page);

class AtendimentoMobileScreen extends StatefulWidget {
  const AtendimentoMobileScreen({
    super.key,
    @visibleForTesting this.procedureCoordinator,
    @visibleForTesting this.onNavigate,
    @visibleForTesting this.showBottomNavigationBar = true,
  });

  final OperationalProcedureFlowCoordinator? procedureCoordinator;
  final AtendimentoMobileNavigate? onNavigate;
  final bool showBottomNavigationBar;

  @override
  State<AtendimentoMobileScreen> createState() =>
      _AtendimentoMobileScreenState();
}

class _AtendimentoMobileScreenState extends State<AtendimentoMobileScreen> {
  static const String _saleAssetContorno =
      'assets/images/atendimento mobile/acao-nova-venda.webp';
  static const String _saleAssetAcento =
      'assets/images/atendimento mobile/acao-nova-venda-acento.webp';
  static const String _serviceAssetContorno =
      'assets/images/atendimento mobile/acao-novo-servico.webp';
  static const String _serviceAssetAcento =
      'assets/images/atendimento mobile/acao-novo-servico-acento.webp';
  static const String _cashAssetContorno =
      'assets/images/atendimento mobile/acao-operacoes-caixa.webp';
  static const String _cashAssetAcento =
      'assets/images/atendimento mobile/acao-operacoes-caixa-acento.webp';
  static const String _returnAssetContorno =
      'assets/images/atendimento mobile/acao-devolucoes.webp';
  static const String _returnAssetAcento =
      'assets/images/atendimento mobile/acao-devolucoes-acento.webp';

  late final OperationalProcedureFlowCoordinator _procedureCoordinator;
  late final MobileCardOrderPreferenceController<
    AtendimentoMobileCardPreferencia
  >
  _ordemCardsController;
  final NotificacaoService _notificacoes = NotificacaoService();
  final _visuals = AtendimentoMobileAssetsContextController();

  SixMobileColorScheme get _colors => context.sixMobileColors;
  Color get _bg => _colors.background;
  Color get _primary => _colors.primary;
  Color get _secondary => _colors.secondary;
  Color get _accent => _colors.accent;

  @override
  void initState() {
    super.initState();
    _procedureCoordinator =
        widget.procedureCoordinator ?? OperationalProcedureFlowCoordinator();
    _ordemCardsController =
        MobileCardOrderPreferenceController<AtendimentoMobileCardPreferencia>(
            ordemPadrao: AtendimentoMobileCardPreferenciaApi.ordemVisivel(
              AtendimentoMobileCardPreferencia.values,
            ),
            selecionarOrdem:
                (preferencias) =>
                    AtendimentoMobileCardPreferenciaApi.ordemVisivel(
                      preferencias.ordemCardsAtendimentoMobile,
                    ),
            persistirOrdem:
                (ordem) => UsuarioService().atualizarPreferenciasIndividuais(
                  ordemCardsAtendimentoMobile:
                      AtendimentoMobileCardPreferenciaApi.codigosParaApi(ordem),
                ),
            nomeDaTela: 'Atendimento Mobile',
          )
          ..addListener(_aoAlterarOrdemDosCards)
          ..inicializar();
    _notificacoes.addListener(_onNotificacoesChanged);
    _visuals
      ..addListener(_onVisualsChanged)
      ..initialize();
  }

  void _onVisualsChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _notificacoes.removeListener(_onNotificacoesChanged);
    _visuals
      ..removeListener(_onVisualsChanged)
      ..dispose();
    _ordemCardsController
      ..removeListener(_aoAlterarOrdemDosCards)
      ..dispose();
    super.dispose();
  }

  void _aoAlterarOrdemDosCards() {
    if (mounted) setState(() {});
  }

  AtendimentoMobileAssetModel? _businessAsset(AtendimentoMobileAssetSlot slot) {
    if (kIsWeb) return null;
    final current =
        context.read<ColaboradorAutorizacoesProvider?>()?.empresaIdCarregada;
    if (current != null && current != _visuals.companyId) return null;
    return _visuals.assets?.asset(slot);
  }

  String? _businessImageUrl(AtendimentoMobileAssetSlot slot) =>
      _businessAsset(slot)?.imagemUrl;

  bool _businessImageFullCard(AtendimentoMobileAssetSlot slot) =>
      _businessAsset(slot)?.modoExibicao ==
      AtendimentoMobileAssetDisplayMode.fullCard;

  String _txt(String key, String fallback) =>
      context.t(key, fallback: fallback);

  void _onNotificacoesChanged() {
    if (!mounted) return;
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return SixMobilePageShell(
      menuTabIndex: MobileNavigationController.serviceIndex,
      title: _txt('atendimento.mobile.title', 'Atendimento'),
      enableAnimatedBackground: false,
      backgroundColor: _bg,
      primaryColor: _primary,
      secondaryColor: _secondary,
      accentColor: _accent,
      automaticallyImplyLeading: false,
      leading: SixMobileAppBarProfileAction(),
      actions: <Widget>[
        const ImageSettings(compact: true, area: 'ATENDIMENTO'),
        IconButton(
          tooltip: _txt(
            'gestao.settings.item.notifications.title',
            'Notificações',
          ),
          icon: _notificationIcon(),
          onPressed: () => _go(NotificacoesMobileScreen()),
        ),
      ],
      bodyBuilder: _buildContent,
      bottomNavigationBar:
          kIsWeb || !widget.showBottomNavigationBar
              ? null
              : const NavBarMobile(
                initialIndex: MobileNavigationController.serviceIndex,
              ),
    );
  }

  Widget _buildContent(
    BuildContext context,
    ScrollController scrollController,
    double topInset,
  ) {
    final permitted = _orderedActions();
    final empresa =
        context.watch<ColaboradorAutorizacoesProvider>().empresaIdCarregada;
    return OnboardingModuleVisibility(
      empresa: empresa,
      builder: (context, hidden, showAll, toggle) {
        final actions =
            permitted
                .where(
                  (a) =>
                      showAll ||
                      !hidden.contains(
                        OnboardingFeatureCatalog.mobileActions[a.id],
                      ),
                )
                .toList();
        final hasHidden = permitted.any(
          (a) => hidden.contains(OnboardingFeatureCatalog.mobileActions[a.id]),
        );
        return SafeArea(
          top: false,
          child: ListView(
            controller: scrollController,
            physics: const AlwaysScrollableScrollPhysics(),
            padding: EdgeInsets.fromLTRB(16, topInset + 8, 16, 24),
            children: <Widget>[
              if (hasHidden)
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton.icon(
                    onPressed: toggle,
                    icon: Icon(
                      showAll
                          ? Icons.visibility_off_outlined
                          : Icons.visibility_outlined,
                    ),
                    label: Text(moduleToggleLabel(context, showAll)),
                  ),
                ),
              LayoutBuilder(
                builder: (context, constraints) {
                  final width = (constraints.maxWidth - 12) / 2;
                  final scale = MediaQuery.textScalerOf(context).scale(1);
                  final extraScale = (scale - 1).clamp(0.0, 2.0).toDouble();
                  final gridHeight = width * 1.12 + extraScale * 48;
                  final horizontalHeight = 116 + extraScale * 64;

                  return Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    children: List<Widget>.generate(actions.length, (index) {
                      final action = actions[index];
                      // Only an unpaired card may span the row.
                      final horizontal =
                          actions.length.isOdd &&
                          index == actions.length - 1 &&
                          action.preferencia !=
                              AtendimentoMobileCardPreferencia.autorizacoes &&
                          action.preferencia !=
                              AtendimentoMobileCardPreferencia
                                  .consultarVendas &&
                          action.preferencia !=
                              AtendimentoMobileCardPreferencia.compras;
                      final cardWidth =
                          horizontal ? constraints.maxWidth : width;
                      final cardHeight =
                          horizontal ? horizontalHeight : gridHeight;

                      return SizedBox(
                        key: ValueKey(action.preferencia),
                        width: cardWidth,
                        height: cardHeight,
                        child: SixStaggeredEntry(
                          delay: Duration(milliseconds: 50 + index * 35),
                          child: SixMobileReorderableCard<
                            AtendimentoMobileCardPreferencia
                          >(
                            value: action.preferencia,
                            onReorder: _ordemCardsController.reordenar,
                            feedbackWidth: cardWidth,
                            feedbackHeight: cardHeight,
                            handleColor: _colors.mutedText,
                            showHandle: false,
                            cardBuilder: () {
                              final autorizacoes =
                                  action.preferencia ==
                                  AtendimentoMobileCardPreferencia.autorizacoes;
                              final card = SixMobileActionCard(
                                fallbackIcon:
                                    autorizacoes
                                        ? Icons.fact_check_outlined
                                        : null,
                                id: 'atendimento-action-${action.id}',
                                title: action.title,
                                url: action.contextualImageUrl,
                                onTap:
                                    action.enabled && action.onTap != null
                                        ? () {
                                          final code =
                                              OnboardingFeatureCatalog
                                                  .mobileActions[action.id];
                                          if (code != null)
                                            OnboardingShortcuts.registrar(
                                              empresa,
                                              code,
                                            );
                                          action.onTap!();
                                        }
                                        : null,
                                assetContorno: action.assetContorno,
                                assetAcento: action.assetAcento,
                                fullCard: action.contextualImageFullCard,
                                horizontal: horizontal,
                                subtitle:
                                    !action.enabled &&
                                            action.preferencia ==
                                                AtendimentoMobileCardPreferencia
                                                    .consultarVendas
                                        ? context.t(
                                          'atendimento.mobile.salesAccessRequired',
                                        )
                                        : horizontal && action.id == 'cash'
                                        ? _txt(
                                          'atendimento.mobile.cashSummary',
                                          'Abertura, movimentações e fechamento',
                                        )
                                        : null,
                              );
                              return autorizacoes
                                  ? BotaoAutorizacoes(child: card)
                                  : card;
                            },
                          ),
                        ),
                      );
                    }),
                  );
                },
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _notificationIcon() {
    final int naoLidas = _notificacoes.naoLidas;
    return Stack(
      clipBehavior: Clip.none,
      children: <Widget>[
        Icon(
          naoLidas > 0
              ? Icons.notifications_active_rounded
              : Icons.notifications_none_rounded,
        ),
        if (naoLidas > 0)
          Positioned(
            right: -6,
            top: -6,
            child: SixPulsingBadge(
              child: Container(
                padding: EdgeInsets.symmetric(horizontal: 5, vertical: 2),
                decoration: BoxDecoration(
                  color: SixMobilePalette.notificationBadge,
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: SixMobilePalette.onPrimary,
                    width: 1.5,
                  ),
                ),
                child: Text(
                  naoLidas > 9 ? '+9' : naoLidas.toString(),
                  style: TextStyle(
                    color: SixMobilePalette.onPrimary,
                    fontSize: 9,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ),
          ),
      ],
    );
  }

  List<_PrimaryActionData> _orderedActions() {
    final permissoes = context.watch<ColaboradorAutorizacoesProvider>();
    final Map<AtendimentoMobileCardPreferencia, _PrimaryActionData>
    actions = <AtendimentoMobileCardPreferencia, _PrimaryActionData>{
      AtendimentoMobileCardPreferencia.novaVenda: _PrimaryActionData(
        preferencia: AtendimentoMobileCardPreferencia.novaVenda,
        id: 'new-sale',
        title: context.t('web.navigation.operations.pos'),
        assetContorno: _saleAssetContorno,
        assetAcento: _saleAssetAcento,
        contextualImageUrl: _businessImageUrl(
          AtendimentoMobileAssetSlot.vendas,
        ),
        contextualImageFullCard: _businessImageFullCard(
          AtendimentoMobileAssetSlot.vendas,
        ),
        onTap:
            () => _go(
              PdvMobileScreen(procedureCoordinator: _procedureCoordinator),
            ),
        enabled: true,
      ),
      AtendimentoMobileCardPreferencia.novoServico: _PrimaryActionData(
        preferencia: AtendimentoMobileCardPreferencia.novoServico,
        id: 'new-service',
        title: context.t('web.navigation.operations.technicalService'),
        assetContorno: _serviceAssetContorno,
        assetAcento: _serviceAssetAcento,
        contextualImageUrl: _businessImageUrl(
          AtendimentoMobileAssetSlot.servicos,
        ),
        contextualImageFullCard: _businessImageFullCard(
          AtendimentoMobileAssetSlot.servicos,
        ),
        onTap: _openTechnicalServices,
        enabled: true,
      ),
      AtendimentoMobileCardPreferencia.consultarVendas: _PrimaryActionData(
        preferencia: AtendimentoMobileCardPreferencia.consultarVendas,
        id: 'consult-sales',
        title: context.t('web.navigation.operations.sales'),
        contextualImageUrl: _businessImageUrl(
          AtendimentoMobileAssetSlot.consultarVendas,
        ),
        contextualImageFullCard: _businessImageFullCard(
          AtendimentoMobileAssetSlot.consultarVendas,
        ),
        enabled: permissoes.podeConsultarVendas,
        onTap: () => _go(ConsultaVendasMobileScreen()),
      ),
      AtendimentoMobileCardPreferencia.operacoesCaixa: _PrimaryActionData(
        preferencia: AtendimentoMobileCardPreferencia.operacoesCaixa,
        id: 'cash',
        title: context.t('web.navigation.operations.cash'),
        assetContorno: _cashAssetContorno,
        assetAcento: _cashAssetAcento,
        contextualImageUrl: _businessImageUrl(
          AtendimentoMobileAssetSlot.operacoesCaixa,
        ),
        contextualImageFullCard: _businessImageFullCard(
          AtendimentoMobileAssetSlot.operacoesCaixa,
        ),
        onTap: _openCashOperations,
        enabled: true,
      ),
      AtendimentoMobileCardPreferencia.compras: _PrimaryActionData(
        preferencia: AtendimentoMobileCardPreferencia.compras,
        id: 'purchases',
        title: context.t('web.navigation.operations.purchases'),
        contextualImageUrl: _businessImageUrl(
          AtendimentoMobileAssetSlot.compras,
        ),
        contextualImageFullCard: _businessImageFullCard(
          AtendimentoMobileAssetSlot.compras,
        ),
        onTap: null,
      ),
      AtendimentoMobileCardPreferencia.devolucao: _PrimaryActionData(
        preferencia: AtendimentoMobileCardPreferencia.devolucao,
        id: 'return',
        title: context.t('web.navigation.operations.returns'),
        assetContorno: _returnAssetContorno,
        assetAcento: _returnAssetAcento,
        contextualImageUrl: _businessImageUrl(
          AtendimentoMobileAssetSlot.devolucao,
        ),
        contextualImageFullCard: _businessImageFullCard(
          AtendimentoMobileAssetSlot.devolucao,
        ),
        onTap: () => _go(DevolucoesProdutosMobileScreen()),
        enabled: true,
      ),
      AtendimentoMobileCardPreferencia.autorizacoes: _PrimaryActionData(
        preferencia: AtendimentoMobileCardPreferencia.autorizacoes,
        id: 'approvals',
        title: context.t('six.requests'),
        contextualImageUrl: _businessImageUrl(
          AtendimentoMobileAssetSlot.autorizacoes,
        ),
        // Cobrir o cartão também para imagens publicadas no formato antigo.
        contextualImageFullCard: true,
        onTap: () => _go(const NotificacoesMobileScreen(abrirMensagens: false)),
      ),
    };

    return _ordemCardsController.ordem
        .where((item) {
          if (item == AtendimentoMobileCardPreferencia.novoServico) {
            return permissoes.podeAcompanharAssistenciaTecnica;
          }
          if (item == AtendimentoMobileCardPreferencia.operacoesCaixa)
            return permissoes.podeReceberVendaPdv ||
                permissoes.podeEstornarRecebimentos;
          if (item == AtendimentoMobileCardPreferencia.novaVenda) {
            return permissoes.podeAcessarFrenteCaixa;
          }
          return true;
        })
        .map((preferencia) => actions[preferencia]!)
        .toList(growable: false);
  }

  void _openTechnicalServices() {
    _go(
      AtendimentosTecnicosMobileScreen(
        procedureCoordinator: _procedureCoordinator,
      ),
    );
  }

  Future<void> _openCashOperations() async {
    final ProcedureFlowResult result = await _procedureCoordinator.execute(
      context: context,
      operationPoint: ProcedureOperationPoint.cashRegisterStartBefore,
    );
    if (!mounted || !result.shouldContinue) return;
    _go(OperacoesCaixaMobileScreen());
  }

  void _go(Widget page) {
    final AtendimentoMobileNavigate? navigate = widget.onNavigate;
    if (navigate != null) {
      navigate(context, page);
      return;
    }

    Navigator.push(context, MaterialPageRoute(builder: (_) => page));
  }
}

class _PrimaryActionData {
  const _PrimaryActionData({
    required this.preferencia,
    required this.id,
    required this.title,
    this.assetContorno,
    this.assetAcento,
    this.contextualImageUrl,
    this.contextualImageFullCard = false,
    required this.onTap,
    this.enabled = true,
  });

  final AtendimentoMobileCardPreferencia preferencia;
  final String id;
  final String title;
  final String? assetContorno;
  final String? assetAcento;
  final String? contextualImageUrl;
  final bool contextualImageFullCard;
  final VoidCallback? onTap;
  final bool enabled;
}
