import 'package:sixpos/presentation/components/catalog_dialog.dart';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:sixpos/core/services/produto_service.dart';
import 'package:sixpos/data/models/produto_model.dart';
import 'package:sixpos/l10n/six_i18n.dart';
import 'package:sixpos/presentation/components/web/six_web_animated_dialog.dart';

Future<(ProdutoModel,bool)?> compararCatalogo(BuildContext c, ProdutoService api,
    ProdutoModel original,ProdutoModel local,bool web) async {
  final remoto=ProdutoModel.fromJson(Map<String,dynamic>.from(await api.catalogo('detalhado/${original.id}')));
  if(!c.mounted)return null;
  Map<String,dynamic> campos(ProdutoModel p)=>{...p.toJson(),
    'estoqueMinimo':p.limiteMinimo,'estoqueMaximo':p.limiteMaximo};
  final a=campos(original),b=campos(local),r=campos(remoto);
  final chaves=b.keys.where((k)=>!['versaoCatalogo','limitesInformados','conflitoRevisado','id','objEntradaSaidaProduto'].contains(k)
      && jsonEncode(b[k])!=jsonEncode(r[k])).toList();
  final meus=chaves.where((k)=>jsonEncode(b[k])!=jsonEncode(a[k])).toSet();
  String t(String k)=>c.t('six.$k');
  String valor(dynamic v)=>v is List ? '${v.length}' : v?.toString()??'—';
  Widget dialogo(BuildContext ctx)=>StatefulBuilder(builder:(ctx,atualizar)=>catalogDialog(
        icon: const Icon(Icons.compare_arrows), width: 660,
    scrollable:true,title:Text(t('conflict')),content:SizedBox(width:560,child:Column(mainAxisSize:MainAxisSize.min,children:[
      Text(t('reviewEach')),
      for(final k in chaves) CheckboxListTile(value:meus.contains(k),
        title:Text(k),subtitle:Text('${t("savedNow")} · ${valor(r[k])}\n${t("myChanges")} · ${valor(b[k])}'),
        onChanged:(v)=>atualizar((){if(v==true){meus.add(k);}else{meus.remove(k);}})),
    ])),actions:[
      TextButton(onPressed:()=>Navigator.pop(ctx),child:Text(t('cancel'))),
      TextButton(onPressed:()=>Navigator.pop(ctx,false),child:Text(t('reload'))),
      FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:Text(t('continueEdit'))),
    ]));
  final manter=web?await showSixWebAnimatedDialog<bool>(context:c,builder:dialogo):
      await showDialog<bool>(context:c,builder:dialogo);
  if(manter==null)return null;
  if(!manter)return (remoto,false);
  return (ProdutoModel.fromJson({...r,for(final k in meus)k:b[k]}),true);
}
