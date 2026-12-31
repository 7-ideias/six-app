import 'package:flutter_test/flutter_test.dart';
import 'package:sixpos/core/utils/produto_cadastro_form_utils.dart';
import 'package:sixpos/presentation/components/calculadora_preco.dart';

void main() {
  const br = ProdutoCadastroNumberFormat(decimalSeparator: ',', thousandSeparator: '.');
  const us = ProdutoCadastroNumberFormat(decimalSeparator: '.', thousandSeparator: ',');

  test('preço direto aceita apenas valor inequívoco no formato regional', () {
    expect(precoDiretoCalculadora('120,50', br), 120.5);
    expect(precoDiretoCalculadora('120.50', us), 120.5);
    expect(precoDiretoCalculadora('0', br), 0);
    expect(precoDiretoCalculadora('1.234', br), isNull);
    expect(precoDiretoCalculadora('1,234', us), isNull);
    expect(precoDiretoCalculadora('1,001', br), isNull);
    expect(precoDiretoCalculadora('-1', br), isNull);
    expect(precoDiretoCalculadora('', br), isNull);
    expect(precoDiretoCalculadora('9999999999999999999999999', br), isNull);
  });
}
