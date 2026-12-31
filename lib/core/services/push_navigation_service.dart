import 'package:sixpos/core/services/session_recovery.dart';
import 'package:sixpos/core/services/operator_lock.dart';
import 'package:sixpos/presentation/components/central_autorizacoes.dart';
import 'dart:async';

import 'package:flutter/widgets.dart';

import 'push_destination_resolver.dart';

enum PushReadiness { ready, defer, discard }

typedef PushGuard = Future<PushReadiness> Function(PushNavigationIntent intent);

typedef PushNavigationExecutor =
    FutureOr<void> Function(ResolvedPushNavigation navigation);

class PushNavigationService {
  PushNavigationService._internal({PushDestinationResolver? resolver})
    : _resolver = resolver ?? const PushDestinationResolver();

  factory PushNavigationService() => _instance;

  @visibleForTesting
  PushNavigationService.test({PushDestinationResolver? resolver})
    : _resolver = resolver ?? const PushDestinationResolver();

  static final PushNavigationService _instance =
      PushNavigationService._internal();

  static final GlobalKey<NavigatorState> navigatorKey =
      GlobalKey<NavigatorState>();

  final PushDestinationResolver _resolver;

  PushNavigationExecutor? _executor;
  PushGuard? _guard;

  void clearAccount() {
    _pendingIntent = null;
    _lastHandledIntentKey = null;
  }

  PushNavigationIntent? _pendingIntent;
  String? _lastHandledIntentKey;
  bool _dispatching = false;

  @visibleForTesting
  PushNavigationIntent? get pendingIntent => _pendingIntent;

  @visibleForTesting
  String? get lastHandledIntentKey => _lastHandledIntentKey;

  Future<void> handlePayload(
    Map<String, dynamic> payload, {
    PushNavigationSource source = PushNavigationSource.firebaseNotificationTap,
    int? notificationId,
  }) {
    return enqueueIntent(
      PushNavigationIntent(
        payload: payload,
        source: source,
        notificationId: notificationId,
      ),
    );
  }

  Future<void> enqueueIntent(PushNavigationIntent intent) async {
    final String dedupKey = intent.dedupKey;
    if (_pendingIntent?.dedupKey == dedupKey ||
        _lastHandledIntentKey == dedupKey) {
      return;
    }

    _pendingIntent = intent;
    await _dispatchPendingIfPossible();
  }

  void bindExecutor(PushNavigationExecutor executor, {PushGuard? guard}) {
    _guard = guard;
    _executor = executor;
    unawaited(_dispatchPendingIfPossible());
  }

  void unbindExecutor(PushNavigationExecutor executor) {
    if (identical(_executor, executor)) {
      _executor = null;
      _guard = null;
    }
  }

  @visibleForTesting
  void reset() {
    _executor = null;
    _guard = null;
    _pendingIntent = null;
    _lastHandledIntentKey = null;
    _dispatching = false;
  }

  void resumeAfterUnlock() => unawaited(_dispatchPendingIfPossible());

  Future<void> _dispatchPendingIfPossible() async {
    if (SessionRecovery.instance.blocked.value || OperatorLock.instance.blocked) return;
    if (_dispatching) {
      return;
    }

    final PushNavigationExecutor? executor = _executor;
    final PushNavigationIntent? intent = _pendingIntent;
    if (executor == null || intent == null) {
      return;
    }

    if (_lastHandledIntentKey == intent.dedupKey) {
      _pendingIntent = null;
      return;
    }

    _dispatching = true;

    try {
      final guard = _guard;
      if (guard != null) {
        final result = await guard(intent);
        if (result == PushReadiness.discard &&
            identical(_pendingIntent, intent)) {
          _pendingIntent = null;
        }
        if (result != PushReadiness.ready ||
            !identical(_executor, executor) ||
            !identical(_pendingIntent, intent) ||
            SessionRecovery.instance.blocked.value || OperatorLock.instance.blocked) {
          return;
        }
      }
      if (intent.payload['tipoDeEvento'] == 'AUTORIZACAO_PRECO') {
        await WidgetsBinding.instance.endOfFrame;
        final ctx = navigatorKey.currentState?.overlay?.context;
        if (ctx == null ||
            !ctx.mounted ||
            SessionRecovery.instance.blocked.value || OperatorLock.instance.blocked ||
            !identical(_executor, executor) ||
            !identical(_pendingIntent, intent)) {
          return;
        }
        await abrirAutorizacoes(
          ctx,
          pedido: intent.payload['pedido']?.toString(),
        );
      } else {
        final ResolvedPushNavigation navigation = _resolver.resolve(intent);
        await Future<void>.sync(() => executor(navigation));
      }
      if (_pendingIntent?.dedupKey == intent.dedupKey) {
        _pendingIntent = null;
      }
      _lastHandledIntentKey = intent.dedupKey;
    } catch (error) {
      debugPrint(
        '[PushNavigationService] Navegacao pendente mantida apos falha: $error',
      );
    } finally {
      _dispatching = false;
      if (_executor != null &&
          _pendingIntent != null &&
          (!identical(_executor, executor) ||
              !identical(_pendingIntent, intent))) {
        unawaited(_dispatchPendingIfPossible());
      }
    }
  }
}
