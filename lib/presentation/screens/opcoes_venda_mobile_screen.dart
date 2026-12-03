import 'package:sixpos/presentation/components/novo_acesso.dart';
import 'package:sixpos/providers/colaborador_autorizacoes_provider.dart';
import 'package:provider/provider.dart';
import 'package:flutter/material.dart';

import '../../data/models/usuario_model.dart';
import '../../data/models/operational_procedure_flow_models.dart';
import '../../data/models/operational_procedure_models.dart';
import '../../design_system/themes/six_mobile_color_scheme.dart';
import '../../design_system/themes/six_mobile_palette.dart';
import '../../domain/services/usuario/usuario_service.dart';
import '../../l10n/six_i18n.dart';
import '../components/mobile/six_imagem_canetinha.dart';
import '../components/mobile/six_mobile_page_shell.dart';
import '../components/mobile/six_mobile_reorderable_card.dart';
import '../components/mobile_motion.dart';
import '../components/six_cached_network_image.dart';
import '../components/six_visual_asset_shimmer.dart';
import '../controllers/vendas_mobile_assets_context_controller.dart';
import '../controllers/mobile_card_order_preference_controller.dart';
import '../coordinators/operational_procedure_flow_coordinator.dart';
import '../../data/models/vendas_mobile_assets_model.dart';
import 'consulta_vendas_mobile_screen.dart';
import 'pdv_mobile_screen.dart';
import 'vendas_nao_liquidadas_mobile_screen.dart';

typedef NovaVendaMobileNavigate =
    void Function(BuildContext context, Widget page);

class OpcoesVendaMobileScreen extends StatefulWidget {
  const OpcoesVendaMobileScreen({
    super.key,
    this.procedureCoordinator,
    this.onNavigate,
  });

  final OperationalProcedureFlowCoordinator? procedureCoordinator;
  final NovaVendaMobileNavigate? onNavigate;

  @override
  State<OpcoesVendaMobileScreen> createState() =>
      _OpcoesVendaMobileScreenState();
}

class _OpcoesVendaMobileScreenState extends State<OpcoesVendaMobileScreen> {
  static Color get _backgroundColor => SixMobilePalette.background;
  static Color get _primaryColor => SixMobilePalette.primary;
  static Color get _secondaryColor => SixMobilePalette.secondary;
  static Color get _accentColor => SixMobilePalette.accent;
  static const Color _receiveAccentColor = Color(0xFF16A34A);
  static const String _saleAssetContorno =
      'assets/images/atendimento mobile/acao-nova-venda.webp';
  static const String _saleAssetAcento =
      'assets/images/atendimento mobile/acao-nova-venda-acento.webp';
  static const String _receiveAssetContorno =
      'assets/images/atendimento mobile/acao-receber.webp';
  static const String _receiveAssetAcento =
      'assets/images/atendimento mobile/acao-receber-acento.webp';
  static const String _consultAssetContorno =
      'assets/images/vendas mobile/acao-consultar-vendas.webp';
  static const String _consultAssetAcento =
      'assets/images/vendas mobile/acao-consultar-vendas-acento.webp';
  static const double _operationCardHeight = 136;
  static const double _operationCompactCardHeight = 112;
  static const double _operationCardGap = 10;

  late final OperationalProcedureFlowCoordinator _procedureCoordinator;
  late final MobileCardOrderPreferenceController<VendasMobileCardPreferencia>
  _ordemCardsController;
  late final VendasMobileAssetsContextController _businessVisuals;
  bool _openingNewSale = false;

  @override
  void initState() {
    super.initState();
    _procedureCoordinator =
        widget.procedureCoordinator ?? OperationalProcedureFlowCoordinator();
    _ordemCardsController =
        MobileCardOrderPreferenceController<VendasMobileCardPreferencia>(
            ordemPadrao: VendasMobileCardPreferencia.values,
            selecionarOrdem:
                (preferencias) => preferencias.ordemCardsVendasMobile,
            persistirOrdem:
                (ordem) => UsuarioService().atualizarPreferenciasIndividuais(
                  ordemCardsVendasMobile: ordem
                      .map((item) => item.codigo)
                      .toList(growable: false),
                ),
            nomeDaTela: 'Vendas Mobile',
          )
          ..addListener(_aoAlterarOrdemDosCards)
          ..inicializar();
    _businessVisuals =
        VendasMobileAssetsContextController()
          ..addListener(_aoAlterarVisualDoNegocio)
          ..initialize();
  }

  @override
  void dispose() {
    _ordemCardsController
      ..removeListener(_aoAlterarOrdemDosCards)
      ..dispose();
    _businessVisuals
      ..removeListener(_aoAlterarVisualDoNegocio)
      ..dispose();
    super.dispose();
  }

  void _aoAlterarOrdemDosCards() {
    if (mounted) setState(() {});
  }

  void _aoAlterarVisualDoNegocio() {
    if (mounted) setState(() {});
  }

  String? _businessImageUrl(VendasMobileAssetSlot asset) =>
      _businessVisuals.assets?.asset(asset)?.imagemUrl;

  String _t(BuildContext context, String key, String fallback) =>
      context.t(key, fallback: fallback);

  List<_SaleActionData> _orderedActions(BuildContext context) {
    final Map<VendasMobileCardPreferencia, _SaleActionData> actions =
        <VendasMobileCardPreferencia, _SaleActionData>{
          VendasMobileCardPreferencia.novaVenda: _SaleActionData(
            preferencia: VendasMobileCardPreferencia.novaVenda,
            id: 'new-sale',
            title: _t(context, 'atendimento.mobile.newSaleTitle', 'Vendas'),
            subtitle: _t(
              context,
              'atendimento.mobile.newSaleSubtitle',
              'Vender produtos',
            ),
            assetContorno: _saleAssetContorno,
            assetAcento: _saleAssetAcento,
            backgroundImageUrl: _businessImageUrl(VendasMobileAssetSlot.vendas),
            accentColor: _accentColor,
            loading: _openingNewSale,
            onTap: _startNewSale,
          ),
          VendasMobileCardPreferencia.vendasAReceber: _SaleActionData(
            preferencia: VendasMobileCardPreferencia.vendasAReceber,
            id: 'receive',
            title: _t(
              context,
              'atendimento.mobile.salesToReceiveTitle',
              'Vendas a receber',
            ),
            subtitle: _t(
              context,
              'atendimento.mobile.salesToReceiveSubtitle',
              'Vendas não liquidadas',
            ),
            assetContorno: _receiveAssetContorno,
            assetAcento: _receiveAssetAcento,
            backgroundImageUrl: _businessImageUrl(
              VendasMobileAssetSlot.vendasAReceber,
            ),
            accentColor: _receiveAccentColor,
            onTap: () => _go(VendasNaoLiquidadasMobileScreen()),
          ),
          VendasMobileCardPreferencia.consultarVendas: _SaleActionData(
            preferencia: VendasMobileCardPreferencia.consultarVendas,
            id: 'history',
            title: _t(
              context,
              'atendimento.mobile.consultSalesTitle',
              'Consultar vendas',
            ),
            subtitle: _t(
              context,
              'atendimento.mobile.consultSalesSubtitle',
              'Consultar histórico de vendas',
            ),
            assetContorno: _consultAssetContorno,
            assetAcento: _consultAssetAcento,
            backgroundImageUrl: _businessImageUrl(
              VendasMobileAssetSlot.consultarVendas,
            ),
            accentColor: _accentColor,
            compact: true,
            onTap: () => _go(ConsultaVendasMobileScreen()),
          ),
        };

    final permissoes = context.watch<ColaboradorAutorizacoesProvider?>();
    return _ordemCardsController.ordem
        .where((item) => switch (item) {
          VendasMobileCardPreferencia.novaVenda => permissoes?.podeRegistrarVendaPdv == true,
          VendasMobileCardPreferencia.vendasAReceber => permissoes?.podeReceberVendaPdv == true,
          VendasMobileCardPreferencia.consultarVendas => permissoes?.podeConsultarVendas == true,
        })
        .map((preferencia) => actions[preferencia]!)
        .toList(growable: false);
  }

  @override
  Widget build(BuildContext context) {
    return SixMobilePageShell(
      title: _t(context, 'atendimento.mobile.salesMenuTitle', 'Vendas'),
      backgroundColor: _backgroundColor,
      primaryColor: _primaryColor,
      secondaryColor: _secondaryColor,
      accentColor: _accentColor,
      toolbarHeight: 48,
      initialContentSpacing: 8,
      scrollEffectOffset: 28,
      scrolledSurfaceOpacity: 0.70,
      leading: IconButton(
        tooltip: _t(context, 'common.back', 'Voltar'),
        icon: Icon(Icons.arrow_back_rounded),
        onPressed: () => Navigator.of(context).maybePop(),
      ),
      bodyBuilder: (
        BuildContext context,
        ScrollController scrollController,
        double topInset,
      ) {
        return SafeArea(
          top: false,
          child: LayoutBuilder(
            builder: (BuildContext context, BoxConstraints constraints) {
              const double horizontalPadding = 16;
              const double topPadding = 8;
              const double bottomPadding = 24;
              final double cardHeight =
                  constraints.maxWidth < 340
                      ? _operationCardHeight - 8
                      : _operationCardHeight;
              final double compactCardHeight =
                  constraints.maxWidth < 340
                      ? _operationCompactCardHeight - 6
                      : _operationCompactCardHeight;
              final double cardWidth =
                  constraints.maxWidth - (horizontalPadding * 2);
              final List<_SaleActionData> actions = _orderedActions(context);

              return ListView(
                controller: scrollController,
                physics: AlwaysScrollableScrollPhysics(),
                padding: EdgeInsets.fromLTRB(
                  horizontalPadding,
                  topInset + topPadding,
                  horizontalPadding,
                  bottomPadding,
                ),
                children: <Widget>[
                  for (int index = 0; index < actions.length; index++) ...[
                    if (index > 0) SizedBox(height: _operationCardGap),
                    SixStaggeredEntry(
                      key: ValueKey<String>(
                        'nova-venda-reorder-${actions[index].id}',
                      ),
                      delay: Duration(milliseconds: 40 + (index * 50)),
                      child:
                          SixMobileReorderableCard<VendasMobileCardPreferencia>(
                            value: actions[index].preferencia,
                            onReorder: _ordemCardsController.reordenar,
                            feedbackWidth: cardWidth,
                            feedbackHeight:
                                actions[index].compact
                                    ? compactCardHeight
                                    : cardHeight,
                            handleColor: actions[index].accentColor,
                            cardBuilder:
                                () => _OperationActionCard(
                                  key: ValueKey<String>(
                                    'nova-venda-action-${actions[index].id}',
                                  ),
                                  height:
                                      actions[index].compact
                                          ? compactCardHeight
                                          : cardHeight,
                                  compact: actions[index].compact,
                                  permissao: switch (actions[index].preferencia) {
                                    VendasMobileCardPreferencia.novaVenda => PermissaoColaborador.vendas,
                                    VendasMobileCardPreferencia.vendasAReceber => PermissaoColaborador.receber,
                                    VendasMobileCardPreferencia.consultarVendas => PermissaoColaborador.resumo,
                                  },
                                  title: actions[index].title,
                                  subtitle: actions[index].subtitle,
                                  accentColor: actions[index].accentColor,
                                  backgroundImageUrl:
                                      actions[index].backgroundImageUrl,
                                  illustration: _OperationCanetinhaIllustration(
                                    assetContorno: actions[index].assetContorno,
                                    assetAcento: actions[index].assetAcento,
                                    accentColor: actions[index].accentColor,
                                  ),
                                  imageLoading: _businessVisuals.loading,
                                  loading: actions[index].loading,
                                  onTap: actions[index].onTap,
                                ),
                          ),
                    ),
                  ],
                ],
              );
            },
          ),
        );
      },
    );
  }

  Future<void> _startNewSale() async {
    if (_openingNewSale) return;
    setState(() => _openingNewSale = true);
    try {
      final ProcedureFlowResult result = await _procedureCoordinator.execute(
        context: context,
        operationPoint: ProcedureOperationPoint.saleStartBefore,
      );
      if (!mounted) return;
      if (result.shouldContinue) {
        _go(PdvMobileScreen(procedureCoordinator: _procedureCoordinator));
      }
    } finally {
      if (mounted) setState(() => _openingNewSale = false);
    }
  }

  void _go(Widget page) {
    final NovaVendaMobileNavigate? navigate = widget.onNavigate;
    if (navigate != null) {
      navigate(context, page);
      return;
    }

    Navigator.push(context, MaterialPageRoute(builder: (_) => page));
  }
}

class _OperationActionCard extends StatelessWidget {
  final PermissaoColaborador permissao;
  const _OperationActionCard({
    required this.permissao,
    super.key,
    required this.title,
    required this.subtitle,
    required this.accentColor,
    required this.illustration,
    required this.onTap,
    this.backgroundImageUrl,
    this.loading = false,
    this.imageLoading = false,
    this.height,
    this.compact = false,
  });

  final String title;
  final String subtitle;
  final Color accentColor;
  final Widget illustration;
  final VoidCallback? onTap;
  final String? backgroundImageUrl;
  final bool loading;
  final bool imageLoading;
  final double? height;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final bool available = !loading && onTap != null;
    final VoidCallback? effectiveTap = available ? onTap : null;
    final bool contextual =
        imageLoading || (backgroundImageUrl?.isNotEmpty ?? false);
    final Color titleColor =
        contextual ? SixMobilePalette.onPrimary : accentColor;
    final Color subtitleColor =
        contextual
            ? SixMobilePalette.onPrimary.withAlpha(214)
            : SixMobilePalette.mutedText;
    final Color borderColor = accentColor.withAlpha(58);
    final Color surfaceColor = SixMobilePalette.surface;

    return Semantics(
      container: true,
      button: true,
      enabled: available,
      label: '$title. $subtitle',
      child: Container(
        height: height,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20),
          boxShadow: <BoxShadow>[
            BoxShadow(
              color: SixMobilePalette.navigationShadow,
              blurRadius: 16,
              offset: Offset(0, 8),
            ),
          ],
        ),
        child: Material(
          color: surfaceColor,
          borderRadius: BorderRadius.circular(20),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: effectiveTap,
            child: AnimatedContainer(
              duration: Duration(milliseconds: 180),
              curve: Curves.easeOutCubic,
              constraints: BoxConstraints(
                minHeight:
                    height ??
                    (compact
                        ? _OpcoesVendaMobileScreenState
                            ._operationCompactCardHeight
                        : _OpcoesVendaMobileScreenState._operationCardHeight),
              ),
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: borderColor),
              ),
              child: Stack(
                fit: StackFit.expand,
                children: <Widget>[
                  if (contextual) ...<Widget>[
                    if (imageLoading)
                      const SixVisualAssetShimmer()
                    else
                      SixCachedNetworkImage(
                        key: ValueKey(backgroundImageUrl),
                        imageUrl: backgroundImageUrl!,
                        placeholder: const SixVisualAssetShimmer(),
                        fit: BoxFit.cover,
                        alignment: Alignment.center,
                        filterQuality: FilterQuality.high,
                        errorBuilder: (
                          BuildContext context,
                          Object error,
                          StackTrace? stackTrace,
                        ) {
                          debugPrint(
                            '[VendasMobile] Falha ao carregar imagem contextual '
                            'url=$backgroundImageUrl error=$error',
                          );
                          return const SizedBox.shrink();
                        },
                        loadingBuilder:
                            (
                              BuildContext context,
                              Widget child,
                              ImageChunkEvent? loadingProgress,
                            ) =>
                                loadingProgress == null
                                    ? child
                                    : const SizedBox.shrink(),
                      ),
                    DecoratedBox(
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.centerLeft,
                          end: Alignment.centerRight,
                          stops: const <double>[0, 0.48, 0.78, 1],
                          colors: <Color>[
                            const Color(0xF20A1320),
                            const Color(0xD90A1320),
                            const Color(0x660A1320),
                            const Color(0x260A1320),
                          ],
                        ),
                      ),
                    ),
                  ],
                  Positioned(
                    left: 0,
                    top: 0,
                    bottom: 0,
                    child: Container(
                      width: 5,
                      decoration: BoxDecoration(
                        color: accentColor,
                        borderRadius: BorderRadius.horizontal(
                          left: Radius.circular(20),
                        ),
                      ),
                    ),
                  ),
                  LayoutBuilder(
                    builder: (
                      BuildContext context,
                      BoxConstraints constraints,
                    ) {
                      final bool tight = constraints.maxWidth < 330;
                      final double illustrationSize = (constraints.maxWidth *
                              (tight ? 0.25 : 0.28))
                          .clamp(compact ? 68.0 : 76.0, compact ? 84.0 : 98.0);

                      return Padding(
                        padding: EdgeInsets.fromLTRB(
                          tight ? 18 : 21,
                          compact ? 13 : 16,
                          tight ? 12 : 14,
                          compact ? 13 : 16,
                        ),
                        child: Row(
                          children: <Widget>[
                            Expanded(
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: <Widget>[
                                  NovoAcesso(permissao, child: Text(
                                    title,
                                    maxLines: compact ? 1 : 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: titleColor,
                                      fontSize:
                                          compact
                                              ? (tight ? 15.5 : 16.5)
                                              : (tight ? 17 : 18.5),
                                      height: 1.08,
                                      fontWeight: FontWeight.w900,
                                      shadows:
                                          contextual
                                              ? const <Shadow>[
                                                Shadow(
                                                  color: Color(0xB3000000),
                                                  blurRadius: 8,
                                                ),
                                              ]
                                              : const <Shadow>[],
                                    ),
                                  )),
                                  SizedBox(height: compact ? 5 : 6),
                                  Text(
                                    subtitle,
                                    maxLines: compact ? 1 : 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                      color: subtitleColor,
                                      fontSize:
                                          compact
                                              ? (tight ? 10.8 : 11.4)
                                              : (tight ? 11.4 : 12.2),
                                      height: 1.18,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            if (!contextual) ...<Widget>[
                              SizedBox(width: tight ? 8 : 10),
                              SizedBox.square(
                                dimension: illustrationSize,
                                child: _OperationIllustrationPane(
                                  accentColor: accentColor,
                                  enabled: available,
                                  child: illustration,
                                ),
                              ),
                            ],
                            SizedBox(width: tight ? 8 : 10),
                            _OperationActionTrailing(
                              accentColor: accentColor,
                              loading: loading,
                              enabled: available,
                            ),
                          ],
                        ),
                      );
                    },
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _OperationIllustrationPane extends StatelessWidget {
  const _OperationIllustrationPane({
    required this.accentColor,
    required this.enabled,
    required this.child,
  });

  final Color accentColor;
  final bool enabled;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: Opacity(
        opacity: enabled ? 1 : 0.50,
        child: Align(
          alignment: Alignment.centerRight,
          child: AspectRatio(
            aspectRatio: 1,
            child: Container(
              decoration: BoxDecoration(
                color:
                    enabled
                        ? accentColor.withAlpha(13)
                        : SixMobilePalette.border.withAlpha(32),
                shape: BoxShape.circle,
              ),
              child: Padding(padding: EdgeInsets.all(4), child: child),
            ),
          ),
        ),
      ),
    );
  }
}

class _OperationCanetinhaIllustration extends StatelessWidget {
  const _OperationCanetinhaIllustration({
    required this.assetContorno,
    required this.assetAcento,
    required this.accentColor,
  });

  final String assetContorno;
  final String assetAcento;
  final Color accentColor;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(5),
      child: SixImagemCanetinha(
        assetContorno: assetContorno,
        assetAcento: assetAcento,
        largura: 82,
        altura: 82,
        fit: BoxFit.contain,
        corContorno: context.sixMobileColors.titleText,
        corAcento: accentColor,
        gradienteContorno: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[accentColor, context.sixMobileColors.titleText],
        ),
        reforcoContorno: 0.62,
        reforcoAcento: 0.76,
        opacidadeReforco: 0.44,
        opacidadeBrilho:
            Theme.of(context).brightness == Brightness.dark ? 0.44 : 0.16,
        desfoqueBrilho: 3.4,
      ),
    );
  }
}

class _OperationActionTrailing extends StatelessWidget {
  const _OperationActionTrailing({
    required this.accentColor,
    required this.loading,
    required this.enabled,
  });

  final Color accentColor;
  final bool loading;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final Color effectiveColor =
        enabled ? accentColor : SixMobilePalette.mutedText;

    return ExcludeSemantics(
      child: Container(
        width: 32,
        height: 32,
        decoration: BoxDecoration(
          color:
              enabled
                  ? accentColor.withAlpha(20)
                  : SixMobilePalette.border.withAlpha(42),
          shape: BoxShape.circle,
          border: Border.all(
            color:
                enabled ? accentColor.withAlpha(58) : SixMobilePalette.border,
          ),
        ),
        child:
            loading
                ? Padding(
                  padding: EdgeInsets.all(7),
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: effectiveColor,
                  ),
                )
                : Icon(
                  enabled
                      ? Icons.arrow_forward_rounded
                      : Icons.lock_outline_rounded,
                  color: effectiveColor,
                  size: 16,
                ),
      ),
    );
  }
}

class _SaleActionData {
  const _SaleActionData({
    required this.preferencia,
    required this.id,
    required this.title,
    required this.subtitle,
    required this.assetContorno,
    required this.assetAcento,
    this.backgroundImageUrl,
    required this.accentColor,
    required this.onTap,
    this.loading = false,
    this.compact = false,
  });

  final VendasMobileCardPreferencia preferencia;
  final String id;
  final String title;
  final String subtitle;
  final String assetContorno;
  final String assetAcento;
  final String? backgroundImageUrl;
  final Color accentColor;
  final VoidCallback onTap;
  final bool loading;
  final bool compact;
}
