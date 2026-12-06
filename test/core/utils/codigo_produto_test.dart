import 'package:flutter_test/flutter_test.dart';
import 'package:sixpos/core/utils/codigo_produto.dart';

void main() {
  test('aceita códigos internos, zeros iniciais e até 64 caracteres', () {
    for (final codigo in ['', '1', '000123', 'TELA-A15.0/01', 'A' * 64, '𐐀' * 64]) {
      expect(CodigoProduto.excedeLimite(codigo), isFalse);
    }
    expect(CodigoProduto.excedeLimite('A' * 65), isTrue);
  });

  test('permite preservar o código legado ao editar outro campo', () {
    final legado = 'A' * 65;
    expect(CodigoProduto.excedeLimite(legado, original: legado), isFalse);
    expect(CodigoProduto.excedeLimite('B' * 65, original: legado), isTrue);
  });
}
