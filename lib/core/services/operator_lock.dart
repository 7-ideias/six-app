import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';
import '../config/app_config.dart';
import 'auth_service.dart';
import 'http_client_factory.dart';
import 'operator_lock_events.dart' if (dart.library.js_interop) 'operator_lock_events_web.dart';

typedef LockScope = (String, String);
typedef LockData = Map<String, dynamic>;

class OperatorLock extends ChangeNotifier {
  OperatorLock._();
  static final instance = OperatorLock._();
  static const _storage = FlutterSecureStorage();
  static Future<String>? _installation;

  static Future<String> deviceId() => _installation ??= _loadDevice();

  static Future<String> _loadDevice() async {
    final prefs = await SharedPreferences.getInstance();
    final value = prefs.getString('pdv.device');
    if (value != null && value.isNotEmpty) return value;
    final id = const Uuid().v4();
    if (!await prefs.setString('pdv.device', id)) {
      _installation = null;
      throw StateError('lock.device');
    }
    return id;
  }
  LockScope? _scope;
  SharedPreferences? _prefs;
  String _device = '';
  Timer? _timer;
  int _revision = 0;
  int get generation => _revision;
  int _lastActivity = 0;
  int _written = 0;
  bool busy = false;
  bool checking = false;
  bool offline = false;
  bool changing = false;
  bool get active => _scope != null;
  bool _setupOnEntry = false;
  bool get requiredSetup => protected && !enrolled && (_setupOnEntry || challenge != null);
  bool get blocked => active && (checking || offline || changing || requiredSetup || challenge != null);
  bool policyPin = false;
  bool protected = false;
  bool enrolled = false;
  int minutes = 0;
  int failures = 0;
  String? challenge;
  String? error;
  LockData? Function()? capture;
  void Function(LockData)? restore;
  LockData? _pending;
  bool _live = false;
  String get _key => 'pdv.lock.${_scope!.$1}.${_scope!.$2}';
  int get _now => DateTime.now().millisecondsSinceEpoch;

  void bind() {
    watchOperatorLock((key, locked) {
      if (!active || busy || !key.endsWith(_key) || locked == (challenge != null)) return;
      // A storage event alone can never authorize an unlock.
      _live = true;
      unawaited(reload());
    });
    AuthService.operatorScope.addListener(_scopeChanged);
    _scopeChanged();
  }

  void _scopeChanged() {
    _revision++;
    _timer?.cancel();
    _scope = AuthService.operatorScope.value;
    _setupOnEntry = true;
    _pending = null;
    _live = changing = busy = offline = enrolled = protected = policyPin = false;
    _lastActivity = _written = minutes = failures = 0;
    challenge = error = null;
    checking = active;
    notifyListeners();
    if (active) unawaited(reload());
  }

  Future<LockData> _send(String action, LockData data) async {
    final owner = _scope!;
    final token = await AuthService().getAccessToken();
    if (owner != _scope || token == null || await AuthService().getUserId() != owner.$1) {
      throw StateError('Session changed');
    }
    final client = createHttpClient();
    try {
      final result = await client.post(
        Uri.parse('${AppConfig.baseUrl}/private/api/bloqueio-caixa/$action'),
        headers: {'Authorization': 'Bearer $token', 'idUnicoDaEmpresa': owner.$2,
          'Content-Type': 'application/json'},
        body: jsonEncode({'dispositivo': _device, 'desafio': challenge, ...data}),
      ).timeout(const Duration(seconds: 22));
      if (result.statusCode != 200) throw http.ClientException('lock.${result.statusCode}');
      final body = jsonDecode(utf8.decode(result.bodyBytes)) as LockData;
      if (body['exigirPin'] is! bool || body['protegido'] is! bool ||
          body['minutos'] is! int || body['cadastrado'] is! bool || body['falhas'] is! int) {
        throw const FormatException();
      }
      return body;
    } finally {
      client.close();
    }
  }

  void _apply(LockData data) {
    policyPin = data['exigirPin'] as bool;
    protected = data['protegido'] as bool;
    minutes = data['minutos'] as int;
    failures = data['falhas'] as int;
    enrolled = data['cadastrado'] as bool;
    challenge = data['desafio'] as String?;
    error = data['erro'] as String?;
  }

  Future<void> reload() async {
    if (!active || busy) return;
    final rev = _revision;
    checking = busy = true;
    offline = false;
    notifyListeners();
    try {
      final prefs = await SharedPreferences.getInstance();
      if (rev != _revision) return;
      await prefs.reload();
      if (rev != _revision) return;
      _prefs = prefs;
      _device = await deviceId();
      if (rev != _revision) return;
      final key = _key;
      final result = await _send('estado', {});
      if (rev != _revision) return;
      _apply(result);
      _lastActivity = prefs.getInt('$key.activity') ?? _now;
      if (challenge == null && (prefs.getBool(key) == true || _expired)) {
        final lock = await _send(kIsWeb ? 'bloquear-web' : 'bloquear', {});
        if (rev != _revision) return;
        _apply(lock);
      }
      if (challenge != null) await prefs.setBool(key, true);
      if (rev != _revision) return;
      if (challenge != null && !_live) {
        final raw = await _storage.read(key: key);
        if (rev != _revision) return;
        if (raw != null) _pending = jsonDecode(raw) as LockData;
      }
    } catch (_) {
      if (rev == _revision) offline = true;
    } finally {
      if (rev == _revision) {
        busy = checking = false;
        if (!blocked) activity(force: true);
        notifyListeners();
      }
    }
  }

  bool get _expired => minutes > 0 && _lastActivity > 0 &&
      _now - _lastActivity >= minutes * 60000;

  void activity({bool force = false}) {
    if (!active || blocked) return;
    if (!force && _expired) {
      unawaited(lock());
      return;
    }
    if (!force && _now - _lastActivity < 150) return;
    _lastActivity = _now;
    _timer?.cancel();
    if (minutes == 0) return;
    if (force || _now - _written > 2000) persistClock();
    _timer = Timer(Duration(minutes: minutes), resume);
  }

  void persistClock() {
    if (!active || blocked || _lastActivity == 0) return;
    _written = _lastActivity;
    unawaited(_prefs?.setInt('$_key.activity', _written));
  }

  void resume() {
    if (!active || blocked || minutes == 0) return;
    if (_expired) {
      unawaited(lock());
    } else {
      _timer?.cancel();
      _timer = Timer(Duration(milliseconds: minutes * 60000 - (_now - _lastActivity)), resume);
    }
  }

  Future<void> lock() async {
    if (!active || blocked || busy) return;
    final rev = _revision;
    final key = _key;
    _timer?.cancel();
    checking = busy = true;
    _live = true;
    notifyListeners();
    try {
      if (!await _prefs!.setBool(key, true)) throw StateError('lock.persistence');
      if (rev != _revision) return;
      final draft = capture?.call();
      if (draft != null) {
        await _storage.write(key: key, value: jsonEncode(draft));
      } else if (_pending == null) {
        await _storage.delete(key: key);
      }
      if (rev != _revision) return;
      final data = await _send(kIsWeb ? 'bloquear-web' : 'bloquear', {});
      if (rev != _revision) return;
      _apply(data);
    } catch (_) {
      if (rev == _revision) offline = true;
    } finally {
      if (rev == _revision) {
        checking = busy = false;
        notifyListeners();
      }
    }
  }

  void changePin() {
    if (!active || busy || (blocked && !changing)) return;
    changing = !changing;
    error = null;
    if (!changing) resume();
    notifyListeners();
  }

  Future<bool> submit(String action, LockData body) async {
    if (!active || busy) return false;
    final rev = _revision;
    final key = _key;
    busy = true;
    error = null;
    notifyListeners();
    try {
      final data = await _send(action, body);
      if (rev != _revision) return false;
      _apply(data);
      if (error != null) return false;
      // Mudanças do ADMIN passam a exigir o cadastro no próximo acesso.
      if (action == 'configurar' && challenge == null) _setupOnEntry = false;
      changing = false;
      if (challenge == null && action != 'configurar') {
        await _prefs!.setInt('$key.activity', _now);
        await _prefs!.remove(key);
        await _storage.delete(key: key);
        if (rev != _revision) return false;
        _live = false;
      }
      if (!blocked) activity(force: true);
      return true;
    } catch (_) {
      if (rev == _revision) {
        error = 'failed';
        if (challenge != null) offline = true;
      }
      return false;
    } finally {
      if (rev == _revision) {
        busy = false;
        notifyListeners();
        if (!blocked) restoreIfReady();
      }
    }
  }

  void restoreIfReady() {
    if (_pending == null || restore == null || blocked) return;
    final draft = _pending!;
    _pending = null;
    restore!(draft);
  }
}
