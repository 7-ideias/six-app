import 'package:flutter/material.dart';
import 'package:sixpos/data/models/produto_model.dart';
import 'package:sixpos/data/models/produto_imagem_model.dart';
import 'package:sixpos/l10n/six_i18n.dart';

import 'catalog_dialog.dart';

enum ParteCopiaProduto { comercial, detalhes, fiscal, fotos, kit }

/// Lista explícita: nunca replica identidade, SKU/GTIN, grade, saldo,
/// movimentos, custo, autorização, links digitais ou publicação.
ProdutoModel copiarProdutoSeletivo(ProdutoModel origem, Set<ParteCopiaProduto> partes) {
  final detalhes = origem.detalhes;
  final copiarDetalhes = partes.contains(ParteCopiaProduto.detalhes);
  final copiarKit = partes.contains(ParteCopiaProduto.kit) &&
      const {'MONTADO', 'VIRTUAL'}.contains(detalhes?.estrutura);
  return ProdutoModel(
    ativo: true,
    nomeProduto: origem.nomeProduto,
    tipoProduto: origem.tipoProduto,
    codigoDeBarras: '',
    objCategoria: origem.objCategoria,
    modeloProduto: origem.modeloProduto,
    estoqueMinimo: 0,
    estoqueMaximo: 0,
    precoVenda: partes.contains(ParteCopiaProduto.comercial) ? origem.precoVenda : 0,
    precoPendente: !partes.contains(ParteCopiaProduto.comercial) || origem.precoPendente,
    objComissao: ObjComissao(produtoTemComissaoEspecial: false,
      valorFixoDeComissaoParaEsseProduto: 0),
    tipoCadastro: 'COMPLETO',
    detalhes: copiarDetalhes || copiarKit ? ProdutoDetalhesModel(
      descricao: copiarDetalhes ? detalhes?.descricao ?? '' : '',
      marca: copiarDetalhes ? detalhes?.marca ?? '' : '',
      fabricante: copiarDetalhes ? detalhes?.fabricante ?? '' : '',
      referencias: copiarDetalhes ? detalhes?.referencias ?? const [] : const [],
      etiquetas: copiarDetalhes ? detalhes?.etiquetas ?? const [] : const [],
      ficha: copiarDetalhes ? detalhes?.ficha ?? const [] : const [],
      estrutura: copiarKit ? detalhes!.estrutura : 'SIMPLES',
      componentes: copiarKit ? [for (final c in detalhes!.componentes)
        {'produto': c['produto'], 'quantidade': c['quantidade'], if (c['nome'] != null) 'nome': c['nome']}]
        : const [],
    ) : null,
    dadosFiscais: partes.contains(ParteCopiaProduto.fiscal) ? origem.dadosFiscais : null,
    // O originalId identifica conteúdo por hash no mesmo comércio/tipo, não a foto do cadastro.
    imagens: partes.contains(ParteCopiaProduto.fotos) ? [
      for (final foto in (origem.imagens ?? const <ProdutoImagemModel>[]).take(5))
        ProdutoImagemModel(origem: foto.origem, url: foto.url, urlMiniatura: foto.urlMiniatura,
          nomeArquivo: foto.nomeArquivo, imagemBase64: foto.imagemBase64,
          originalBase64: foto.originalBase64, originalId: foto.originalId, sugestaoId: foto.sugestaoId),
    ] : null,
  );
}

Future<ProdutoModel?> escolherCopiaProduto(BuildContext context, ProdutoModel origem,
    {required bool fiscal}) async {
  final partes = <ParteCopiaProduto>{ParteCopiaProduto.detalhes};
  final escolha = await showCatalogDialog<Set<ParteCopiaProduto>>(context: context,
    builder: (ctx) => StatefulBuilder(builder: (ctx, atualizar) => catalogDialog(
      title: Text(ctx.t('produto.sections.duplicate')),
      icon: const Icon(Icons.content_copy),
      content: Column(mainAxisSize: MainAxisSize.min, children: [
        Text(ctx.t('produto.sections.duplicateHelp')),
        for (final parte in ParteCopiaProduto.values)
          if ((fiscal || parte != ParteCopiaProduto.fiscal) &&
              (parte != ParteCopiaProduto.fotos || (origem.imagens?.isNotEmpty ?? false)) &&
              (parte != ParteCopiaProduto.kit || const {'MONTADO', 'VIRTUAL'}.contains(origem.detalhes?.estrutura)))
            CheckboxListTile(
              title: Text(ctx.t('produto.sections.${switch (parte) { ParteCopiaProduto.comercial => 'commercial', ParteCopiaProduto.detalhes => 'details', ParteCopiaProduto.fiscal => 'fiscal', ParteCopiaProduto.fotos => 'photos', ParteCopiaProduto.kit => 'copyKit' }}')),
              value: partes.contains(parte),
              onChanged: (v) => atualizar(() {
                if (v == true) { partes.add(parte); } else { partes.remove(parte); }
              }),
            ),
      ]),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx), child: Text(ctx.t('common.cancel'))),
        FilledButton(onPressed: () => Navigator.pop(ctx, Set<ParteCopiaProduto>.of(partes)),
          child: Text(ctx.t('produto.sections.duplicate'))),
      ],
    )));
  return escolha == null ? null : copiarProdutoSeletivo(origem, escolha);
}
