import 'package:flutter_test/flutter_test.dart';
import 'package:sixpos/data/models/produto_model.dart';
import 'package:sixpos/presentation/components/central_autorizacoes.dart';

void main() {
  test('o produto sem preço aceita apenas uma autorização positiva', () {
    final produto = ProdutoModel.fromJson({'tipoPoduto': 'PRODUTO'});
    expect(produto.precoPendente, isTrue);
    for (final valor in [null, '', '0.00', '-1', 'NaN', 'Infinity']) {
      expect(precoAutorizadoValido(produto, {'valor': valor}), isFalse);
    }
    expect(precoAutorizadoValido(produto, {'valor': '0.01'}), isTrue);
    expect(
      precoAutorizadoValido(produto.copyWith(tipoProduto: 'SERVICO'), {
        'valor': '0.00',
      }),
      isTrue,
    );
  });
}
