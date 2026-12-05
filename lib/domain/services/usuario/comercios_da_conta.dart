import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';
import 'package:uuid/uuid.dart';

import '../../../core/config/app_config.dart';
import '../../../core/services/auth_service.dart';
import '../../../core/services/http_client_factory.dart';

class ComerciosDaConta {
  Future<void> criar(String nome) async {
    final auth = AuthService();
    final token = await auth.getAccessToken();
    final usuario = await auth.getUserId();
    if (token == null || usuario == null) throw StateError('SESSAO_EXPIRADA');

    final prefs = await SharedPreferences.getInstance();
    final key = 'six.comercio.pedido.$usuario.${Uri.encodeComponent(nome)}';
    final pedido = prefs.getString(key) ?? const Uuid().v4();
    await prefs.setString(key, pedido);
    final client = createHttpClient();
    try {
      final response = await client.post(
        Uri.parse('${AppConfig.baseUrl}/private/api/usuario/comercios'),
        headers: {'Authorization': 'Bearer $token', 'Content-Type': 'application/json'},
        body: jsonEncode({'nome': nome, 'pedidoId': pedido}),
      ).timeout(const Duration(seconds: 20));
      if (response.statusCode != 201) throw StateError('COMERCIO_NAO_CRIADO');
      await prefs.remove(key);
    } finally {
      client.close();
    }
  }
}
