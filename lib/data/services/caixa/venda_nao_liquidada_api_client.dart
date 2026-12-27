import 'package:sixpos/core/services/controle_recebimento.dart';
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../../../core/config/app_config.dart';
import '../../../core/services/auth_service.dart';
import '../../../core/services/http_client_factory.dart';
import '../../../core/state/loading_do_mobile_comunicando_com_backend_controller.dart';
import '../../models/venda_nao_liquidada_models.dart';

class VendaNaoLiquidadaApiClient {
  VendaNaoLiquidadaApiClient({http.Client? httpClient})
    : _httpClient = httpClient ?? createHttpClient();

  final http.Client _httpClient;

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

  Future<List<VendaNaoLiquidadaModel>> listar() => _listar('');
  Future<List<VendaNaoLiquidadaModel>> listarPerdas() => _listar('/perdas');

  Future<List<VendaNaoLiquidadaModel>> _listar(String caminho) async {
    final uri = Uri.parse(
      '${AppConfig.baseUrl}/private/api/caixa/vendas-nao-liquidadas$caminho',
    );
    final response = await _httpClient.get(uri, headers: await _getHeaders());

    if (response.statusCode != 200) {
      throw VendaNaoLiquidadaApiException(
        statusCode: response.statusCode,
        body: response.body,
      );
    }

    final decoded = jsonDecode(utf8.decode(response.bodyBytes));
    if (decoded is! List) return <VendaNaoLiquidadaModel>[];

    return decoded
        .whereType<Map<String, dynamic>>()
        .map(VendaNaoLiquidadaModel.fromJson)
        .toList(growable: false);
  }

  Future<VendaNaoLiquidadaModel> liquidar({
    required String idRecebimento,
    required LiquidarVendaNaoLiquidadaInput input,
  }) {
    return LoadingDoMobileComunicandoComBackendController.track(() async {
      final uri = Uri.parse(
        '${AppConfig.baseUrl}/private/api/caixa/vendas-nao-liquidadas/$idRecebimento/liquidar',
      );
      final response = await ControleRecebimento.enviar(_httpClient,
        uri,
        headers: await _getHeaders(),
        body: jsonEncode(input.toJson()),
      );

      if (response.statusCode != 200) {
        throw VendaNaoLiquidadaApiException(
          statusCode: response.statusCode,
          body: response.body,
        );
      }

      final decoded = jsonDecode(utf8.decode(response.bodyBytes));
      if (decoded is! Map<String, dynamic>) {
        throw VendaNaoLiquidadaApiException(
          statusCode: response.statusCode,
          body: response.body,
        );
      }

      return VendaNaoLiquidadaModel.fromJson(decoded);
    });
  }

  Future<void> alterarPerda(String id, String acao, String chave, double saldo,
      {String? motivo, LiquidarVendaNaoLiquidadaInput? recebimento}) async {
    final response = await _httpClient.post(
      Uri.parse('${AppConfig.baseUrl}/private/api/caixa/vendas-nao-liquidadas/${Uri.encodeComponent(id)}/perda'),
      headers: await _getHeaders(),
      body: jsonEncode({'acao':acao,'chave':chave,'saldoEsperado':saldo,
          if(motivo!=null) 'motivo':motivo, if(recebimento!=null) 'recebimento':recebimento.toJson()}),
    );
    if (response.statusCode != 204) throw VendaNaoLiquidadaApiException(statusCode:response.statusCode,body:response.body);
  }

  Future<void> salvarItens(VendaNaoLiquidadaModel venda, List<VendaNaoLiquidadaItemModel> itens) async {
    final uri = Uri.parse('${AppConfig.baseUrl}/private/api/caixa/vendas-nao-liquidadas/${venda.idRecebimento}/itens');
    final resposta = await _httpClient.put(uri, headers: await _getHeaders(), body: jsonEncode({
      'originais': venda.itens.map((i) => i.toJson()).toList(),
      'itens': itens.map((i) => i.toJson()).toList(),
    }));
    if (resposta.statusCode != 204) throw VendaNaoLiquidadaApiException(statusCode: resposta.statusCode, body: resposta.body);
  }

  Future<void> cancelar({required String idRecebimento}) async {
    final uri = Uri.parse(
      '${AppConfig.baseUrl}/private/api/caixa/vendas-nao-liquidadas/$idRecebimento/cancelar',
    );
    final response = await _httpClient.post(uri, headers: await _getHeaders());

    if (response.statusCode != 200 && response.statusCode != 204) {
      throw VendaNaoLiquidadaApiException(
        statusCode: response.statusCode,
        body: response.body,
      );
    }
  }
}

class VendaNaoLiquidadaApiException implements Exception {
  VendaNaoLiquidadaApiException({required this.statusCode, required this.body});

  final int statusCode;
  final String body;

  CancelamentoVendaBloqueado? get bloqueio {
    if (statusCode != 409) return null;
    try {
      final payload = jsonDecode(body);
      if (payload is! Map || payload['code'] != 'AGF_010') return null;
      final contexto = payload['cancelamento'];
      return CancelamentoVendaBloqueado(contexto is Map ? contexto : const {});
    } on FormatException {
      return null;
    }
  }

  @override
  String toString() {
    return 'VendaNaoLiquidadaApiException(statusCode: $statusCode, body: $body)';
  }
}

class CancelamentoVendaBloqueado {
  CancelamentoVendaBloqueado(Map contexto)
    : estornos = [
        if (contexto['estornos'] is List)
          for (final item in (contexto['estornos'] as List).whereType<Map>())
            if (item['movimento'] is String && item['valor'] is num)
              (movimento: item['movimento'] as String, valor: (item['valor'] as num).toDouble(),
               forma: item['forma']?.toString() ?? ''),
      ],
      situacao = contexto['situacao']?.toString() ?? 'HISTORICO',
      nomeCaixa = contexto['nomeCaixa']?.toString() ?? '',
      idCaixa = contexto['idCaixa']?.toString(),
      idMovimento = contexto['idMovimento']?.toString(),
      idOperador = contexto['idOperador']?.toString(),
      recebido = double.tryParse('${contexto['valorRecebido']}'),
      saldo = double.tryParse('${contexto['saldo']}');

  final List<({String movimento, double valor, String forma})> estornos;
  final String situacao;
  final String nomeCaixa;
  final String? idCaixa, idMovimento, idOperador;
  final double? recebido, saldo;
}
