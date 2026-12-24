import 'package:sixpos/core/services/controle_recebimento.dart';
import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../../core/config/app_config.dart';
import '../../../core/services/auth_service.dart';
import '../../../core/services/http_client_factory.dart';
import '../../models/atendimento_tecnico_models.dart';
import '../../models/dominio_models.dart';

class AtendimentoTecnicoApiClient {
  AtendimentoTecnicoApiClient({http.Client? httpClient})
    : _httpClient = httpClient ?? createHttpClient();

  final http.Client _httpClient;

  Future<bool> regraCliente({bool? exigirCliente}) async {
    final uri = Uri.parse('${AppConfig.baseUrl}/atendimentos-tecnicos/regras');
    final headers = await _headers();
    final response = exigirCliente == null
        ? await _httpClient.get(uri, headers: headers)
        : await _httpClient.put(uri, headers: headers,
            body: jsonEncode({'exigirCliente': exigirCliente}));
    if (response.statusCode != 200) {
      throw AtendimentoTecnicoApiException(
        statusCode: response.statusCode, body: _decodeBody(response));
    }
    return jsonDecode(_decodeBody(response))['exigirCliente'] as bool;
  }

  Future<AtendimentoTecnicoDominiosBaseModel> buscarDominiosBase() async {
    final response = await _httpClient.get(
      Uri.parse('${AppConfig.baseUrl}/dominios/atendimento-tecnico/base'),
      headers: await _headers(),
    );
    if (response.statusCode != 200) {
      throw AtendimentoTecnicoApiException(
        statusCode: response.statusCode,
        body: _decodeBody(response),
      );
    }
    return AtendimentoTecnicoDominiosBaseModel.fromJson(
      jsonDecode(_decodeBody(response)) as Map<String, dynamic>,
    );
  }

  Future<List<DominioStatusAtendimentoCustomizacaoModel>>
  listarCustomizacoesStatusAtendimento() async {
    final response = await _httpClient.get(
      Uri.parse(
        '${AppConfig.baseUrl}/dominios/atendimento-tecnico/status/customizacoes',
      ),
      headers: await _headers(),
    );
    if (response.statusCode == 204) {
      return <DominioStatusAtendimentoCustomizacaoModel>[];
    }
    if (response.statusCode != 200) {
      throw AtendimentoTecnicoApiException(
        statusCode: response.statusCode,
        body: _decodeBody(response),
      );
    }
    final decoded = jsonDecode(_decodeBody(response));
    if (decoded is! List) return <DominioStatusAtendimentoCustomizacaoModel>[];
    return decoded
        .whereType<Map<String, dynamic>>()
        .map(DominioStatusAtendimentoCustomizacaoModel.fromJson)
        .toList(growable: false);
  }

  Future<List<DominioStatusAtendimentoCustomizacaoModel>>
  salvarCustomizacoesStatusAtendimento(
    List<Map<String, dynamic>> customizacoes,
  ) async {
    final response = await _httpClient.put(
      Uri.parse(
        '${AppConfig.baseUrl}/dominios/atendimento-tecnico/status/customizacoes',
      ),
      headers: await _headers(),
      body: jsonEncode(customizacoes),
    );
    if (response.statusCode != 200) {
      throw AtendimentoTecnicoApiException(
        statusCode: response.statusCode,
        body: _decodeBody(response),
      );
    }
    final decoded = jsonDecode(_decodeBody(response));
    if (decoded is! List) return <DominioStatusAtendimentoCustomizacaoModel>[];
    return decoded
        .whereType<Map<String, dynamic>>()
        .map(DominioStatusAtendimentoCustomizacaoModel.fromJson)
        .toList(growable: false);
  }

  Future<List<AtendimentoTecnicoModel>> listar({String? status}) => listarDoDia(null, status: status);

  Future<List<AtendimentoTecnicoModel>> listarDoDia(String? indicador, {String? status}) async {
    final String? normalizedStatus = _blankAsNull(status);
    final Uri uri = Uri.parse('${AppConfig.baseUrl}/atendimentos-tecnicos')
        .replace(
          queryParameters: indicador != null
              ? {'indicador': indicador}
              : normalizedStatus == null
              ? null
              : <String, String>{'status': normalizedStatus},
        );
    final response = await _httpClient.get(uri, headers: await _headers());
    if (response.statusCode == 204) return <AtendimentoTecnicoModel>[];
    if (response.statusCode != 200) {
      throw AtendimentoTecnicoApiException(
        statusCode: response.statusCode,
        body: _decodeBody(response),
      );
    }
    final decoded = jsonDecode(_decodeBody(response));
    if (decoded is! List) return <AtendimentoTecnicoModel>[];
    return decoded
        .whereType<Map<String, dynamic>>()
        .map(AtendimentoTecnicoModel.fromJson)
        .toList(growable: false);
  }

  Future<AtendimentoTecnicoModel> buscarPorId(String id) async {
    final response = await _httpClient.get(
      Uri.parse('${AppConfig.baseUrl}/atendimentos-tecnicos/$id'),
      headers: await _headers(),
    );
    if (response.statusCode != 200) {
      throw AtendimentoTecnicoApiException(
        statusCode: response.statusCode,
        body: _decodeBody(response),
      );
    }
    return AtendimentoTecnicoModel.fromJson(
      jsonDecode(_decodeBody(response)) as Map<String, dynamic>,
    );
  }

  Future<AtendimentoTecnicoModel> criar(
    AtendimentoTecnicoCreateInput input, {
    DateTime? dataVencimentoEm,
  }) async {
    final body = input.toJson()
      ..['dataVencimentoEm'] = _dateOnly(
        dataVencimentoEm ?? input.validadeOrcamentoEm,
      );
    final response = await _httpClient.post(
      Uri.parse('${AppConfig.baseUrl}/atendimentos-tecnicos'),
      headers: await _headers(),
      body: jsonEncode(body),
    );
    if (response.statusCode != 201) {
      throw AtendimentoTecnicoApiException(
        statusCode: response.statusCode,
        body: _decodeBody(response),
      );
    }
    return AtendimentoTecnicoModel.fromJson(
      jsonDecode(_decodeBody(response)) as Map<String, dynamic>,
    );
  }

  Future<AtendimentoTecnicoModel> atualizar({
    required String id,
    required AtendimentoTecnicoUpdateInput input,
    DateTime? dataVencimentoEm,
  }) async {
    final body = input.toJson()
      ..['dataVencimentoEm'] = _dateOnly(
        dataVencimentoEm ?? input.validadeOrcamentoEm,
      );
    final response = await _httpClient.put(
      Uri.parse('${AppConfig.baseUrl}/atendimentos-tecnicos/$id'),
      headers: await _headers(),
      body: jsonEncode(body),
    );
    if (response.statusCode != 200) {
      throw AtendimentoTecnicoApiException(
        statusCode: response.statusCode,
        body: _decodeBody(response),
      );
    }
    return AtendimentoTecnicoModel.fromJson(
      jsonDecode(_decodeBody(response)) as Map<String, dynamic>,
    );
  }

  Future<AtendimentoTecnicoModel> receber({
    required String id,
    required AtendimentoTecnicoRecebimentoInput input,
  }) async {
    final response = await ControleRecebimento.enviar(_httpClient,
      Uri.parse('${AppConfig.baseUrl}/atendimentos-tecnicos/$id/recebimentos'),
      headers: await _headers(),
      body: jsonEncode(input.toJson()),
    );
    if (response.statusCode != 200) {
      throw AtendimentoTecnicoApiException(
        statusCode: response.statusCode,
        body: _decodeBody(response),
      );
    }
    return AtendimentoTecnicoModel.fromJson(
      jsonDecode(_decodeBody(response)) as Map<String, dynamic>,
    );
  }

  Future<void> atribuirResponsavel(String ordem, String tecnico, String nome) async {
    final response = await _httpClient.patch(
      Uri.parse('${AppConfig.baseUrl}/atendimentos-tecnicos/$ordem/responsavel'),
      headers: await _headers(),
      body: jsonEncode({'idTecnicoResponsavel': tecnico, 'nomeTecnicoResponsavel': nome}),
    );
    if (response.statusCode != 204) {
      throw AtendimentoTecnicoApiException(statusCode: response.statusCode, body: _decodeBody(response));
    }
  }

  Future<AtendimentoTecnicoModel> alterarStatus({
    required String id,
    required int statusId,
    required String statusCodigo,
    required String statusI18nKey,
    String? observacao,
    bool bypassAssinatura = false,
  }) async {
    final response = await _httpClient.patch(
      Uri.parse('${AppConfig.baseUrl}/atendimentos-tecnicos/$id/status'),
      headers: await _headers(),
      body: jsonEncode(<String, dynamic>{
        'statusId': statusId,
        'statusCodigo': statusCodigo,
        'statusI18nKey': statusI18nKey,
        'observacao': observacao,
        'bypassAssinatura': bypassAssinatura,
      }),
    );
    if (response.statusCode != 200) {
      throw AtendimentoTecnicoApiException(
        statusCode: response.statusCode,
        body: _decodeBody(response),
      );
    }
    return AtendimentoTecnicoModel.fromJson(
      jsonDecode(_decodeBody(response)) as Map<String, dynamic>,
    );
  }

  Future<AtendimentoTecnicoModel> assinarNoDispositivo({
    required String id,
    required int statusId,
    required String statusCodigo,
    required String statusI18nKey,
    String? observacaoStatus,
    required String nomeAssinante,
    String? documentoAssinante,
    required String assinaturaDataUrl,
    String? observacaoAssinatura,
  }) async {
    final response = await _httpClient.post(
      Uri.parse(
        '${AppConfig.baseUrl}/atendimentos-tecnicos/$id/assinatura/dispositivo',
      ),
      headers: await _headers(),
      body: jsonEncode(<String, dynamic>{
        'statusId': statusId,
        'statusCodigo': statusCodigo,
        'statusI18nKey': statusI18nKey,
        'observacaoStatus': observacaoStatus,
        'nomeAssinante': nomeAssinante,
        'documentoAssinante': documentoAssinante,
        'assinaturaDataUrl': assinaturaDataUrl,
        'observacaoAssinatura': observacaoAssinatura,
      }),
    );
    if (response.statusCode != 200) {
      throw AtendimentoTecnicoApiException(
        statusCode: response.statusCode,
        body: _decodeBody(response),
      );
    }
    return AtendimentoTecnicoModel.fromJson(
      jsonDecode(_decodeBody(response)) as Map<String, dynamic>,
    );
  }

  Future<AtendimentoTecnicoModel> cancelar({
    required String id,
    String? observacao,
  }) async {
    final response = await _httpClient.post(
      Uri.parse('${AppConfig.baseUrl}/atendimentos-tecnicos/$id/cancelar'),
      headers: await _headers(),
      body: jsonEncode(<String, dynamic>{'observacao': observacao}),
    );
    if (response.statusCode != 200) {
      throw AtendimentoTecnicoApiException(
        statusCode: response.statusCode,
        body: _decodeBody(response),
      );
    }
    return AtendimentoTecnicoModel.fromJson(
      jsonDecode(_decodeBody(response)) as Map<String, dynamic>,
    );
  }

  Future<AtendimentoTecnicoPdfResponseModel> gerarPdf({
    required String id,
  }) async {
    final response = await _httpClient
        .get(
          Uri.parse('${AppConfig.baseUrl}/atendimentos-tecnicos/$id/pdf'),
          headers: await _headers(),
        )
        .timeout(const Duration(seconds: 45));
    if (response.statusCode != 200) {
      throw AtendimentoTecnicoApiException(
        statusCode: response.statusCode,
        body: _decodeBody(response),
      );
    }
    return AtendimentoTecnicoPdfResponseModel.fromJson(
      jsonDecode(_decodeBody(response)) as Map<String, dynamic>,
    );
  }

  Future<Map<String, dynamic>> gerarLinkAssinatura({
    required String id,
    required String baseUrl,
  }) async {
    final response = await _httpClient.post(
      Uri.parse(
        '${AppConfig.baseUrl}/atendimentos-tecnicos/$id/assinatura/link',
      ),
      headers: await _headers(),
      body: jsonEncode(<String, dynamic>{
        'baseUrl': '${AppConfig.baseUrl}/atendimento/assinatura',
        'validadeMinutos': 1440,
      }),
    );
    if (response.statusCode != 201) {
      throw AtendimentoTecnicoApiException(
        statusCode: response.statusCode,
        body: _decodeBody(response),
      );
    }
    return jsonDecode(_decodeBody(response)) as Map<String, dynamic>;
  }

  Future<AtendimentoTecnicoStatusPublicoLinkModel> gerarLinkStatusPublico({
    required String id,
    required String baseUrl,
  }) async {
    final response = await _httpClient.post(
      Uri.parse(
        '${AppConfig.baseUrl}/atendimentos-tecnicos/$id/status-publico/link',
      ),
      headers: await _headers(),
      body: jsonEncode(<String, dynamic>{
        'baseUrl': '${AppConfig.baseUrl}/atendimento/status',
        'validadeMinutos': 129600,
      }),
    );
    if (response.statusCode != 201) {
      throw AtendimentoTecnicoApiException(
        statusCode: response.statusCode,
        body: _decodeBody(response),
      );
    }
    return AtendimentoTecnicoStatusPublicoLinkModel.fromJson(
      jsonDecode(_decodeBody(response)) as Map<String, dynamic>,
    );
  }

  Future<AtendimentoTecnicoStatusPublicoModel> consultarStatusPublico({
    required String idUnicoDaEmpresa,
    required String token,
  }) async {
    final uri =
        Uri.parse(
          '${AppConfig.baseUrl}/public/api/atendimentos-tecnicos/status',
        ).replace(
          queryParameters: <String, String>{
            'idUnicoDaEmpresa': idUnicoDaEmpresa,
            'token': token,
          },
        );
    final response = await _httpClient.get(uri, headers: _publicHeaders());
    if (response.statusCode != 200) {
      throw AtendimentoTecnicoApiException(
        statusCode: response.statusCode,
        body: _decodeBody(response),
      );
    }
    return AtendimentoTecnicoStatusPublicoModel.fromJson(
      jsonDecode(_decodeBody(response)) as Map<String, dynamic>,
    );
  }

  Future<AtendimentoTecnicoStatusPublicoLinkModel>
  gerarLinkAssinaturaPeloStatusPublico({
    required String idUnicoDaEmpresa,
    required String token,
    required String baseUrl,
  }) async {
    final response = await _httpClient.post(
      Uri.parse(
        '${AppConfig.baseUrl}/public/api/atendimentos-tecnicos/status/assinatura-link',
      ),
      headers: _publicHeaders(),
      body: jsonEncode(<String, dynamic>{
        'idUnicoDaEmpresa': idUnicoDaEmpresa,
        'token': token,
        'baseUrl': '${AppConfig.baseUrl}/atendimento/assinatura',
        'validadeMinutos': 1440,
      }),
    );
    if (response.statusCode != 201) {
      throw AtendimentoTecnicoApiException(
        statusCode: response.statusCode,
        body: _decodeBody(response),
      );
    }
    return AtendimentoTecnicoStatusPublicoLinkModel.fromJson(
      jsonDecode(_decodeBody(response)) as Map<String, dynamic>,
    );
  }

  Future<Map<String, dynamic>> consultarAssinaturaPublica({
    required String idUnicoDaEmpresa,
    required String token,
  }) async {
    final uri =
        Uri.parse(
          '${AppConfig.baseUrl}/public/api/atendimentos-tecnicos/assinatura',
        ).replace(
          queryParameters: <String, String>{
            'idUnicoDaEmpresa': idUnicoDaEmpresa,
            'token': token,
          },
        );
    final response = await _httpClient.get(uri, headers: _publicHeaders());
    if (response.statusCode != 200) {
      throw AtendimentoTecnicoApiException(
        statusCode: response.statusCode,
        body: _decodeBody(response),
      );
    }
    return jsonDecode(_decodeBody(response)) as Map<String, dynamic>;
  }

  Future<Map<String, dynamic>> aprovarAssinaturaPublica({
    required String idUnicoDaEmpresa,
    required String token,
    required String nomeAssinante,
    required String? documentoAssinante,
    required String assinaturaDataUrl,
    required String? observacao,
  }) async {
    final response = await _httpClient.post(
      Uri.parse(
        '${AppConfig.baseUrl}/public/api/atendimentos-tecnicos/assinatura/aprovar',
      ),
      headers: _publicHeaders(),
      body: jsonEncode(<String, dynamic>{
        'idUnicoDaEmpresa': idUnicoDaEmpresa,
        'token': token,
        'nomeAssinante': nomeAssinante,
        'documentoAssinante': documentoAssinante,
        'assinaturaDataUrl': assinaturaDataUrl,
        'aceitouTermos': true,
        'observacao': observacao,
      }),
    );
    if (response.statusCode != 201) {
      throw AtendimentoTecnicoApiException(
        statusCode: response.statusCode,
        body: _decodeBody(response),
      );
    }
    return jsonDecode(_decodeBody(response)) as Map<String, dynamic>;
  }

  Future<Map<String, String>> _headers() async {
    final authService = AuthService();
    final jwtToken = await authService.getAccessToken();
    final idUnicoDaEmpresa = await authService.getEmpresaId();
    return <String, String>{
      'idUnicoDaEmpresa': idUnicoDaEmpresa ?? '',
      'Content-Type': 'application/json; charset=utf-8',
      'Accept': 'application/json; charset=utf-8',
      'Authorization': 'Bearer ${jwtToken ?? ''}',
    };
  }

  Map<String, String> _publicHeaders() => const <String, String>{
    'Content-Type': 'application/json; charset=utf-8',
    'Accept': 'application/json; charset=utf-8',
  };

  String _decodeBody(http.Response response) => utf8.decode(response.bodyBytes);

  String? _blankAsNull(String? value) {
    final String text = value?.trim() ?? '';
    return text.isEmpty ? null : text;
  }

  String _dateOnly(DateTime value) {
    final year = value.year.toString().padLeft(4, '0');
    final month = value.month.toString().padLeft(2, '0');
    final day = value.day.toString().padLeft(2, '0');
    return '$year-$month-$day';
  }
}

class AtendimentoTecnicoApiException implements Exception {
  AtendimentoTecnicoApiException({
    required this.statusCode,
    required this.body,
  });

  final int statusCode;
  final String body;

  @override
  String toString() =>
      'AtendimentoTecnicoApiException(statusCode: $statusCode, body: $body)';
}

extension RestauracaoAtendimentoApi on AtendimentoTecnicoApiClient {
  Future<bool> permiteCancelar(String id) async {
    final response = await _httpClient.get(
      Uri.parse('${AppConfig.baseUrl}/atendimentos-tecnicos/$id/pode-cancelar'),
      headers: await _headers(),
    );
    if (response.statusCode != 200) {
      throw AtendimentoTecnicoApiException(statusCode: response.statusCode, body: _decodeBody(response));
    }
    return jsonDecode(_decodeBody(response)) == true;
  }

  Future<void> restaurar(String id, {String? tecnico, String? nome}) async {
    final response = await _httpClient.post(
      Uri.parse('${AppConfig.baseUrl}/atendimentos-tecnicos/$id/restaurar'),
      headers: await _headers(),
      body: tecnico == null ? null : jsonEncode({
        'idTecnicoResponsavel': tecnico, 'nomeTecnicoResponsavel': nome,
      }),
    );
    if (response.statusCode != 200) {
      throw AtendimentoTecnicoApiException(statusCode: response.statusCode, body: _decodeBody(response));
    }
  }
}
