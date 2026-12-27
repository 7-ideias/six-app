import 'dart:convert';

import 'package:sixpos/data/models/estoque_dashboard_model.dart';
import 'package:sixpos/data/models/produto_dashboard_model.dart';
import 'package:sixpos/data/models/produto_model.dart';
import 'package:sixpos/data/models/servico_dashboard_model.dart';
import 'package:sixpos/data/models/stock_movement_model.dart';
import 'package:http/http.dart' as http;

import '../config/app_config.dart';
import 'auth_service.dart';
import 'http_client_factory.dart';

class ProdutoVinculado implements Exception {}

class ConflitoVersao implements Exception {
  const ConflitoVersao();
}

class CodigoProdutoDuplicado implements Exception {
  const CodigoProdutoDuplicado([this.nomeProduto,this.restaurarId]);

  final String? nomeProduto;
  final String? restaurarId;

  factory CodigoProdutoDuplicado.fromResponse(http.Response response) {
    // Servidores anteriores retornam 409 sem corpo.
    try {
      final body = jsonDecode(utf8.decode(response.bodyBytes));
      if (body is Map) {
        final nome = body['nomeProduto'];
        return CodigoProdutoDuplicado(nome is String ? nome.trim() : null, body['restaurarId'] as String?);
      }
    } on FormatException {
      // Um corpo inválido não altera o conflito indicado pelo status.
    }
    return const CodigoProdutoDuplicado();
  }
}

class ProdutoService {
  ProdutoService({http.Client? httpClient})
    : client = httpClient ?? createHttpClient();

  final String endpointList = '${AppConfig.baseUrl}/private/api/produto/lista';
  final String endpointCadastro =
      '${AppConfig.baseUrl}/private/api/produto/cadastro';
  final String endpointAtualizacao =
      '${AppConfig.baseUrl}/private/api/produto/atualizacao';
  final String endpointDashboard =
      '${AppConfig.baseUrl}/private/api/produto/dashboard';
  final String endpointEstoqueDashboard =
      '${AppConfig.baseUrl}/private/api/produto/estoque/dashboard';
  final String endpointMovimentacaoEstoque =
      '${AppConfig.baseUrl}/private/api/produto/estoque/movimentacoes';
  final String endpointServicosDashboard =
      '${AppConfig.baseUrl}/private/api/produto/servicos/dashboard';

  final String endpointRelatorioListagemPdf =
      '${AppConfig.baseUrl}/private/api/produto/relatorio/listagem/pdf';

  final http.Client client;

  Future<dynamic> catalogo(String caminho, {String metodo = 'GET',
      Map<String, String>? consulta, Map<String, dynamic>? dados, String? empresa}) async {
    final auth = AuthService();
    final headers = {
      'Authorization': 'Bearer ${await auth.getAccessToken()}',
      'idUnicoDaEmpresa': empresa ?? await auth.getEmpresaId() ?? '',
      'Content-Type': 'application/json',
    };
    final url = Uri.parse('${AppConfig.baseUrl}/private/api/produto/$caminho')
        .replace(queryParameters: consulta);
    final req = http.Request(metodo, url)..headers.addAll(headers);
    if (dados != null) req.body = jsonEncode(dados);
    final res = await http.Response.fromStream(await client.send(req));
    if (res.statusCode == 412) throw const ConflitoVersao();
    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw http.ClientException('catalogo.${res.statusCode}');
    }
    return res.bodyBytes.isEmpty ? null : jsonDecode(utf8.decode(res.bodyBytes));
  }

  Future<ProdutoResponseModel> produtosList(
    Map<String, String>? headers,
  ) async {
    return produtosListDoDia(headers, null);
  }

  Future<ProdutoResponseModel> produtosListDoDia(
    Map<String, String>? headers, String? indicador,
  ) async {
    final queryParams = <String, String>{
      if (indicador != null) 'indicador': indicador,
    };
    if (headers != null && headers.containsKey('tipo')) {
      queryParams['tipo'] = headers['tipo']!;
    }

    final url = Uri.parse(endpointList).replace(queryParameters: queryParams);

    try {
      print('🌐 GET $url');

      final response = await client.get(url, headers: headers);

      print('✅ STATUS: ${response.statusCode}');

      if (response.statusCode == 204) {
        return ProdutoResponseModel.fromJson({'skusTotaisNoEstoque': 0});
      }
      if (response.statusCode == 200) {
        final jsonMap = jsonDecode(response.body);
        return ProdutoResponseModel.fromJson(jsonMap);
      } else {
        throw Exception('Erro ao carregar produtos: ${response.statusCode}');
      }
    } catch (e) {
      print('❌ Erro na requisição: $e');
      rethrow;
    }
  }

  Future<ProdutoDashboardModel> buscarDashboardProdutos({
    String tipo = 'PRODUTO',
  }) async {
    final authService = AuthService();
    final token = await authService.getAccessToken();
    final empresaId = await authService.getEmpresaId();

    final headers = <String, String>{
      'Content-Type': 'application/json',
      'idUnicoDaEmpresa': empresaId ?? '',
      'Authorization': 'Bearer $token',
      'apenas-ativos': 'true',
    };

    final url = Uri.parse(
      endpointDashboard,
    ).replace(queryParameters: <String, String>{'tipo': tipo});

    try {
      print('🌐 GET $url');

      final response = await client.get(url, headers: headers);

      print('✅ STATUS: ${response.statusCode}');

      if (response.statusCode != 200) {
        throw Exception(
          'Erro ao carregar dashboard de produtos: ${response.statusCode}',
        );
      }

      final dynamic decoded = jsonDecode(response.body);
      if (decoded is! Map<String, dynamic>) {
        throw Exception('Resposta inválida ao carregar dashboard de produtos.');
      }

      return ProdutoDashboardModel.fromJson(decoded);
    } catch (e) {
      print('❌ Erro ao carregar dashboard de produtos: $e');
      rethrow;
    }
  }

  Future<EstoqueDashboardModel> buscarDashboardEstoque() async {
    final authService = AuthService();
    final token = await authService.getAccessToken();
    final empresaId = await authService.getEmpresaId();

    final headers = <String, String>{
      'Content-Type': 'application/json',
      'idUnicoDaEmpresa': empresaId ?? '',
      'Authorization': 'Bearer $token',
      'apenas-ativos': 'true',
    };

    final url = Uri.parse(endpointEstoqueDashboard);

    try {
      print('🌐 GET $url');

      final response = await client.get(url, headers: headers);

      print('✅ STATUS: ${response.statusCode}');

      if (response.statusCode != 200) {
        throw Exception(
          'Erro ao carregar dashboard de estoque: ${response.statusCode}',
        );
      }

      final dynamic decoded = jsonDecode(response.body);
      if (decoded is! Map<String, dynamic>) {
        throw Exception('Resposta inválida ao carregar dashboard de estoque.');
      }

      return EstoqueDashboardModel.fromJson(decoded);
    } catch (e) {
      print('❌ Erro ao carregar dashboard de estoque: $e');
      rethrow;
    }
  }

  Future<List<ProdutoModel>> buscarProdutosAtivosParaEstoque() async {
    final authService = AuthService();
    final token = await authService.getAccessToken();
    final empresaId = await authService.getEmpresaId();
    final Uri url = Uri.parse(endpointList).replace(
      queryParameters: const <String, String>{'tipo': 'PRODUTO'},
    );
    final http.Response response = await client.get(
      url,
      headers: <String, String>{
        'Content-Type': 'application/json',
        'idUnicoDaEmpresa': empresaId ?? '',
        'Authorization': 'Bearer ${token ?? ''}',
        'tipo': 'PRODUTO',
        'produtosAtivos': 'true',
      },
    );

    if (response.statusCode == 204) return const <ProdutoModel>[];
    if (response.statusCode != 200) {
      throw StockMovementException(
        statusCode: response.statusCode,
        errorCode: _stockErrorCode(response.body),
      );
    }

    final dynamic decoded = jsonDecode(response.body);
    if (decoded is! Map<String, dynamic>) {
      throw const StockMovementException(
        statusCode: 500,
        errorCode: 'RESPOSTA_PRODUTOS_INVALIDA',
      );
    }
    return ProdutoResponseModel.fromJson(decoded).produtosList;
  }

  Future<StockMovementResult> registrarMovimentacaoEstoque(
    StockMovementRequest request,
  ) async {
    final authService = AuthService();
    final token = await authService.getAccessToken();
    final empresaId = await authService.getEmpresaId();
    final http.Response response = await client.post(
      Uri.parse(endpointMovimentacaoEstoque),
      headers: <String, String>{
        'Content-Type': 'application/json',
        'idUnicoDaEmpresa': empresaId ?? '',
        'Authorization': 'Bearer ${token ?? ''}',
      },
      body: jsonEncode(request.toJson()),
    );

    if (response.statusCode != 200 && response.statusCode != 201) {
      throw StockMovementException(
        statusCode: response.statusCode,
        errorCode: _stockErrorCode(response.body),
      );
    }

    final dynamic decoded = jsonDecode(response.body);
    if (decoded is! Map<String, dynamic>) {
      throw const StockMovementException(
        statusCode: 500,
        errorCode: 'RESPOSTA_MOVIMENTACAO_INVALIDA',
      );
    }
    return StockMovementResult.fromJson(decoded);
  }

  Future<ServicoDashboardModel> buscarDashboardServicos() async {
    final authService = AuthService();
    final token = await authService.getAccessToken();
    final empresaId = await authService.getEmpresaId();

    final headers = <String, String>{
      'Content-Type': 'application/json',
      'idUnicoDaEmpresa': empresaId ?? '',
      'Authorization': 'Bearer $token',
      'apenas-ativos': 'true',
    };

    final url = Uri.parse(endpointServicosDashboard);

    try {
      print('🌐 GET $url');

      final response = await client.get(url, headers: headers);

      print('✅ STATUS: ${response.statusCode}');

      if (response.statusCode != 200) {
        throw Exception(
          'Erro ao carregar dashboard de serviços: ${response.statusCode}',
        );
      }

      final dynamic decoded = jsonDecode(response.body);
      if (decoded is! Map<String, dynamic>) {
        throw Exception('Resposta inválida ao carregar dashboard de serviços.');
      }

      return ServicoDashboardModel.fromJson(decoded);
    } catch (e) {
      print('❌ Erro ao carregar dashboard de serviços: $e');
      rethrow;
    }
  }

  Future<CodigoProdutoDuplicado?> consultarCodigo(String codigo, String tipo) async {
    final auth = AuthService();
    final token = await auth.getAccessToken();
    final empresa = await auth.getEmpresaId();
    final url = Uri.parse('${AppConfig.baseUrl}/private/api/produto/validar-codigo')
        .replace(queryParameters: {'codigo': codigo.trim(), 'tipo': tipo});
    final response = await client.get(url, headers: {
      'idUnicoDaEmpresa': empresa ?? '',
      'Authorization': 'Bearer $token',
    });
    if (response.statusCode == 409) {
      return CodigoProdutoDuplicado.fromResponse(response);
    }
    if (response.statusCode != 204) throw http.ClientException('productCode.lookupError');
    return null;
  }

  Future<String?> cadastrarProduto(ProdutoModel produto) async =>
      (await cadastrarComIdentificacao(produto)).id;

  Future<ProdutoModel> cadastrarComIdentificacao(ProdutoModel produto) async {
    final auth = AuthService();
    return _inserir(produto, await auth.getAccessToken(), await auth.getEmpresaId());
  }

  Stream<ProdutoModel> cadastrarGrade(Iterable<ProdutoModel> itens) async* {
    final auth = AuthService();
    final empresa = await auth.getEmpresaId();
    final autor = await auth.getUserId();
    if (empresa == null || autor == null) throw StateError('catalogo.sessao');
    for (final item in itens) {
      final token = await auth.getAccessToken();
      if (autor != await auth.getUserId() || empresa != await auth.getEmpresaId()) {
        throw StateError('catalogo.sessao');
      }
      yield await _inserir(item, token, empresa);
    }
  }

  Future<ProdutoModel> _inserir(ProdutoModel produto, String? token, String? empresaId) async {
    final url = Uri.parse(endpointCadastro);
    final headers = <String, String>{
      'Content-Type': 'application/json',
      'idUnicoDaEmpresa': empresaId ?? '',
      'Authorization': 'Bearer $token',
    };

    try {
      final body = jsonEncode(produto.toJson());

      print('🌐 POST $url');

      final response = await client.post(url, headers: headers, body: body);

      print('✅ STATUS: ${response.statusCode}');

      if (response.statusCode == 409) {
        throw CodigoProdutoDuplicado.fromResponse(response);
      }
      if (response.statusCode != 200 && response.statusCode != 201) {
        throw Exception('Erro ao cadastrar produto: ${response.statusCode}');
      }

      final decoded = jsonDecode(utf8.decode(response.bodyBytes));
      if (decoded is! Map || decoded['id'] is! String || (decoded['id'] as String).isEmpty) {
        throw const FormatException('catalogo.id');
      }
      return produto.copyWith(id: decoded['id'], detalhes: ProdutoDetalhesModel.fromJson({
        ...?produto.detalhes?.toJson(),
        'codigoInterno': decoded['sku'] ?? produto.sku,
      }));
    } catch (e) {
      print('❌ Erro no cadastro: $e');
      rethrow;
    }
  }

  Future<void> atualizarProduto(ProdutoModel produto) async {
    final String id = produto.id ?? '';
    await _enviarAtualizacao(id: id, payload: produto.toJson());
  }

  Future<void> atualizarFavoritoProduto({
    required String produtoId,
    required bool ativo,
    required bool favorito,
  }) async {
    await _atualizarProduto(
      ProdutoAtualizacaoParcialRequest(
        id: produtoId,
        ativo: ativo,
        favorito: favorito,
      ),
    );
  }

  Future<void> atualizarDisponivelParaCatalogoProduto({
    required String produtoId,
    required bool ativo,
    required bool disponivelParaCatalogo,
  }) async {
    await _atualizarProduto(
      ProdutoAtualizacaoParcialRequest(
        id: produtoId,
        ativo: ativo,
        disponivelParaCatalogo: disponivelParaCatalogo,
      ),
    );
  }

  Future<void> atualizarStatusProduto({
    required String produtoId,
    required bool ativo,
  }) async {
    await _atualizarProduto(
      ProdutoAtualizacaoParcialRequest(id: produtoId, ativo: ativo),
    );
  }

  Future<void> _atualizarProduto(
    ProdutoAtualizacaoParcialRequest request,
  ) async {
    await _enviarAtualizacao(id: request.id, payload: request.toJson());
  }

  Future<void> _enviarAtualizacao({
    required String id,
    required Map<String, dynamic> payload,
  }) async {
    final url = Uri.parse(endpointAtualizacao);
    final authService = AuthService();
    final token = await authService.getAccessToken();
    final empresaId = await authService.getEmpresaId();

    final headers = <String, String>{
      'Content-Type': 'application/json',
      'idUnicoDaEmpresa': empresaId ?? '',
      'Authorization': 'Bearer $token',
    };

    if (id.isEmpty) {
      throw Exception('Produto sem ID para atualização.');
    }

    try {
      final body = jsonEncode(payload);

      print('🌐 PUT $url');

      final response = await client.put(url, headers: headers, body: body);

      print('✅ STATUS: ${response.statusCode}');

      if (response.statusCode == 423) throw ProdutoVinculado();
      if (response.statusCode == 412) throw const ConflitoVersao();
      if (response.statusCode == 409) {
        throw CodigoProdutoDuplicado.fromResponse(response);
      }
      if (response.statusCode != 200 && response.statusCode != 201) {
        throw Exception('Erro ao atualizar produto: ${response.statusCode}');
      }
    } catch (e) {
      print('❌ Erro na atualização: $e');
      rethrow;
    }
  }

  Future<RelatorioProdutoPdfResponse> gerarRelatorioListagemPdf() async {
    final url = Uri.parse(endpointRelatorioListagemPdf);
    final authService = AuthService();
    final token = await authService.getAccessToken();
    final empresaId = await authService.getEmpresaId();

    final headers = <String, String>{
      'Content-Type': 'application/json',
      'idUnicoDaEmpresa': empresaId ?? '',
      'Authorization': 'Bearer $token',
    };

    try {
      print('🌐 GET $url');

      final response = await client.get(url, headers: headers);

      print('✅ STATUS: ${response.statusCode}');

      if (response.statusCode != 200) {
        throw Exception(
          'Erro ao gerar relatório de produtos: ${response.statusCode}',
        );
      }

      final dynamic decoded = jsonDecode(response.body);
      if (decoded is! Map<String, dynamic>) {
        throw Exception('Resposta inválida ao gerar relatório de produtos.');
      }

      return RelatorioProdutoPdfResponse.fromJson(decoded);
    } catch (e) {
      print('❌ Erro ao gerar relatório PDF: $e');
      rethrow;
    }
  }
}

String _stockErrorCode(String body) {
  if (body.trim().isEmpty) return 'ERRO_MOVIMENTACAO_ESTOQUE';
  try {
    final dynamic decoded = jsonDecode(body);
    if (decoded is Map<String, dynamic>) {
      for (final String key in <String>['code', 'codigo', 'detail', 'message']) {
        final String value = decoded[key]?.toString().trim() ?? '';
        if (value.isNotEmpty) return value;
      }
    }
  } catch (_) {
    return body.trim();
  }
  return 'ERRO_MOVIMENTACAO_ESTOQUE';
}

class RelatorioProdutoPdfResponse {
  final String arquivoBase64;
  final String nomeArquivo;
  final String mimeType;

  RelatorioProdutoPdfResponse({
    required this.arquivoBase64,
    required this.nomeArquivo,
    required this.mimeType,
  });

  factory RelatorioProdutoPdfResponse.fromJson(Map<String, dynamic> json) {
    return RelatorioProdutoPdfResponse(
      arquivoBase64: json['arquivoBase64']?.toString() ?? '',
      nomeArquivo: json['nomeArquivo']?.toString() ?? 'relatorio-produtos.pdf',
      mimeType: json['mimeType']?.toString() ?? 'application/pdf',
    );
  }
}
