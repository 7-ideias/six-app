import 'dart:convert';
import 'package:sixpos/domain/services/usuario/usuario_service.dart';
import 'package:sixpos/core/config/app_config.dart';
import 'package:sixpos/core/services/auth_service.dart';
import 'package:sixpos/core/services/http_client_factory.dart';

String diaIso(DateTime dia) => dia.toIso8601String().split('T').first;

class DataVendaApi {
  const DataVendaApi(this.empresa);
  final String empresa;

  static Future<DataVendaApi> atual() async {
    final empresa = await AuthService().getEmpresaId();
    if (empresa == null || empresa.isEmpty) throw StateError('empresa');
    return DataVendaApi(empresa);
  }

  Future<Object?> _enviar(String metodo, String path, [Object? corpo]) async {
    final auth = AuthService();
    final token = await auth.getAccessToken();
    if (token == null || await auth.getEmpresaId() != empresa) {
      throw StateError('sessao');
    }
    final headers = {
      'Authorization': 'Bearer $token',
      'idUnicoDaEmpresa': empresa,
      'Content-Type': 'application/json',
      'Accept': 'application/json',
    };
    final uri = Uri.parse('${AppConfig.baseUrl}/private/api/vendas/data$path');
    final client = createHttpClient();
    try {
      final response = await (switch (metodo) {
        'GET' => client.get(uri, headers: headers),
        _ => client.put(
          uri,
          headers: headers,
          body: corpo == null ? null : jsonEncode(corpo),
        ),
      }).timeout(const Duration(seconds: 12));
      if (response.statusCode < 200 || response.statusCode >= 300) {
        throw StateError('DATA_VENDA_${response.statusCode}');
      }
      return response.body.isEmpty ? null : jsonDecode(response.body);
    } finally {
      client.close();
    }
  }

  Future<Map<String, dynamic>> estado() async =>
      (await _enviar('GET', '')) as Map<String, dynamic>;
  Future<void> configurar(bool ativa) async {
    await _enviar('PUT', '?habilitada=$ativa');
  }

  Future<void> salvarRegras(bool data, bool depois, bool parcial) async {
    await _enviar(
      'PUT',
      '?habilitada=$data&receberDepois=$depois&receberParcial=$parcial',
    );
  }

  Future<void> exibirCard(bool exibir) =>
      UsuarioService().salvarCardDataVenda(exibir, empresa);

  Future<void> alterar(String id, DateTime anterior, DateTime nova) async {
    await _enviar('PUT', '/${Uri.encodeComponent(id)}', {
      'anterior': diaIso(anterior),
      'nova': diaIso(nova),
    });
  }
}
