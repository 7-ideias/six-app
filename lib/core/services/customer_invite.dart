import 'dart:async';
import 'dart:convert';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sixpos/l10n/customer_invite.dart';
import '../config/app_config.dart';
import 'auth_service.dart';
import 'auto_customer_token_service.dart';
import 'http_client_factory.dart';
import 'notificacao_service.dart';

const inviteActions = ['whatsapp', 'copy', 'qr', 'more'];

class CustomerCompletions {
  static final changes =
      StreamController<
        ({String company, String invitation, String customer})
      >.broadcast();
  static final _pending = <NotificationInbox, Future<void>>{};
  static Future<void> sync() async {
    final inbox = NotificacaoService().inbox;
    if (inbox == null || inbox.company.isEmpty) return;
    await _pending.putIfAbsent(
      inbox,
      () => _load(inbox).whenComplete(() => _pending.remove(inbox)),
    );
  }

  static Future<void> _load(NotificationInbox inbox) async {
    final client = createHttpClient();
    try {
      final auth = AuthService();
      final token = await auth.getAccessToken();
      if (token == null ||
          await auth.getEmpresaId() != inbox.company ||
          !identical(inbox, NotificacaoService().inbox)) {
        return;
      }
      final response = await client
          .get(
            Uri.parse(
              '${AppConfig.baseUrl}/private/api/auto-customer/completions',
            ),
            headers: {
              'Authorization': 'Bearer $token',
              'idUnicoDaEmpresa': inbox.company,
            },
          )
          .timeout(const Duration(seconds: 12));
      if (response.statusCode != 200) return;
      final items = jsonDecode(utf8.decode(response.bodyBytes)) as List;
      final prefs = await SharedPreferences.getInstance();
      final key = '${inbox.storageKey}.customerInvites';
      final seen = (prefs.getStringList(key) ?? []).toSet();
      for (final item in items.reversed) {
        if (!identical(inbox, NotificacaoService().inbox)) return;
        final id = item['invitationId'] as String;
        if (!seen.add(id)) continue;
        final language =
            WidgetsBinding.instance.platformDispatcher.locale.languageCode;
        await NotificacaoService().registrarPayloadPersistente({
          'tipoDeEvento': 'AUTOCADASTRO_CONCLUIDO',
          'eventId': 'invite-$id',
          'idUnicoDaEmpresa': inbox.company,
          'titulo': inviteLabel('done', language),
          'mensagem': inviteLabel('notice', language),
          'recebidoEmIso': "${item['completedAt']}Z",
          'canal': 'SYNC_BACKEND',
        });
        if (!identical(inbox, NotificacaoService().inbox)) return;
        changes.add((
          company: inbox.company,
          invitation: id,
          customer: item['customerId'] as String,
        ));
        await prefs.setStringList(
          key,
          seen.toList().reversed.take(100).toList().reversed.toList(),
        );
      }
    } catch (_) {
      // Retry on the next refresh or reconnect.
    } finally {
      client.close();
    }
  }
}

class CustomerInvite extends ChangeNotifier {
  CustomerInvite() {
    _events = CustomerCompletions.changes.stream.listen((event) {
      if (event.invitation == _id && event.company == _company) {
        customer = event.customer;
        _timer?.cancel();
        notifyListeners();
      }
    });
  }
  late final StreamSubscription<Object> _events;
  Timer? _timer;
  String? _company, _id, customer, feedback;
  String link = '';
  bool busy = false, qr = false, _closed = false;
  DateTime? _until;
  final _inbox = NotificacaoService().inbox;
  void back() {
    qr = false;
    feedback = null;
    notifyListeners();
  }

  Future<void> run(String action, String message, Rect origin) async {
    if (busy || customer != null || _closed) return;
    busy = true;
    feedback = null;
    notifyListeners();
    try {
      final company = await AuthService().getEmpresaId();
      if (company == null ||
          company.isEmpty ||
          (_company != null && _company != company) ||
          !identical(_inbox, NotificacaoService().inbox)) {
        feedback = 'blocked';
        return;
      }
      if (link.isEmpty || !DateTime.now().isBefore(_until!)) {
        final start = DateTime.now();
        final result = await AutoCustomerTokenService().gerarToken(
          idUnicoDaEmpresa: company,
          tipoPessoa: 'PF',
          validadeMinutos: 1440,
        );
        if (_closed) return;
        if (!result.isSuccess || result.link.isEmpty) {
          feedback = result.statusCode == 403 ? 'blocked' : 'error';
          return;
        }
        _company = company;
        _id = jsonDecode(result.body)['requestId'] as String;
        link = result.link;
        _until = start.add(const Duration(hours: 24));
        _timer?.cancel();
        _timer = Timer.periodic(const Duration(seconds: 6), (timer) {
          if (!identical(_inbox, NotificacaoService().inbox) ||
              !DateTime.now().isBefore(_until!)) {
            timer.cancel();
            link = '';
            qr = false;
            feedback = 'blocked';
            notifyListeners();
            return;
          }
          unawaited(CustomerCompletions.sync());
        });
      }
      if (_closed || !identical(_inbox, NotificacaoService().inbox)) return;
      final text = '$message\n$link';
      switch (action) {
        case 'copy':
          await Clipboard.setData(ClipboardData(text: link));
          feedback = 'copied';
        case 'qr':
          qr = true;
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
      if (!_closed) notifyListeners();
    }
  }

  @override
  void dispose() {
    _closed = true;
    _timer?.cancel();
    _events.cancel();
    super.dispose();
  }
}
