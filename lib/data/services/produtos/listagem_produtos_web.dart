import 'package:http/http.dart' as http;
import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';
import '../../../core/config/app_config.dart';
import '../../../core/services/auth_service.dart';
import '../../../core/services/http_client_factory.dart';

class ListagemProdutosWeb {
  final _auth = AuthService();
  final _revision = AuthService.sessionRevision;
  final String? directoryPlatform;
  final bool cadastro;
  ListagemProdutosWeb({http.Client? client, this.directoryPlatform, this.cadastro = false})
    : _client = client ?? createHttpClient();
  final http.Client _client;
  Future<void> _pending = Future.value();
  String _company = '', _user = '';
  String get _key => jsonEncode([
    directoryPlatform == null ? (cadastro ? 'produtos.cadastro.web' : 'produtos.web') : 'directory.$directoryPlatform',
    _user,
    _company,
  ]);

  Future<Map<String, String>> _headers() async {
    final token = await _auth.getAccessToken();
    if (token == null ||
        token.isEmpty ||
        _user.isEmpty ||
        _company.isEmpty ||
        _user != await _auth.getUserId() ||
        _company != await _auth.getEmpresaId() ||
        _revision != AuthService.sessionRevision) {
      throw StateError('session');
    }
    return {
      'Authorization': 'Bearer $token',
      'Content-Type': 'application/json',
      'idUnicoDaEmpresa': _company,
    };
  }

  Future<void>? _identidade;
  Future<void> _carregarIdentidade() async {
    _company = await _auth.getEmpresaId() ?? '';
    _user = await _auth.getUserId() ?? '';
  }

  Future<void> restore(void Function(Map<String, dynamic>) apply) async {
    await (_identidade ??= _carregarIdentidade());
    if (_user.isEmpty ||
        _company.isEmpty ||
        _revision != AuthService.sessionRevision) {
      return;
    }
    final cache = await SharedPreferences.getInstance();
    try {
      apply(jsonDecode(cache.getString(_key) ?? '{}') as Map<String, dynamic>);
    } on FormatException {
      await cache.remove(_key);
    }
    final response = await _client
        .get(
          Uri.parse(
            directoryPlatform == null
                ? '${AppConfig.baseUrl}/private/api/produtos/web/preferencias${cadastro ? '?cadastro=true' : ''}'
                : '${AppConfig.baseUrl}/private/api/admin/diretorio/preferencias/$directoryPlatform',
          ),
          headers: await _headers(),
        )
        .timeout(const Duration(seconds: 12));
    if (response.statusCode != 200 ||
        _changed ||
        _revision != AuthService.sessionRevision) {
      return;
    }
    final data =
        jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
    if (data.isNotEmpty) {
      apply(data);
      await cache.setString(_key, jsonEncode(data));
    }
  }

  bool _changed = false;
  Future<void> save(Map<String, dynamic> preferences) {
    _changed = true;
    final body = jsonEncode(preferences);
    final write = _pending.then((_) async {
      await (_identidade ??= _carregarIdentidade());
      final headers = await _headers();
      await (await SharedPreferences.getInstance()).setString(_key, body);
      final response = await _client
          .post(
            Uri.parse(
              directoryPlatform == null
                  ? '${AppConfig.baseUrl}/private/api/eventos/atualizacoes-simples?${cadastro ? 'produtosCadastroWeb' : 'produtosWeb'}=true'
                  : '${AppConfig.baseUrl}/private/api/admin/diretorio/preferencias/$directoryPlatform',
            ),
            headers: headers,
            body: body,
          )
          .timeout(const Duration(seconds: 15));
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw StateError('HTTP ${response.statusCode}');
      }
    });
    _pending = write.catchError((Object _) {});
    return write;
  }

  void dispose() => _pending.whenComplete(_client.close);
}
