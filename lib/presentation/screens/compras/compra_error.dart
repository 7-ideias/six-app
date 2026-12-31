import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:http/http.dart' as http;
import 'package:sixpos/core/services/auth_service.dart';
import 'package:sixpos/data/services/compras/compra_api_client.dart';
import 'package:sixpos/l10n/six_i18n.dart';

String compraError(BuildContext context, Object error) {
  final key = switch (error) {
    AuthRefreshException e => e.isInvalidSession ? 'title' : 'retry',
    TimeoutException() || http.ClientException() => 'retry',
    CompraApiException e => switch (e.statusCode) {
      400 || 422 => 'fields',
      401 => 'title',
      403 => 'denied',
      404 || 409 => 'conflict',
      429 || 502 || 503 || 504 => 'retry',
      _ => 'failed',
    },
    _ => 'failed',
  };
  return context.t('session.$key');
}
