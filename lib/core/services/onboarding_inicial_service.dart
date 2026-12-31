import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../data/models/onboarding_inicial_model.dart';
import '../config/app_config.dart';
import 'auth_service.dart';
import 'http_client_factory.dart';

class OnboardingInicialService {
  OnboardingInicialService({AuthService? authService, http.Client? client})
    : _authService = authService ?? AuthService(),
      _client = client ?? createHttpClient();

  final AuthService _authService;
  final http.Client _client;

  Uri get _uri =>
      Uri.parse('${AppConfig.baseUrl}/private/api/onboarding-inicial');

  Future<OnboardingInicialModel> buscar() async {
    final http.Response response = await _client.get(
      _uri,
      headers: await _headers(contentType: false),
    );
    return _decode(response);
  }

  Future<OnboardingInicialModel> buscarProgressivo(String empresa) async {
    final revision = AuthService.sessionRevision;
    final response = await _client.get(
      _uri,
      headers: await _headers(contentType: false, empresaEsperada: empresa),
    );
    if (revision != AuthService.sessionRevision) {
      throw const OnboardingInicialException(statusCode: 409);
    }
    final model = _decode(response);
    if (model.empresaId != null && model.empresaId != empresa) {
      throw const OnboardingInicialException(statusCode: 409);
    }
    return model;
  }

  Future<OnboardingInicialModel> concluir(
    ConcluirOnboardingInicialRequest request,
  ) async {
    final http.Response response = await _client.put(
      _uri,
      headers: await _headers(contentType: true),
      body: jsonEncode(request.toJson()),
    );
    return _decode(response);
  }

  Future<OnboardingInicialModel> concluirProgressivo(
    String empresa,
    ConcluirOnboardingInicialRequest request,
  ) async {
    final revision = AuthService.sessionRevision;
    final response = await _client.put(
      _uri,
      headers: await _headers(contentType: true, empresaEsperada: empresa),
      body: jsonEncode(request.toJson()),
    );
    if (revision != AuthService.sessionRevision) {
      throw const OnboardingInicialException(statusCode: 409);
    }
    return _decode(response);
  }

  Future<Map<String, dynamic>> buscarConfiguracaoOrigem(
    String empresa,
    String origem,
  ) async {
    final revision = AuthService.sessionRevision;
    final response = await _client.get(
      Uri.parse(
        '$_uri/configuracao-origem',
      ).replace(queryParameters: {'origem': origem}),
      headers: await _headers(contentType: false, empresaEsperada: empresa),
    );
    if (revision != AuthService.sessionRevision || response.statusCode != 200) {
      throw OnboardingInicialException(statusCode: response.statusCode);
    }
    return Map<String, dynamic>.from(jsonDecode(response.body) as Map);
  }

  Future<Map<String, dynamic>> salvarRascunho(
    String etapa,
    int? versao,
    ConcluirOnboardingInicialRequest dados, {
    required String empresa,
  }) async {
    final revision = AuthService.sessionRevision;
    final response = await _client.put(
      Uri.parse('$_uri/rascunho'),
      headers: await _headers(contentType: true, empresaEsperada: empresa),
      body: jsonEncode({
        'etapa': etapa,
        'versao': versao,
        'dados': dados.toJson(),
      }),
    );
    if (revision != AuthService.sessionRevision || response.statusCode != 200) {
      throw OnboardingInicialException(statusCode: response.statusCode);
    }
    return Map<String, dynamic>.from(jsonDecode(response.body) as Map);
  }

  Future<Map<String, dynamic>> extra(
    String empresa,
    String path, {
    Map<String, dynamic>? body,
    Map<String, String>? query,
  }) async {
    final revision = AuthService.sessionRevision;
    final uri = Uri.parse('$_uri/$path').replace(queryParameters: query);
    final headers = await _headers(
      contentType: body != null,
      empresaEsperada: empresa,
    );
    final response =
        body == null
            ? await _client.get(uri, headers: headers)
            : await _client.put(uri, headers: headers, body: jsonEncode(body));
    if (revision != AuthService.sessionRevision || response.statusCode != 200) {
      throw OnboardingInicialException(statusCode: response.statusCode);
    }
    return Map<String, dynamic>.from(jsonDecode(response.body) as Map);
  }

  void dispose() => _client.close();

  Future<Map<String, String>> _headers({
    required bool contentType,
    String? empresaEsperada,
  }) async {
    final revision = AuthService.sessionRevision;
    final String? token = await _authService.getAccessToken();
    final String? empresaId = await _authService.getEmpresaId();
    if (revision != AuthService.sessionRevision ||
        (empresaEsperada != null && empresaEsperada != empresaId)) {
      throw const OnboardingInicialException(
        statusCode: 409,
        code: 'CONTEXTO_EMPRESA_ALTERADO',
      );
    }
    if (token == null ||
        token.trim().isEmpty ||
        empresaId == null ||
        empresaId.trim().isEmpty) {
      throw const OnboardingInicialException(statusCode: 401);
    }
    return <String, String>{
      'accept': 'application/json',
      if (contentType) 'Content-Type': 'application/json',
      'idUnicoDaEmpresa': empresaId,
      'Authorization': 'Bearer $token',
    };
  }

  OnboardingInicialModel _decode(http.Response response) {
    if (response.statusCode != 200) {
      String? code;
      try {
        final dynamic body = jsonDecode(response.body);
        if (body is Map<String, dynamic>) {
          code = body['codigo']?.toString() ?? body['code']?.toString();
        }
      } catch (_) {
        // A tela resolve a falha pelo status quando a API não retorna JSON.
      }
      throw OnboardingInicialException(
        statusCode: response.statusCode,
        code: code,
      );
    }
    final dynamic decoded = jsonDecode(response.body);
    if (decoded is! Map<String, dynamic>) {
      throw const OnboardingInicialException(statusCode: 0);
    }
    return OnboardingInicialModel.fromJson(decoded);
  }
}

class OnboardingInicialException implements Exception {
  const OnboardingInicialException({required this.statusCode, this.code});

  final int statusCode;
  final String? code;

  @override
  String toString() =>
      'OnboardingInicialException(statusCode: $statusCode, code: $code)';
}
