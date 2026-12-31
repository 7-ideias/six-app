import '../navigation/web_logout.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../l10n/six_i18n.dart';
import '../../core/utils/browser_location.dart';
import '../../core/services/auth_service.dart';
import '../../core/services/billing_http_client.dart';
import '../auth/web_auth_gate_controller.dart';
import '../components/login_company_web_dialog.dart';
import '../components/six_web_splash_scene.dart';
import '../../providers/onboarding_inicial_provider.dart';
import 'onboarding_inicial_web_page.dart';
import '../../core/services/session_recovery.dart';
import '../services/web_authenticated_bootstrap_service.dart';
import '../theme/web_theme_tokens.dart';

class WebAuthGate extends StatefulWidget {
  const WebAuthGate({
    super.key,
    required this.child,
    this.requestedLocation,
    this.controller,
    this.unauthenticatedChild,
  });

  final Widget child;
  final Widget? unauthenticatedChild;
  final String? requestedLocation;
  final WebAuthGateController? controller;

  @override
  State<WebAuthGate> createState() => _WebAuthGateState();
}

class _WebAuthGateState extends State<WebAuthGate> {
  WebAuthGateController? _controller;
  bool _ownsController = false;
  bool _redirectScheduled = false;
  bool _started = false;

  WebAuthGateController get _activeController => _controller!;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!kIsWeb) {
      return;
    }
    _ensureController();
    _startOnce();
  }

  @override
  void didUpdateWidget(covariant WebAuthGate oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!kIsWeb) {
      return;
    }
    if (oldWidget.controller != widget.controller ||
        oldWidget.requestedLocation != widget.requestedLocation) {
      _disposeOwnedController();
      _controller = null;
      _ownsController = false;
      _redirectScheduled = false;
      _started = false;
      _ensureController();
      _startOnce();
    }
  }

  @override
  void dispose() {
    SessionRecovery.instance.surfaces.remove(this);
    _disposeOwnedController();
    super.dispose();
  }

  void _ensureController() {
    if (_controller != null) {
      return;
    }

    _controller =
        widget.controller ??
        WebAuthGateController(
          session: AuthServiceWebAuthGateSession(),
          bootstrap: _BuildContextWebAuthGateBootstrap(context),
          requestedLocation: _requestedLocation(),
        );
    _ownsController = widget.controller == null;
    _controller!.addListener(_onControllerChanged);
  }

  void _disposeOwnedController() {
    final WebAuthGateController? controller = _controller;
    if (controller == null) {
      return;
    }
    controller.removeListener(_onControllerChanged);
    if (_ownsController) {
      controller.dispose();
    }
  }

  void _startOnce() {
    if (_started) {
      return;
    }
    _started = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }
      _activeController.start();
    });
  }

  String _requestedLocation() {
    final String? explicit = widget.requestedLocation;
    if (explicit != null && explicit.trim().isNotEmpty) {
      return explicit;
    }

    final String? routeName = ModalRoute.of(context)?.settings.name;
    if (routeName != null && routeName.trim().isNotEmpty) {
      return routeName;
    }

    return Uri.base.hasQuery
        ? '${Uri.base.path}?${Uri.base.query}'
        : Uri.base.path;
  }

  void _onControllerChanged() {
    if (!mounted) {
      return;
    }

    if (_activeController.status == WebAuthGateStatus.unauthenticated &&
        widget.unauthenticatedChild == null) {
      _scheduleLoginRedirect();
      return;
    }

    setState(() {});
  }

  void _scheduleLoginRedirect() {
    if (_redirectScheduled) {
      return;
    }
    _redirectScheduled = true;

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) {
        return;
      }

      if (replaceBrowserLocation(_activeController.loginRoute)) {
        return;
      }

      Navigator.of(context).pushNamedAndRemoveUntil(
        _activeController.loginRoute,
        (Route<dynamic> route) => false,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    if (!kIsWeb) {
      return widget.child;
    }

    final WebAuthGateStatus status = _activeController.status;
    if (status == WebAuthGateStatus.authenticated) {
      SessionRecovery.instance.surfaces.add(this);
    } else {
      SessionRecovery.instance.surfaces.remove(this);
    }
    return AnimatedSwitcher(
      duration:
          MediaQuery.disableAnimationsOf(context) ||
                  MediaQuery.accessibleNavigationOf(context)
              ? Duration.zero
              : const Duration(milliseconds: 220),
      switchInCurve: Curves.easeOut,
      switchOutCurve: Curves.easeIn,
      child: switch (status) {
        WebAuthGateStatus.authenticated =>
          widget.unauthenticatedChild != null
              ? widget.child
              : _authenticatedContent(),
        WebAuthGateStatus.unauthenticated
            when widget.unauthenticatedChild != null =>
          widget.unauthenticatedChild!,
        WebAuthGateStatus.temporaryError => _WebAuthGateTemporaryError(
          key: const ValueKey<String>('web-auth-gate-temporary-error'),
          onRetry: _activeController.retry,
        ),
        WebAuthGateStatus.initializing ||
        WebAuthGateStatus.checkingSession ||
        WebAuthGateStatus.restoringSession ||
        WebAuthGateStatus.bootstrapping ||
        WebAuthGateStatus.unauthenticated => Scaffold(
          key: const ValueKey<String>('web-auth-gate-loading'),
          body: SixWebSplashScene(
            subtitle: context.t(
              'splash.validatingSession',
              fallback: 'Validando sua sessão...',
            ),
          ),
        ),
      },
    );
  }

  Widget _authenticatedContent() {
    if (paymentRequiredCompany.value != null) return const SizedBox.shrink();
    final OnboardingInicialProvider onboarding =
        context.watch<OnboardingInicialProvider>();
    if (onboarding.precisaFazerOnboarding) {
      return OnboardingInicialWebPage(
        key: const ValueKey<String>('initial-onboarding-web'),
        onCompleted: () {
          if (mounted) setState(() {});
        },
      );
    }
    if (Uri.base.path.startsWith('/app/onboarding/')) {
      setOnboardingBrowserStep(null);
    }
    return widget.child;
  }
}

class _BuildContextWebAuthGateBootstrap implements WebAuthGateBootstrap {
  _BuildContextWebAuthGateBootstrap(
    this.context, {
    WebAuthenticatedBootstrapService? service,
  }) : _service = service ?? WebAuthenticatedBootstrapService();

  final BuildContext context;
  final WebAuthenticatedBootstrapService _service;

  @override
  Future<void> bootstrap({bool force = false}) async {
    final choosingCompany = await AuthService().getEmpresaId() == null;
    if (!context.mounted) return;
    if (choosingCompany && !await showLoginCompanyWebDialog(context)) {
      if (context.mounted) await cancelWebLoginSelection(context);
      throw const WebLoginSelectionCancelled();
    }
    if (!context.mounted || paymentRequiredCompany.value != null) return;
    await _service.bootstrap(context, force: force || choosingCompany);
  }

  @override
  void reset() {
    _service.clearInMemorySession(context);
  }
}

class _WebAuthGateTemporaryError extends StatelessWidget {
  const _WebAuthGateTemporaryError({super.key, required this.onRetry});

  final VoidCallback onRetry;

  @override
  Widget build(BuildContext context) {
    final WebThemeTokens tokens = WebThemeTokens.of(context);
    final ColorScheme colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      backgroundColor: tokens.workspaceBackground,
      body: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 440),
          child: Container(
            margin: const EdgeInsets.all(24),
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: tokens.cardBackground,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: tokens.cardBorder),
              boxShadow: <BoxShadow>[
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.08),
                  blurRadius: 22,
                  offset: const Offset(0, 10),
                ),
              ],
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Container(
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    color: tokens.warning.withValues(alpha: 0.12),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(
                    Icons.wifi_off_rounded,
                    color: tokens.warning,
                    size: 24,
                  ),
                ),
                const SizedBox(height: 18),
                Text(
                  context.t(
                    'webAuthGate.temporaryError.title',
                    fallback: 'Não foi possível validar sua sessão',
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: Theme.of(context).textTheme.titleLarge?.copyWith(
                    color: tokens.primaryText,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  context.t(
                    'webAuthGate.temporaryError.message',
                    fallback:
                        'Verifique sua conexão ou aguarde o backend responder e tente novamente.',
                  ),
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: tokens.secondaryText,
                    height: 1.45,
                  ),
                ),
                const SizedBox(height: 20),
                Align(
                  alignment: Alignment.centerRight,
                  child: FilledButton.icon(
                    onPressed: onRetry,
                    icon: const Icon(Icons.refresh_rounded, size: 18),
                    label: Text(
                      context.t(
                        'common.tryAgain',
                        fallback: 'Tentar novamente',
                      ),
                    ),
                    style: FilledButton.styleFrom(
                      backgroundColor: colorScheme.primary,
                      foregroundColor: colorScheme.onPrimary,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 18,
                        vertical: 14,
                      ),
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
