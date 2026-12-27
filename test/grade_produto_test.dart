import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:sixpos/core/utils/grade_produto.dart';
import 'package:sixpos/core/utils/produto_cadastro_form_utils.dart';
import 'package:sixpos/data/models/produto_model.dart';

void main() {
  const formato = ProdutoCadastroNumberFormat(
    decimalSeparator: ',',
    thousandSeparator: '.',
  );
  final base = ProdutoModel.fromJson({
    'nomeProduto': 'Camiseta',
    'precoVenda': 25,
  });
  List<(LinhaGrade, ProdutoModel)> montar(GradeProduto grade) => grade.preparar(
    base,
    formato,
    custo: true,
    estoque: true,
    fracao: false,
    gtin: false,
  );

  test('produto cartesiano conserva códigos e edição selecionada', () {
    final grade =
        GradeProduto()
          ..texto = 'Cor = Azul | Preto\nTamanho = P | M'
          ..gerar();
    expect(grade.linhas, hasLength(4));
    grade.linhas.first.selecionada = false;
    grade.linhas.first.campos['sku'] = '0001';
    grade.aplicar({'price': '28,50', 'cost': '17,95', 'qty': '3'});
    final lote = montar(grade);
    expect(lote.first.$2.sku, '0001');
    expect(lote.first.$2.precoVenda, 25);
    expect(lote.last.$2.precoVenda, 28.5);
    expect(lote.last.$2.custoReferencia, 17.95);
    expect(lote.last.$2.objEntradaSaidaProduto!.single.quantidade, 3);
    final recuperado = ProdutoModel.fromJson(lote.last.$2.toJson());
    expect(recuperado.objAgrupamento?.gradeId, grade.id);
    expect(recuperado.objAgrupamento?.atributos, {
      'Cor': 'Preto',
      'Tamanho': 'M',
    });
    grade.linhas.first.produtoId = 'registrado';
    final restaurada =
        GradeProduto()..recuperar(jsonDecode(jsonEncode(grade.toJson())));
    expect(montar(restaurada), hasLength(3));
    expect(restaurada.gerar, throwsFormatException);
  });

  test('bloqueia duplicidade, saldo fracionado e grade desatualizada', () {
    final grade =
        GradeProduto()
          ..texto = 'Cor = Azul | Preto'
          ..gerar();
    grade.aplicar({'sku': 'abc'});
    expect(() => montar(grade), throwsFormatException);
    grade.aplicar({'sku': '', 'qty': '1,5'});
    expect(() => montar(grade), throwsFormatException);
    grade.aplicar({'qty': '1'});
    grade.texto = 'Cor = Azul | Preto | Amarelo';
    expect(() => montar(grade), throwsFormatException);
    for (final entrada in [
      'Cor = A | a',
      'Cor = A',
      'Cor = A | B\ncor = X | Y',
      'Cor = ${List.generate(51, (i) => i).join('|')}',
    ]) {
      grade.texto = entrada;
      expect(grade.gerar, throwsFormatException);
    }
  });
}
