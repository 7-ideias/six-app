import 'package:flutter/material.dart';
import '../components/onboarding_shortcuts.dart';
import '../../data/models/onboarding_feature_catalog.dart';
import '../navigation/web_navigation_personalization.dart';
import '../navigation/web_app_router.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:sixpos/l10n/six_i18n.dart';
import 'package:sixpos/presentation/navigation/web_navigation_destination_resolver.dart';
import 'package:sixpos/presentation/navigation/web_navigation_item.dart';
import 'package:sixpos/presentation/navigation/web_navigation_registry.dart';
import 'package:sixpos/presentation/navigation/web_sidebar_navigation.dart';
import 'package:sixpos/presentation/screens/consulta_vendas_web_page.dart';
import 'package:sixpos/presentation/screens/devolucoes_produtos_web_page.dart';
import 'package:sixpos/presentation/screens/etiquetas_web_page.dart';
import 'package:sixpos/presentation/screens/usuarios_sixo_web_page.dart';
import 'package:sixpos/presentation/screens/admin_visual_assets_web_page.dart';
import 'package:sixpos/presentation/theme/web_theme_tokens.dart';
import 'package:sixpos/providers/colaborador_autorizacoes_provider.dart';

import '../screens/super_panel_web_page.dart';
import '../../l10n/super_panel_texts.dart';
import '../screens/admin_planos_web_page.dart';
import '../screens/admin_push_campaigns_web_page.dart';
import '../screens/admin_novas_ideias_web_page.dart';
import 'web_header.dart';

class AuthenticatedWebShell extends StatefulWidget {
  const AuthenticatedWebShell({
    super.key,
    required this.navigationItems,
    required this.resolver,
    required this.activeDestination,
    required this.child,
    required this.appVersion,
    this.currentCommerceName,
    this.commerceSelector,
    this.initialDestination,
    this.syncBrowserLocation = false,
    this.routeRevision = 0,
    this.headerActions = const <Widget>[],
  });

  final List<WebNavigationItem> navigationItems;
  final WebNavigationDestinationResolver resolver;
  final WebNavigationDestination? activeDestination;
  final Widget child;
  final String appVersion;
  final String? currentCommerceName;
  final Widget? commerceSelector;
  final WebNavigationDestination? initialDestination;
  final bool syncBrowserLocation;
  final int routeRevision;
  final List<Widget> headerActions;

  @override
  State<AuthenticatedWebShell> createState() => _AuthenticatedWebShellState();
}

class _AuthenticatedWebShellState extends State<AuthenticatedWebShell> {
  static const double _compactSidebarBreakpoint = 1024;

  bool _sidebarExpanded = true;
  late Set<String> _expandedGroupIds;
  WebNavigationDestination? _shellManagedDestination;

  @override
  void initState() {
    super.initState();
    _shellManagedDestination = widget.initialDestination;
    _expandedGroupIds = _groupIdsForDestination(widget.activeDestination);
  }

  @override
  void didUpdateWidget(covariant AuthenticatedWebShell oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.initialDestination != widget.initialDestination ||
        oldWidget.routeRevision != widget.routeRevision) {
      final destination = widget.initialDestination;
      _shellManagedDestination =
          destination != null && _isShellManaged(destination)
              ? destination
              : null;
      _expandedGroupIds = <String>{
        ..._expandedGroupIds,
        ..._groupIdsForDestination(destination),
      };
    } else if (oldWidget.activeDestination != widget.activeDestination) {
      _shellManagedDestination = null;
      _expandedGroupIds = <String>{
        ..._expandedGroupIds,
        ..._groupIdsForDestination(widget.activeDestination),
      };
    }
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final WebThemeTokens tokens = WebThemeTokens.of(context);
    final ThemeData webTheme = WebThemeTokens.applyTo(theme, palette: tokens);
    final bool isSuperUser = context
        .select<ColaboradorAutorizacoesProvider, bool>(
          (ColaboradorAutorizacoesProvider provider) => provider.ehSuperUsuario,
        );
    final WebNavigationDestination? effectiveDestination =
        _shellManagedDestination ?? widget.activeDestination;
    if (widget.syncBrowserLocation && effectiveDestination != null) {
      final route = ModalRoute.of(context);
      final router = WebAppRouter.maybeOf(context);
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted && route != null) {
          router?.reportDestination(route, effectiveDestination);
        }
      });
    }
    final String activeTitle = _activeTitle(context, effectiveDestination);
    final Widget effectiveChild = switch (effectiveDestination) {
      WebNavigationDestination.catalogLabels => const EtiquetasWebPage(),
      WebNavigationDestination.operationsSales => ConsultaVendasWebPage(
        onNovaVenda:
            () => _resolveDestination(
              WebNavigationDestination.operationsPointOfSale,
            ),
        onAbrirDevolucoes: _abrirDevolucoesDaVenda,
      ),
      WebNavigationDestination.operationsReturns =>
        const DevolucoesProdutosWebPage(),
      WebNavigationDestination.peopleSixoUsers => const UsuariosSixoWebPage(),
      WebNavigationDestination.superPanel => const SuperPanelWebPage(),
      WebNavigationDestination.productIdeas =>
        isSuperUser
            ? const AdminNovasIdeiasWebPage(embeddedInMainShell: true)
            : Center(child: Text(superPanelText(context, 'restricted'))),
      WebNavigationDestination.adminPlans => const AdminPlanosWebPage(),
      WebNavigationDestination.pushCampaigns => const AdminPushCampaignsWebPage(
        embeddedInMainShell: true,
      ),
      WebNavigationDestination.visualAssets => const AdminVisualAssetsWebPage(
        embeddedInMainShell: true,
      ),
      _ => widget.child,
    };

    return Title(
      title: '$activeTitle · SixoApp',
      color: theme.colorScheme.primary,
      child: LayoutBuilder(
        builder: (BuildContext context, BoxConstraints constraints) {
          final bool forceCollapsed =
              constraints.maxWidth <= _compactSidebarBreakpoint;
          final bool expanded = _sidebarExpanded && !forceCollapsed;
          final double sidebarWidth =
              expanded
                  ? WebSidebarNavigation.expandedWidth
                  : WebSidebarNavigation.collapsedWidth;

          return Container(
            key: const Key('web-shell-workspace'),
            decoration: BoxDecoration(color: tokens.workspaceBackground),
            child: Row(
              children: <Widget>[
                AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  curve: Curves.easeOutCubic,
                  width: sidebarWidth,
                  child: Theme(
                    data: webTheme,
                    child: OnboardingModuleVisibility(
                      empresa:
                          context
                              .watch<ColaboradorAutorizacoesProvider>()
                              .empresaIdCarregada,
                      builder: (context, hidden, showAll, toggle) {
                        final visible = personalizedWebNavigation(
                          widget.navigationItems,
                          hidden,
                        );
                        final changed =
                            visible.expand((i) => i.flatten()).length !=
                            widget.navigationItems
                                .expand((i) => i.flatten())
                                .length;
                        return WebSidebarNavigation(
                          items: showAll ? widget.navigationItems : visible,
                          activeDestination: effectiveDestination,
                          expanded: expanded,
                          expandedGroupIds: _expandedGroupIds,
                          onToggleGroup: _toggleGroup,
                          onDestinationSelected: _resolveDestination,
                          appVersion: widget.appVersion,
                          isSuperUser: isSuperUser,
                          showAllModules: showAll,
                          onToggleModules: changed ? toggle : null,
                        );
                      },
                    ),
                  ),
                ),
                Expanded(
                  child: Column(
                    children: <Widget>[
                      Theme(
                        data: webTheme,
                        child: WebHeader(
                          title: activeTitle,
                          workspaceWidth: constraints.maxWidth,
                          sidebarExpanded: expanded,
                          onToggleSidebar: _toggleSidebar,
                          currentCommerceName: widget.currentCommerceName,
                          commerceSelector: widget.commerceSelector,
                          actions: widget.headerActions,
                        ),
                      ),
                      Expanded(child: effectiveChild),
                    ],
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }

  void _toggleSidebar() {
    setState(() => _sidebarExpanded = !_sidebarExpanded);
  }

  void _toggleGroup(String id) {
    setState(() {
      if (!_expandedGroupIds.remove(id)) _expandedGroupIds.add(id);
    });
  }

  void _resolveDestination(WebNavigationDestination destination) {
    final code = OnboardingFeatureCatalog.webDestinations[destination.name];
    if (code != null && _findItemByDestination(destination) != null) {
      OnboardingShortcuts.registrar(
        context.read<ColaboradorAutorizacoesProvider>().empresaIdCarregada,
        code,
      );
    }
    if (_isShellManaged(destination)) {
      setState(() {
        _shellManagedDestination = destination;
        _expandedGroupIds.add(switch (destination) {
          WebNavigationDestination.catalogLabels => WebNavigationIds.catalog,
          WebNavigationDestination.peopleSixoUsers => WebNavigationIds.people,
          WebNavigationDestination.productIdeas =>
            WebNavigationIds.productIdeas,
          WebNavigationDestination.superPanel => WebNavigationIds.superPanel,
          WebNavigationDestination.adminPlans => WebNavigationIds.adminPlans,
          WebNavigationDestination.pushCampaigns =>
            WebNavigationIds.pushCampaigns,
          WebNavigationDestination.visualAssets =>
            WebNavigationIds.visualAssets,
          _ => WebNavigationIds.operations,
        });
      });
      return;
    }

    if (_shellManagedDestination != null) {
      setState(() => _shellManagedDestination = null);
    }
    final WebNavigationResolutionResult result = widget.resolver.resolve(
      destination,
    );
    if (result.handled || !mounted) return;

    final ScaffoldMessengerState? messenger = ScaffoldMessenger.maybeOf(
      context,
    );
    messenger?.hideCurrentSnackBar();
    messenger?.showSnackBar(
      SnackBar(
        content: Text(
          _shellText(
            context,
            'web.navigation.unavailable',
            'Destino indisponível nesta versão.',
          ),
        ),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  bool _isShellManaged(WebNavigationDestination destination) {
    return destination == WebNavigationDestination.catalogLabels ||
        destination == WebNavigationDestination.operationsSales ||
        destination == WebNavigationDestination.operationsReturns ||
        destination == WebNavigationDestination.peopleSixoUsers ||
        destination == WebNavigationDestination.visualAssets ||
        destination == WebNavigationDestination.adminPlans ||
        destination == WebNavigationDestination.pushCampaigns ||
        destination == WebNavigationDestination.productIdeas ||
        destination == WebNavigationDestination.superPanel;
  }

  Future<void> _abrirDevolucoesDaVenda(String identificador) async {
    final String codigo = identificador.trim();
    if (codigo.isEmpty) return;

    await Clipboard.setData(ClipboardData(text: codigo));
    if (!mounted) return;

    setState(() {
      _shellManagedDestination = WebNavigationDestination.operationsReturns;
      _expandedGroupIds.add(WebNavigationIds.operations);
    });

    final ScaffoldMessengerState? messenger = ScaffoldMessenger.maybeOf(
      context,
    );
    messenger?.hideCurrentSnackBar();
    messenger?.showSnackBar(
      SnackBar(
        content: Text(
          _shellText(
            context,
            'sales.query.returnCodeCopied',
            'Código da venda copiado. Cole-o no campo de busca para iniciar a devolução ou troca.',
          ),
        ),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  String _activeTitle(
    BuildContext context,
    WebNavigationDestination? destination,
  ) {
    if (destination == WebNavigationDestination.productIdeas) {
      return superPanelText(context, 'productIdeas');
    }
    if (destination == WebNavigationDestination.superPanel) {
      return superPanelText(context, 'title');
    }
    final WebNavigationItem? activeItem = _findItemByDestination(destination);
    if (activeItem == null) {
      return _shellText(
        context,
        'web.shell.workspace',
        'Workspace operacional',
      );
    }
    if (destination == WebNavigationDestination.catalogLabels) {
      final String language = Localizations.localeOf(context).languageCode;
      final String fallback = switch (language) {
        'en' => 'Labels',
        'es' => 'Etiquetas',
        _ => 'Etiquetas',
      };
      return _shellText(context, activeItem.labelKey, fallback);
    }
    return _shellText(context, activeItem.labelKey, activeItem.labelFallback);
  }

  WebNavigationItem? _findItemByDestination(
    WebNavigationDestination? destination,
  ) {
    if (destination == null) return null;
    for (final WebNavigationItem item in _flattenNavigationItems()) {
      if (item.destination == destination) return item;
    }
    return null;
  }

  Set<String> _groupIdsForDestination(WebNavigationDestination? destination) {
    if (destination == null) return <String>{};
    return <String>{
      for (final WebNavigationItem item in widget.navigationItems)
        if (item.children.isNotEmpty && _containsDestination(item, destination))
          item.id,
    };
  }

  Iterable<WebNavigationItem> _flattenNavigationItems() sync* {
    for (final WebNavigationItem item in widget.navigationItems) {
      yield* item.flatten();
    }
  }

  bool _containsDestination(
    WebNavigationItem item,
    WebNavigationDestination destination,
  ) {
    if (item.destination == destination) return true;
    return item.children.any(
      (WebNavigationItem child) => _containsDestination(child, destination),
    );
  }
}

String _shellText(BuildContext context, String key, String fallback) {
  final String resolved = context.t(key);
  return resolved == key ? fallback : resolved;
}
