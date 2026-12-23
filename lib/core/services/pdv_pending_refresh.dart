import 'dart:async';

/// O contador pertence ao PDV. Não mantém assinaturas ou timers fora dele.
class PdvPendingRefresh {
  PdvPendingRefresh(this.refresh, this.events, this.foreground);
  final Future<void> Function() refresh;
  final Stream<Map<String, dynamic>> events;
  final bool Function() foreground;
  Timer? _safety;
  Timer? _debounce;
  StreamSubscription<Map<String, dynamic>>? _subscription;

  void start() {
    if (_subscription != null) return;
    _subscription = events.listen((event) {
      final type = event['tipoDeEvento']?.toString().toUpperCase() ?? '';
      if (event['stompDestination']?.toString().endsWith('/vendas') != true &&
          !type.contains('VENDA') &&
          !type.contains('RECEBIMENTO')) {
        return;
      }
      _debounce?.cancel();
      _debounce = Timer(const Duration(milliseconds: 350), refresh);
    });
    _safety = Timer.periodic(const Duration(minutes: 1), (_) {
      if (foreground()) unawaited(refresh());
    });
    unawaited(refresh());
  }

  void stop() {
    _safety?.cancel();
    _debounce?.cancel();
    _subscription?.cancel();
    _subscription = null;
  }
}
