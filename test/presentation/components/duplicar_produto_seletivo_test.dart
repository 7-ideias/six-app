import 'package:flutter_test/flutter_test.dart';
import 'package:sixpos/data/models/produto_model.dart';
import 'package:sixpos/presentation/components/duplicar_produto_seletivo.dart';

void main() {
  test('cópia selecionada não transporta identidade, estoque, custo ou publicação', () {
    final original = ProdutoModel(
      id: 'original', versaoCatalogo: 7, ativo: false, favorito: true,
      disponivelParaCatalogo: true, nomeProduto: 'Tela', tipoProduto: 'PRODUTO',
      codigoDeBarras: '4006381333931', modeloProduto: 'X', estoqueMinimo: 10,
      estoqueMaximo: 20, precoVenda: 50, custoReferencia: 20,
      objComissao: ObjComissao(produtoTemComissaoEspecial: true,
        valorFixoDeComissaoParaEsseProduto: 5),
      detalhes: const ProdutoDetalhesModel(codigoInterno: 'SKU',
        entregaDigital: 'https://example.com/private', descricao: 'Descrição',
        codigos: ['123'], estrutura: 'DIGITAL'),
    );
    final copia = copiarProdutoSeletivo(original, {ParteCopiaProduto.comercial, ParteCopiaProduto.detalhes});
    expect(copia.id, isNull);
    expect(copia.versaoCatalogo, isNull);
    expect(copia.codigoDeBarras, isEmpty);
    expect(copia.sku, isEmpty);
    expect(copia.custoReferencia, isNull);
    expect(copia.objEntradaSaidaProduto, isNull);
    expect(copia.estoqueMaximo, 0);
    expect(copia.disponivelParaCatalogo, isFalse);
    expect(copia.objComissao.produtoTemComissaoEspecial, isFalse);
    expect(copia.detalhes?.entregaDigital, isNull);
    expect(copia.detalhes?.codigos, isEmpty);
    expect(copia.detalhes?.estrutura, 'SIMPLES');
    expect(copia.detalhes?.descricao, 'Descrição');
    expect(copia.precoVenda, 50);
    expect(copiarProdutoSeletivo(original, {}).precoPendente, isTrue);
  });
}
