import '../../core/services/session_recovery.dart';
import 'package:sixpos/presentation/components/mobile/mobile_commerce_switch.dart';
import '../../core/services/billing_http_client.dart';
import '../../core/services/auth_service.dart';
import '../../core/services/operator_lock.dart';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/services/mobile_session_restoration_service.dart';
import '../../core/services/firebase_push_notification_service.dart';
import '../../core/services/notificacao_service.dart';
import '../../core/services/push_destination_resolver.dart';
import '../../core/services/push_navigation_service.dart';
import '../../core/services/billing_return_service.dart';
import '../../core/services/agenda_email_link_service.dart';
import 'agenda_financeira_mobile_screen.dart';
import 'subscription_mobile_screen.dart';
import '../../core/ui/app_feedback.dart';
import '../../core/services/websocket_service.dart';
import '../../data/models/streak_models.dart';
import '../../providers/locale_settings_provider.dart';
import '../../providers/streak_provider.dart';
import '../navigation/mobile_navigation_controller.dart';
import 'auth_entry_mobile.dart';
import 'atendimentos_tecnicos_mobile_screen.dart';
import 'clientes_usuario_mobile_screen.dart';
import 'chat_suporte_mobile_screen.dart';
import '../components/nav_bar_mobile.dart';
import '../components/central_autorizacoes.dart' show mensagemCentral;
import 'notificacoes_mobile_screen.dart';
import 'vendas_nao_liquidadas_mobile_screen.dart';

class MobileMainShell extends StatefulWidget {
  const MobileMainShell({
    super.key,
    this.initialIndex = MobileNavigationController.dashIndex,
  }) : assert(
         initialIndex >= MobileNavigationController.firstIndex &&
             initialIndex <= MobileNavigationController.lastIndex,
       );

  final int initialIndex;

  @override
  State<MobileMainShell> createState() => _MobileMainShellState();
}

class _MobileMainShellState extends State<MobileMainShell>
    with SingleTickerProviderStateMixin, WidgetsBindingObserver {
  static const Duration _transitionDuration = Duration(milliseconds: 340);
  static const Curve _transitionCurve = Curves.easeOutQuart;
  static const double _slideDistance = 12;

  late final MobileNavigationController _navigationController;
  late final AnimationController _transitionController;
  late final Animation<double> _entryAnimation;
  late final List<Widget?> _pages;
  late final PushNavigationExecutor _pushNavigationExecutor;
  late int _selectedIndex;
  int _transitionDirection = 0;
  final NotificacaoService _notificacaoService = NotificacaoService();
  final MobileSessionRestorationService _sessionRestorationService =
      MobileSessionRestorationService();
  String? _ultimaNotificacaoExibidaId;
  bool _restoringSessionAfterResume = false;
  bool _resumingRealtimeSession = false;
  bool _redirectingToLogin = false;
  Route<void>? _agendaLinkRoute;

  @override
  void initState() {
    super.initState();
    SessionRecovery.instance.surfaces.add(this);

    _navigationController = MobileNavigationController(
      initialIndex: widget.initialIndex,
    );
    _transitionController = AnimationController(
      vsync: this,
      duration: _transitionDuration,
      value: 1,
    );
    _entryAnimation = CurvedAnimation(
      parent: _transitionController,
      curve: _transitionCurve,
    );
    _pushNavigationExecutor = _executePushNavigation;
    _pages = List<Widget?>.filled(MobileNavigationController.lastIndex + 1, null);
    _pages[widget.initialIndex] = NavBarMobile.pageFor(widget.initialIndex);
    _selectedIndex = widget.initialIndex;
    _ultimaNotificacaoExibidaId = _notificacaoService.ultimaNotificacao?.id;

    WidgetsBinding.instance.addObserver(this);
    _navigationController.addListener(_onNavigationChanged);
    _notificacaoService.addListener(_onNotificacoesChanged);
    BillingReturnService.instance.addListener(_onBillingReturn);
    _onBillingReturn();
    AgendaEmailLinkService.instance.addListener(_onAgendaEmailLink);
    _onAgendaEmailLink();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      PushNavigationService().bindExecutor(_pushNavigationExecutor, guard: _preparePush);
      _registrarOfensivaMobile();
      unawaited(_resumeRealtimeSession(initial: true));
    });
  }

  @override
  void dispose() {
    SessionRecovery.instance.surfaces.remove(this);
    AgendaEmailLinkService.instance.removeListener(_onAgendaEmailLink);
    BillingReturnService.instance.removeListener(_onBillingReturn);
    WidgetsBinding.instance.removeObserver(this);
    _navigationController.removeListener(_onNavigationChanged);
    _notificacaoService.removeListener(_onNotificacoesChanged);
    PushNavigationService().unbindExecutor(_pushNavigationExecutor);
    disconnectStomp();
    _navigationController.dispose();
    _transitionController.dispose();
    super.dispose();
  }

  void _onAgendaEmailLink() {
    final links = AgendaEmailLinkService.instance;
    if (!links.pending) return;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || _redirectingToLogin || _restoringSessionAfterResume) {
        return;
      }
      if (WidgetsBinding.instance.lifecycleState != AppLifecycleState.resumed) {
        return;
      }
      if (!links.take()) return;
      if (_agendaLinkRoute?.isCurrent ?? false) return;
      final route = MaterialPageRoute<void>(
        settings: const RouteSettings(name: AgendaEmailLinkService.path),
        builder: (_) => const AgendaFinanceiraMobileScreen(),
      );
      _agendaLinkRoute = route;
      Navigator.of(context).push(route).whenComplete(() {
        if (identical(_agendaLinkRoute, route)) _agendaLinkRoute = null;
      });
    });
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  void _onBillingReturn() {
    // Existing billing panels get first chance to consume the event.
    // This shell is only mounted after the normal authentication/bootstrap.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || BillingReturnService.instance.pending == null) return;
      final result = BillingReturnService.instance.take()!;
      Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder: (_) => SubscriptionMobileScreen(initialReturn: result),
        ),
      );
    });
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      unawaited(_handleAppResumed());
      return;
    }

    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached) {
      disconnectStomp();
    }
  }

  Future<void> _handleAppResumed() async {
    if (SessionRecovery.instance.signingIn || SessionRecovery.instance.blocked.value || _restoringSessionAfterResume || _redirectingToLogin) {
      return;
    }

    final MobileSessionRestorationResult restoration;
    _restoringSessionAfterResume = true;
    try {
      restoration = await _sessionRestorationService.restore();
    } finally {
      _restoringSessionAfterResume = false;
    }
    if (!mounted || _redirectingToLogin) return;

    if (SessionRecovery.instance.signingIn || SessionRecovery.instance.blocked.value) return;
    switch (restoration.status) {
      case MobileSessionRestorationStatus.restored:
        _onAgendaEmailLink();
        await _resumeRealtimeSession();
        await _registrarOfensivaMobile();
        return;
      case MobileSessionRestorationStatus.temporaryFailure:
        debugPrint(
          '[MobileMainShell] Sessão preservada após falha temporária: '
          '${restoration.error}',
        );
        _onAgendaEmailLink();
        PushNavigationService().resumeAfterUnlock();
        unawaited(_resumeRealtimeSession());
        return;
      case MobileSessionRestorationStatus.noStoredSession:
      case MobileSessionRestorationStatus.invalidSession:
        _goToLogin();
        return;
    }
  }

  Future<void> _resumeRealtimeSession({bool initial = false}) async {
    if (_redirectingToLogin) return;
    unawaited(initial ? connectStomp() : reconnectStomp());
    if (_resumingRealtimeSession) return;
    _resumingRealtimeSession = true;
    try {
      await FirebasePushNotificationService().syncTokenForLoggedUser();
    } catch (error) {
      debugPrint(
        '[MobileMainShell] Falha temporaria ao retomar comunicacao: $error',
      );
    } finally {
      _resumingRealtimeSession = false;
    }
  }

  void _goToLogin() {
    if (!mounted || _redirectingToLogin) {
      return;
    }

    _redirectingToLogin = true;
    Navigator.of(context, rootNavigator: true).pushAndRemoveUntil<void>(
      MaterialPageRoute<void>(builder: (_) => const AuthEntryMobile()),
      (Route<dynamic> route) => false,
    );
  }

  void _onNavigationChanged() {
    final int index = _navigationController.value;
    if (index == _selectedIndex) return;

    _pages[index] ??= NavBarMobile.pageFor(index);

    if (!mounted) return;

    _selectPage(index);
  }

  void _selectPage(int index) {
    setState(() {
      _transitionDirection = (index - _selectedIndex).sign;
      _selectedIndex = index;
    });
    _transitionController.forward(from: 0);
  }

  void _onNotificacoesChanged() {
    if (!mounted) {
      return;
    }

    final SixNotificationEvent? notificacaoAtual =
        _notificacaoService.ultimaNotificacao;
    final String? mensagem = notificacaoAtual == null ? null : mensagemCentral(context, notificacaoAtual).trim();
    if (notificacaoAtual == null ||
        mensagem == null ||
        mensagem.isEmpty ||
        notificacaoAtual.id == _ultimaNotificacaoExibidaId) {
      return;
    }

    _ultimaNotificacaoExibidaId = notificacaoAtual.id;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      AppFeedback.show(mensagem);
    });
  }

  Future<void> _registrarOfensivaMobile() async {
    if (!mounted) {
      return;
    }
    final String timezone = context.read<LocaleSettingsProvider>().timeZone;
    await context.read<StreakProvider>().registerActivity(
      platform: StreakPlatform.mobile,
      timezone: timezone,
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Resume a cross-company tap only after the active operation has closed.
    if (ModalRoute.of(context)?.isCurrent == true) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) PushNavigationService().resumeAfterUnlock();
      });
    }
  }

  Future<PushReadiness> _preparePush(PushNavigationIntent intent) async {
    if (!mounted || _redirectingToLogin) return PushReadiness.defer;
    final payload = intent.payload;
    if (!payload.containsKey('notificationRecipient')) return PushReadiness.ready;
    final inbox = _notificacaoService.inbox;
    if (inbox == null || !inbox.belongsToAccount(payload)) return PushReadiness.discard;
    if (payload['supportAgent'] == '1' &&
        payload['destination'] == 'support.chat' &&
        payload['notificationRecipient'] == inbox.user) {
      return PushReadiness.ready;
    }
    if (inbox.acceptsPush(payload)) return PushReadiness.ready;
    if (ModalRoute.of(context)?.isCurrent != true ||
        paymentRequiredCompany.value != null) {
      return PushReadiness.defer;
    }
    final target = payload['notificationCompany'] as String;
    final revision = AuthService.sessionRevision;
    final memberships = MobileMemberships();
    try {
      if (!await memberships.refresh(force: true)) return PushReadiness.defer;
      if (!mounted || revision != AuthService.sessionRevision ||
          !identical(inbox, _notificacaoService.inbox) ||
          OperatorLock.instance.blocked || ModalRoute.of(context)?.isCurrent != true) {
        return PushReadiness.defer;
      }
      if (!memberships.choices(inbox.company).any((c) => c.idUnicoDaEmpresa == target)) {
        return PushReadiness.discard;
      }
      await showCommerceSwitch(context, memberships, pushTarget: target);
      // Only the next authenticated shell may execute the pending intent.
      return AuthService.operatorScope.value == (inbox.user, target)
          ? PushReadiness.defer : PushReadiness.discard;
    } finally {
      memberships.dispose();
    }
  }

  Future<void> _executePushNavigation(ResolvedPushNavigation navigation) async {
    if (!mounted || _redirectingToLogin) {
      throw StateError('Mobile shell indisponivel para push.');
    }

    if (navigation.destination == PushNavigationDestination.subscription &&
        paymentRequiredCompany.value != null) {
      final company = navigation.payload['idUnicoDaEmpresa']?.toString();
      final campaign = navigation.payload['campaignId']?.toString();
      if (company != null && campaign != null) {
        paymentRequiredCampaignId = campaign;
        paymentRequiredCompany.value = null;
        paymentRequiredCompany.value = company;
        return;
      }
    }

    final PushNavigationShellTab? shellTab = navigation.shellTab;
    if (shellTab != null) {
      final int targetIndex = _tabIndexFor(shellTab);
      if (_navigationController.value != targetIndex) {
        _navigationController.select(targetIndex);
        await _waitForNextFrame();
      }
    }

    final NavigatorState? navigator =
        PushNavigationService.navigatorKey.currentState;
    if (navigator == null) {
      throw StateError('Navigator global indisponivel para push.');
    }

    await navigator.push<void>(
      MaterialPageRoute<void>(
        settings: RouteSettings(name: navigation.destinationKey),
        builder: (_) => _pageForNavigation(navigation),
      ),
    );
  }

  int _tabIndexFor(PushNavigationShellTab shellTab) {
    switch (shellTab) {
      case PushNavigationShellTab.dash:
        return MobileNavigationController.dashIndex;
      case PushNavigationShellTab.management:
        return MobileNavigationController.peopleIndex;
      case PushNavigationShellTab.service:
        return MobileNavigationController.serviceIndex;
    }
  }

  Widget _pageForNavigation(ResolvedPushNavigation navigation) {
    switch (navigation.destination) {
      case PushNavigationDestination.subscription:
        return SubscriptionMobileScreen(
          companyId: navigation.payload['idUnicoDaEmpresa']?.toString(),
          campaignId: navigation.payload['campaignId']?.toString(),
        );
      case PushNavigationDestination.notificationsInbox:
        return const NotificacoesMobileScreen();
      case PushNavigationDestination.supportChat:
        final Map<String, dynamic> payload = navigation.payload;
        return ChatSuporteMobileScreen(
          abrirCentral: payload['supportAgent'] == '1',
          assumirInicial: payload['supportAgent'] == '1' && payload['takeOnOpen'] == true,
          idConversaInicial:
              payload['conversationId']?.toString() ??
              payload['entityId']?.toString(),
          idEmpresaInicial: payload['idUnicoDaEmpresa']?.toString(),
        );
      case PushNavigationDestination.salesPending:
        return const VendasNaoLiquidadasMobileScreen();
      case PushNavigationDestination.technicalOrders:
        return AtendimentosTecnicosMobileScreen(
          initialFeedbackMessage: navigation.intent.feedbackMessage,
        );
      case PushNavigationDestination.customersList:
        return const ClientesUsuarioMobileScreen();
    }
  }

  Future<void> _waitForNextFrame() {
    final Completer<void> completer = Completer<void>();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      completer.complete();
    });
    return completer.future;
  }

  @override
  Widget build(BuildContext context) {
    final MediaQueryData mediaQuery = MediaQuery.of(context);
    final bool reduceMotion =
        mediaQuery.disableAnimations || mediaQuery.accessibleNavigation;

    return ChangeNotifierProvider(
      create: (_) => MobileMemberships()..refresh(),
      child: MobileNavigationScope(
        controller: _navigationController,
        child: reduceMotion
            ? _buildIndexedPages()
            : AnimatedBuilder(
                animation: _entryAnimation,
                child: _buildIndexedPages(),
                builder: (BuildContext context, Widget? child) {
                  final double progress = _entryAnimation.value;
                  final double dx =
                      (1 - progress) * _slideDistance * _transitionDirection;

                  return Transform.translate(offset: Offset(dx, 0), child: child);
                },
              ),
      ),
    );
  }

  Widget _buildIndexedPages() {
    return MobileTabStack(selected: _selectedIndex, pages: _pages);
  }
}

class MobileTabStack extends StatelessWidget {
  const MobileTabStack({super.key, required this.selected, required this.pages});

  final int selected;
  final List<Widget?> pages;

  @override
  Widget build(BuildContext context) {
    return IndexedStack(
      index: selected,
      children: List<Widget>.generate(
        pages.length,
        // Each retained Scaffold receives the same root SnackBar. Only the
        // visible tab may contribute heroes during a route transition.
        (int index) => HeroMode(
          enabled: index == selected,
          child: pages[index] ?? const SizedBox.shrink(),
        ),
      ),
    );
  }
}
