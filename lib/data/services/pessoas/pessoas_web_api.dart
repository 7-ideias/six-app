import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../core/config/app_config.dart';
import '../../../core/services/auth_service.dart';
import '../../../core/services/http_client_factory.dart';

typedef PessoaJson = Map<String, dynamic>;

class PessoasWebApi {
  PessoasWebApi(this.lista);
  final String lista;
  final _client = createHttpClient();
  final _auth = AuthService();
  late String empresa, usuario;
  String get cache => jsonEncode(['pessoas.web', usuario, empresa, lista]);

  Future<void> iniciar() async {
    empresa = await _auth.getEmpresaId() ?? '';
    usuario = await _auth.getUserId() ?? '';
    if (empresa.isEmpty || usuario.isEmpty) throw StateError('session');
  }

  Future<Map<String, String>> _headers() async {
    final token = await _auth.getAccessToken();
    if (token == null ||
        token.isEmpty ||
        empresa != await _auth.getEmpresaId() ||
        usuario != await _auth.getUserId()) {
      throw StateError('session');
    }
    return {
      'Authorization': 'Bearer $token',
      'Content-Type': 'application/json',
      'idUnicoDaEmpresa': empresa,
    };
  }

  Future<PessoaJson> consultar(
    Map<String, String> params, {
    bool preferencias = false,
  }) async {
    final uri = Uri.parse(
      '${AppConfig.baseUrl}/private/api/pessoas/$lista${preferencias ? "/preferencias" : ""}',
    ).replace(queryParameters: params);
    final r = await _client
        .get(uri, headers: await _headers())
        .timeout(const Duration(seconds: 20));
    if (r.statusCode != 200) throw StateError('HTTP ${r.statusCode}');
    return jsonDecode(utf8.decode(r.bodyBytes)) as PessoaJson;
  }

  Future<PessoaJson> restaurar() async {
    final local = await SharedPreferences.getInstance();
    try {
      final prefs = await consultar({}, preferencias: true);
      if (prefs.isNotEmpty) {
        await local.setString(cache, jsonEncode(prefs));
        return prefs;
      }
    } catch (_) {
      // A falha na sincronização não deve impedir a consulta.
    }
    return jsonDecode(local.getString(cache) ?? '{}') as PessoaJson;
  }

  Future<void> salvar(PessoaJson prefs) async {
    final body = jsonEncode(prefs);
    await (await SharedPreferences.getInstance()).setString(cache, body);
    final uri = Uri.parse(
      '${AppConfig.baseUrl}/private/api/eventos/atualizacoes-simples',
    ).replace(queryParameters: {'pessoasWeb': lista});
    final r = await _client
        .post(uri, headers: await _headers(), body: body)
        .timeout(const Duration(seconds: 15));
    if (r.statusCode < 200 || r.statusCode >= 300) {
      throw StateError('HTTP ${r.statusCode}');
    }
  }

  void dispose() => _client.close();
}
