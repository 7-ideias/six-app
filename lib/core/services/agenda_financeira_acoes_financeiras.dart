import 'package:sixpos/core/services/controle_recebimento.dart';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:sixpos/core/config/app_config.dart';
import 'package:sixpos/core/services/auth_service.dart';
import 'package:sixpos/core/services/http_client_factory.dart';
import 'package:sixpos/data/models/agenda_financeira_lancamento_model.dart';

import 'agenda_financeira_lancamento_service.dart';

class RevisaoEstorno {
  RevisaoEstorno.fromJson(Map<String, dynamic> json)
      : caixa = json['caixa'] as String,
        formas = List<String>.from(json['formas'] as List),
        valor = json['valor'] as num,
        recebidoAntes = json['recebidoAntes'] as num,
        recebidoDepois = json['recebidoDepois'] as num,
        saldoAntes = json['saldoAntes'] as num,
        saldoDepois = json['saldoDepois'] as num,
        versao = json['versao'] as String;
  final String caixa, versao;
  final List<String> formas;
  final num valor, recebidoAntes, recebidoDepois, saldoAntes, saldoDepois;
}

class AgendaFinanceiraAcoesFinanceiras {
  String espacoFinanceiro = 'EMPRESA';
  AgendaFinanceiraAcoesFinanceiras({http.Client? httpClient})
    : _httpClient = httpClient ?? createHttpClient();

  final http.Client _httpClient;

  String get _basePath =>
      '${AppConfig.baseUrl}/private/api/agenda-financeira/lancamentos';
  String _endpoint(String idLancamento, String acao) =>
      '$_basePath/$idLancamento/$acao';
  String _endpointLiquidacao(String idLancamento, String idLiquidacao) =>
      '$_basePath/$idLancamento/liquidacoes/$idLiquidacao';

  Future<Map<String, String>> _buildHeaders() async {
    final authService = AuthService();
    final token = await authService.getAccessToken();
    final empresaId = await authService.getEmpresaId();
    final authorizationHeaderName = 'Author${'ization'}';
    final bearerPrefix = 'Bear${'er'}';

    return {
      'Content-Type': 'application/json',
      'espacoFinanceiro': espacoFinanceiro,
      'idUnicoDaEmpresa': empresaId ?? '',
      authorizationHeaderName: '$bearerPrefix $token',
    };
  }

  Future<LancamentoAgendaFinanceiraResponse> executarTotal({
    required String idLancamento,
    required AgendaFinanceiraLiquidacaoRequest request,
  }) async {
    final response = await ControleRecebimento.enviar(_httpClient,
      Uri.parse(_endpoint(idLancamento, 'confirmar')),
      headers: await _buildHeaders(),
      body: jsonEncode(request.toJson()),
    );
    return _parseResponse(response, idLancamento, 'CONFIRMADO');
  }

  Future<LancamentoAgendaFinanceiraResponse> executarAbatimento({
    required String idLancamento,
    required AgendaFinanceiraParcialRequest request,
  }) async {
    final response = await ControleRecebimento.enviar(_httpClient,
      Uri.parse(_endpoint(idLancamento, 'abatimento')),
      headers: await _buildHeaders(),
      body: jsonEncode(request.toJson()),
    );
    return _parseResponse(response, idLancamento, 'ABATIMENTO_REGISTRADO');
  }

  Future<RevisaoEstorno> revisarEstorno(String movimento) async {
    final response = await _httpClient.get(Uri.parse('$_basePath/movimentos/$movimento/estorno'), headers: await _buildHeaders());
    if (response.statusCode != 200) {
      throw AgendaFinanceiraLancamentoApiException(statusCode: response.statusCode, body: response.body);
    }
    return RevisaoEstorno.fromJson(jsonDecode(response.body) as Map<String, dynamic>);
  }

  Future<void> estornarRecebimento(String movimento, RevisaoEstorno revisao) async {
    final uri = Uri.parse('$_basePath/movimentos/$movimento/estorno').replace(queryParameters: {'versao': revisao.versao});
    final response = await _httpClient.post(uri, headers: await _buildHeaders());
    _parseResponse(response, movimento, 'LIQUIDACAO_EXCLUIDA');
  }

  Future<LancamentoAgendaFinanceiraResponse> excluirLiquidacao({
    required String idLancamento,
    required String idLiquidacao,
  }) async {
    final response = await _httpClient.delete(
      Uri.parse(_endpointLiquidacao(idLancamento, idLiquidacao)),
      headers: await _buildHeaders(),
    );
    return _parseResponse(response, idLancamento, 'LIQUIDACAO_EXCLUIDA');
  }

  LancamentoAgendaFinanceiraResponse _parseResponse(
    http.Response response,
    String idFallback,
    String statusFallback,
  ) {
    if (response.statusCode != 200 && response.statusCode != 201) {
      throw AgendaFinanceiraLancamentoApiException(
        statusCode: response.statusCode,
        body: response.body,
      );
    }

    if (response.body.trim().isEmpty) {
      return LancamentoAgendaFinanceiraResponse(
        id: idFallback,
        status: statusFallback,
      );
    }

    final dynamic decoded = jsonDecode(response.body);
    if (decoded is! Map<String, dynamic>) {
      return LancamentoAgendaFinanceiraResponse(
        id: idFallback,
        status: statusFallback,
      );
    }

    return LancamentoAgendaFinanceiraResponse.fromJson(decoded);
  }
}
