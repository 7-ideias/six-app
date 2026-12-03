import 'dart:convert';

import 'package:http/http.dart' as http;

import '../config/app_config.dart';
import '../exceptions/registro_otp_exception.dart';
import '../utils/registration_email.dart';
import 'http_client_factory.dart';

class NovaEmpresaService {
  NovaEmpresaService({http.Client? client})
    : _client = client ?? createHttpClient();

  final http.Client _client;

  Uri get _endpoint =>
      Uri.parse('${AppConfig.baseUrl}/public/api/login/nova-empresa');

  /// Cria a empresa e o usuário administrador.
  ///
  /// Fluxo temporariamente simplificado: apenas [login] e [senha] são
  /// obrigatórios. Campos adicionais continuam opcionais para manter
  /// compatibilidade com chamadas antigas.
  Future<void> criarNovaEmpresa({
    String? login,
    String? email,
    required String senha,
    String? nome,
    String? sobrenome,
    String? celular,
    String? username,
    String? comercioId,
    List<String> permissoes = const ['ADMINISTRADOR'],
  }) async {
    final identificador = (login ?? username ?? email ?? '').trim();
    if (!isRegistrationEmail(identificador)) {
      throw const FormatException('Informe um e-mail válido.');
    }

    final payload = <String, dynamic>{
      'login': identificador,
      'username': identificador,
      'senha': senha,
      'senhaInicial': senha,
      'permissoes': permissoes,
      'email': identificador,
      if (nome != null && nome.isNotEmpty) 'nome': nome,
      if (sobrenome != null && sobrenome.isNotEmpty) 'sobrenome': sobrenome,
      if (celular != null && celular.isNotEmpty) 'celular': celular,
      if (comercioId != null && comercioId.isNotEmpty) 'comercioId': comercioId,
    };

    final response = await _client.post(
      _endpoint,
      headers: const {'Content-Type': 'application/json'},
      body: jsonEncode(payload),
    );

    if (response.statusCode >= 200 && response.statusCode < 300) return;

    // Mantém compatibilidade com fluxos antigos enquanto o backend ainda pode
    // responder erros de OTP em ambientes não atualizados.
    if (response.statusCode == 403) {
      throw RegistroOtpException.fromResponse(
        statusCode: response.statusCode,
        body: response.body,
      );
    }

    throw Exception(
      'Falha ao criar empresa (${response.statusCode}): ${response.body}',
    );
  }
}
