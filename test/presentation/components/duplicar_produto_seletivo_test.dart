import 'package:flutter_test/flutter_test.dart';
import 'package:sixpos/data/models/produto_model.dart';
import 'package:sixpos/data/models/produto_imagem_model.dart';
import 'package:sixpos/presentation/components/duplicar_produto_seletivo.dart';

void main() {
  test('cópia de fotos e kit preserva apenas referências de conteúdo e composição', () {
    final original = ProdutoModel(
      id: 'kit-origem', ativo: true, nomeProduto: 'Kit', tipoProduto: 'PRODUTO',
      codigoDeBarras: '', modeloProduto: '', estoqueMinimo: 0, estoqueMaximo: 0,
      precoVenda: 80, objComissao: ObjComissao(produtoTemComissaoEspecial: false,
        valorFixoDeComissaoParaEsseProduto: 0),
      detalhes: const ProdutoDetalhesModel(estrutura: 'VIRTUAL', componentes: [
        {'produto': 'componente', 'quantidade': 2, 'custo': 9, 'id': 'movimento'},
      ]),
      imagens: [ProdutoImagemModel(id: 'foto-origem', origem: 'UPLOAD',
        imagemBase64: 'preview', originalId: 'hash')],
    );
    final copia = copiarProdutoSeletivo(original, {ParteCopiaProduto.fotos, ParteCopiaProduto.kit});
    expect(copia.id, isNull);
    expect(copia.imagens!.single.id, isNull);
    expect(copia.imagens!.single.originalId, 'hash');
    expect(copia.detalhes!.estrutura, 'VIRTUAL');
    expect(copia.detalhes!.componentes.single, {'produto': 'componente', 'quantidade': 2});
    expect(copia.objEntradaSaidaProduto, isNull);
    expect(copia.precoPendente, isTrue);
  });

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
