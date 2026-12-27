import 'package:sixpos/core/utils/limite_entrada.dart';
import 'package:sixpos/presentation/components/catalog_dialog.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:sixpos/core/services/produto_service.dart';
import 'package:sixpos/core/utils/catalogo_comercial.dart';
import 'package:sixpos/core/utils/produto_cadastro_form_utils.dart';
import 'package:sixpos/data/models/produto_model.dart';
import 'package:sixpos/providers/locale_settings_provider.dart';
import 'package:sixpos/providers/colaborador_autorizacoes_provider.dart';
import 'package:sixpos/l10n/six_i18n.dart';
import 'produto_markup.dart';

Future<double?> precoRapido(BuildContext context, ProdutoModel item, {String? acao}) async {
  final locale = context.read<LocaleSettingsProvider>();
  final formato = ProdutoCadastroNumberFormat(decimalSeparator: locale.decimalSeparator,
      thousandSeparator: locale.thousandSeparator);
  final preco = TextEditingController(text: item.precoPendente ? '' :
      numeroCatalogo(item.precoVenda, formato, moeda: true));
  final custo = TextEditingController(text: numeroCatalogo(item.custoReferencia, formato, moeda: true));
  final ver = permiteCatalogo(context,'CUSTO_VER');
  return showCatalogDialog<double>(context: context, builder: (ctx) => catalogDialog(
        icon: const Icon(Icons.sell_outlined),
    scrollable: true, title: Text(ctx.t('six.${acao ?? "review"}')),
    content: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(item.nomeProduto, style: Theme.of(ctx).textTheme.titleMedium),
      if (item.sku.isNotEmpty || item.codigoDeBarras.isNotEmpty)
        Text([item.sku,item.codigoDeBarras].where((s) => s.isNotEmpty).join(' · ')),
      if (ver && custo.text.isNotEmpty) Text('${ctx.t("six.cost")} ${custo.text}'),
      const SizedBox(height: 16),
      TextField(autofocus: true, controller: preco, keyboardType: const TextInputType.numberWithOptions(decimal: true),
          inputFormatters: [EntradaMonetaria(formato)], decoration: InputDecoration(labelText: ctx.t('six.price'))),
      if (ver) ...[
        const SizedBox(height: 12),
        ProdutoMarkup(custo: custo, venda: preco, formato: formato),
        TextButton.icon(icon: const Icon(Icons.calculate_outlined), onPressed: () => calcularPreco(ctx,custo,preco,formato), label: Text(ctx.t('six.calc'))),
      ],
    ]),
    actions: [
      TextButton(onPressed: () => Navigator.pop(ctx), child: Text(ctx.t('six.cancel'))),
      FilledButton(onPressed: () {
        final valor = ProdutoCadastroFormUtils.tryParseDecimal(preco.text, numberFormat: formato);
        if (valor != null && valor > 0) Navigator.pop(ctx,valor);
      }, child: Text(ctx.t('six.apply'))),
    ],
  ));
}

Future<bool> confirmarCatalogo(BuildContext context, String descricao, {bool excluir = false}) async =>
    await showCatalogDialog<bool>(
      context: context,
      builder: (ctx) => catalogDialog(
        destructive: excluir,
        icon: Icon(excluir ? Icons.delete_outline : Icons.help_outline),
        title: Text(ctx.t(excluir ? 'six.delete' : 'common.confirm')),
        content: Text(descricao),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(ctx.t('six.cancel'))),
          FilledButton(
            style: excluir ? FilledButton.styleFrom(
              backgroundColor: Theme.of(ctx).colorScheme.error,
              foregroundColor: Theme.of(ctx).colorScheme.onError,
            ) : null,
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(ctx.t(excluir ? 'six.delete' : 'common.continue')),
          ),
        ],
      ),
    ) ?? false;

List<String> pendencias(ProdutoModel p, bool custos) => [
  if (p.precoPendente) 'noPrice',
  if (custos && p.custoReferencia == null) 'noCost',
  if (custos && p.abaixoDoCusto) 'below',
  if (custos && p.margemReduzida) 'reduced',
];

Future<void> regrasDoCatalogo(BuildContext context) async {
  final api=ProdutoService();
  String t(String chave)=>context.t('six.$chave');
  try{
      final r = Map<String,dynamic>.from(await api.catalogo('regras'));
      if (!context.mounted) return;
      final ok = await showCatalogDialog<bool>(context: context, builder: (ctx) => StatefulBuilder(
        builder: (ctx, atualizar) => catalogDialog(
        icon: const Icon(Icons.settings_outlined),
        scrollable: true,title: Text(t('settings')),
          content: Column(mainAxisSize: MainAxisSize.min, children: [
            for (final e in {'estoque':'track','limites':'limits','negativo':'negative','bloquearFalta':'stockBlock','fracionada':'fraction','exigirMarca':'exigirMarca','exigirCategoria':'exigirCategoria','exigirGtin':'exigirGtin'}.entries)
              SwitchListTile(title: Text(t(e.value)), value: r[e.key] == true,
                onChanged: (v) => atualizar(() {
                  r[e.key] = v;
                  if (v && e.key == 'negativo') r['bloquearFalta'] = false;
                  if (v && e.key == 'bloquearFalta') r['negativo'] = false;
                })),
            if (r['estoque'] == true && r['negativo'] != true && r['bloquearFalta'] != true)
              Text(t('stockDefault')),
          ]), actions: [
            TextButton(onPressed: () => Navigator.pop(ctx),child: Text(t('cancel'))),
            FilledButton(onPressed: () => Navigator.pop(ctx,true),child: Text(t('done'))),
          ])));
      if (ok == true) await api.catalogo('regras', metodo: 'PUT', dados: r);
  }catch(_){if(context.mounted)ScaffoldMessenger.of(context).showSnackBar(SnackBar(content:Text(t('retry'))));}
}

class ConfigurarCatalogo extends StatelessWidget {
  const ConfigurarCatalogo({super.key});
  @override Widget build(BuildContext context)=>Card(child:ListTile(
    title:Text(context.t('six.settings')),subtitle:Text(context.t('six.limits')),
    leading:const Icon(Icons.inventory_2_outlined),trailing:const Icon(Icons.chevron_right),
    onTap:()=>regrasDoCatalogo(context)));
}
Future<void> gestaoCatalogo(BuildContext context, ProdutoService api, List<ProdutoModel> itens,
    Future<void> Function() recarregar, Future<void> Function(ProdutoModel) abrirCadastro) async {
  final acesso = context.read<ColaboradorAutorizacoesProvider?>();
  final ver = permiteCatalogo(context, 'CUSTO_VER');
  final filtros = <String>{};
  var termo = '';
  String t(String chave) => context.t('six.$chave');
  final escolha = await showCatalogDialog<(String, ProdutoModel?)>(context: context, builder: (ctx) =>
    StatefulBuilder(builder: (ctx, atualizar) {
      final lista = itens.where((p) =>
        [p.nomeProduto,p.sku,p.codigoDeBarras,...?p.detalhes?.codigos,...?p.detalhes?.referencias,...?p.detalhes?.etiquetas].any((c) => c.toLowerCase().contains(termo)) &&
        (filtros.isEmpty || pendencias(p,ver).any(filtros.contains))).toList();
      return catalogDialog(
        icon: const Icon(Icons.fact_check_outlined), scrollable: false, width: 680,
        title: Text(t('pending')),
        content: SizedBox(width: 620, height: MediaQuery.sizeOf(ctx).height * .62,
          child: ListView.builder(itemCount: lista.length + 1, itemBuilder: (_,i) {
            if (i == 0) return Column(children: [
              if(ver)...[
                Text(t('estimate')),
                if(itens.any((p)=>p.custoReferencia==null))Text(t('incomplete')),
              ],
              TextField(inputFormatters: [const LimiteEntrada(LimiteEntrada.busca)], decoration: const InputDecoration(prefixIcon: Icon(Icons.search)),
                onChanged: (s) => atualizar(() => termo = s.trim().toLowerCase())),
              Wrap(spacing: 6, children: [
                for (final k in ['noPrice', if (ver) ...['noCost','below','reduced']])
                  FilterChip(label: Text(t(k)), selected: filtros.contains(k),
                    onSelected: (v) => atualizar(() { if (v) { filtros.add(k); } else { filtros.remove(k); } })),
                if (lista.isEmpty) Text(t('empty')),
              ]),
            ]);
            final p = lista[i-1];
            final pode = acesso?.podeCadastrarTipo(p.tipoProduto) == true || acesso?.ehAdministrador == true;
            return ListTile(onTap: () => Navigator.pop(ctx,(pode ? 'qualityEdit' : 'quality',p)),
          title: Text(p.nomeProduto), subtitle: Text([p.sku, ...pendencias(p,ver).map(t)]
                .where((s) => s.isNotEmpty).join(' · ')),
              trailing: PopupMenuButton<String>(
                onSelected: (s) => Navigator.pop(ctx,(s,p)),
                itemBuilder: (_) => [
                  for (final k in [
                    if (pode) ...['review', if (ver && p.margemReduzida) 'keep', 'duplicate', 'history'],
              if(acesso?.ehAdministrador==true)'audit',
                    if (permiteCatalogo(ctx,'PRODUTO_EXCLUIR')) 'delete',
                  ]) PopupMenuItem(value: k, child: Text(t(k))),
                ]));
          })),
        actions: [
          if (acesso?.ehAdministrador == true) IconButton(tooltip: t('settings'), icon: const Icon(Icons.settings_outlined),
              onPressed: () => Navigator.pop(ctx,('settings',null))),
          if (permiteCatalogo(ctx,'PRODUTO_RESTAURAR')) TextButton(onPressed: () => Navigator.pop(ctx,('trash',null)),
              child: Text(t('trash'))),
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(t('done'))),
        ],
      );
    }));
  if (!context.mounted || escolha == null) return;
  final acao = escolha.$1;
  final p = escolha.$2;
  try {
    if ((acao == 'quality' || acao == 'qualityEdit') && p != null) {
      final editar = await qualidadeDoItem(context,api,p,acao == 'qualityEdit');
      if (editar == true && context.mounted) await abrirCadastro(p);
      return;
    } else if (acao == 'settings') {
      await regrasDoCatalogo(context);
    } else if (acao == 'duplicate' && p != null) {
      final fotos = p.imagens?.isNotEmpty == true && await confirmarCatalogo(context,t('copyPhotos'));
      if (!context.mounted) return;
      final copia = ProdutoModel.fromJson({...p.toJson(), 'id': null,'codigoDeBarras':'',
        'detalhes': {...?p.detalhes?.toJson(),'codigoInterno':'','codigos':[]}, 'objEntradaSaidaProduto': [],
        'imagens': fotos ? p.imagens!.map((i) => i.toJson()).toList() : [],
        'custoReferencia': ver && permiteCatalogo(context,'CUSTO_EDITAR') ? p.custoReferencia : null,
        'estoqueMinimo': p.limiteMinimo, 'estoqueMaximo': p.limiteMaximo});
      await abrirCadastro(copia);
    } else if (acao == 'review' || acao == 'keep') {
      if (p == null) return;
      final preco = acao == 'review' ? await precoRapido(context,p) : p.precoVenda;
      if (preco == null) return;
      await api.catalogo('atualizacao', metodo: 'PUT', dados: {
        'id': p.id, 'versaoCatalogo': p.versaoCatalogo, 'revisarMargem': true,
        if (acao == 'review') 'precoVenda': preco,
      });
    } else if(acao=='audit'&&p!=null){
      final url='custos/${p.id}';
      final d=await api.catalogo(url,metodo:'POST');
      if(!context.mounted)return;
      final aplicar=await showCatalogDialog<bool>(context:context,builder:(ctx)=>catalogDialog(
        icon: const Icon(Icons.analytics_outlined),
        scrollable:true,title:Text(p.nomeProduto),content:Text([
          '${t("cost")} · ${d["custo"]??"—"}','${t("missing")} · ${d["ausentes"]}',
          '${t("ten")} · ${d["conferirDez"]}','${t("eligible")} · ${d["elegiveis"]}'
        ].join('\n')), actions:[
          TextButton(onPressed:()=>Navigator.pop(ctx),child:Text(t('done'))),
          if(d['elegiveis']>0)FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:Text(t('apply'))),
        ]));
      if(aplicar==true && context.mounted && await confirmarCatalogo(context,t('backfill'))){
        await api.catalogo(url,metodo:'POST',consulta:{'aplicar':'true','versao':d['versao'].toString()});
      }
    } else if (acao == 'delete') {
      if (p == null || !await confirmarCatalogo(context,'${t("delete")} · ${p.nomeProduto}?', excluir: true)) return;
      await api.catalogo('lixeira/${p.id}/excluir', metodo: 'POST');
    } else {
      final lixo = acao == 'trash';
      var filtroHistorico='';
      final lista = await api.catalogo(lixo ? 'lixeira' : 'historico/${p!.id}') as List;
      if (!context.mounted) return;
      final op = await showCatalogDialog<String>(context: context, builder: (ctx) => StatefulBuilder(builder:(ctx,atualizar)=>catalogDialog(
        icon: const Icon(Icons.history), width: 640,
        title: Text(t(acao)), scrollable: true, content: SizedBox(width: 530,child: Column(children: [
          if (lista.isEmpty) Text(t('empty')),
          if(!lixo) TextField(inputFormatters: [const LimiteEntrada(LimiteEntrada.busca)], decoration:const InputDecoration(prefixIcon:Icon(Icons.search)),
            onChanged:(v)=>atualizar(()=>filtroHistorico=v.trim().toLowerCase())),
          for (final x in lista.reversed.where((e)=>e.toString().toLowerCase().contains(filtroHistorico)))
            if (lixo) ListTile(title: Text(x['nomeProduto']), subtitle: Text(x['excluidoEm'] ?? ''),
              trailing: Wrap(children: [
                IconButton(icon: const Icon(Icons.restore),tooltip:t('restore'),
                    onPressed: () => Navigator.pop(ctx,'${x["_id"]}/restaurar')),
                if (acesso?.ehAdministrador == true) IconButton(icon: const Icon(Icons.delete_forever), tooltip:t('delete'),
                    onPressed: () => Navigator.pop(ctx,'${x["_id"]}/permanente')),
              ]))
            else ListTile(title: Text('${x["campo"]} · ${x["antes"]} → ${x["depois"]}'),
              subtitle: Text('${x["data"]} · ${x["usuario"]} · ${x["origem"]}')),
        ])), actions:[TextButton(onPressed: () => Navigator.pop(ctx),child: Text(t('done')))])));
      if (!context.mounted || op == null) return;
      if (op.endsWith('permanente') && !await confirmarCatalogo(context,t('forever'), excluir: true)) return;
      await api.catalogo('lixeira/$op',metodo:'POST');
    }
    if (context.mounted) await recarregar();
  } on Exception {
    if (context.mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(t('retry'))));
  }
}


String _melhoriaItem(BuildContext context, CriterioQualidadeCadastroProduto criterio) {
    return switch (criterio) {
      CriterioQualidadeCadastroProduto.nome => context.t(
        'produto.quality.actionName',
      ),
      CriterioQualidadeCadastroProduto.preco => context.t(
        'produto.quality.actionPrice',
      ),
      CriterioQualidadeCadastroProduto.categoria => context.t(
        'produto.quality.actionCategory',
      ),
      CriterioQualidadeCadastroProduto.identificador => context.t(
        'produto.quality.actionIdentifier',
      ),
      CriterioQualidadeCadastroProduto.organizacao => context.t(
        'produto.quality.actionOrganization',
      ),
      CriterioQualidadeCadastroProduto.estoque => context.t(
        'produto.quality.actionStock',
      ),
      CriterioQualidadeCadastroProduto.imagem => context.t(
        'produto.quality.actionImage',
      ),
      CriterioQualidadeCadastroProduto.detalhes => context.t(
        'produto.quality.actionDetails',
      ),
      CriterioQualidadeCadastroProduto.regrasOperacionais => context.t(
        'produto.quality.actionRules',
      ),
      CriterioQualidadeCadastroProduto.dadosFiscais => context.t(
        'produto.quality.actionFiscal',
      ),
    };
  }

Future<bool?> qualidadeDoItem(BuildContext context, ProdutoService api, ProdutoModel p, bool editar) async {
  final regras = await api.catalogo('regras');
  if (!context.mounted) return null;
  final d = p.detalhes;
  final f = p.dadosFiscais;
  final r = p.regrasOperacionais;
  bool tem(String? s) => s?.trim().isNotEmpty == true;
  final qualidade = ProdutoCadastroFormUtils.calcularQualidadeCadastro(
    tipoCadastro: p.tipoCadastro,
    entrada: EntradaQualidadeCadastroProduto(
      nomeInformado: tem(p.nomeProduto),
      precoInformado: !p.precoPendente && p.precoVenda > 0,
      categoriaInformada: tem(p.objCategoria?.idCategoria),
      identificadorInformado: tem(p.sku) || tem(p.codigoDeBarras),
      organizacaoInformada: tem(p.objAgrupamento?.grupoDoProduto),
      estoqueConfigurado: p.tipoProduto == ProdutoCadastroFormUtils.tipoServico ||
          regras['limites'] != true || r?.controlaEstoque != true ||
          p.limiteMinimo != null || p.limiteMaximo != null,
      possuiImagem: p.imagens?.isNotEmpty == true,
      detalhesInformados: [d?.marca,d?.descricao,d?.fabricante].any(tem),
      regrasOperacionaisConfiguradas: tem(r?.unidadeMedida) && tem(r?.categoriaUnidadeMedida),
      dadosFiscaisInformados: [f?.ncm,f?.cest,f?.cfop,f?.origemMercadoria,
          f?.cstIcms,f?.csosn,f?.cstPis,f?.cstCofins].any(tem),
    ),
  );
  return showCatalogDialog<bool>(context: context,builder: (ctx) => catalogDialog(
        icon: const Icon(Icons.checklist_outlined),
    scrollable: true, title: Text(p.nomeProduto),
    content: Column(mainAxisSize: MainAxisSize.min, children: [
      Text('${ctx.t("produto.quality.title")} · ${qualidade.percentual}%'),
      const SizedBox(height: 10),
      LinearProgressIndicator(value: qualidade.percentual / 100, minHeight: 7, borderRadius: BorderRadius.circular(6)),
      const SizedBox(height: 12),
      for (final sugestao in qualidade.melhorias)
        ListTile(title: Text(_melhoriaItem(ctx,sugestao.criterio)),
          trailing: editar ? const Icon(Icons.edit_outlined) : null,
          onTap: editar ? () => Navigator.pop(ctx,true) : null),
    ]),
    actions: [
      TextButton(onPressed: () => Navigator.pop(ctx,false), child: Text(ctx.t('six.done'))),
      if (editar) FilledButton(onPressed: () => Navigator.pop(ctx,true),child: Text(ctx.t('six.edit'))),
    ],
  ));
}
