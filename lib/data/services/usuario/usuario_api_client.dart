import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../../core/config/app_config.dart';
import '../../../core/services/auth_service.dart';
import '../../../core/services/http_client_factory.dart';
import '../../models/colaborador_convite_model.dart';
import '../../models/usuario_model.dart';

abstract class UsuarioApiClient {
  Future<UsuarioModel> buscarDadosPessoais();

  Future<UsuarioModel?> atualizarDadosPessoais(UsuarioModel usuario);

  Future<void> atualizarPreferenciasIndividuais(Map<String, dynamic> body);

  Future<List<EmpresaVinculoWebModel>> listarEmpresasVinculadas({bool incluirLogos = false});
}

class HttpUsuarioApiClient implements UsuarioApiClient {
  HttpUsuarioApiClient({http.Client? httpClient})
    : _httpClient = httpClient ?? createHttpClient();

  final http.Client _httpClient;
  final AuthService _authService = AuthService();

  static final Uri _dadosPessoaisUri = Uri.parse(
    '${AppConfig.baseUrl}/private/api/dados-pessoais',
  );

  static final Uri _preferenciasUri = Uri.parse(
    '${AppConfig.baseUrl}/private/api/eventos/atualizacoes-simples',
  );
  static final Uri _empresasVinculadasUri = Uri.parse(
    '${AppConfig.baseUrl}/private/api/usuario/empresas-vinculos',
  );

  @override
  Future<UsuarioModel> buscarDadosPessoais() async {
    final http.Response response = await _httpClient.get(
      _dadosPessoaisUri,
      headers: await _headers(acceptOnly: true),
    );

    if (response.statusCode != 200) {
      throw UsuarioApiException(statusCode: response.statusCode);
    }

    return _decodeUsuario(utf8.decode(response.bodyBytes));
  }

  @override
  Future<UsuarioModel?> atualizarDadosPessoais(UsuarioModel usuario) async {
    final http.Response response = await _httpClient.put(
      _dadosPessoaisUri,
      headers: await _headers(),
      body: jsonEncode(usuario.toJson()),
    );

    if (response.statusCode == 204) {
      return null;
    }

    if (response.statusCode != 200) {
      throw UsuarioApiException(statusCode: response.statusCode);
    }

    return _decodeUsuario(utf8.decode(response.bodyBytes));
  }

  @override
  Future<void> atualizarPreferenciasIndividuais(
    Map<String, dynamic> body,
  ) async {
    if (body.isEmpty) {
      return;
    }

    final Map<String, dynamic> eventBody = <String, dynamic>{
      'tipo': 'PREFERENCIAS_INDIVIDUAIS_DO_USUARIO',
      'origem': 'sixapp-flutter',
      'recurso': 'preferenciasIndividuaisDoUsuario',
      'acao': 'ATUALIZAR_PARCIAL',
      'ocorridoEm': DateTime.now().toUtc().toIso8601String(),
      'payload': body,
    };

    final http.Response response = await _httpClient.post(
      _preferenciasUri,
      headers: await _headers(),
      body: jsonEncode(eventBody),
    );

    // Versões antigas do servidor aceitam eventos desconhecidos sem gravá-los.
    if (body.containsKey('exibirCardDataVenda') && response.statusCode != 204) {
      throw UsuarioApiException(statusCode: response.statusCode);
    }
    if (response.statusCode != 200 &&
        response.statusCode != 202 &&
        response.statusCode != 204) {
      throw UsuarioApiException(statusCode: response.statusCode);
    }
  }

  @override
  Future<List<EmpresaVinculoWebModel>> listarEmpresasVinculadas({bool incluirLogos = false}) async {
    final http.Response response = await _httpClient.get(
      incluirLogos
          ? _empresasVinculadasUri.replace(queryParameters: {'incluirLogos': 'true'})
          : _empresasVinculadasUri,
      headers: await _headers(acceptOnly: true, includeEmpresaId: false),
    );

    if (response.statusCode != 200) {
      throw UsuarioApiException(statusCode: response.statusCode);
    }

    final dynamic decoded = jsonDecode(response.body);
    if (decoded is! List) {
      throw const UsuarioApiException(statusCode: 0);
    }

    return decoded
        .whereType<Map<String, dynamic>>()
        .map(EmpresaVinculoWebModel.fromJson)
        .toList(growable: false);
  }

  Future<Map<String, String>> _headers({
    bool acceptOnly = false,
    bool includeEmpresaId = true,
  }) async {
    final String? token = await _authService.getAccessToken();
    final String? empresaId =
        includeEmpresaId ? await _authService.getEmpresaId() : null;

    if (token == null ||
        token.trim().isEmpty ||
        (includeEmpresaId && (empresaId == null || empresaId.trim().isEmpty))) {
      throw const UsuarioApiException(statusCode: 401);
    }

    return <String, String>{
      if (!acceptOnly) 'Content-Type': 'application/json',
      'accept': 'application/json',
      if (includeEmpresaId) 'idUnicoDaEmpresa': empresaId!,
      'Authorization': 'Bearer $token',
    };
  }

  UsuarioModel _decodeUsuario(String body) {
    final dynamic decoded = jsonDecode(body);
    if (decoded is! Map<String, dynamic>) {
      throw const UsuarioApiException(statusCode: 0);
    }

    return UsuarioModel.fromJson(decoded);
  }
}

class UsuarioApiException implements Exception {
  const UsuarioApiException({required this.statusCode});

  final int statusCode;

  @override
  String toString() => 'UsuarioApiException(statusCode: $statusCode)';
}
