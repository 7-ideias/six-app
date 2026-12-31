import '../components/onboarding_shortcuts.dart';
import 'package:sixpos/presentation/components/nomes_atuais.dart';
import '../components/web/cash_today_web.dart';
import 'package:sixpos/presentation/components/novo_acesso.dart';
import 'dart:async';

import 'package:flutter/material.dart';
import '../theme/six_web_action_styles.dart';
import 'package:provider/provider.dart';

import '../../data/models/empresa_model.dart';
import '../../data/models/usuario_model.dart';
import '../../data/models/web_header_assets_model.dart';
import '../../data/models/workspace_home_model.dart';
import '../../domain/services/workspace_home/workspace_home_service.dart';
import '../../l10n/six_i18n.dart';
import '../../providers/colaborador_autorizacoes_provider.dart';
import '../../providers/colaborador_home_operacional_provider.dart';
import '../../providers/desempenho_colaborador_home_provider.dart';
import '../../providers/empresa_provider.dart';
import '../../providers/home_banners_provider.dart';
import '../../providers/locale_settings_provider.dart';
import '../../providers/usuario_provider.dart';
import '../../providers/workspace_home_provider.dart';
import '../components/six_backend_loading.dart';
import '../components/web/business_context_home_carousel_web.dart';
import '../components/web/collaborator_operational_home_dashboard.dart';
import '../components/web/performance_home_web_dashboard.dart';
import '../components/web/workspace_today_web.dart';
import '../components/web/six_managed_web_hero.dart';
import '../layouts/six_web_page_shell.dart';
import '../navigation/web_navigation_destination_resolver.dart';
import 'perfil_negocio_web_dialog.dart';
import '../navigation/web_navigation_item.dart';
import '../navigation/web_navigation_permission_adapter.dart';
import '../theme/web_theme_tokens.dart';

class WorkspaceHomeWeb extends StatelessWidget {
  const WorkspaceHomeWeb({
    super.key,
    required this.compact,
    required this.resolver,
    required this.onNovoAtendimentoTecnico,
    this.onMetric,
    this.service,
    this.desempenhoProvider,
    this.operacionalProvider,
  });

  final Future<void> Function(WorkspaceHomeSection, String)? onMetric;
  final bool compact;
  final WebNavigationDestinationResolver resolver;
  final VoidCallback onNovoAtendimentoTecnico;
  final WorkspaceHomeService? service;
  final DesempenhoColaboradorHomeProvider? desempenhoProvider;
  final ColaboradorHomeOperacionalProvider? operacionalProvider;

  @override
  Widget build(BuildContext context) {
    final access = context.watch<ColaboradorAutorizacoesProvider>();
    return MultiProvider(
      key: ValueKey(
        '${access.idUnicoDoUsuarioCarregado}|${access.empresaIdCarregada}|${access.tipoPerfilUnificado}',
      ),
      providers: <ChangeNotifierProvider<dynamic>>[
        ChangeNotifierProvider<WorkspaceHomeProvider>(
          create: (_) {
            final WorkspaceHomeProvider provider = WorkspaceHomeProvider(
              service: service,
              canLoad: () => access.podeVerMeuDia,
            );
            if (access.podeVerMeuDia) provider.load();
            return provider;
          },
        ),
        if (desempenhoProvider != null)
          ChangeNotifierProvider<DesempenhoColaboradorHomeProvider>.value(
            value: desempenhoProvider!,
          )
        else
          ChangeNotifierProvider<DesempenhoColaboradorHomeProvider>(
            create: (_) => DesempenhoColaboradorHomeProvider(),
          ),
        if (operacionalProvider != null)
          ChangeNotifierProvider<ColaboradorHomeOperacionalProvider>.value(
            value: operacionalProvider!,
          )
        else
          ChangeNotifierProvider<ColaboradorHomeOperacionalProvider>(
            create: (_) => ColaboradorHomeOperacionalProvider(),
          ),
        ChangeNotifierProvider<HomeBannersProvider>(
          create: (_) {
            final HomeBannersProvider provider = HomeBannersProvider();
            if (access.ehAdministrador || access.ehColaborador) {
              unawaited(provider.carregar());
            }
            return provider;
          },
        ),
      ],
      child: _WorkspaceHomeContent(
        onMetric: onMetric,
        compact: compact,
        resolver: resolver,
        onNovoAtendimentoTecnico: onNovoAtendimentoTecnico,
      ),
    );
  }
}

enum _WorkspaceHomeView { operational, performance }

class _WorkspaceHomeContent extends StatefulWidget {
  const _WorkspaceHomeContent({
    required this.onMetric,
    required this.compact,
    required this.resolver,
    required this.onNovoAtendimentoTecnico,
  });

  final Future<void> Function(WorkspaceHomeSection, String)? onMetric;
  final bool compact;
  final WebNavigationDestinationResolver resolver;
  final VoidCallback onNovoAtendimentoTecnico;

  @override
  State<_WorkspaceHomeContent> createState() => _WorkspaceHomeContentState();
}

class _WorkspaceHomeContentState extends State<_WorkspaceHomeContent> with NomesAtuais<_WorkspaceHomeContent> {
  @override
  Future<void> atualizarNomes(CadastroAlterado tipo) async {
    final acesso = context.read<ColaboradorAutorizacoesProvider>();
    if (_selectedView == _WorkspaceHomeView.performance &&
        (acesso.ehAdministrador || acesso.ehColaborador)) {
      if (tipo != CadastroAlterado.cliente) {
        await context.read<DesempenhoColaboradorHomeProvider>().reload();
      }
    } else if (acesso.ehColaborador &&
        (acesso.podeVerQuantoVendeu || acesso.podeAcompanharAssistenciaTecnica || acesso.podeFazerVenda)) {
      await context.read<ColaboradorHomeOperacionalProvider>().reload(
        canAccessSales: acesso.podeVerQuantoVendeu,
        canAccessServices: acesso.podeAcompanharAssistenciaTecnica,
        canAccessReservations: acesso.podeFazerVenda,
      );
    }
  }

  _WorkspaceHomeView _selectedView = _WorkspaceHomeView.operational;
  DesempenhoColaboradorHomeProvider? _boundDesempenhoProvider;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final DesempenhoColaboradorHomeProvider provider =
        context.read<DesempenhoColaboradorHomeProvider>();
    if (!identical(_boundDesempenhoProvider, provider)) {
      _boundDesempenhoProvider?.setRealtimeActive(false);
      _boundDesempenhoProvider = provider;
    }
  }

  @override
  void dispose() {
    _boundDesempenhoProvider?.setRealtimeActive(false);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final LocaleSettingsProvider regionalizacao =
        context.watch<LocaleSettingsProvider>();
    final EmpresaModel? empresa = context.watch<EmpresaProvider>().empresa;
    final ColaboradorAutorizacoesProvider autorizacoes =
        context.watch<ColaboradorAutorizacoesProvider>();
    final bool isSuperUser = autorizacoes.ehSuperUsuario;
    final bool isAdminUser = autorizacoes.ehAdministrador;
    final bool isCollaborator = autorizacoes.ehColaborador;
    final bool canAccessSales =
        isCollaborator && autorizacoes.podeVerQuantoVendeu;
    final bool canAccessServices =
        isCollaborator && autorizacoes.podeAcompanharAssistenciaTecnica;
    final bool canAccessReservations =
        isCollaborator && autorizacoes.podeFazerVenda;
    final bool hasOperationalAccess =
        canAccessSales || canAccessServices || canAccessReservations;
    final DesempenhoColaboradorHomeProvider desempenho =
        context.watch<DesempenhoColaboradorHomeProvider>();
    final ColaboradorHomeOperacionalProvider operacional =
        context.watch<ColaboradorHomeOperacionalProvider>();
    final ThemeData webTheme = WebThemeTokens.applyTo(
      Theme.of(context),
      palette: WebThemeTokens.of(context),
    );

    desempenho.configureRole(isAdmin: isAdminUser);
    desempenho.setRealtimeActive(
      _selectedView == _WorkspaceHomeView.performance &&
          (isAdminUser || isCollaborator),
    );
    if (_selectedView == _WorkspaceHomeView.performance &&
        (isAdminUser || isCollaborator) &&
        !desempenho.hasLoaded &&
        !desempenho.loading) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (context.mounted && !desempenho.hasLoaded && !desempenho.loading) {
          unawaited(desempenho.load());
        }
      });
    }
    if (hasOperationalAccess &&
        !operacional.loading &&
        operacional.needsLoad(
          canAccessSales: canAccessSales,
          canAccessServices: canAccessServices,
          canAccessReservations: canAccessReservations,
        )) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!context.mounted || operacional.loading) return;
        unawaited(
          operacional.load(
            canAccessSales: canAccessSales,
            canAccessServices: canAccessServices,
            canAccessReservations: canAccessReservations,
          ),
        );
      });
    }

    Widget viewSwitch() => _WorkspaceHomeViewSwitch(
      selected: _selectedView,
      onChanged: (_WorkspaceHomeView value) {
        setState(() => _selectedView = value);
        desempenho.setRealtimeActive(
          value == _WorkspaceHomeView.performance,
        );
      },
    );

    return Theme(
      data: webTheme,
      child: Consumer<WorkspaceHomeProvider>(
        builder: (
          BuildContext context,
          WorkspaceHomeProvider provider,
          Widget? _,
        ) {
          final WebThemeTokens tokens = WebThemeTokens.of(context);
          final WorkspaceHomeModel? home = provider.home;
          final bool initialLoading = provider.loading && home == null;
          final bool initialError = provider.hasError && home == null;

          return LayoutBuilder(
            builder: (BuildContext context, BoxConstraints constraints) {
              final bool narrow = widget.compact || SixWebPageInsets.contentWidth(context, constraints) < 900;

              return Container(
                key: const Key('workspace-home-root'),
                decoration: BoxDecoration(color: tokens.workspaceBackground),
                child: SixWebPageShell.scrollable(
                  child: SixWebPageScrollArea(child: SingleChildScrollView(
                    key: PageStorageKey(('workspace-home', autorizacoes.empresaIdCarregada)),
                    padding: SixWebPageShell.scrollPadding,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        ListenableBuilder(
                          listenable: UsuarioProvider(),
                          builder: (context, _) => _WorkspaceHomeHeader(
                            userName: _resolveUserName(context),
                            companyName: _resolveCompanyName(context, empresa),
                            home: isCollaborator ? null : home,
                            regionalizacao: regionalizacao,
                            loading:
                                _selectedView == _WorkspaceHomeView.performance
                                    ? desempenho.loading
                                    : isCollaborator
                                    ? hasOperationalAccess && operacional.loading
                                    : provider.loading,
                            onRefresh: () async {
                              final ColaboradorAutorizacoesProvider
                              refreshedAutorizacoes =
                                  context.read<ColaboradorAutorizacoesProvider>();
                              await refreshedAutorizacoes
                                  .carregarAutorizacoesDoUsuarioLogado(
                                    force: true,
                                  );
                              if (!context.mounted) {
                                return;
                              }

                              final bool refreshedIsCollaborator =
                                  refreshedAutorizacoes.ehColaborador;
                              final bool refreshedIsAdmin =
                                  refreshedAutorizacoes.ehAdministrador;
                              desempenho.configureRole(isAdmin: refreshedIsAdmin);
                              final bool refreshedCanAccessSales =
                                  refreshedIsCollaborator &&
                                  refreshedAutorizacoes.podeVerQuantoVendeu;
                              final bool refreshedCanAccessServices =
                                  refreshedIsCollaborator &&
                                  refreshedAutorizacoes
                                      .podeAcompanharAssistenciaTecnica;
                              final bool refreshedCanAccessReservations =
                                  refreshedIsCollaborator &&
                                  refreshedAutorizacoes.podeFazerVenda;
                              final bool refreshedHasOperationalAccess =
                                  refreshedCanAccessSales ||
                                  refreshedCanAccessServices ||
                                  refreshedCanAccessReservations;

                              if (_selectedView ==
                                      _WorkspaceHomeView.performance &&
                                  (refreshedIsAdmin || refreshedIsCollaborator)) {
                                await desempenho.reload();
                              } else if (refreshedIsCollaborator) {
                                await Future.wait<void>(<Future<void>>[
                                  if (refreshedHasOperationalAccess)
                                    operacional.reload(
                                      canAccessSales: refreshedCanAccessSales,
                                      canAccessServices:
                                          refreshedCanAccessServices,
                                      canAccessReservations:
                                          refreshedCanAccessReservations,
                                    ),
                                ]);
                              } else {
                                await provider.reload();
                              }
                              if (context.mounted &&
                                  (refreshedIsAdmin || refreshedIsCollaborator)) {
                                await context
                                    .read<HomeBannersProvider>()
                                    .carregar(force: true);
                              }
                            },
                          ),
                        ),
                        SixWebPageShell.sectionGap,
                        if (isAdminUser || isCollaborator) ...<Widget>[
                          BusinessContextHomeCarouselWeb(
                            onOpen: (destination) =>
                                _resolve(context, destination),
                            onConfigure: () async {
                              final bool updated =
                                  await showPerfilNegocioWebDialog(context);
                              if (updated && context.mounted) {
                                await context
                                    .read<HomeBannersProvider>()
                                    .carregar(force: true);
                              }
                            },
                          ),
                          SixWebPageShell.sectionGap,
                          if (!autorizacoes.podeVerMeuDia ||
                              _selectedView != _WorkspaceHomeView.operational) ...[
                            viewSwitch(),
                            SixWebPageShell.sectionGap,
                          ],
                        ],
                        if (autorizacoes.ehColaborador &&
                            !autorizacoes.podeVerMeuDia &&
                            autorizacoes.podeReceberNoCaixa &&
                            _selectedView == _WorkspaceHomeView.operational)
                          ChangeNotifierProvider<WorkspaceHomeProvider>(
                            key: ValueKey(
                              'cash-${autorizacoes.idUnicoDoUsuarioCarregado}-'
                              '${autorizacoes.empresaIdCarregada}-'
                              '${autorizacoes.autorizacoes.permissoesAdicionais}',
                            ),
                            create: (_) => WorkspaceHomeProvider(cashOnly: true)..load(),
                            child: Consumer<WorkspaceHomeProvider>(
                              builder: (context, cash, _) => CashTodayWeb(
                                provider: cash,
                                onOpen: () => _resolve(context, WebNavigationDestination.cash),
                              ),
                            ),
                          ),
                        if (autorizacoes.podeVerMeuDia &&
                            _selectedView ==
                                _WorkspaceHomeView.operational) ...<Widget>[
                          WorkspaceTodayWeb(
                            viewSwitch: isAdminUser || isCollaborator ? viewSwitch() : null,
                            onMetric: widget.onMetric == null ? null : (section, key) async {
                              await widget.onMetric!(section, key);
                              // The standard stock list is a dialog over the existing home.
                              if (section == WorkspaceHomeSection.stock && context.mounted) {
                                await provider.load(sections: {section});
                              }
                            },
                            provider: provider,
                            companyName: _resolveCompanyName(context, empresa),
                            onOpen:
                                (section) => _resolve(
                                  context,
                                  switch (section) {
                                    WorkspaceHomeSection.financial =>
                                      WebNavigationDestination.financialAgenda,
                                    WorkspaceHomeSection.technicalServices =>
                                      WebNavigationDestination
                                          .operationsTechnicalServices,
                                    WorkspaceHomeSection.cash =>
                                      WebNavigationDestination.cash,
                                    WorkspaceHomeSection.stock =>
                                      WebNavigationDestination.catalogStock,
                                    WorkspaceHomeSection.reservations =>
                                      WebNavigationDestination
                                          .operationsReservations,
                                  },
                                ),
                          ),
                          SixWebPageShell.sectionGap,
                        ],
                        if ((isAdminUser || isCollaborator) &&
                            _selectedView == _WorkspaceHomeView.performance)
                          PerformanceHomeWebDashboard(
                            provider: desempenho,
                            regionalizacao: regionalizacao,
                          )
                        else if (isCollaborator) ...<Widget>[
                          _WorkspaceHomeRoleHeader(
                            icon: Icons.track_changes_rounded,
                            title: _text(
                              context,
                              'collaboratorHome.title',
                              'Meu painel',
                            ),
                            subtitle: _text(
                              context,
                              'collaboratorHome.subtitle',
                              'Acompanhe metas, vendas, serviços e prioridades do seu trabalho.',
                            ),
                          ),
                          if (hasOperationalAccess) ...<Widget>[
                            SixWebPageShell.sectionGap,
                            CollaboratorOperationalHomeWebDashboard(
                              provider: operacional,
                              regionalizacao: regionalizacao,
                              showSales: canAccessSales,
                              showServices: canAccessServices,
                              showReservations: canAccessReservations,
                              onRetry:
                                  () => operacional.reload(
                                    canAccessSales: canAccessSales,
                                    canAccessServices: canAccessServices,
                                    canAccessReservations:
                                        canAccessReservations,
                                  ),
                              onOpenServices:
                                  autorizacoes.podeAcompanharAssistenciaTecnica
                                      ? () => _resolve(
                                        context,
                                        WebNavigationDestination
                                            .operationsTechnicalServices,
                                      )
                                      : null,
                              onOpenReservations:
                                  canAccessReservations
                                      ? () => _resolve(
                                        context,
                                        WebNavigationDestination
                                            .operationsReservations,
                                      )
                                      : null,
                            ),
                          ],
                        ] else if (initialLoading)
                          _WorkspaceHomeLoading(compact: narrow)
                        else if (initialError)
                          _WorkspaceHomeError(onRetry: provider.reload)
                        else if (home != null || !autorizacoes.podeVerMeuDia) ...<Widget>[
                          if (isAdminUser) ...<Widget>[
                            _WorkspaceHomeSection(
                              id: 'quick-actions',
                              title: _text(
                                context,
                                'workspaceHome.section.quickActions',
                                'Ações rápidas',
                              ),
                              icon: Icons.flash_on_outlined,
                              child: _QuickActions(
                                permissions:
                                    WebNavigationPermissionAdapter.permissionsFor(
                                      autorizacoes,
                                    ),
                                onNewSale:
                                    () => _resolve(
                                      context,
                                      WebNavigationDestination
                                          .operationsPointOfSale,
                                    ),
                                onNewTechnicalService:
                                    widget.onNovoAtendimentoTecnico,
                                onOpenCash:
                                    () => _resolve(
                                      context,
                                      WebNavigationDestination.cash,
                                    ),
                                onOpenFinancialAgenda:
                                    () => _resolve(
                                      context,
                                      WebNavigationDestination.financialAgenda,
                                    ),
                              ),
                            ),
                          ],
                          if (!isSuperUser && !isAdminUser)
                            _WorkspaceHomeNoData(
                              keySuffix: 'restricted-profile',
                              height: 128,
                              text: _text(
                                context,
                                'workspaceHome.empty.profile',
                                'Nenhum bloco da home está disponível para o seu perfil.',
                              ),
                            ),
                        ],
                      ],
                    ),
                  )),
                ),
              );
            },
          );
        },
      ),
    );
  }

  void _resolve(BuildContext context, WebNavigationDestination destination) {
    final WebNavigationResolutionResult result = widget.resolver.resolve(
      destination,
    );
    if (result.handled) {
      return;
    }

    final ScaffoldMessengerState? messenger = ScaffoldMessenger.maybeOf(
      context,
    );
    messenger?.hideCurrentSnackBar();
    messenger?.showSnackBar(
      SnackBar(
        content: Text(
          _text(
            context,
            'web.navigation.unavailable',
            'Destino indisponível nesta versão.',
          ),
        ),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }
}

class _WorkspaceHomeViewSwitch extends StatelessWidget {
  const _WorkspaceHomeViewSwitch({
    required this.selected,
    required this.onChanged,
  });

  final _WorkspaceHomeView selected;
  final ValueChanged<_WorkspaceHomeView> onChanged;

  @override
  Widget build(BuildContext context) {
    final WebThemeTokens tokens = WebThemeTokens.of(context);
    return Semantics(
      label: context.t(
        'workspaceHome.viewSelector',
        fallback: 'Selecionar visão da tela inicial',
      ),
      child: Container(
        padding: const EdgeInsets.all(5),
        decoration: BoxDecoration(
          color: tokens.surfaceMuted,
          borderRadius: BorderRadius.circular(14),
          border: Border.all(color: tokens.cardBorder),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            _WorkspaceHomeViewButton(
              key: const Key('workspace-home-operational-view'),
              selected: selected == _WorkspaceHomeView.operational,
              icon: Icons.dashboard_outlined,
              label: context.t(
                'workspaceHome.view.operational',
                fallback: 'Operacional',
              ),
              onTap: () => onChanged(_WorkspaceHomeView.operational),
            ),
            const SizedBox(width: 4),
            _WorkspaceHomeViewButton(
              key: const Key('workspace-home-performance-view'),
              selected: selected == _WorkspaceHomeView.performance,
              icon: Icons.insights_outlined,
              label: context.t(
                'workspaceHome.view.performance',
                fallback: 'Desempenho',
              ),
              onTap: () => onChanged(_WorkspaceHomeView.performance),
            ),
          ],
        ),
      ),
    );
  }
}

class _WorkspaceHomeViewButton extends StatelessWidget {
  const _WorkspaceHomeViewButton({
    super.key,
    required this.selected,
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final bool selected;
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final WebThemeTokens tokens = WebThemeTokens.of(context);
    final bool reduceMotion =
        MediaQuery.disableAnimationsOf(context) ||
        MediaQuery.accessibleNavigationOf(context);
    return Material(
      color: selected ? tokens.surface : Colors.transparent,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: AnimatedContainer(
          duration:
              reduceMotion ? Duration.zero : WebThemeTokens.transitionDuration,
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 9),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              color: selected ? tokens.selectedBorder : Colors.transparent,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Icon(
                icon,
                size: 18,
                color:
                    selected
                        ? Theme.of(context).colorScheme.primary
                        : tokens.secondaryText,
              ),
              const SizedBox(width: 8),
              Text(
                label,
                style: TextStyle(
                  color: selected ? tokens.primaryText : tokens.secondaryText,
                  fontWeight: selected ? FontWeight.w900 : FontWeight.w700,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _WorkspaceHomeHeader extends StatelessWidget {
  const _WorkspaceHomeHeader({
    required this.userName,
    required this.companyName,
    required this.home,
    required this.regionalizacao,
    required this.loading,
    required this.onRefresh,
  });

  final String userName;
  final String companyName;
  final WorkspaceHomeModel? home;
  final LocaleSettingsProvider regionalizacao;
  final bool loading;
  final Future<void> Function() onRefresh;

  @override
  Widget build(BuildContext context) {
    final WorkspaceHomeModel? currentHome = home;
    final String? operationalDate =
        currentHome == null
            ? null
            : regionalizacao.formatDate(currentHome.date);

    return SixManagedWebHero(
      key: const Key('workspace-home-header'),
      page: WebHeaderAssetPage.inicio,
      icon: Icons.home_outlined,
      eyebrow: _text(context, 'workspaceHome.title', 'Meu dia no SixoApp'),
      title: _template(
        context,
        'workspaceHome.greeting',
        'Olá, {name}',
        <String, String>{'name': userName},
      ),
      subtitle: companyName,
      actions: <Widget>[
        if (operationalDate != null)
          _WorkspaceHomeMetaChip(
            icon: Icons.calendar_today_outlined,
            label: _template(
              context,
              'workspaceHome.operationalDate',
              'Hoje: {date}',
              <String, String>{'date': operationalDate},
            ),
          ),
        Tooltip(
          message: _text(
            context,
            'workspaceHome.refreshTooltip',
            'Atualizar resumo do dia',
          ),
          child: OutlinedButton.icon(
            style: _homeOutlinedButtonStyle(context: context),
            onPressed: loading ? null : onRefresh,
            icon:
                loading
                    ? SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Theme.of(context).colorScheme.primary,
                      ),
                    )
                    : const Icon(Icons.refresh_rounded, size: 18),
            label: Text(_text(context, 'common.refresh', 'Atualizar')),
          ),
        ),
      ],
    );
  }
}

class _WorkspaceHomeMetaChip extends StatelessWidget {
  const _WorkspaceHomeMetaChip({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final WebThemeTokens tokens = WebThemeTokens.of(context);

    return Container(
      height: 38,
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: tokens.surfaceMuted,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: tokens.cardBorder),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(icon, size: 16, color: tokens.secondaryText),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodySmall?.copyWith(
                color: tokens.secondaryText,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _WorkspaceHomeLoading extends StatelessWidget {
  const _WorkspaceHomeLoading({required this.compact});

  final bool compact;

  @override
  Widget build(BuildContext context) {
    final WebThemeTokens tokens = WebThemeTokens.of(context);

    return Column(
      children: <Widget>[
        SixBackendLoading(
          backgroundColor: tokens.cardBackground,
          borderColor: tokens.cardBorder,
          presentation: SixBackendLoadingPresentation.updateBanner,
          title: _text(
            context,
            'workspaceHome.loading.title',
            'Carregando resumo do dia',
          ),
          subtitle: _text(
            context,
            'workspaceHome.loading.subtitle',
            'Buscando a situação atual desta empresa.',
          ),
          animation: SixBackendLoadingAnimation.skeletonPulse,
          leadingIcon: Icons.dashboard_customize_outlined,
        ),
      ],
    );
  }
}

class _WorkspaceHomeError extends StatelessWidget {
  const _WorkspaceHomeError({required this.onRetry});

  final Future<void> Function() onRetry;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final WebThemeTokens tokens = WebThemeTokens.of(context);
    final _HomeToneStyle tone = _homeToneStyle(
      context,
      tokens,
      _HomeTone.danger,
      baseBackground: tokens.cardBackground,
    );

    return Container(
      key: const Key('workspace-home-error'),
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: tone.background,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: tone.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Container(
            width: 38,
            height: 38,
            decoration: BoxDecoration(
              color: tone.iconBackground,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              Icons.error_outline_rounded,
              color: tone.accent,
              size: 20,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  _text(
                    context,
                    'workspaceHome.error.title',
                    'Não foi possível carregar o resumo do dia.',
                  ),
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: tokens.primaryText,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 10),
                Align(
                  alignment: Alignment.centerLeft,
                  child: FilledButton.icon(
                    style: SixWebActionStyles.primary(context),
                    onPressed: onRetry,
                    icon: const Icon(Icons.refresh_rounded),
                    label: Text(
                      _text(context, 'common.tryAgain', 'Tentar novamente'),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _WorkspaceHomeSection extends StatelessWidget {
  const _WorkspaceHomeSection({
    required this.id,
    required this.title,
    required this.icon,
    required this.child,
  });

  final String id;
  final String title;
  final IconData icon;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final WebThemeTokens tokens = WebThemeTokens.of(context);

    return Container(
      key: Key('workspace-home-section-$id'),
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: tokens.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: tokens.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Container(
                width: 34,
                height: 34,
                decoration: BoxDecoration(
                  color: _homeTint(
                    tokens.info,
                    tokens.surface,
                    Theme.of(context).brightness,
                  ),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  icon,
                  color: Theme.of(context).colorScheme.primary,
                  size: 19,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: tokens.primaryText,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          child,
        ],
      ),
    );
  }
}

class _WorkspaceHomeRoleHeader extends StatelessWidget {
  const _WorkspaceHomeRoleHeader({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final WebThemeTokens tokens = WebThemeTokens.of(context);

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            color: _homeTint(
              tokens.info,
              tokens.surface,
              Theme.of(context).brightness,
            ),
            borderRadius: BorderRadius.circular(12),
          ),
          child: Icon(
            icon,
            color: Theme.of(context).colorScheme.primary,
            size: 20,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.titleMedium?.copyWith(
                  color: tokens.primaryText,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                subtitle,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: tokens.secondaryText,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _WorkspaceHomeNoData extends StatelessWidget {
  const _WorkspaceHomeNoData({
    required this.keySuffix,
    required this.text,
    this.height = 180,
  });

  final String keySuffix;
  final String text;
  final double height;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final WebThemeTokens tokens = WebThemeTokens.of(context);
    final _HomeToneStyle toneStyle = _homeToneStyle(
      context,
      tokens,
      _HomeTone.statusNeutral,
      baseBackground: tokens.surfaceMuted,
    );

    return Container(
      key: Key('workspace-home-empty-$keySuffix'),
      width: double.infinity,
      height: height,
      alignment: Alignment.center,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: toneStyle.background,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: toneStyle.border),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(
            Icons.info_outline_rounded,
            size: 18,
            color: toneStyle.accent,
          ),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              text,
              textAlign: TextAlign.center,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: tokens.secondaryText,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _QuickActions extends StatelessWidget {
  const _QuickActions({
    required this.permissions,
    required this.onNewSale,
    required this.onNewTechnicalService,
    required this.onOpenCash,
    required this.onOpenFinancialAgenda,
  });

  final Set<WebNavigationPermission> permissions;
  final VoidCallback onNewSale;
  final VoidCallback onNewTechnicalService;
  final VoidCallback onOpenCash;
  final VoidCallback onOpenFinancialAgenda;

  @override
  Widget build(BuildContext context) {
    final empresa = context.watch<ColaboradorAutorizacoesProvider>().empresaIdCarregada;
    return OnboardingShortcuts(empresa: empresa, builder: (context, hidden) {
    final List<_QuickActionEntry> actions = <_QuickActionEntry>[
      if (!hidden.contains("VENDA") && (permissions.contains(WebNavigationPermission.podeFazerVenda) ||
          permissions.contains(WebNavigationPermission.podeReceberNoCaixa)))
        _QuickActionEntry(
          keySuffix: 'new-sale',
          icon: Icons.point_of_sale_outlined,
          label: context.t('web.navigation.operations.pos'),
          onPressed: () { OnboardingShortcuts.registrar(empresa, "VENDA"); onNewSale(); },
          primary: true,
        ),
      if (!hidden.contains("ASSISTENCIA") && context.watch<ColaboradorAutorizacoesProvider>().podeLancarAssistenciaTecnica)
        _QuickActionEntry(
          keySuffix: 'new-technical-service',
          icon: Icons.add_task_outlined,
          label: context.t('web.navigation.operations.technicalService'),
          onPressed: () { OnboardingShortcuts.registrar(empresa, "ASSISTENCIA"); onNewTechnicalService(); },
        ),
      if (!hidden.contains("CAIXA") && (permissions.contains(WebNavigationPermission.podeEstornarRecebimentos) ||
          permissions.contains(WebNavigationPermission.podeReceberNoCaixa)))
        _QuickActionEntry(
          keySuffix: 'cash',
          icon: Icons.payments_outlined,
          label: _text(context, 'workspaceHome.quickAction.cash', 'Caixa'),
          onPressed: () { OnboardingShortcuts.registrar(empresa, "CAIXA"); onOpenCash(); },
        ),
      if (!hidden.contains("FINANCEIRO_EMPRESA") && permissions.contains(WebNavigationPermission.podeAcessarFinanceiro))
        _QuickActionEntry(
          keySuffix: 'financial-agenda',
          icon: Icons.event_note_outlined,
          label: _text(
            context,
            'workspaceHome.quickAction.financialAgenda',
            'Agenda financeira',
          ),
          onPressed: () { OnboardingShortcuts.registrar(empresa, "FINANCEIRO_EMPRESA"); onOpenFinancialAgenda(); },
        ),
    ];

    if (actions.isEmpty) {
      return _WorkspaceHomeNoData(
        keySuffix: 'quick-actions',
        height: 112,
        text: _text(
          context,
          'workspaceHome.empty.quickActions',
          'Nenhuma ação rápida disponível para suas permissões.',
        ),
      );
    }

    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: <Widget>[
        for (final _QuickActionEntry action in actions)
          _QuickActionButton(action: action),
      ],
    );
    });
  }
}

class _QuickActionEntry {
  const _QuickActionEntry({
    required this.keySuffix,
    required this.icon,
    required this.label,
    required this.onPressed,
    this.primary = false,
  });

  final String keySuffix;
  final IconData icon;
  final String label;
  final VoidCallback onPressed;
  final bool primary;
}

class _QuickActionButton extends StatelessWidget {
  const _QuickActionButton({required this.action});

  final _QuickActionEntry action;

  @override
  Widget build(BuildContext context) {
    final ButtonStyle style =
        action.primary
            ? SixWebActionStyles.primary(context)
            : SixWebActionStyles.secondary(context);

    final permissao = switch (action.keySuffix) {
      'new-sale' => PermissaoColaborador.vendas,
      'new-technical-service' => PermissaoColaborador.criarOs,
      'cash' => PermissaoColaborador.receber,
      _ => null,
    };
    if (action.primary) {
      return FilledButton.icon(
        key: Key('workspace-home-quick-action-${action.keySuffix}'),
        style: style,
        onPressed: action.onPressed,
        icon: Icon(action.icon, size: 18),
        label: NovoAcesso(permissao, child: Text(action.label)),
      );
    }

    return OutlinedButton.icon(
      key: Key('workspace-home-quick-action-${action.keySuffix}'),
      style: style,
      onPressed: action.onPressed,
      icon: Icon(action.icon, size: 18),
      label: NovoAcesso(permissao, child: Text(action.label)),
    );
  }
}

enum _HomeTone {
  neutral,
  statusNeutral,
  danger,
}

@immutable
class _HomeToneStyle {
  const _HomeToneStyle({
    required this.accent,
    required this.background,
    required this.border,
    required this.iconBackground,
  });

  final Color accent;
  final Color background;
  final Color border;
  final Color iconBackground;
}

_HomeToneStyle _homeToneStyle(
  BuildContext context,
  WebThemeTokens tokens,
  _HomeTone tone, {
  Color? neutralAccent,
  Color? baseBackground,
}) {
  final Brightness brightness = Theme.of(context).brightness;
  final Color base = baseBackground ?? tokens.cardBackground;
  final Color accent = _homeAccentFor(
    context,
    tokens,
    tone,
    neutralAccent: neutralAccent,
  );
  final bool neutral =
      tone == _HomeTone.neutral || tone == _HomeTone.statusNeutral;

  return _HomeToneStyle(
    accent: accent,
    background:
        neutral
            ? base
            : _homeTint(
              accent,
              base,
              brightness,
              lightAlpha: 0.045,
              darkAlpha: 0.075,
            ),
    border:
        neutral
            ? tokens.cardBorder
            : _homeTint(
              accent,
              tokens.cardBorder,
              brightness,
              lightAlpha: 0.18,
              darkAlpha: 0.26,
            ),
    iconBackground: _homeTint(
      accent,
      base,
      brightness,
      lightAlpha: 0.09,
      darkAlpha: 0.16,
    ),
  );
}

Color _homeAccentFor(
  BuildContext context,
  WebThemeTokens tokens,
  _HomeTone tone, {
  Color? neutralAccent,
}) {
  switch (tone) {
    case _HomeTone.neutral:
      return neutralAccent ?? Theme.of(context).colorScheme.primary;
    case _HomeTone.statusNeutral:
      return tokens.statusNeutral;
    case _HomeTone.danger:
      return tokens.danger;
  }
}

Color _homeTint(
  Color accent,
  Color base,
  Brightness brightness, {
  double lightAlpha = 0.08,
  double darkAlpha = 0.14,
}) {
  return Color.alphaBlend(
    accent.withValues(
      alpha: brightness == Brightness.dark ? darkAlpha : lightAlpha,
    ),
    base,
  );
}

ButtonStyle _homeOutlinedButtonStyle({required BuildContext context}) =>
    SixWebActionStyles.secondary(context);

String _resolveUserName(BuildContext context) {
  final UsuarioModel? usuario = UsuarioProvider().usuario;
  final String nomeDeGuerra = usuario?.nomeDeGuerra.trim() ?? '';
  if (nomeDeGuerra.isNotEmpty) return nomeDeGuerra;

  final String nome = usuario?.nome.trim() ?? '';
  if (nome.isNotEmpty) return nome;

  final String email = usuario?.email.trim() ?? '';
  if (email.isNotEmpty) return email;

  return _text(context, 'workspaceHome.unknownUser', 'usuário');
}

String _resolveCompanyName(BuildContext context, EmpresaModel? empresa) {
  final String nomeFantasia = empresa?.nomeFantasia.trim() ?? '';
  if (nomeFantasia.isNotEmpty) return nomeFantasia;

  final String nomeEmpresa = empresa?.nomeEmpresa.trim() ?? '';
  if (nomeEmpresa.isNotEmpty) return nomeEmpresa;

  return _text(context, 'workspaceHome.companyFallback', 'Comércio atual');
}

String _text(BuildContext context, String key, String fallback) {
  return context.t(key, fallback: fallback);
}

String _template(
  BuildContext context,
  String key,
  String fallback,
  Map<String, String> values,
) {
  String text = _text(context, key, fallback);
  for (final MapEntry<String, String> entry in values.entries) {
    text = text.replaceAll('{${entry.key}}', entry.value);
  }
  return text;
}
