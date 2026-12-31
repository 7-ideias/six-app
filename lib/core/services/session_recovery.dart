import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;

import '../config/app_config.dart';

/// Only mounted authenticated surfaces participate. Initial login and cold
/// start continue to be owned by the platform auth gates.
class SessionRecovery {
  static final instance = SessionRecovery();
  final blocked = ValueNotifier<bool>(false);
  final resumed = ValueNotifier<int>(0);
  final surfaces = <Object>{};
  final Object _validation = Object();
  int generation = 0;
  bool _signingIn = false;
  bool get signingIn => _signingIn;

  // The external browser can resume the app before the new session is saved.
  Future<T> interactiveLogin<T>(Future<T> Function() operation) async {
    if (_signingIn || blocked.value) throw StateError('Login unavailable');
    _signingIn = true;
    try {
      return await operation();
    } finally {
      _signingIn = false;
    }
  }

  bool get deniesAccess => blocked.value && Zone.current[_validation] != generation;

  void invalidate() {
    if (_signingIn || surfaces.isEmpty || blocked.value) return;
    generation++;
    blocked.value = true;
  }

  Future<T> validate<T>(Future<T> Function() operation) =>
      runZoned(operation, zoneValues: {_validation: generation});

  void finish({bool recovered = false}) {
    generation++;
    blocked.value = false;
    if (recovered) resumed.value++;
  }

  static bool canResume({
    required (String, String)? expected,
    required (String, String)? actual,
    required String? validatedUser,
    required String? validatedCompany,
    required Object? previousPolicy,
    required Object? currentPolicy,
  }) => expected != null && actual == expected &&
      expected.$1 == validatedUser && expected.$2 == validatedCompany &&
      previousPolicy != null && previousPolicy == currentPolicy;

  static Future<bool> enabled(http.Client client, {String? baseUrl}) async {
    try {
      final response = await client.get(Uri.parse(
        '${baseUrl ?? AppConfig.baseUrl}/auth/session-recovery',
      )).timeout(const Duration(seconds: 4));
      if (response.statusCode != 200) return false;
      final body = jsonDecode(response.body);
      return body is Map && body['enabled'] == true;
    } catch (_) {
      // Older servers and unavailable configuration use standard sign-in.
      return false;
    } finally {
      client.close();
    }
  }
}
