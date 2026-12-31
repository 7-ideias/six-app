import '../components/onboarding_shortcuts.dart';
import 'package:sixpos/presentation/images/image_center.dart';
import '../components/regras_frente_caixa.dart';
import 'package:sixpos/presentation/components/operator_lock_settings.dart';
import 'regras_assistencia_mobile.dart';
import '../components/mobile/six_mobile_action_card.dart';
import '../controllers/mobile_card_order_preference_controller.dart';
import 'package:sixpos/presentation/components/novo_acesso.dart';
import '../../l10n/super_panel_texts.dart';
import 'super_panel_mobile_screen.dart';
import 'financeiro_resumo_mobile_screen.dart';
import 'dart:async';

import 'package:flutter/foundation.dart'
    show debugPrint, kIsWeb, listEquals, visibleForTesting;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:sixpos/core/services/notificacao_service.dart';
import 'package:sixpos/core/services/websocket_service.dart';
import 'package:sixpos/data/models/usuario_model.dart';
import 'package:sixpos/design_system/themes/six_mobile_color_scheme.dart';
import 'package:sixpos/design_system/themes/six_mobile_palette.dart';
import 'package:sixpos/domain/services/usuario/usuario_service.dart';
import 'package:sixpos/l10n/perfil_negocio_texts.dart';
import 'package:sixpos/l10n/six_i18n.dart';
import 'package:sixpos/presentation/components/mobile/management/management_admin_header.dart';
import 'package:sixpos/presentation/components/mobile/management/management_settings_group.dart';
import 'package:sixpos/presentation/components/mobile/management/management_settings_item_data.dart';
import 'package:sixpos/presentation/components/mobile_motion.dart';
import 'package:sixpos/presentation/components/six_cached_network_image.dart';
import 'package:sixpos/presentation/components/six_visual_asset_shimmer.dart';
import 'package:sixpos/presentation/controllers/gestao_mobile_assets_context_controller.dart';
import 'package:sixpos/presentation/components/mobile/six_imagem_canetinha.dart';
import 'package:sixpos/presentation/components/mobile/six_mobile_app_bar_profile_action.dart';
import 'package:sixpos/presentation/components/mobile/six_mobile_page_shell.dart';
import 'package:sixpos/presentation/components/mobile/six_mobile_reorderable_card.dart';
import 'package:sixpos/data/models/gestao_mobile_assets_model.dart';
import 'package:sixpos/presentation/screens/catalog_health_mobile_screen.dart';
import 'package:sixpos/presentation/screens/catalogo_virtual_mobile_screen.dart';
import 'package:sixpos/presentation/screens/clientes_usuario_mobile_screen.dart';
import 'package:sixpos/presentation/screens/fornecedores_mobile_screen.dart';
import 'package:sixpos/presentation/screens/colaboradores_usuario_mobile_screen.dart';
import 'package:sixpos/presentation/screens/desempenho_colaborador_mobile_screen.dart';
import 'package:sixpos/presentation/screens/estoque_mobile_screen.dart';
import 'package:sixpos/presentation/screens/notificacoes_mobile_screen.dart';
import 'package:sixpos/presentation/screens/operational_procedures_mobile_screen.dart';
import 'package:sixpos/presentation/screens/perfil_negocio_mobile_screen.dart';
import 'package:sixpos/presentation/screens/regionalizacao_mobile_screen.dart';
import 'package:sixpos/presentation/screens/usuarios_sixo_mobile_screen.dart';
import 'package:sixpos/providers/colaborador_autorizacoes_provider.dart';
import 'package:sixpos/providers/empresa_provider.dart';
import 'package:sixpos/providers/management_overview_provider.dart';
import 'package:sixpos/providers/usuario_provider.dart';

import '../components/nav_bar_mobile.dart';
import 'empresa_configuracao_mobile.dart';

part 'gestao_area_cards.dart';

typedef ManagementMobileNavigate =
    void Function(BuildContext context, Widget page);

enum GestaoMobileArea { catalogo, pessoas, financeiro, configuracoes }

class GestaoMobileScreen extends StatefulWidget {
  const GestaoMobileScreen({
    super.key,
    this.overviewProvider,
    this.onNavigate,
    this.area,
    this.tabIndex,
    @visibleForTesting this.showBottomNavigationBar = true,
    @visibleForTesting this.assetsContextController,
  });

  final ManagementOverviewProvider? overviewProvider;
  final ManagementMobileNavigate? onNavigate;
  final GestaoMobileArea? area;
  final int? tabIndex;
  final bool showBottomNavigationBar;
  final GestaoMobileAssetsContextController? assetsContextController;

  @override
  State<GestaoMobileScreen> createState() => _GestaoMobileScreenState();
}

class _GestaoMobileScreenState extends State<GestaoMobileScreen> {
  static const double _horizontalPadding = 16;
  static const double _sectionContentBottomPadding = 24;
  static const String _catalogAssetContorno =
      'assets/images/gestao mobile/acao-catalogo.webp';
  static const String _catalogAssetAcento =
      'assets/images/gestao mobile/acao-catalogo-acento.webp';
  static const String _peopleAssetContorno =
      'assets/images/gestao mobile/acao-pessoas.webp';
  static const String _peopleAssetAcento =
      'assets/images/gestao mobile/acao-pessoas-acento.webp';
  static const String _financeAssetContorno =
      'assets/images/gestao mobile/acao-financeiro.webp';
  static const String _financeAssetAcento =
      'assets/images/gestao mobile/acao-financeiro-acento.webp';
  static const String _settingsAssetContorno =
      'assets/images/gestao mobile/acao-configuracoes.webp';
  static const String _settingsAssetAcento =
      'assets/images/gestao mobile/acao-configuracoes-acento.webp';

  final NotificacaoService _notificacaoService = NotificacaoService();
  final UsuarioService _usuarioService = UsuarioService();
  final UsuarioProvider _usuarioProvider = UsuarioProvider();
  late final GestaoMobileAssetsContextController _businessVisuals;
  List<GestaoMobileCardPreferencia> _ordemCardsGestaoMobile =
      List<GestaoMobileCardPreferencia>.of(GestaoMobileCardPreferencia.values);
  bool _ordemAlteradaNestaSessao = false;

  @override
  void initState() {
    super.initState();
    final PreferenciasIndividuaisDoUsuarioModel? preferenciasAtuais =
        _usuarioProvider.usuario?.preferenciasIndividuaisDoUsuario;
    if (preferenciasAtuais != null) {
      _ordemCardsGestaoMobile = List<GestaoMobileCardPreferencia>.of(
        preferenciasAtuais.ordemCardsGestaoMobile,
      );
    }
    _notificacaoService.addListener(_onNotificacoesChanged);
    if (widget.area == null) {
      _usuarioProvider.addListener(_onUsuarioChanged);
      _businessVisuals =
          (widget.assetsContextController ?? GestaoMobileAssetsContextController())
            ..addListener(_onBusinessVisualsChanged)
            ..initialize();
      unawaited(_restaurarOrdemCardsGestaoMobile());
    }
    _garantirWebSocketMobile();
  }

  @override
  void dispose() {
    _notificacaoService.removeListener(_onNotificacoesChanged);
    if (widget.area == null) {
      _usuarioProvider.removeListener(_onUsuarioChanged);
      _businessVisuals
        ..removeListener(_onBusinessVisualsChanged)
        ..dispose();
    }
    super.dispose();
  }

  void _onBusinessVisualsChanged() {
    if (mounted) setState(() {});
  }

  String? _gestaoImageUrl(GestaoMobileAssetSlot slot) =>
      _businessVisuals.assets?.asset(slot)?.imagemUrl;

  Future<void> _restaurarOrdemCardsGestaoMobile() async {
    final PreferenciasIndividuaisDoUsuarioModel? preferenciasCache =
        await _usuarioService.carregarPreferenciasIndividuaisDoCache();
    if (!mounted || _ordemAlteradaNestaSessao) return;

    final PreferenciasIndividuaisDoUsuarioModel? preferenciasRemotas =
        _usuarioProvider.usuario?.preferenciasIndividuaisDoUsuario;
    final PreferenciasIndividuaisDoUsuarioModel? preferencias =
        preferenciasRemotas ?? preferenciasCache;
    if (preferencias == null) return;

    _aplicarOrdemCardsGestaoMobile(preferencias.ordemCardsGestaoMobile);
  }

  void _onUsuarioChanged() {
    if (!mounted || _ordemAlteradaNestaSessao) return;
    final PreferenciasIndividuaisDoUsuarioModel? preferencias =
        _usuarioProvider.usuario?.preferenciasIndividuaisDoUsuario;
    if (preferencias == null) return;
    _aplicarOrdemCardsGestaoMobile(preferencias.ordemCardsGestaoMobile);
  }

  void _aplicarOrdemCardsGestaoMobile(List<GestaoMobileCardPreferencia> ordem) {
    final List<GestaoMobileCardPreferencia> ordemNormalizada =
        GestaoMobileCardPreferenciaApi.normalizarOrdem(ordem);
    if (listEquals(_ordemCardsGestaoMobile, ordemNormalizada)) return;
    setState(() {
      _ordemCardsGestaoMobile = List<GestaoMobileCardPreferencia>.of(
        ordemNormalizada,
      );
    });
  }

  void _reordenarCardsGestaoMobile(
    GestaoMobileCardPreferencia movido,
    GestaoMobileCardPreferencia destino,
  ) {
    final int indiceOrigem = _ordemCardsGestaoMobile.indexOf(movido);
    final int indiceDestino = _ordemCardsGestaoMobile.indexOf(destino);
    if (indiceOrigem < 0 ||
        indiceDestino < 0 ||
        indiceOrigem == indiceDestino) {
      return;
    }

    final List<GestaoMobileCardPreferencia> novaOrdem =
        List<GestaoMobileCardPreferencia>.of(_ordemCardsGestaoMobile);
    novaOrdem.removeAt(indiceOrigem);
    final int indiceInsercao =
        indiceDestino > novaOrdem.length ? novaOrdem.length : indiceDestino;
    novaOrdem.insert(indiceInsercao, movido);

    setState(() {
      _ordemAlteradaNestaSessao = true;
      _ordemCardsGestaoMobile = novaOrdem;
    });
    unawaited(_salvarOrdemCardsGestaoMobile(novaOrdem));
  }

  Future<void> _salvarOrdemCardsGestaoMobile(
    List<GestaoMobileCardPreferencia> ordem,
  ) async {
    try {
      await _usuarioService.atualizarPreferenciasIndividuais(
        ordemCardsGestaoMobile: ordem
            .map((GestaoMobileCardPreferencia item) => item.codigo)
            .toList(growable: false),
      );
    } catch (error, stackTrace) {
      debugPrint(
        'Erro ao salvar ordem dos cards da Gestao Mobile: $error\n$stackTrace',
      );
    }
  }

  void _onNotificacoesChanged() {
    if (!mounted) return;
    setState(() {});
  }

  void _garantirWebSocketMobile() {
    if (kIsWeb) return;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      Future<void>.delayed(Duration(milliseconds: 180), () {
        if (mounted) connectStomp();
      });
    });
  }

  @override
  Widget build(BuildContext context) {
    final SixMobileColorScheme colors = context.sixMobileColors;
    final GestaoMobileArea? area = widget.area;
    final bool isHub = area == null;
    final tabIndex = widget.tabIndex;
    final nav = tabIndex != null && !kIsWeb && widget.showBottomNavigationBar
        ? NavBarMobile(initialIndex: tabIndex)
        : null;
    final Widget shell = SixMobilePageShell(
      menuTabIndex: widget.tabIndex,
      title:
          isHub
              ? context.t('gestao.title', fallback: 'Gestão')
              : _areaTitle(context, area),
      backgroundColor: colors.background,
      primaryColor: colors.primary,
      secondaryColor: colors.secondary,
      accentColor: colors.accent,
      enableAnimatedBackground: !isHub,
      automaticallyImplyLeading: !isHub && nav == null,
      leading: isHub || nav != null ? SixMobileAppBarProfileAction() : null,
      actions: <Widget>[
        ImageSettings(compact:true,area:switch(area){
 GestaoMobileArea.catalogo=>'CATALOGO_MOBILE',GestaoMobileArea.pessoas=>'PESSOAS_MOBILE',GestaoMobileArea.financeiro=>'FINANCEIRO_MOBILE',_=>''}),
        IconButton(
          tooltip: context.t(
            'gestao.settings.item.notifications.title',
            fallback: 'Notificações',
          ),
          icon: _buildNotificationIcon(),
          onPressed: () => _openNotifications(context),
        ),
      ],
      bodyBuilder: isHub ? _buildHubContent : _buildAreaContent,
      bottomNavigationBar: nav,
    );

    return shell;
  }

  String _areaTitle(BuildContext context, GestaoMobileArea area) {
    return switch (area) {
      GestaoMobileArea.catalogo => context.t(
        'gestao.catalog.title',
        fallback: 'Catálogo',
      ),
      GestaoMobileArea.pessoas => context.t(
        'gestao.people.title',
        fallback: 'Pessoas',
      ),
      GestaoMobileArea.financeiro => context.t(
        'gestao.finance.title',
        fallback: 'Financeiro',
      ),
      GestaoMobileArea.configuracoes => context.t(
        'gestao.settings.title',
        fallback: 'Configurações',
      ),
    };
  }

  Widget _buildNotificationIcon() {
    final int naoLidas = _notificacaoService.naoLidas;
    final bool temNaoLidas = naoLidas > 0;

    return Stack(
      clipBehavior: Clip.none,
      children: <Widget>[
        Icon(
          temNaoLidas
              ? Icons.notifications_active_rounded
              : Icons.notifications_none_rounded,
        ),
        if (temNaoLidas)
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
                  _badgeText(naoLidas),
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

  Widget _buildHubContent(
    BuildContext context,
    ScrollController scrollController,
    double topInset,
  ) {
    final List<_GestaoHubActionData> actions = _hubActions(context);
    final colors = context.sixMobileColors;
    final double textScale = MediaQuery.textScalerOf(context).scale(1);

    return SafeArea(
      top: false,
      left: false,
      right: false,
      child: ListView(
        controller: scrollController,
        physics: AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(
          _horizontalPadding,
          topInset + 8,
          _horizontalPadding,
          _sectionContentBottomPadding,
        ),
        children: <Widget>[
          if (context
              .watch<ColaboradorAutorizacoesProvider>()
              .ehSuperUsuario) ...[
            Material(
              color: colors.softAccentSurface,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(18),
                side: BorderSide(color: colors.border),
              ),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                key: const Key('gestao-super-panel'),
                onTap: () =>
                    _navigateTo(context, const SuperPanelMobileScreen()),
                child: Padding(
                  padding: const EdgeInsets.all(16),
                  child: Row(
                    children: [
                      Icon(
                        Icons.admin_panel_settings_outlined,
                        color: colors.accent,
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              superPanelText(context, 'title'),
                              style: TextStyle(
                                color: colors.titleText,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              superPanelText(context, 'subtitle'),
                              style: TextStyle(color: colors.mutedText),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 8),
                      Chip(
                        label: Text(
                          'SUPER',
                          style: TextStyle(color: colors.accent),
                        ),
                        backgroundColor: colors.surface,
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 18),
          ],
          LayoutBuilder(
            builder: (BuildContext context, BoxConstraints gridConstraints) {
              const double gap = 12;
              final double itemWidth = (gridConstraints.maxWidth - gap) / 2;
              final double cardHeight = itemWidth * 1.12 +
                  (textScale - 1).clamp(0.0, 2.0).toDouble() * 64;

              return Wrap(
                spacing: gap,
                runSpacing: gap,
                children: <Widget>[
                  for (int index = 0; index < actions.length; index += 1)
                    SizedBox(
                      key: ValueKey(actions[index].preferencia),
                      width: itemWidth,
                      height: cardHeight,
                      child: _buildReorderableHubCard(
                              action: actions[index],
                              index: index,
                              itemWidth: itemWidth,
                              cardHeight: cardHeight,
                            ),
                    ),
                ],
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _buildReorderableHubCard({
    required _GestaoHubActionData action,
    required int index,
    required double itemWidth,
    required double cardHeight,
  }) {
    return SixStaggeredEntry(
      key: ValueKey<String>('gestao-hub-reorder-${action.id}'),
      delay: Duration(milliseconds: 50 + (index * 35)),
      child: SixMobileReorderableCard<GestaoMobileCardPreferencia>(
        value: action.preferencia,
        onReorder: _reordenarCardsGestaoMobile,
        feedbackWidth: itemWidth,
        feedbackHeight: cardHeight,
        handleColor: context.sixMobileColors.mutedText,
        showHandle: false,
        cardBuilder: () => _GestaoHubActionCard(data: action),
      ),
    );
  }

  List<_GestaoHubActionData> _hubActions(BuildContext context) {
    final Map<GestaoMobileCardPreferencia, _GestaoHubActionData> actions =
        <GestaoMobileCardPreferencia, _GestaoHubActionData>{
          GestaoMobileCardPreferencia.catalogo: _GestaoHubActionData(
            preferencia: GestaoMobileCardPreferencia.catalogo,
            id: 'catalog',
            title: _areaTitle(context, GestaoMobileArea.catalogo),
            subtitle: context.t(
              'gestao.catalog.subtitle',
              fallback: 'Produtos, categorias e estoque',
            ),
            assetContorno: _catalogAssetContorno,
            assetAcento: _catalogAssetAcento,
            backgroundImageUrl: _gestaoImageUrl(GestaoMobileAssetSlot.catalogo),
            onTap: () => _openArea(GestaoMobileArea.catalogo),
          ),
          GestaoMobileCardPreferencia.pessoas: _GestaoHubActionData(
            preferencia: GestaoMobileCardPreferencia.pessoas,
            id: 'people',
            title: _areaTitle(context, GestaoMobileArea.pessoas),
            subtitle: context.t(
              'gestao.people.subtitle',
              fallback: 'Clientes, equipe e parceiros',
            ),
            assetContorno: _peopleAssetContorno,
            assetAcento: _peopleAssetAcento,
            backgroundImageUrl: _gestaoImageUrl(GestaoMobileAssetSlot.pessoas),
            onTap: () => _openArea(GestaoMobileArea.pessoas),
          ),
          GestaoMobileCardPreferencia.financeiro: _GestaoHubActionData(
            preferencia: GestaoMobileCardPreferencia.financeiro,
            id: 'finance',
            title: _areaTitle(context, GestaoMobileArea.financeiro),
            subtitle: context.t(
              'gestao.finance.subtitle',
              fallback: 'Contas, agenda e recebimentos',
            ),
            assetContorno: _financeAssetContorno,
            assetAcento: _financeAssetAcento,
            backgroundImageUrl: _gestaoImageUrl(
              GestaoMobileAssetSlot.financeiro,
            ),
            onTap: () => _openArea(GestaoMobileArea.financeiro),
          ),
          GestaoMobileCardPreferencia.configuracoes: _GestaoHubActionData(
            preferencia: GestaoMobileCardPreferencia.configuracoes,
            id: 'settings',
            title: _areaTitle(context, GestaoMobileArea.configuracoes),
            subtitle: context.t(
              'gestao.settings.subtitle',
              fallback: 'Empresa, idioma e integrações',
            ),
            assetContorno: _settingsAssetContorno,
            assetAcento: _settingsAssetAcento,
            backgroundImageUrl: _gestaoImageUrl(
              GestaoMobileAssetSlot.configuracoes,
            ),
            onTap: () => _openArea(GestaoMobileArea.configuracoes),
          ),
        };
    return _ordemCardsGestaoMobile
        .map((GestaoMobileCardPreferencia item) => actions[item]!)
        .toList(growable: false);
  }

  Widget _buildAreaContent(
    BuildContext context,
    ScrollController scrollController,
    double topInset,
  ) {
    if (widget.area != GestaoMobileArea.configuracoes) {
      return _AreaCards(key: ValueKey(widget.area), area: widget.area!,
          controller: scrollController, topInset: topInset, navigate: _navigateTo,
          assets: widget.assetsContextController, overview: widget.overviewProvider);
    }
    return SafeArea(
      top: false,
      left: false,
      right: false,
      child: ListView(
        controller: scrollController,
        physics: AlwaysScrollableScrollPhysics(),
        padding: EdgeInsets.fromLTRB(
          _horizontalPadding,
          topInset + 10,
          _horizontalPadding,
          _sectionContentBottomPadding,
        ),
        children: <Widget>[
          SixStaggeredEntry(
            delay: Duration(milliseconds: 80),
            child: _buildSettingsCentral(context),
          ),
        ],
      ),
    );
  }

  // ─── Settings Central (Configurações) ───────────────────────────

  Widget _buildSettingsCentral(
    BuildContext context,

  ) {
    final groups = _settingsGroups(context);
    final String? companyName = _resolveCompanyName(context);

    return KeyedSubtree(
      key: ValueKey<String>('management-area-settings'),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          // Admin header
          SixStaggeredEntry(
            delay: Duration(milliseconds: 60),
            child: ManagementAdminHeader(
              title: context.t(
                'gestao.settings.adminHeader.title',
                fallback: 'Configurações da empresa',
              ),
              subtitle: context.t(
                'gestao.settings.adminHeader.subtitle',
                fallback: 'Organize empresa, equipe, operação e comunicação.',
              ),
              companyName: companyName,
            ),
          ),
          SizedBox(height: 20),

          // Settings groups
          ...groups.asMap().entries.map((
            MapEntry<int, ManagementSettingsGroupData> entry,
          ) {
            return Padding(
              padding: EdgeInsets.only(
                bottom: entry.key < groups.length - 1 ? 20 : 0,
              ),
              child: SixStaggeredEntry(
                delay: Duration(milliseconds: 120 + entry.key * 60),
                child: ManagementSettingsGroup(group: entry.value),
              ),
            );
          }),
        ],
      ),
    );
  }

  String? _resolveCompanyName(BuildContext context) {
    try {
      final empresaProvider = context.watch<EmpresaProvider>();
      final empresa = empresaProvider.empresa;
      if (empresa == null) return null;
      final String nome =
          empresa.nomeFantasia.isNotEmpty
              ? empresa.nomeFantasia
              : empresa.nomeEmpresa;
      if (nome.trim().isEmpty) return null;
      return nome.trim();
    } catch (_) {
      return null;
    }
  }

  List<ManagementSettingsGroupData> _settingsGroups(BuildContext context) {
    return <ManagementSettingsGroupData>[
      // Empresa
      ManagementSettingsGroupData(
        title: context.t('gestao.settings.group.company', fallback: 'Empresa'),
        items: <ManagementSettingsItemData>[
          ManagementSettingsItemData(
            title: context.t(
              'gestao.settings.item.company.title',
              fallback: 'Empresa',
            ),
            subtitle: context.t(
              'gestao.settings.item.company.subtitle',
              fallback: 'Dados cadastrais e identidade do comércio',
            ),
            icon: Icons.storefront_outlined,
            maturity: ManagementSettingsMaturity.functional,
            onTap: () => _navigateTo(context, EmpresaConfiguracaoMobile()),
          ),
          ManagementSettingsItemData(
            title: perfilNegocioText(context, 'profile'),
            subtitle: perfilNegocioText(context, 'description'),
            icon: Icons.auto_awesome_outlined,
            maturity: ManagementSettingsMaturity.functional,
            onTap:
                () => _navigateTo(context, const PerfilNegocioMobileScreen()),
          ),
          if (context.watch<ColaboradorAutorizacoesProvider>().ehAdministrador &&
              context.watch<ColaboradorAutorizacoesProvider>().empresaIdCarregada != null)
            ManagementSettingsItemData(
              title: shortcutText(context, 'Funcionalidades', 'Features', 'Funcionalidades'),
              subtitle: shortcutText(context, 'Atalhos e lembretes da CIDA', 'Shortcuts and CIDA reminders', 'Accesos y recordatorios de CIDA'),
              icon: Icons.tune,
              maturity: ManagementSettingsMaturity.functional,
              onTap: () {
                final empresa = context.read<ColaboradorAutorizacoesProvider>().empresaIdCarregada;
                if (empresa == null) return;
                _navigateTo(context, Scaffold(appBar: AppBar(title: Text(shortcutText(context, 'Funcionalidades', 'Features', 'Funcionalidades'))),
                  body: SafeArea(child: ListView(padding: const EdgeInsets.all(16), children: [OnboardingShortcutSettings(key: ValueKey(empresa), empresa: empresa)]))));
              },
            ),
          ManagementSettingsItemData(
            title: context.t(
              'gestao.settings.item.regionalization.title',
              fallback: 'Regionalização',
            ),
            subtitle: context.t(
              'gestao.settings.item.regionalization.subtitle',
              fallback: 'Idioma, moeda, país e formatos locais',
            ),
            icon: Icons.language_outlined,
            maturity: ManagementSettingsMaturity.functional,
            onTap: () => _navigateTo(context, RegionalizacaoMobileScreen()),
          ),
        ],
      ),

      // Equipe e acesso
      ManagementSettingsGroupData(
        title: context.t(
          'gestao.settings.group.teamAccess',
          fallback: 'Equipe e acesso',
        ),
        items: <ManagementSettingsItemData>[
          ManagementSettingsItemData(
            title: context.t(
              'gestao.settings.item.users.title',
              fallback: 'Usuários e permissões',
            ),
            subtitle: context.t(
              'gestao.settings.item.users.subtitle',
              fallback: 'Acessos, perfis e segurança da equipe',
            ),
            icon: Icons.admin_panel_settings_outlined,
            maturity: ManagementSettingsMaturity.comingSoon,
          ),
        ],
      ),

      // Operação
      ManagementSettingsGroupData(
        title: context.t(
          'gestao.settings.group.operation',
          fallback: 'Operação',
        ),
        items: <ManagementSettingsItemData>[
          if (context.watch<ColaboradorAutorizacoesProvider>().ehAdministrador)
            ManagementSettingsItemData(
              title: context.t('settingsDirectory.section.frenteCaixa'),
              subtitle: context.t('settingsDirectory.hint.frenteCaixa'),
              icon: Icons.point_of_sale_outlined,
              maturity: ManagementSettingsMaturity.functional,
              onTap: () => Navigator.of(context).push(MaterialPageRoute<void>(
                builder: (_) => const RegrasFrenteCaixaMobile(),
              )),
            ),
          if (context.watch<ColaboradorAutorizacoesProvider>().ehAdministrador)
            ManagementSettingsItemData(
              title: context.t('lock.title'),
              subtitle: context.t('lock.timeout'),
              icon: Icons.lock_outline,
              maturity: ManagementSettingsMaturity.functional,
              onTap: () => _navigateTo(context, const OperatorLockSettings(mobile: true)),
            ),
          if (context.watch<ColaboradorAutorizacoesProvider>().ehAdministrador)
            ManagementSettingsItemData(
              title: context.t('os.rule.title'),
              subtitle: context.t('os.rule.section'),
              icon: Icons.rule_folder_outlined,
              maturity: ManagementSettingsMaturity.functional,
              onTap: () => _navigateTo(context, const RegrasAssistenciaMobile()),
            ),
          ManagementSettingsItemData(
            title: context.t(
              'gestao.settings.item.procedures.title',
              fallback: 'Procedimentos',
            ),
            subtitle: context.t(
              'gestao.settings.item.procedures.subtitle',
              fallback: 'Guias para vendas, atendimentos técnicos e caixa',
            ),
            icon: Icons.fact_check_outlined,
            maturity: ManagementSettingsMaturity.functional,
            onTap:
                () => _navigateTo(context, OperationalProceduresMobileScreen()),
          ),
        ],
      ),

      // Comunicação
      ManagementSettingsGroupData(
        title: context.t(
          'gestao.settings.group.communication',
          fallback: 'Comunicação',
        ),
        items: <ManagementSettingsItemData>[
          ManagementSettingsItemData(
            title: context.t(
              'gestao.settings.item.notifications.title',
              fallback: 'Notificações',
            ),
            subtitle: context.t(
              'gestao.settings.item.notifications.subtitle',
              fallback: 'Eventos recebidos e alertas do sistema',
            ),
            icon: Icons.notifications_active_outlined,
            maturity: ManagementSettingsMaturity.functional,
            onTap: () => _openNotifications(context),
          ),
        ],
      ),

      // Documentos e integrações
      ManagementSettingsGroupData(
        title: context.t(
          'gestao.settings.group.docsIntegrations',
          fallback: 'Documentos e integrações',
        ),
        items: <ManagementSettingsItemData>[
          ManagementSettingsItemData(
            title: context.t(
              'gestao.settings.item.pdfTemplates.title',
              fallback: 'Modelos de PDF',
            ),
            subtitle: context.t(
              'gestao.settings.item.pdfTemplates.subtitle',
              fallback: 'Orçamentos, OS, recibos e documentos',
            ),
            icon: Icons.picture_as_pdf_outlined,
            maturity: ManagementSettingsMaturity.comingSoon,
          ),
          ManagementSettingsItemData(
            title: context.t(
              'gestao.settings.item.integrations.title',
              fallback: 'Integrações',
            ),
            subtitle: context.t(
              'gestao.settings.item.integrations.subtitle',
              fallback: 'Serviços externos e automações',
            ),
            icon: Icons.hub_outlined,
            maturity: ManagementSettingsMaturity.comingSoon,
          ),
        ],
      ),
    ];
  }

  // ─── Helpers ────────────────────────────────────────────────────

  String _badgeText(int count) => count > 9 ? '+9' : count.toString();

  void _openArea(GestaoMobileArea area) {
    _navigateTo(
      context,
      GestaoMobileScreen(
        area: area,
        overviewProvider: widget.overviewProvider,
        onNavigate: widget.onNavigate,
        showBottomNavigationBar: false,
      ),
    );
  }

  void _openNotifications(BuildContext context) {
    _navigateTo(context, NotificacoesMobileScreen());
  }

  void _navigateTo(BuildContext context, Widget page) {
    final ManagementMobileNavigate? customNavigate = widget.onNavigate;
    if (customNavigate != null) {
      customNavigate(context, page);
      return;
    }

    Navigator.push(
      context,
      MaterialPageRoute<void>(builder: (BuildContext context) => page),
    );
  }
}

/// Composition exclusive to the mobile management hub.
class _GestaoHubActionCard extends StatelessWidget {
  const _GestaoHubActionCard({required this.data});

  final _GestaoHubActionData data;

  @override
  Widget build(BuildContext context) {
    final colors = context.sixMobileColors;
    final url = data.backgroundImageUrl;
    final fallback = ColoredBox(
      color: SixMobilePalette.surfaceElevatedDark,
      child: Center(
        child: SixImagemCanetinha(
          assetContorno: data.assetContorno,
          assetAcento: data.assetAcento,
          largura: 72,
          altura: 72,
          fit: BoxFit.contain,
          corContorno: SixMobilePalette.heroSupportingTextDark,
          corAcento: SixMobilePalette.heroSupportingTextDark,
        ),
      ),
    );

    return Semantics(
      container: true,
      button: true,
      label: '${data.title}. ${data.subtitle}',
      child: Material(
        key: ValueKey<String>('gestao-hub-card-${data.id}'),
        color: SixMobilePalette.surfaceElevatedDark,
        borderRadius: BorderRadius.circular(18),
        clipBehavior: Clip.antiAlias,
        child: Stack(
          fit: StackFit.expand,
          children: <Widget>[
            ExcludeSemantics(
              child: url == null || url.isEmpty
                  ? fallback
                  : SixCachedNetworkImage(
                      key: ValueKey<String>('gestao-${data.id}-$url'),
                      imageUrl: url,
                      fit: BoxFit.cover,
                      alignment: Alignment.topCenter,
                      filterQuality: FilterQuality.high,
                      placeholder: const SixVisualAssetShimmer(borderRadius: 0,),
                      errorBuilder: (_, __, ___) => fallback,
                    ),
            ),
            const DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: <Color>[
                    Colors.transparent,
                    Color(0x08000000),
                    Color(0xE6000000),
                  ],
                  stops: <double>[0, .45, 1],
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Align(
                alignment: Alignment.bottomLeft,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    NovoAcesso.grupo(
                      data.preferencia == GestaoMobileCardPreferencia.financeiro
                          ? const [PermissaoColaborador.agendaPessoal, PermissaoColaborador.financeiroEmpresa]
                          : const [],
                      child: Text(
                        data.title,
                        style: const TextStyle(
                          color: SixMobilePalette.onPrimary,
                          fontSize: 18,
                          height: 1.12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      data.subtitle,
                      style: const TextStyle(
                        color: SixMobilePalette.heroSupportingTextDark,
                        fontSize: 12,
                        height: 1.3,
                      ),
                    ),
                  ],
                ),
              ),
            ),
            Positioned.fill(
              child: Material(
                color: Colors.transparent,
                child: InkWell(
                  onTap: data.onTap,
                  splashColor: colors.titleText.withValues(alpha: .10),
                  highlightColor: SixMobilePalette.onPrimary.withValues(alpha: .08,),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _GestaoHubActionData {
  const _GestaoHubActionData({
    required this.preferencia,
    required this.id,
    required this.title,
    required this.subtitle,
    required this.assetContorno,
    required this.assetAcento,
    this.backgroundImageUrl,
    required this.onTap,
  });

  final GestaoMobileCardPreferencia preferencia;
  final String id;
  final String title;
  final String subtitle;
  final String assetContorno;
  final String assetAcento;
  final String? backgroundImageUrl;
  final VoidCallback onTap;
}
