import 'dart:async';
import 'dart:math';

import 'package:flutter/foundation.dart';

import '../config/app_config.dart';
import 'http_client_factory_stub.dart'
    if (dart.library.html) 'http_client_factory_web.dart';

enum LinkState { online, checking, limited, unreachable, unavailable }

enum ProbeResult { ready, unreachable, unavailable }

class ConnectionMonitor extends ChangeNotifier {
  ConnectionMonitor({this.probe = _readiness, this.now = DateTime.now});
  final DateTime Function() now;
  static final instance = ConnectionMonitor();
  final Future<ProbeResult> Function() probe;
  final recovered = ValueNotifier<int>(0);
  LinkState state = LinkState.online;
  bool get blocked =>
      state == LinkState.unreachable || state == LinkState.unavailable;
  bool get paused => blocked || state == LinkState.checking;
  static const _gracePeriod = Duration(seconds: 30);
  DateTime? _socketFailureSince;
  bool _socketLost = false;
  bool _running = false;
  bool _checking = false;
  bool get checking => _checking;
  int _failures = 0;
  int _generation = 0;
  Timer? _timer;
  Timer? _socketGrace;
  DateTime? lastContact;
  DateTime? _firstFailure;

  static Future<ProbeResult> _readiness() async {
    final client = createPlatformHttpClient();
    try {
      final uri = Uri.parse('${AppConfig.baseUrl}/public/api/connectivity');
      final r = await client.get(uri).timeout(const Duration(seconds: 4));
      // Older backends can still serve authenticated traffic during rollout.
      if (r.statusCode == 404 ||
          r.statusCode == 401 ||
          r.statusCode == 403 ||
          (r.statusCode == 200 && r.body.trim() == 'SIX_READY')) {
        return ProbeResult.ready;
      }
      return r.statusCode >= 500
          ? ProbeResult.unavailable
          : ProbeResult.unreachable;
    } finally {
      client.close();
    }
  }

  void start() {
    if (_running) return;
    _running = true;
    _scheduleSocketNotice();
    check();
  }

  void stop() {
    _running = false;
    _generation++;
    _checking = false;
    _timer?.cancel();
    _socketGrace?.cancel();
  }

  void socket(bool lost) {
    if (!lost) {
      _socketGrace?.cancel();
      _socketFailureSince = null;
      _socketLost = false;
      if (state == LinkState.limited) _set(LinkState.online);
      return;
    }
    // STOMP can report multiple errors for the same outage.
    if (_socketFailureSince != null) return;
    _socketFailureSince = now();
    _scheduleSocketNotice();
    if (!paused) check();
  }

  void _scheduleSocketNotice() {
    final since = _socketFailureSince;
    if (!_running || since == null || _socketLost) return;
    final remaining = _gracePeriod - now().difference(since);
    _socketGrace = Timer(remaining, () {
      _socketLost = true;
      if (!paused) _set(LinkState.limited);
    });
  }

  void suspect() {
    if (!_running || paused) return;
    _firstFailure ??= now();
    _set(LinkState.checking);
    check();
  }

  void _set(LinkState value) {
    state = value;
    notifyListeners();
  }

  Future<void> check() async {
    if (!_running || _checking) return;
    _timer?.cancel();
    final generation = _generation;
    _checking = true;
    if (blocked) notifyListeners();
    ProbeResult result;
    try {
      result = await probe();
    } catch (_) {
      result = ProbeResult.unreachable;
    }
    if (generation != _generation) return;
    _checking = false;
    final now = this.now();
    Duration delay;
    if (result == ProbeResult.ready) {
      final wasPaused = _failures > 0;
      lastContact = now;
      _failures = 0;
      _firstFailure = null;
      final next = _socketLost ? LinkState.limited : LinkState.online;
      if (next != state) _set(next);
      if (wasPaused) recovered.value++;
      delay = const Duration(seconds: 30);
    } else {
      _firstFailure ??= now;
      _failures++;
      final elapsed = now.difference(_firstFailure!);
      if (_failures < 2 || elapsed.inSeconds < 3) {
        _set(LinkState.checking);
      } else {
        _set(
          result == ProbeResult.unavailable
              ? LinkState.unavailable
              : LinkState.unreachable,
        );
      }
      final seconds = [2, 5, 10, 20, 30][min(_failures - 1, 4)];
      delay = Duration(
        milliseconds: min(30000, seconds * 1000 + Random().nextInt(450)),
      );
      if (!blocked && _failures >= 2) {
        delay = const Duration(seconds: 3) - elapsed;
      }
    }
    _timer = Timer(delay, check);
  }

  @override
  void dispose() {
    stop();
    recovered.dispose();
    super.dispose();
  }
}
