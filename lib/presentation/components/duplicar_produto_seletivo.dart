import 'package:flutter/material.dart';
import 'package:sixpos/data/models/produto_model.dart';
import 'package:sixpos/l10n/six_i18n.dart';

import 'catalog_dialog.dart';

enum ParteCopiaProduto { comercial, detalhes, fiscal }

/// Lista explícita: nunca replica identidade, SKU/GTIN, grade, saldo,
/// movimentos, custo, autorização, links digitais ou publicação.
ProdutoModel copiarProdutoSeletivo(ProdutoModel origem, Set<ParteCopiaProduto> partes) {
  final detalhes = origem.detalhes;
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
    detalhes: partes.contains(ParteCopiaProduto.detalhes) ? ProdutoDetalhesModel(
      descricao: detalhes?.descricao ?? '',
      marca: detalhes?.marca ?? '',
      fabricante: detalhes?.fabricante ?? '',
      referencias: detalhes?.referencias ?? const [],
      etiquetas: detalhes?.etiquetas ?? const [],
      ficha: detalhes?.ficha ?? const [],
    ) : null,
    dadosFiscais: partes.contains(ParteCopiaProduto.fiscal) ? origem.dadosFiscais : null,
  );
}

Future<ProdutoModel?> escolherCopiaProduto(BuildContext context, ProdutoModel origem,
    {required bool fiscal}) async {
  final partes = <ParteCopiaProduto>{ParteCopiaProduto.detalhes};
  final escolha = await showDialog<Set<ParteCopiaProduto>>(context: context,
    builder: (ctx) => StatefulBuilder(builder: (ctx, atualizar) => catalogDialog(
      title: Text(ctx.t('produto.sections.duplicate')),
      icon: const Icon(Icons.content_copy),
      content: Column(mainAxisSize: MainAxisSize.min, children: [
        Text(ctx.t('produto.sections.duplicateHelp')),
        for (final parte in ParteCopiaProduto.values)
          if (fiscal || parte != ParteCopiaProduto.fiscal)
            CheckboxListTile(
              title: Text(ctx.t('produto.sections.${parte == ParteCopiaProduto.comercial ? 'commercial' : parte == ParteCopiaProduto.detalhes ? 'details' : 'fiscal'}')),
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
