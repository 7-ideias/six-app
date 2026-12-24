import 'package:flutter/foundation.dart';

import '../../core/config/app_config.dart';

const frenteCaixaImageKeys = ['FLOW_CLOSED', 'FLOW_DENIED', 'FLOW_CHANGED', 'FLOW_BALANCE', 'FLOW_PAID', 'FLOW_SUCCESS', 'FLOW_UNCERTAIN', 'FLOW_ANALYZE', 'FLOW_CLOSEBLOCKED', 'FLOW_READY', 'NOVA_VENDA', 'NOVA_ASSISTENCIA', 'VENDAS_A_RECEBER', 'ASSISTENCIAS_A_RECEBER'];

Map<String, String> pdvSelecaoUrls(
  Map<String, dynamic> source, {
  List<String> keys = const ['PRODUTO', 'SERVICO'],
  String apiBaseUrl = AppConfig.baseUrl,
}) {
  final urls = <String, String>{};
  for (final key in keys) {
    final value = source[key];
    if (value is! String) continue;
    final uri = Uri.tryParse(value.trim());
    if (uri == null || uri.host.isEmpty || uri.userInfo.isNotEmpty) continue;
    if (uri.scheme == 'https') {
      urls[key] = uri.toString();
      continue;
    }
    if (!kDebugMode || uri.scheme != 'http') continue;
    final loopback = uri.host == 'localhost' || uri.host == '127.0.0.1';
    final api = Uri.parse(apiBaseUrl);
    // No emulador Android, localhost é o próprio dispositivo.
    if (api.host == '10.0.2.2' && (loopback || uri.host == api.host)) {
      urls[key] = uri.replace(host: api.host).toString();
    } else if (loopback) {
      urls[key] = uri.toString();
    }
  }
  return urls;
}
