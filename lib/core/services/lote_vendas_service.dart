import 'dart:convert';
import '../../data/models/atendimento_tecnico_models.dart';
import '../../data/models/plano_recebimento.dart';
import '../../data/models/recebimento_forma_input.dart';
import '../config/app_config.dart';
import 'auth_service.dart';
import 'controle_recebimento.dart';
import 'http_client_factory.dart';

class LoteVendasService {
  static const caminho = '/private/api/caixa/controle-recebimentos';
  static Future<Map<String, String>> _headers() async {
    final auth = AuthService();
    final token = await auth.getAccessToken();
    final empresa = await auth.getEmpresaId();
    if (token == null || empresa == null) throw const FalhaFinanceira('MUDOU');
    return {
      'Authorization': 'Bearer $token',
      'idUnicoDaEmpresa': empresa,
      'Content-Type': 'application/json; charset=utf-8',
    };
  }

  static Future<void> registrar(
    LoteVendas lote,
    double valor,
    List<RecebimentoFormaInput> formas,
    String? nota,
    bool publicar,
    double troco,
  ) async {
    final partes = lote.distribuir((valor * 100).round());
    final client = createHttpClient();
    try {
      final resposta = await ControleRecebimento.enviar(
        client,
        Uri.parse('${AppConfig.baseUrl}$caminho/vendas'),
        headers: await _headers(),
        body: jsonEncode({
          'parcelas': [
            for (final v in lote.itens)
              if (partes[v.idRecebimento]! > 0)
                {
                  'id': v.idRecebimento,
                  'saldo': v.valorAberto,
                  'valor': partes[v.idRecebimento]! / 100,
                },
          ],
          'formas': formas.map((f) => f.toJson()).toList(),
          'nota': nota,
          'publicar': publicar,
          'troco': troco,
        }),
      );
      lote.protocolo = jsonDecode(resposta.body)['chave'] as String;
    } finally {
      client.close();
    }
  }

  static Future<List<Map<String, dynamic>>> historico(String id) async {
    final client = createHttpClient();
    try {
      final url = Uri.parse(
        '${AppConfig.baseUrl}$caminho/historico/${Uri.encodeComponent(id)}',
      );
      final r = await client
          .get(url, headers: await _headers())
          .timeout(const Duration(seconds: 15));
      if (r.statusCode != 200) throw const FalhaFinanceira('CONSULTA');
      return (jsonDecode(utf8.decode(r.bodyBytes)) as List)
          .cast<Map<String, dynamic>>();
    } finally {
      client.close();
    }
  }

  static Future<AtendimentoTecnicoPdfResponseModel> comprovante(
    String chave, {
    String? venda,
  }) async {
    final client = createHttpClient();
    try {
      final url = Uri.parse(
        '${AppConfig.baseUrl}$caminho/$chave/pdf',
      ).replace(queryParameters: venda == null ? null : {'venda': venda});
      final r = await client
          .get(url, headers: await _headers())
          .timeout(const Duration(seconds: 20));
      if (r.statusCode != 200 ||
          !r.headers['content-type'].toString().contains('application/pdf'))
        throw const FalhaFinanceira('CONSULTA');
      return AtendimentoTecnicoPdfResponseModel(
        fileName: 'SIX-$chave.pdf',
        mimeType: 'application/pdf',
        base64: base64Encode(r.bodyBytes),
        sizeBytes: r.bodyBytes.length,
      );
    } finally {
      client.close();
    }
  }
}
