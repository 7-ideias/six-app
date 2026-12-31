import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/services/auth_service.dart';
import '../../core/services/push_navigation_service.dart';
import '../../core/services/http_client_factory.dart';
import '../../core/services/session_recovery.dart';
import '../../core/services/session_tabs.dart';
import '../../core/services/websocket_service.dart';
import '../../providers/colaborador_autorizacoes_provider.dart';
import '../services/web_authenticated_bootstrap_service.dart';
import 'session_prompt_mobile.dart';
import 'session_prompt_web.dart';

/// Outside the app navigator so that an open dialog or bottom sheet cannot
/// appear above the privacy screen. Offstage keeps unsaved forms in memory.
class SessionRecoveryGate extends StatefulWidget {
  const SessionRecoveryGate({super.key, required this.child, required this.exit});
  final Widget child;
  final Future<void> Function() exit;

  @override
  State<SessionRecoveryGate> createState() => _SessionRecoveryGateState();
}

class _SessionRecoveryGateState extends State<SessionRecoveryGate> {
  final recovery = SessionRecovery.instance;
  final auth = AuthService();
  late final SessionTabs tabs;
  Object? policy;
  (String, String)? scope;
  bool leaving = false;
  final ready = ValueNotifier<bool>(false);
  final busy = ValueNotifier<bool>(false);
  final error = ValueNotifier<String?>(null);

  @override
  void initState() {
    super.initState();
    tabs = SessionTabs(() {
      if (mounted && ready.value && !busy.value && recovery.blocked.value) {
        unawaited(_confirm(null));
      }
    });
    recovery.blocked.addListener(_changed);
    if (recovery.blocked.value) _changed();
  }

  @override
  void dispose() {
    recovery.blocked.removeListener(_changed);
    tabs.dispose();
    ready.dispose();
    busy.dispose();
    error.dispose();
    super.dispose();
  }

  bool current(int id) => mounted && recovery.generation == id && recovery.blocked.value;

  void _changed() {
    if (!recovery.blocked.value) return;
    FocusManager.instance.primaryFocus?.unfocus();
    ready.value = false;
    busy.value = false;
    error.value = null;
    scope = AuthService.operatorScope.value;
    policy = context.read<ColaboradorAutorizacoesProvider>().recoveryPolicy;
    unawaited(_choose(recovery.generation));
    disconnectStomp();
  }

  Future<void> _choose(int id) async {
    final enabled = await SessionRecovery.enabled(createHttpClient());
    if (!current(id)) return;
    if (!enabled || scope == null || policy == null || (await auth.getUserEmail()) == null) {
      if (current(id)) await _exit();
      return;
    }
    if (current(id)) ready.value = true;
  }

  Future<void> _exit() async {
    if (leaving) return;
    leaving = true;
    busy.value = true;
    final id = recovery.generation;
    try {
      WebAuthenticatedBootstrapService().clearInMemorySession(context);
      if (kIsWeb) {
        // Clear any HttpOnly cookie issued during an abandoned confirmation.
        await auth.logout();
      } else {
        await auth.clearLocalSession();
      }
      if (!current(id)) return;
      await widget.exit();
    } catch (_) {
      if (current(id)) {
        ready.value = true;
        error.value = 'session.retry';
      }
    } finally {
      leaving = false;
      if (mounted) busy.value = false;
    }
  }

  Future<void> _confirm(String? password) async {
    if (busy.value || !ready.value || !recovery.blocked.value) return;
    final id = recovery.generation;
    final access = context.read<ColaboradorAutorizacoesProvider>();
    busy.value = true;
    error.value = null;
    try {
      if (password == null) {
        // A tab signal only triggers server validation. It never unlocks the UI.
        await recovery.validate(auth.refreshToken);
      } else if (!await auth.confirmIdentity(password)) {
        if (current(id)) error.value = 'session.invalid';
        return;
      }
      if (!current(id)) return;
      await recovery.validate(() => access.carregarAutorizacoesDoUsuarioLogado(force: true));
      if (!current(id)) return;
      if (!access.autorizacoesCarregadasComSucesso && access.ultimaFalha != null) {
        error.value = 'session.retry';
        return;
      }
      if (!SessionRecovery.canResume(
        expected: scope, actual: AuthService.operatorScope.value,
        validatedUser: access.idUnicoDoUsuarioCarregado,
        validatedCompany: access.empresaIdCarregada,
        previousPolicy: policy, currentPolicy: access.recoveryPolicy,
      )) {
        await _exit();
        return;
      }
      recovery.finish(recovered: true);
      if (!kIsWeb) PushNavigationService().resumeAfterUnlock();
      if (password != null) tabs.recovered();
      unawaited(reconnectStomp().catchError((Object _) {}));
    } on AuthRefreshException {
      if (current(id) && password != null) await _exit();
    } catch (_) {
      if (current(id)) error.value = 'session.retry';
    } finally {
      if (mounted) busy.value = false;
    }
  }

  @override
  Widget build(BuildContext context) => ValueListenableBuilder<bool>(
    valueListenable: recovery.blocked,
    child: widget.child,
    builder: (context, locked, child) => Stack(fit: StackFit.expand, children: [
      ExcludeFocus(excluding: locked, child: Offstage(offstage: locked, child: child)),
      if (locked)
        Navigator(onGenerateRoute: (_) => MaterialPageRoute<void>(
          builder: (_) => PopScope(canPop: false, child: ListenableBuilder(
            listenable: Listenable.merge([ready, busy, error]),
            builder: (context, _) {
              if (!ready.value) {
                return const Scaffold(body: Center(child: CircularProgressIndicator()));
              }
              return kIsWeb
                  ? SessionPromptWeb(confirm: _confirm, exit: _exit, busy: busy.value, error: error.value)
                  : SessionPromptMobile(confirm: _confirm, exit: _exit, busy: busy.value, error: error.value);
            },
          )),
        )),
    ]),
  );
}
