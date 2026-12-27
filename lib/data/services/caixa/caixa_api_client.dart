import '../../../core/services/controle_recebimento.dart';
import '../../models/cash_history.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import '../../../core/config/app_config.dart';
import '../../../core/services/auth_service.dart';
import '../../../core/services/http_client_factory.dart';
import '../../models/caixa_completo_movimentos_models.dart';
import '../../models/caixa_models.dart';

abstract class CaixaApiClient {
  Future<InformacoesBasicasCaixaResponse> getInformacoesBasicasDoCaixa();
  Future<List<TiposRecebimento>> listarTiposRecebimentoConfiguraveis();
  Future<TiposRecebimento> atualizarTipoRecebimentoConfiguravel({
    required String codigoTipo,
    required TiposRecebimento request,
  });
  Future<void> restaurarTiposRecebimentoPadrao();
  Future<CaixaSessao?> getSessaoAtual();
  Future<List<CaixaSessao>> getSessoesAbertas();
  Future<CaixaOuGuiche> criarCaixaOuGuiche(String nome);
  Future<CaixaOuGuiche> editarCaixaOuGuiche({
    required String id,
    required String nome,
  });
  Future<void> abrirCaixa(AbrirCaixaRequest request);
  Future<void> registrarMovimento(RegistrarMovimentoRequest request);
  Future<List<MovimentoCaixa>> getMovimentos(String idSessaoCaixa);
  Future<InformacoesCaixaComSomatorioResponse>
  getResumoDeMovimentosComSomatorio(String idSessaoCaixa);
  Future<ResumoCaixa> getResumo(String idSessaoCaixa);
  Future<void> cancelarMovimento(String id);
  Future<void> fecharCaixa(FecharCaixaRequest request);
}

class HttpCaixaApiClient implements CaixaApiClient {
  HttpCaixaApiClient({http.Client? httpClient, this.espacoFinanceiro, this.incluirOperadores = false})
    : _httpClient = httpClient ?? createHttpClient();

  Future<CashHistoryPage> history(CashHistoryQuery query) async {
    final uri = Uri.parse('${AppConfig.baseUrl}/private/api/caixa/historico');
    final response = await _httpClient.post(uri,
        headers: await _getHeaders(), body: jsonEncode(query.toJson()));
    if (response.statusCode != 200) {
      throw CaixaApiException(statusCode: response.statusCode, body: response.body);
    }
    return CashHistoryPage.fromJson(jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>);
  }

  final bool incluirOperadores;
  final http.Client _httpClient;
  final String Function()? espacoFinanceiro;

  Future<Map<String, String>> _getHeaders() async {
    final authService = AuthService();
    final jwtToken = await authService.getAccessToken();
    final idUnicoDaEmpresa = await authService.getEmpresaId();

    return {
      'idUnicoDaEmpresa': idUnicoDaEmpresa ?? '',
      'Content-Type': 'application/json',
      'Authorization': 'Bearer $jwtToken',
    };
  }

  @override
  Future<InformacoesBasicasCaixaResponse> getInformacoesBasicasDoCaixa() async {
    final uri = Uri.parse(
      espacoFinanceiro == null
          ? '${AppConfig.baseUrl}/private/api/caixa/informacoes-basicas'
          : '${AppConfig.baseUrl}/private/api/agenda-financeira/formas-recebimento',
    );
    final response = await _httpClient.get(
      incluirOperadores ? uri.replace(queryParameters: {'incluirOperadores': 'true'}) : uri,
      headers: {
        ...await _getHeaders(),
        if (espacoFinanceiro != null) 'espacoFinanceiro': espacoFinanceiro!(),
      },
    );

    if (response.statusCode != 200) {
      throw CaixaApiException(
        statusCode: response.statusCode,
        body: response.body,
      );
    }

    return InformacoesBasicasCaixaResponse.fromJson(jsonDecode(utf8.decode(response.bodyBytes)));
  }

  @override
  Future<List<TiposRecebimento>> listarTiposRecebimentoConfiguraveis() async {
    final uri = Uri.parse(
      '${AppConfig.baseUrl}/private/api/caixa/configuracoes/tipos-recebimento',
    );
    final response = await _httpClient.get(uri, headers: await _getHeaders());

    if (response.statusCode != 200) {
      throw CaixaApiException(
        statusCode: response.statusCode,
        body: response.body,
      );
    }

    if (response.body.trim().isEmpty) {
      return const <TiposRecebimento>[];
    }

    final dynamic data = jsonDecode(utf8.decode(response.bodyBytes));
    if (data is! List) {
      throw CaixaApiException(
        statusCode: response.statusCode,
        body: response.body,
      );
    }

    return data
        .whereType<Map>()
        .map(
          (dynamic item) =>
              TiposRecebimento.fromJson(item.cast<String, dynamic>()),
        )
        .toList(growable: false);
  }

  @override
  Future<TiposRecebimento> atualizarTipoRecebimentoConfiguravel({
    required String codigoTipo,
    required TiposRecebimento request,
  }) async {
    final uri = Uri.parse(
      '${AppConfig.baseUrl}/private/api/caixa/configuracoes/tipos-recebimento/$codigoTipo',
    );
    final payload = request.copyWith(codigoTipo: codigoTipo);

    final response = await _httpClient.put(
      uri,
      headers: await _getHeaders(),
      body: jsonEncode(payload.toJson()),
    );

    if (response.statusCode != 200 && response.statusCode != 201) {
      throw CaixaApiException(
        statusCode: response.statusCode,
        body: response.body,
      );
    }

    if (response.body.trim().isEmpty) {
      return payload;
    }

    final dynamic data = jsonDecode(utf8.decode(response.bodyBytes));
    if (data is! Map) {
      throw CaixaApiException(
        statusCode: response.statusCode,
        body: response.body,
      );
    }

    return TiposRecebimento.fromJson(data.cast<String, dynamic>());
  }

  @override
  Future<void> restaurarTiposRecebimentoPadrao() async {
    final uri = Uri.parse(
      '${AppConfig.baseUrl}/private/api/caixa/configuracoes/tipos-recebimento/restaurar-padrao',
    );
    final response = await _httpClient.post(uri, headers: await _getHeaders());

    if (response.statusCode != 200 && response.statusCode != 204) {
      throw CaixaApiException(
        statusCode: response.statusCode,
        body: response.body,
      );
    }
  }

  @override
  Future<CaixaSessao?> getSessaoAtual() async {
    final uri = Uri.parse(
      '${AppConfig.baseUrl}/private/api/caixa/sessao-atual',
    );
    final response = await _httpClient.get(uri, headers: await _getHeaders());

    if (response.statusCode == 404 || response.statusCode == 204 || (response.statusCode==200 && response.body.isEmpty)) {
      return null;
    }

    if (response.statusCode != 200) {
      throw CaixaApiException(
        statusCode: response.statusCode,
        body: response.body,
      );
    }

    return CaixaSessao.fromJson(jsonDecode(utf8.decode(response.bodyBytes)));
  }

  @override
  Future<List<CaixaSessao>> getSessoesAbertas() async {
    final uri = Uri.parse(
      '${AppConfig.baseUrl}/private/api/caixa/sessoes-abertas',
    );
    final response = await _httpClient.get(uri, headers: await _getHeaders());

    if (response.statusCode != 200) {
      throw CaixaApiException(
        statusCode: response.statusCode,
        body: response.body,
      );
    }

    if (response.body.trim().isEmpty) {
      return const <CaixaSessao>[];
    }

    final dynamic data = jsonDecode(utf8.decode(response.bodyBytes));
    if (data is! List) {
      throw CaixaApiException(
        statusCode: response.statusCode,
        body: response.body,
      );
    }

    return data
        .whereType<Map>()
        .map(
          (dynamic item) => CaixaSessao.fromJson(item.cast<String, dynamic>()),
        )
        .toList(growable: false);
  }

  @override
  Future<CaixaOuGuiche> criarCaixaOuGuiche(String nome) async {
    final uri = Uri.parse(
      '${AppConfig.baseUrl}/private/api/caixa/personalizacao/caixa-ou-guiche',
    );
    final response = await _httpClient.post(
      uri,
      headers: await _getHeaders(),
      body: jsonEncode({'nome': nome}),
    );

    if (response.statusCode != 200 &&
        response.statusCode != 201 &&
        response.statusCode != 204) {
      throw CaixaApiException(
        statusCode: response.statusCode,
        body: response.body,
      );
    }

    return _parseCaixaOuGuicheResponse(
      response.body,
      fallbackId: '',
      fallbackNome: nome,
    );
  }

  @override
  Future<CaixaOuGuiche> editarCaixaOuGuiche({
    required String id,
    required String nome,
  }) async {
    final uri = Uri.parse(
      '${AppConfig.baseUrl}/private/api/caixa/personalizacao/caixa-ou-guiche/$id',
    );
    final response = await _httpClient.put(
      uri,
      headers: await _getHeaders(),
      body: jsonEncode({'nome': nome}),
    );

    if (response.statusCode != 200 &&
        response.statusCode != 201 &&
        response.statusCode != 204) {
      throw CaixaApiException(
        statusCode: response.statusCode,
        body: response.body,
      );
    }

    return _parseCaixaOuGuicheResponse(
      response.body,
      fallbackId: id,
      fallbackNome: nome,
    );
  }

  @override
  Future<void> abrirCaixa(AbrirCaixaRequest request) async {
    final uri = Uri.parse('${AppConfig.baseUrl}/private/api/caixa/abrir');
    final response = await _httpClient.post(
      uri,
      headers: await _getHeaders(),
      body: jsonEncode(request.toJson()),
    );

    if (response.statusCode != 200 && response.statusCode != 201) {
      throw CaixaApiException(
        statusCode: response.statusCode,
        body: response.body,
      );
    }
  }

  @override
  Future<void> registrarMovimento(RegistrarMovimentoRequest request) async {
    final uri = Uri.parse('${AppConfig.baseUrl}/private/api/caixa/movimentos');
    final response=await ControleRecebimento.executar(
      referencia:'MOV:${request.idSessaoCaixa}:${request.tipoMovimento.codigoApi}:${request.valor.toStringAsFixed(2)}',
      sessao:request.idSessaoCaixa,saldo:request.valor,
      enviar:()async=>ControleRecebimento.enviar(_httpClient,uri,headers:await _getHeaders(),body:jsonEncode(request.toJson())));
    if (response.statusCode != 200 && response.statusCode != 201) {
      throw CaixaApiException(
        statusCode: response.statusCode,
        body: response.body,
      );
    }
  }

  @override
  Future<List<MovimentoCaixa>> getMovimentos(String idSessaoCaixa) async {
    final uri = Uri.parse(
      '${AppConfig.baseUrl}/private/api/caixa/movimentos?idSessaoCaixa=$idSessaoCaixa',
    );
    final response = await _httpClient.get(uri, headers: await _getHeaders());

    if (response.statusCode != 200) {
      throw CaixaApiException(
        statusCode: response.statusCode,
        body: response.body,
      );
    }

    final List<dynamic> list = jsonDecode(utf8.decode(response.bodyBytes)) as List<dynamic>;
    return list
        .map(
          (item) => MovimentoCaixa.fromJson(
            Map<String, dynamic>.from(item as Map<dynamic, dynamic>),
          ),
        )
        .toList();
  }

  @override
  Future<InformacoesCaixaComSomatorioResponse>
  getResumoDeMovimentosComSomatorio(String idSessaoCaixa) async {
    final uri = Uri.parse(
      '${AppConfig.baseUrl}/private/api/caixa/completo-movimentos?idSessaoCaixa=$idSessaoCaixa',
    );
    final response = await _httpClient.get(uri, headers: await _getHeaders());

    if (response.statusCode != 200) {
      throw CaixaApiException(
        statusCode: response.statusCode,
        body: response.body,
      );
    }

    final Map<String, dynamic> data =
        jsonDecode(utf8.decode(response.bodyBytes)) as Map<String, dynamic>;
    return InformacoesCaixaComSomatorioResponse.fromJson(data);
  }

  @override
  Future<ResumoCaixa> getResumo(String idSessaoCaixa) async {
    final uri = Uri.parse(
      '${AppConfig.baseUrl}/private/api/caixa/resumo?idSessaoCaixa=$idSessaoCaixa',
    );
    final response = await _httpClient.get(uri, headers: await _getHeaders());

    if (response.statusCode != 200) {
      throw CaixaApiException(
        statusCode: response.statusCode,
        body: response.body,
      );
    }

    return ResumoCaixa.fromJson(jsonDecode(utf8.decode(response.bodyBytes)));
  }

  @override
  Future<void> cancelarMovimento(String id) async {
    final uri = Uri.parse(
      '${AppConfig.baseUrl}/private/api/caixa/movimentos/$id/cancelar',
    );
    final response = await _httpClient.post(uri, headers: await _getHeaders());

    if (response.statusCode != 200) {
      throw CaixaApiException(
        statusCode: response.statusCode,
        body: response.body,
      );
    }
  }

  @override
  Future<void> fecharCaixa(FecharCaixaRequest request) async {
    final uri = Uri.parse('${AppConfig.baseUrl}/private/api/caixa/fechar');
    final response = await _httpClient.post(
      uri,
      headers: await _getHeaders(),
      body: jsonEncode(request.toJson()),
    );

    if (response.statusCode != 200 &&
        response.statusCode != 201 &&
        response.statusCode != 204) {
      throw CaixaApiException(
        statusCode: response.statusCode,
        body: response.body,
      );
    }
  }

  CaixaOuGuiche _parseCaixaOuGuicheResponse(
    String responseBody, {
    required String fallbackId,
    required String fallbackNome,
  }) {
    if (responseBody.trim().isEmpty) {
      return CaixaOuGuiche(id: fallbackId, nome: fallbackNome);
    }

    try {
      final dynamic data = jsonDecode(responseBody);
      if (data is Map<String, dynamic>) {
        final parsed = CaixaOuGuiche.fromJson(data);
        return CaixaOuGuiche(
          id: parsed.id.isNotEmpty ? parsed.id : fallbackId,
          nome: parsed.nome.isNotEmpty ? parsed.nome : fallbackNome,
        );
      }

      if (data is Map) {
        final parsed = CaixaOuGuiche.fromJson(data.cast<String, dynamic>());
        return CaixaOuGuiche(
          id: parsed.id.isNotEmpty ? parsed.id : fallbackId,
          nome: parsed.nome.isNotEmpty ? parsed.nome : fallbackNome,
        );
      }
    } catch (_) {
      // Se a API não retornar JSON, ainda seguimos com os dados enviados.
    }

    return CaixaOuGuiche(id: fallbackId, nome: fallbackNome);
  }
}

class CaixaApiException implements Exception {
  CaixaApiException({required this.statusCode, required this.body});

  final int statusCode;
  final String body;

  @override
  String toString() {
    return 'CaixaApiException(statusCode: $statusCode, body: $body)';
  }
}
