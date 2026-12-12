import 'dart:async';
import 'dart:convert';
import 'package:flutter/widgets.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../l10n/customer_review.dart';
import '../config/app_config.dart';
import 'auth_service.dart';
import 'http_client_factory.dart';
import 'notificacao_service.dart';

typedef ReviewData = Map<String, dynamic>;

class ReviewApi {
  static Future<ReviewData> request(
    String company, {
    String? id,
    String action = 'SHOW',
    String? revision,
    Set<String>? selected,
  }) async {
    final auth = AuthService();
    final inbox = NotificacaoService().inbox;
    final token = await auth.getAccessToken();
    if (company.isEmpty ||
        token == null ||
        company != await auth.getEmpresaId() ||
        (inbox != null && inbox.company != company)) {
      throw StateError('company');
    }
    final client = createHttpClient();
    try {
      final uri = Uri.parse(
        '${AppConfig.baseUrl}/private/api/customer-reviews${id == null ? '' : '/${Uri.encodeComponent(id)}'}',
      );
      final headers = {
        'Authorization': 'Bearer $token',
        'idUnicoDaEmpresa': company,
        'Content-Type': 'application/json',
      };
      final response = await (id == null
              ? client.get(uri, headers: headers)
              : client.post(
                uri,
                headers: headers,
                body: jsonEncode({
                  'action': action,
                  'revision': revision,
                  if (selected != null) 'selected': selected.toList(),
                }),
              ))
          .timeout(const Duration(seconds: 15));
      if (!identical(inbox, NotificacaoService().inbox) ||
          company != await auth.getEmpresaId()) {
        throw StateError('company');
      }
      if (response.statusCode == 409) throw const ReviewConflict();
      if (response.statusCode == 403 && id == null) return {};
      if (response.statusCode != 200) throw StateError('review');
      return jsonDecode(utf8.decode(response.bodyBytes)) as ReviewData;
    } finally {
      client.close();
    }
  }
}

class ReviewConflict {
  const ReviewConflict();
}

class ReviewIndex extends ChangeNotifier {
  static final changed = StreamController<String>.broadcast();
  static final _inFlight = <NotificationInbox, Future<void>>{};
  static Future<void> sync() async {
    final inbox = NotificacaoService().inbox;
    if (inbox == null || inbox.company.isEmpty) return;
    await _inFlight.putIfAbsent(
      inbox,
      () => _sync(inbox).whenComplete(() => _inFlight.remove(inbox)),
    );
  }

  static Future<void> _sync(NotificationInbox inbox) async {
    try {
      final data = await ReviewApi.request(inbox.company);
      if (data['approve'] != true) return;
      final prefs = await SharedPreferences.getInstance();
      final key = '${inbox.storageKey}.customerReview';
      final seen = (prefs.getStringList(key) ?? []).toSet();
      final language =
          WidgetsBinding.instance.platformDispatcher.locale.languageCode;
      final ids = (data['pending'] as Map).values.cast<String>().toSet();
      for (final id in ids.difference(seen)) {
        if (!identical(inbox, NotificacaoService().inbox)) return;
        await NotificacaoService().registrarPayloadPersistente({
          'eventId': 'review-$id',
          'idUnicoDaEmpresa': inbox.company,
          'tipoDeEvento': 'CLIENTE_REVISAO_PENDENTE',
          'canal': 'SYNC_BACKEND',
          'titulo': reviewText('pendingCount', language),
          'mensagem': reviewText('notice', language),
        });
      }
      await prefs.setStringList(key, ids.toList());
    } catch (_) {
      // Pending reviews are recovered on reconnection or when opening Customers.
    }
  }

  Set<String> pending = {}, active = {};
  bool enabled = false;
  bool canRequest = false;
  String? filter;
  bool _disposed = false;
  int _generation = 0;
  String? status(String id) =>
      pending.contains(id)
          ? 'pending'
          : active.contains(id)
          ? 'active'
          : null;
  bool matches(String id) => filter == null || status(id) == filter;
  void select(String key) {
    filter = filter == key ? null : key;
    notifyListeners();
  }

  Future<void> refresh(String company) async {
    final generation = ++_generation;
    try {
      final data = await ReviewApi.request(company);
      if (_disposed || generation != _generation) return;
      canRequest = data['request'] == true;
      enabled = data['request'] == true || data['approve'] == true;
      pending = (data['pending'] as Map? ?? {}).keys.cast<String>().toSet();
      active = (data['active'] as List? ?? []).cast<String>().toSet();
      if (!enabled) filter = null;
      notifyListeners();
      if (data['approve'] == true && pending.isNotEmpty) unawaited(sync());
    } catch (_) {
      if (!_disposed && generation == _generation) {
        enabled = false;
        filter = null;
        pending.clear();
        active.clear();
        notifyListeners();
      }
    }
  }

  @override
  void dispose() {
    _disposed = true;
    super.dispose();
  }
}

class ReviewSession extends ChangeNotifier {
  ReviewSession(this.company, this.id) {
    _updates = ReviewIndex.changed.stream.where((c) => c == company).listen((
      _,
    ) {
      if (!busy) run('SHOW');
    });
    run('SHOW');
  }
  final String company, id;
  late final StreamSubscription<String> _updates;
  Timer? _expiry;
  bool busy = false, disposed = false;
  String? error, feedback;
  ReviewData data = {};
  String? get mode => data['mode'] as String?;
  bool get pending => data['pending'] == true;
  bool get canRequest => data['request'] == true && data['active'] == true;
  bool get canApprove => data['approve'] == true;
  List<ReviewData> get history =>
      (data['history'] as List? ?? []).cast<ReviewData>();
  ReviewData get changes => data['changes'] as ReviewData? ?? {};
  final selected = <String>{};
  bool get canDecide => changes.isEmpty || selected.isNotEmpty;
  void toggle(String field, bool value) {
    if (value) {
      selected.add(field);
    } else {
      selected.remove(field);
    }
    notifyListeners();
  }

  String get link =>
      Uri.parse(AppConfig.autoCustomerBaseUrl)
          .replace(
            queryParameters: {
              'review': '1',
              'idUnicoDaEmpresa': company,
              'token': data['token'] as String,
            },
          )
          .toString();
  Future<void> run(String action) async {
    if (busy || disposed) return;
    busy = true;
    error = feedback = null;
    notifyListeners();
    try {
      final previous = data["revision"];
      data = await ReviewApi.request(
        company,
        id: id,
        action: action,
        revision: previous as String?,
        selected: action == 'APPROVE' || action == 'REJECT' ? selected : null,
      );
      if (disposed) return;
      if (previous != data['revision']) {
        selected
          ..clear()
          ..addAll(changes.keys);
      }
      _expiry?.cancel();
      if (mode != null) {
        final remaining = DateTime.parse(
          data['expires'].toString(),
        ).difference(DateTime.now());
        _expiry = Timer(
          remaining.isNegative
              ? const Duration(seconds: 5)
              : remaining + const Duration(seconds: 1),
          () {
            if (!disposed) {
              data = {};
              run('SHOW');
            }
          },
        );
      }
      if (action != 'SHOW') ReviewIndex.changed.add(company);
    } catch (e) {
      error = e is ReviewConflict ? 'conflict' : 'error';
      data = {};
    } finally {
      busy = false;
      if (!disposed) notifyListeners();
    }
  }

  Future<void> share(String action, String message, Rect origin) async {
    if (busy || mode == 'QR' || data['token'] == null) return;
    busy = true;
    feedback = null;
    notifyListeners();
    try {
      if (company != await AuthService().getEmpresaId() ||
          disposed ||
          data['token'] == null) {
        return;
      }
      final text = '$message\n$link';
      switch (action) {
        case 'copy':
          await Clipboard.setData(ClipboardData(text: link));
          feedback = 'copied';
        case 'whatsapp':
          if (!await launchUrl(
            Uri.https('wa.me', '/', {'text': text}),
            mode: LaunchMode.externalApplication,
            webOnlyWindowName: '_blank',
          )) {
            feedback = 'error';
          }
        case 'more':
          await Share.share(text, sharePositionOrigin: origin);
      }
    } catch (_) {
      feedback = 'error';
    } finally {
      busy = false;
      if (!disposed) notifyListeners();
    }
  }

  @override
  void dispose() {
    disposed = true;
    _expiry?.cancel();
    _updates.cancel();
    super.dispose();
  }
}
