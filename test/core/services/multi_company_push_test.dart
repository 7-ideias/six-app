import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sixpos/core/services/auth_service.dart';
import 'package:sixpos/core/services/notificacao_service.dart';
import 'package:sixpos/core/services/push_navigation_service.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const tap = {
    'notificationRecipient': 'user',
    'notificationCompany': 'B',
    'eventId': '42',
    'destination': 'notifications.inbox',
  };

  test(
    'cold start retains only the confirmed company of this account',
    () async {
      String token(String sub) =>
          'head.${base64Url.encode(utf8.encode(jsonEncode({'sub': sub})))}.sig';
      SharedPreferences.setMockInitialValues({'accessToken': token('user')});
      final auth = AuthService();
      await auth.setEmpresaId('A');
      await auth.setEmpresaId('B');
      await auth.prepareLoginCompany(newEntry: false);
      await auth.restoreNotificationInbox();
      expect(NotificacaoService().inbox?.acceptsPush(tap), isTrue);
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('accessToken', token('other'));
      await auth.prepareLoginCompany(newEntry: false);
      expect(await auth.getEmpresaId(), isNull);
      expect(NotificacaoService().inbox, isNull);
    },
  );

  test('a different company can notify but cannot write to this inbox', () {
    final inbox = NotificationInbox('user', 'A');
    expect(inbox.belongsToAccount(tap), isTrue);
    expect(inbox.acceptsPush(tap), isFalse);
    expect(NotificationInbox('other', 'B').belongsToAccount(tap), isFalse);
    expect(
      inbox.belongsToAccount({...tap, 'notificationCompany': ''}),
      isFalse,
    );
  });

  test(
    'tap waits for new shell, deduplicates per company and clears on logout',
    () async {
      final service = PushNavigationService.test();
      final opened = <Object?>[];
      service.bindExecutor(
        (_) => fail('old shell'),
        guard: (_) async => PushReadiness.defer,
      );
      await service.handlePayload(tap);
      expect(service.pendingIntent, isNotNull);
      service.bindExecutor((n) {
        opened.add(n.payload['notificationCompany']);
      }, guard: (_) async => PushReadiness.ready);
      await Future<void>.delayed(Duration.zero);
      await service.handlePayload(tap);
      await service.handlePayload({...tap, 'notificationCompany': 'A'});
      expect(opened, ['B', 'A']);
      service.clearAccount();
      expect(service.lastHandledIntentKey, isNull);
    },
  );

  test('revoked access blocks price approval before navigation', () async {
    final service = PushNavigationService.test();
    service.bindExecutor(
      (_) => fail('revoked'),
      guard: (_) async => PushReadiness.discard,
    );
    await service.handlePayload({...tap, 'tipoDeEvento': 'AUTORIZACAO_PRECO'});
    expect(service.pendingIntent, isNull);
    expect(service.lastHandledIntentKey, isNull);
  });

  test('background delivery persists only in the recipient company', () async {
    SharedPreferences.setMockInitialValues({});
    final service = NotificacaoService();
    await service.selectInbox('user', 'A');
    await service.storeScopedPush(tap);
    await service.storeScopedPush({
      ...tap,
      'notificationRecipient': 'other',
      'eventId': '43',
    });
    expect(service.total, 0);
    expect(service.inbox?.company, 'A');
    await service.selectInbox('user', 'B');
    expect(service.total, 1);
    await service.selectInbox('other', 'B');
    expect(service.total, 0);
    await service.selectInbox(null, null);
  });
}
