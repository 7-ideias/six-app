import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:sixpos/core/utils/revisao_cadastro_produto.dart';

void main() {
  test('revisão mapeia alterações por seção sem incluir valores', () {
    final antes = jsonEncode({'campos': {'nome': 'A', 'preco': '10', 'ncm': ''}, 'extras': {}});
    final depois = jsonEncode({'campos': {'nome': 'A', 'preco': '20', 'ncm': '12345678'}, 'extras': {}});
    expect(secoesAlteradasProduto(antes, depois, fotosAlteradas: true), {1, 2, 5});
    expect(secoesAlteradasProduto(antes, antes, fotosAlteradas: false), isEmpty);
  });
}
