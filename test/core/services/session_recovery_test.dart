import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:sixpos/core/services/auth_service.dart';
import 'package:sixpos/core/services/session_recovery.dart';
import 'package:sixpos/core/services/session_refreshing_http_client.dart';
import 'package:sixpos/presentation/auth/session_prompt_mobile.dart';
import 'package:sixpos/presentation/auth/session_prompt_web.dart';

void main() {
  test('cold start stays with auth gate, simultaneous failures lock once', () async {
    final recovery = SessionRecovery();
    recovery.invalidate();
    expect(recovery.blocked.value, isFalse);
    recovery.surfaces.add(Object());
    recovery.invalidate();
    recovery.invalidate();
    expect(recovery.generation, 1);
    expect(recovery.deniesAccess, isTrue);
    await recovery.validate(() async {
      await Future<void>.value();
      expect(recovery.deniesAccess, isFalse);
    });
    expect(recovery.deniesAccess, isTrue);
    recovery.finish(recovered: true);
    expect(recovery.deniesAccess, isFalse);
    expect(recovery.resumed.value, 1);
  });

  test('resumes only with unchanged subject, merchant and permissions', () {
    for (final (owner, merchant, grants, allowed) in [
      ('user', 'store', 'sales', true),
      ('other', 'store', 'sales', false),
      ('user', 'other', 'sales', false),
      ('user', 'store', 'restricted', false),
      ('user', 'store', null, false),
    ]) {
      expect(SessionRecovery.canResume(
        expected: ('user', 'store'), actual: ('user', 'store'),
        validatedUser: owner, validatedCompany: merchant,
        previousPolicy: 'sales', currentPolicy: grants,
      ), allowed);
    }
    expect(SessionRecovery.canResume(
      expected: ('user', 'store'), actual: ('user', 'another'),
      validatedUser: 'user', validatedCompany: 'store',
      previousPolicy: 'sales', currentPolicy: 'sales',
    ), isFalse);
  });

  test('rollback, disabled, malformed and offline policies use normal sign-in', () async {
    for (final (code, body, expected) in [
      (200, '{"enabled":true}', true),
      (200, '{"enabled":false}', false),
      (200, '{"enabled":"true"}', false),
      (200, '<html>', false),
      (404, '', false),
      (503, '', false),
      (0, '', false),
    ]) {
      final client = MockClient((request) async {
        if (code == 0) throw http.ClientException('network');
        return http.Response(body, code);
      });
      expect(await SessionRecovery.enabled(client, baseUrl: 'https://example.test'), expected);
    }
  });

  test('401 retries a read once and never replays unkeyed financial writes', () async {
    for (final method in ['GET', 'POST', 'PATCH', 'PUT', 'DELETE']) {
      var attempts = 0;
      var refreshes = 0;
      final client = SessionRefreshingHttpClient(
        inner: MockClient((request) async {
          attempts++;
          return http.Response('', 401);
        }),
        refreshHandler: () => (_) async {
          refreshes++;
          return 'new';
        },
      );
      addTearDown(client.close);
      final request = http.Request(method, Uri.https('example.test', '/cash'))
        ..headers['Authorization'] = 'Bearer old';
      final result = await client.send(request);
      await result.stream.drain<void>();
      expect(refreshes, 1);
      expect(attempts, method == 'GET' ? 2 : 1);
    }
  });

  test('no internal status or provider response leaks through the exception', () {
    const failure = AuthRefreshException(type: AuthRefreshFailureType.invalidSession,
      statusCode: 401, message: 'sensitive');
    expect(failure.toString(), isNot(contains('sensitive')));
    expect(failure.toString(), isNot(contains('401')));
    expect(failure.toString(), isNot(contains('Exception')));
  });

  for (final brightness in Brightness.values) {
    for (final web in [true, false]) {
      testWidgets('password is masked and cleared on submit $brightness web=$web', (tester) async {
        String? sent;
        Future<void> confirm(String input) async { sent = input; }
        await tester.pumpWidget(MaterialApp(
          theme: ThemeData(brightness: brightness),
          home: web
              ? SessionPromptWeb(confirm: confirm, exit: () {}, busy: false, error: null)
              : SessionPromptMobile(confirm: confirm, exit: () {}, busy: false, error: null),
        ));
        await tester.pumpAndSettle();
        final field = find.byType(TextField);
        expect(tester.widget<TextField>(field).obscureText, isTrue);
        await tester.enterText(field, 'example');
        await tester.tap(find.byType(FilledButton));
        await tester.pump();
        expect(sent, 'example');
        expect(tester.widget<TextField>(field).controller!.text, isEmpty);
      });
    }
  }
}
