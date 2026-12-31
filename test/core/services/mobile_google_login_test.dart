import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_appauth/flutter_appauth.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:sixpos/core/exceptions/google_auth_exception.dart';
import 'package:sixpos/core/services/http_client_factory.dart';
import 'package:sixpos/core/services/mobile_oidc_auth_service.dart';
import 'package:sixpos/core/services/session_recovery.dart';

class _Tokens extends Fake implements AuthorizationTokenResponse {
  @override
  String get accessToken => 'new-token';
  @override
  String get refreshToken => 'new-refresh';
  @override
  DateTime get accessTokenExpirationDateTime => DateTime.now().add(const Duration(minutes: 5));
  @override
  String get tokenType => 'Bearer';
}

class _Browser extends Fake implements FlutterAppAuth {
  final requests = <AuthorizationTokenRequest>[];
  bool fail = false;
  @override
  Future<AuthorizationTokenResponse> authorizeAndExchangeCode(AuthorizationTokenRequest request) async {
    requests.add(request);
    if (fail) throw StateError('sensitive information');
    return _Tokens();
  }
}

void main() {
  late _Browser browser;
  late int status;
  late List<http.Request> attempts;
  late int refreshes;
  late MockClient client;

  setUp(() {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    browser = _Browser();
    attempts = [];
    status = 200;
    refreshes = 0;
    registerUnauthorizedTokenRefreshHandler((_) async {
      refreshes++;
      return 'old-session';
    });
    client = MockClient((request) async {
      if (request.url.path.endsWith('/config')) {
        return http.Response(jsonEncode({
          'issuer': 'https://example.test',
          'clientId': 'mobile',
          'redirectUri': 'com.sixoapp.app:/oauthredirect',
          'authorizationEndpoint': 'https://example.test/auth',
          'tokenEndpoint': 'https://example.test/token',
          'scopes': ['openid', 'offline_access'],
        }), 200);
      }
      attempts.add(request);
      return http.Response('{"usuario":{"id":"test"},"idUnicoDaEmpresa":["A","B"]}', status);
    });
  });
  tearDown(() {
    debugDefaultTargetPlatformOverride = null;
    client.close();
  });

  Future<void> login({bool isolated = false}) => http.runWithClient(() async {
    final service = MobileOidcAuthService(appAuth: browser);
    final data = await service.loginComGoogle(isolated: isolated);
    expect(data.idUnicoDaEmpresa, ['A', 'B']);
    expect(data.refreshToken, 'new-refresh');
  }, () => client);

  test('bootstrap 401 cannot use credentials from a previous session', () async {
    status = 401;
    await expectLater(login(), throwsA(isA<MobileLoginFailure>()
      .having((e) => e.stage, 'stage', 'G03')
      .having((e) => e.status, 'status', 401)));
    expect(attempts.single.headers['Authorization'], 'Bearer new-token');
    expect(refreshes, 0);
  });

  test('404 preserves registration handling', () async {
    status = 404;
    await expectLater(login(), throwsA(isA<GoogleAuthException>()
      .having((e) => e.code, 'code', GoogleAuthErrorCode.registrationRequired)));
  });

  test('normal iOS picker first, private session only on explicit retry', () async {
    browser.fail = true;
    await expectLater(login(), throwsA(isA<MobileLoginFailure>()
      .having((e) => e.stage, 'stage', 'G02')
      .having((e) => e.toString(), 'no raw exception', isNot(contains('sensitive')))));
    expect(browser.requests.single.externalUserAgent, ExternalUserAgent.asWebAuthenticationSession);
    expect(browser.requests.single.promptValues, ['select_account']);
    expect(attempts, isEmpty);
    browser.fail = false;
    await login(isolated: true);
    expect(browser.requests.last.externalUserAgent, ExternalUserAgent.ephemeralAsWebAuthenticationSession);
    expect(attempts, hasLength(1));
  });

  test('Android keeps the standard browser and login prompt', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.android;
    await login(isolated: true);
    expect(browser.requests.single.promptValues, ['login']);
    expect(browser.requests.single.externalUserAgent, ExternalUserAgent.asWebAuthenticationSession);
  });

  test('concurrent login and invalidation are suppressed until return', () async {
    final recovery = SessionRecovery()..surfaces.add(Object());
    final pending = Completer<void>();
    final active = recovery.interactiveLogin(() => pending.future);
    expect(recovery.signingIn, isTrue);
    recovery.invalidate();
    expect(recovery.blocked.value, isFalse);
    await expectLater(recovery.interactiveLogin(() async {}), throwsStateError);
    pending.complete();
    await active;
    expect(recovery.signingIn, isFalse);
    recovery.invalidate();
    expect(recovery.blocked.value, isTrue);
  });

  test('failure releases interactive state', () async {
    final recovery = SessionRecovery();
    await expectLater(recovery.interactiveLogin<void>(() async => throw StateError('failure')), throwsStateError);
    expect(recovery.signingIn, isFalse);
  });
}
