import 'dart:convert';
import 'package:http/http.dart' as http;

/// Serviço público. Nunca encaminha token, id do comércio ou dados do fornecedor.
Future<Map<String, String>> consultarCep(String cep) async {
  if (!RegExp(r'^[0-9]{8}$').hasMatch(cep)) throw const FormatException();
  final resposta = await http
      .get(Uri.https('viacep.com.br', '/ws/$cep/json/'))
      .timeout(const Duration(seconds: 5));
  if (resposta.statusCode != 200) throw const FormatException();
  final dados =
      jsonDecode(utf8.decode(resposta.bodyBytes)) as Map<String, dynamic>;
  if (dados['erro'] != null || dados['localidade'] == null) {
    throw const FormatException();
  }
  return {
    'logradouro': dados['logradouro'] ?? '',
    'bairro': dados['bairro'] ?? '',
    'cidade': dados['localidade'],
    'uf': dados['uf'] ?? '',
    'pais': 'Brasil',
  };
}
