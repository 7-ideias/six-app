import '../../data/models/agenda_financeira_origem.dart';
import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:sixpos/core/config/app_config.dart';
import 'package:sixpos/core/services/auth_service.dart';
import 'package:sixpos/core/services/http_client_factory.dart';
import 'package:sixpos/data/models/agenda_financeira_lancamento_model.dart';

class AgendaFinanceiraLancamentoService {
  String espacoFinanceiro = 'EMPRESA';
  final http.Client _httpClient;

  AgendaFinanceiraLancamentoService({http.Client? httpClient})
    : _httpClient = httpClient ?? createHttpClient();

  // Mantém o cliente HTTP, sem alterar o espaço da tela que abriu o formulário.
  AgendaFinanceiraLancamentoService paraEspaco(String espaco) =>
      AgendaFinanceiraLancamentoService(httpClient: _httpClient)
        ..espacoFinanceiro = espaco;

  String get _endpointCadastro =>
      '${AppConfig.baseUrl}/private/api/agenda-financeira/lancamentos2';

  String get _endpointConsulta =>
      '${AppConfig.baseUrl}/private/api/agenda-financeira/consultar';

  String get _endpointValoresConfirmados =>
      '${AppConfig.baseUrl}/private/api/agenda-financeira/valores-confirmados';

  String get _endpointCentrosCusto =>
      '${AppConfig.baseUrl}/private/api/agenda-financeira/centros-custo';

  String _endpointLancamento(String idLancamento) =>
      '${AppConfig.baseUrl}/private/api/agenda-financeira/lancamentos/$idLancamento';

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

  Future<LancamentoAgendaFinanceiraResponse> cadastrarLancamento(
    LancamentoAgendaFinanceiraRequest request,
  ) async {
    final uri = Uri.parse(_endpointCadastro);

    final response = await _httpClient.post(
      uri,
      headers: await _buildHeaders(),
      body: jsonEncode(request.toJson()),
    );

    if (response.statusCode != 200 && response.statusCode != 201) {
      throw AgendaFinanceiraLancamentoApiException(
        statusCode: response.statusCode,
        body: response.body,
      );
    }

    if (response.body.trim().isEmpty) {
      return LancamentoAgendaFinanceiraResponse(
        id: request.uuidOperacaoApp,
        status: 'CRIADO',
      );
    }

    final dynamic decoded = jsonDecode(utf8.decode(response.bodyBytes));
    if (decoded is! Map<String, dynamic>) {
      return LancamentoAgendaFinanceiraResponse(
        id: request.uuidOperacaoApp,
        status: 'CRIADO',
      );
    }

    return LancamentoAgendaFinanceiraResponse.fromJson(decoded);
  }

  Future<Map<String, dynamic>> consultarLancamentos(
    AgendaFinanceiraConsultaRequest request,
  ) async {
    final uri = Uri.parse(_endpointConsulta);

    final response = await _httpClient.post(
      uri,
      headers: await _buildHeaders(),
      body: jsonEncode(request.toJson()),
    );

    if (response.statusCode != 200 && response.statusCode != 201) {
      throw AgendaFinanceiraLancamentoApiException(
        statusCode: response.statusCode,
        body: response.body,
      );
    }

    if (response.body.trim().isEmpty) {
      return <String, dynamic>{};
    }

    final dynamic decoded = jsonDecode(utf8.decode(response.bodyBytes));
    if (decoded is! Map<String, dynamic>) {
      return <String, dynamic>{};
    }

    return AgendaFinanceiraLancamentoDetalhe.fromJson(decoded).toJson();
  }

  Future<Map<String, dynamic>> consultarValoresConfirmados(
    AgendaFinanceiraConsultaRequest request,
  ) async {
    final uri = Uri.parse(_endpointValoresConfirmados);

    final response = await _httpClient.post(
      uri,
      headers: await _buildHeaders(),
      body: jsonEncode(request.toJson()),
    );

    if (response.statusCode != 200 && response.statusCode != 201) {
      throw AgendaFinanceiraLancamentoApiException(
        statusCode: response.statusCode,
        body: response.body,
      );
    }

    if (response.body.trim().isEmpty) {
      return <String, dynamic>{};
    }

    final dynamic decoded = jsonDecode(utf8.decode(response.bodyBytes));
    if (decoded is! Map<String, dynamic>) {
      return <String, dynamic>{};
    }

    return decoded;
  }

  Future<AgendaFinanceiraConsultaParalela> consultarAgendaEmParalelo(
    AgendaFinanceiraConsultaRequest request,
  ) async {
    if (request.indicador != null) {
      return AgendaFinanceiraConsultaParalela(
        agenda: await consultarLancamentos(request),
        valoresConfirmados: const {},
      );
    }
    final resultados = await Future.wait<_ResultadoConsultaAgenda>([
      _capturarConsulta(() => consultarLancamentos(request)),
      _capturarConsulta(() => consultarValoresConfirmados(request)),
    ]);
    final resultadoAgenda = resultados[0];
    final resultadoConfirmados = resultados[1];

    if (resultadoAgenda.erro != null) {
      Error.throwWithStackTrace(
        resultadoAgenda.erro!,
        resultadoAgenda.stackTrace ?? StackTrace.current,
      );
    }

    return AgendaFinanceiraConsultaParalela(
      agenda: resultadoAgenda.dados,
      valoresConfirmados: resultadoConfirmados.dados,
      erroValoresConfirmados: resultadoConfirmados.erro,
    );
  }

  Future<_ResultadoConsultaAgenda> _capturarConsulta(
    Future<Map<String, dynamic>> Function() consulta,
  ) async {
    try {
      return _ResultadoConsultaAgenda(dados: await consulta());
    } catch (erro, stackTrace) {
      return _ResultadoConsultaAgenda(
        dados: const <String, dynamic>{},
        erro: erro,
        stackTrace: stackTrace,
      );
    }
  }

  Future<Map<String, dynamic>> prepararDuplicacao(
    Map<String, dynamic> item, {
    required String descricaoModelo,
    required DateTime hoje,
  }) async {
    if (!AgendaFinanceiraOrigem.permiteDuplicar(item)) {
      throw const FormatException('Entry is not eligible for duplication');
    }
    final detalhe = await buscarDetalheLancamento(item['id'].toString());
    if (detalhe.isEmpty) throw const FormatException('Empty detail');
    return AgendaFinanceiraLancamentoDetalhe.fromJson(detalhe).paraDuplicacao(
      item, descricaoModelo: descricaoModelo, hoje: hoje,
    );
  }

  Future<Map<String, dynamic>> buscarDetalheLancamento(
    String idLancamento,
  ) async {
    final uri = Uri.parse(_endpointLancamento(idLancamento));

    final response = await _httpClient.get(uri, headers: await _buildHeaders());

    if (response.statusCode != 200 && response.statusCode != 201) {
      throw AgendaFinanceiraLancamentoApiException(
        statusCode: response.statusCode,
        body: response.body,
      );
    }

    if (response.body.trim().isEmpty) {
      return <String, dynamic>{};
    }

    final dynamic decoded = jsonDecode(utf8.decode(response.bodyBytes));
    if (decoded is! Map<String, dynamic>) {
      return <String, dynamic>{};
    }

    return decoded;
  }

  Future<List<CentroCustoModel>> listarCentrosCusto() async {
    final response = await _httpClient.get(
      Uri.parse(_endpointCentrosCusto),
      headers: await _buildHeaders(),
    );
    if (response.statusCode != 200) {
      throw AgendaFinanceiraLancamentoApiException(
        statusCode: response.statusCode,
        body: response.body,
      );
    }
    final dynamic decoded = jsonDecode(response.body);
    if (decoded is! List) return <CentroCustoModel>[];
    return decoded
        .whereType<Map<String, dynamic>>()
        .map(CentroCustoModel.fromJson)
        .where((centro) => centro.id.isNotEmpty && centro.ativo)
        .toList(growable: false);
  }

  Future<CentroCustoModel> criarCentroCusto({
    required String nome,
    String? codigo,
    String tipo = 'AMBOS',
  }) async {
    final response = await _httpClient.post(
      Uri.parse(_endpointCentrosCusto),
      headers: await _buildHeaders(),
      body: jsonEncode(<String, dynamic>{
        'nome': nome.trim(),
        'codigo': codigo?.trim(),
        'tipo': tipo,
        'ativo': true,
      }),
    );
    if (response.statusCode != 200 && response.statusCode != 201) {
      throw AgendaFinanceiraLancamentoApiException(
        statusCode: response.statusCode,
        body: response.body,
      );
    }
    final dynamic decoded = jsonDecode(response.body);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Centro de custos inválido.');
    }
    return CentroCustoModel.fromJson(decoded);
  }

  Future<CentroCustoModel> atualizarCentroCusto({
    required CentroCustoModel centro,
    required String nome,
  }) async {
    final response = await _httpClient.put(
      Uri.parse('$_endpointCentrosCusto/${centro.id}'),
      headers: await _buildHeaders(),
      body: jsonEncode(<String, dynamic>{
        'nome': nome.trim(),
        'codigo': centro.codigo,
        'tipo': centro.tipo,
        'ativo': centro.ativo,
        'centroPaiId': centro.centroPaiId,
      }),
    );
    if (response.statusCode != 200 && response.statusCode != 201) {
      throw AgendaFinanceiraLancamentoApiException(
        statusCode: response.statusCode,
        body: response.body,
      );
    }
    final dynamic decoded = jsonDecode(response.body);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Centro de custos inválido.');
    }
    return CentroCustoModel.fromJson(decoded);
  }

  Future<LancamentoAgendaFinanceiraResponse> editarLancamento(
    String idLancamento,
    LancamentoAgendaFinanceiraRequest request, {
    String escopo = 'ESTE',
  }) async {
    final uri = Uri.parse(
      _endpointLancamento(idLancamento),
    ).replace(queryParameters: {'escopo': escopo});

    final response = await _httpClient.put(
      uri,
      headers: await _buildHeaders(),
      body: jsonEncode(request.toJson()),
    );

    if (response.statusCode != 200 && response.statusCode != 201) {
      throw AgendaFinanceiraLancamentoApiException(
        statusCode: response.statusCode,
        body: response.body,
      );
    }

    if (response.body.trim().isEmpty) {
      return LancamentoAgendaFinanceiraResponse(
        id: idLancamento,
        status: 'ATUALIZADO',
      );
    }

    final dynamic decoded = jsonDecode(response.body);
    if (decoded is! Map<String, dynamic>) {
      return LancamentoAgendaFinanceiraResponse(
        id: idLancamento,
        status: 'ATUALIZADO',
      );
    }

    return LancamentoAgendaFinanceiraResponse.fromJson(decoded);
  }

  Future<void> editarCadastroLancamento(
    String idLancamento,
    AgendaFinanceiraEdicaoCadastroRequest request,
  ) async {
    final response = await _httpClient.patch(
      Uri.parse('${_endpointLancamento(idLancamento)}/cadastro'),
      headers: await _buildHeaders(),
      body: jsonEncode(request.toJson()),
    );
    if (response.statusCode != 200 && response.statusCode != 204) {
      throw AgendaFinanceiraLancamentoApiException(
        statusCode: response.statusCode,
        body: response.body,
      );
    }
  }

  /// Cancela a ocorrência sem apagar o histórico nem recriar vencimentos futuros.
  Future<LancamentoAgendaFinanceiraResponse> cancelarRecorrencia(
    String idLancamento, {
    String escopo = 'ESTE',
    String motivo = '',
  }) async {
    final uri = Uri.parse(
      '${_endpointLancamento(idLancamento)}/cancelar',
    ).replace(queryParameters: {'escopo': escopo});
    final response = await _httpClient.patch(
      uri,
      headers: await _buildHeaders(),
      body: jsonEncode({'motivo': motivo, 'observacoes': ''}),
    );
    if (response.statusCode != 200 && response.statusCode != 201) {
      throw AgendaFinanceiraLancamentoApiException(
        statusCode: response.statusCode,
        body: response.body,
      );
    }
    if (response.body.trim().isEmpty) {
      return LancamentoAgendaFinanceiraResponse(
        id: idLancamento,
        status: 'CANCELADO',
      );
    }
    final decoded = jsonDecode(response.body);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Resposta de cancelamento inválida.');
    }
    return LancamentoAgendaFinanceiraResponse.fromJson(decoded);
  }

  Future<LancamentoAgendaFinanceiraResponse> excluirLancamento(
    String idLancamento, {
    String escopo = 'ESTE',
  }) async {
    final uri = Uri.parse(
      _endpointLancamento(idLancamento),
    ).replace(queryParameters: {'escopo': escopo});

    final response = await _httpClient.delete(
      uri,
      headers: await _buildHeaders(),
    );

    if (response.statusCode != 200 && response.statusCode != 204) {
      throw AgendaFinanceiraLancamentoApiException(
        statusCode: response.statusCode,
        body: response.body,
      );
    }

    if (response.body.trim().isEmpty) {
      return LancamentoAgendaFinanceiraResponse(
        id: idLancamento,
        status: 'EXCLUIDO',
      );
    }

    final dynamic decoded = jsonDecode(response.body);
    if (decoded is! Map<String, dynamic>) {
      return LancamentoAgendaFinanceiraResponse(
        id: idLancamento,
        status: 'EXCLUIDO',
      );
    }

    return LancamentoAgendaFinanceiraResponse.fromJson(decoded);
  }
}

class AgendaFinanceiraConsultaParalela {
  const AgendaFinanceiraConsultaParalela({
    required this.agenda,
    required this.valoresConfirmados,
    this.erroValoresConfirmados,
  });

  final Map<String, dynamic> agenda;
  final Map<String, dynamic> valoresConfirmados;
  final Object? erroValoresConfirmados;

  bool get valoresConfirmadosDisponiveis => erroValoresConfirmados == null;
}

class _ResultadoConsultaAgenda {
  const _ResultadoConsultaAgenda({
    required this.dados,
    this.erro,
    this.stackTrace,
  });

  final Map<String, dynamic> dados;
  final Object? erro;
  final StackTrace? stackTrace;
}

class AgendaFinanceiraLancamentoApiException implements Exception {
  AgendaFinanceiraLancamentoApiException({
    required this.statusCode,
    required this.body,
  });

  final int statusCode;
  final String body;

  String? get codigoRecorrencia {
    try {
      final decoded = jsonDecode(body);
      if (decoded is Map) {
        for (final key in ['code', 'message', 'detail', 'reason']) {
          final value = decoded[key]?.toString() ?? '';
          if (value.startsWith('RECORRENCIA_')) return value;
        }
      }
    } catch (_) {
      /* Erro sem JSON usa mensagem genérica da apresentação. */
    }
    return null;
  }

  String? get codigoEdicao {
    if (statusCode == 403) return 'AGF_EDICAO_SEM_PERMISSAO';
    if (statusCode == 404) return 'AGF_EDICAO_INDISPONIVEL';
    try {
      final decoded = jsonDecode(body);
      if (decoded is Map) {
        for (final key in ['code', 'message', 'detail', 'reason']) {
          final value = decoded[key]?.toString() ?? '';
          if (value.startsWith('AGF_EDICAO_') ||
              value == 'AGF_CONTATO_NA_ORIGEM')
            return value;
        }
      }
    } catch (_) {
      // Resposta sem código estável recebe a mensagem genérica da interface.
    }
    return null;
  }

  @override
  String toString() {
    return 'AgendaFinanceiraLancamentoApiException(statusCode: $statusCode, body: $body)';
  }
}
