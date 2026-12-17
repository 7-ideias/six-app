import 'package:sixpos/core/services/notificacao_service.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:sixpos/sub_painel_cadastro_produto_web.dart' show showSubPainelCadastroProduto;
import 'package:sixpos/presentation/screens/produto_cadastrar_mobile_screen.dart' show CadastroProdutoMobileScreen;
import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:sixpos/core/services/produto_service.dart';
import 'package:sixpos/core/utils/catalogo_comercial.dart';
import 'package:sixpos/core/utils/produto_cadastro_form_utils.dart';
import 'package:sixpos/data/models/produto_model.dart';
import 'package:sixpos/providers/locale_settings_provider.dart';
import 'package:sixpos/providers/colaborador_autorizacoes_provider.dart';
import 'package:sixpos/l10n/six_i18n.dart';
import 'gestao_catalogo_six.dart';

typedef PedidoPreco = Map<String,dynamic>;

String _idVenda() {
  final gerador = Random.secure();
  return List.generate(16, (_) => gerador.nextInt(256).toRadixString(16).padLeft(2,'0')).join();
}

void _aviso(BuildContext c, String chave) {
  if (!c.mounted) return;
  ScaffoldMessenger.maybeOf(c)?.showSnackBar(SnackBar(content: Text(c.t('six.$chave'))));
}

Future<List<PedidoPreco>> _pedidos() async {
  final dados = await ProdutoService().catalogo('autorizacoes') as List;
  return dados.map((d) => Map<String,dynamic>.from(d as Map)).toList();
}

Future<(String,int,double?)?> _detalhes(BuildContext c, {bool recusa=false, int qt=1}) async {
  final locale = c.read<LocaleSettingsProvider>();
  final formato = ProdutoCadastroNumberFormat(decimalSeparator: locale.decimalSeparator,
      thousandSeparator: locale.thousandSeparator);
  final motivo = TextEditingController();
  final quantidade = TextEditingController(text: qt.toString());
  final valor = TextEditingController();
  return showDialog<(String,int,double?)>(context:c, builder:(ctx) => AlertDialog(
    scrollable:true, title:Text(ctx.t(recusa?'six.reject':'six.request')),
    content:Column(mainAxisSize:MainAxisSize.min,children:[
      if (!recusa) ...[
        TextField(controller:quantidade, keyboardType:TextInputType.number,
          decoration:InputDecoration(labelText:ctx.t('six.quantity'))),
        TextField(controller:valor, inputFormatters:[EntradaMonetaria(formato)],
          keyboardType:const TextInputType.numberWithOptions(decimal:true),
          decoration:InputDecoration(labelText:ctx.t('six.hintPrice'))),
      ],
      TextField(controller:motivo,maxLength:500,decoration:InputDecoration(labelText:ctx.t('six.reason'))),
    ]),actions:[
      TextButton(onPressed:()=>Navigator.pop(ctx),child:Text(ctx.t('six.cancel'))),
      FilledButton(onPressed:(){
        final n=int.tryParse(quantidade.text)??0;
        if(n>=qt) Navigator.pop(ctx,(motivo.text,n,ProdutoCadastroFormUtils.tryParseDecimal(valor.text,numberFormat:formato)));
      },child:Text(ctx.t(recusa?'six.reject':'six.request'))),
    ]));
}

class VendaAutorizada {
  String id = _idVenda();
  final Map<String,PedidoPreco> especiais = {};
  final Map<String,ProdutoModel> produtos = {};
  bool _ocupado=false;

  String? aberta;
  bool corresponde(PedidoPreco d)=>d['meu']==true && d['arquivado']!=true &&
      (aberta!=null ? d['aberta']==aberta : d['venda']==id && d['aberta']==null);

  void retomar(String operacao){
    aberta=operacao.isEmpty?null:operacao;
  }

  void encerrar({bool manter=false}){
    final anterior=id;
    id=_idVenda();
    especiais.clear();
    if(!manter && aberta==null && produtos.isNotEmpty) unawaited(_expirar(anterior));
    aberta=null;
    produtos.clear();
  }

  Future<void> _expirar(String venda) async {
    try { await ProdutoService().catalogo('autorizacoes/vendas/$venda',metodo:'DELETE'); }
    catch(e){ debugPrint('Erro ao encerrar solicitações: $e'); }
  }

  bool cabe(BuildContext c,String produto,int qt){
    final teto=especiais[produto]?['quantidade'] as int?;
    if(teto==null || qt<=teto) return true;
    _aviso(c,'over');
    return false;
  }

  String etiqueta(BuildContext c,String produto){
    final d=especiais[produto];
    if(d==null) return '';
    final hora=DateTime.tryParse(d['decidido']??'')?.toLocal();
    return [c.t('six.approved'),d['decisor'],if(hora!=null) TimeOfDay.fromDateTime(hora).format(c)].join(' · ');
  }

  Future<ProdutoModel?> preparar(BuildContext c,ProdutoModel p,int qt) async {
    if(_ocupado) return null;
    _ocupado=true;
    final venda=id;
    try {
      final k=p.id??p.codigoDeBarras;
      var d=especiais[k];
      if(d!=null && qt>(d['quantidade'] as int)){
        if(!await confirmarCatalogo(c,c.t('six.over')) || !c.mounted) return null;
        d=null;
      }
      if(d==null && (p.precoPendente || p.precoVenda<=0 || especiais.containsKey(k))){
        final acesso=c.read<ColaboradorAutorizacoesProvider?>();
        final opcoes=[
          if(permiteCatalogo(c,'VENDA_GRATIS')) 'free',
          if(permiteCatalogo(c,'VENDA_PRECO')) 'saleOnly',
          if(acesso?.podeCadastrarTipo(p.tipoProduto)==true) 'permanent',
          'request',
        ];
        final acao=await showDialog<String>(context:c,builder:(ctx)=>SimpleDialog(
          title:Text('${p.nomeProduto} · ${ctx.t("six.noPrice")}'),
          children:[for(final opcao in opcoes) SimpleDialogOption(
            onPressed:()=>Navigator.pop(ctx,opcao),child:Text(ctx.t('six.$opcao'))),
            SimpleDialogOption(onPressed:()=>Navigator.pop(ctx),child:Text(ctx.t('six.cancel')))]));
        if(acao==null || !c.mounted) return null;
        String motivo='';
        double? valor;
        int quantidade=qt;
        if(acao=='request'){
          final dados=await _detalhes(c,qt:qt);
          if(dados==null) return null;
          (motivo,quantidade,valor)=dados;
        } else {
          valor=acao=='free'?0.0:await precoRapido(c,p);
          if(valor==null) return null;
          if(!c.mounted || (p.custoReferencia!=null && valor<p.custoReferencia! &&
            !await confirmarCatalogo(c,c.t('six.confirmBelow')))) return null;
        }
        if(!c.mounted || venda!=id) return null;
        d=Map<String,dynamic>.from(await ProdutoService().catalogo('autorizacoes',metodo:'POST',dados:{
          'produto':k,'venda':venda,'aberta':aberta,'acao':acao,'quantidade':quantidade,'valor':valor,'motivo':motivo
        }) as Map);
        if(!c.mounted || venda!=id) return null;
        produtos[k]=p;
        if(d['estado']!='approved'){ _aviso(c,'wait');return null; }
        especiais[k]=d;
        if(d['alerta']==true && p.custoReferencia==null && !await confirmarCatalogo(c,c.t('six.confirmBelow')))return null;
        return p.copyWith(precoVenda:double.parse(d['valor'].toString()));
      }
      final item=d==null?p:p.copyWith(precoVenda:double.parse(d['valor'].toString()));
      if((item.abaixoDoCusto || d?['alerta']==true) && !await confirmarCatalogo(c,c.t('six.confirmBelow'))) return null;
      return venda==id?item:null;
    } catch(e){
      if(c.mounted) _aviso(c,e.toString().contains('422')?'changedRequest':'retry');
      return null;
    } finally { _ocupado=false; }
  }
}

Future<void> abrirAutorizacoes(BuildContext c,{String? pedido,VendaAutorizada? venda,
    Future<void> Function(ProdutoModel)? incluir}) async {
  final d=await showDialog<PedidoPreco>(context:c,builder:(_)=>_Central(pedido:pedido,venda:venda));
  if(d==null || !c.mounted || venda==null || incluir==null || !venda.corresponde(d)) return;
  var produto=venda.produtos[d['produto']];
  if(produto==null){
    try {
      produto=ProdutoModel.fromJson(Map<String,dynamic>.from(await ProdutoService().catalogo('detalhado/${d["produto"]}')));
    }catch(_){if(c.mounted)_aviso(c,'retry');return;}
  }
  if(!c.mounted || !venda.corresponde(d))return;
  if(!await confirmarCatalogo(c,c.t('six.include')) || !venda.corresponde(d) || !c.mounted) return;
  venda.especiais[d['produto'] as String]=d;
  await incluir(produto);
}

class BotaoAutorizacoes extends StatefulWidget {
  const BotaoAutorizacoes({super.key,this.venda,this.incluir,this.card=false,this.imagem});
  final VendaAutorizada? venda;
  final Future<void> Function(ProdutoModel)? incluir;
  final bool card;
  final String? imagem;
  @override State<BotaoAutorizacoes> createState()=>_BotaoState();
}

class _BotaoState extends State<BotaoAutorizacoes> {
  Timer? timer;
  final avisados=<String>{};
  int total=0;
  bool carregando=false;
  @override void initState(){
    super.initState();
    NotificacaoService().addListener(atualizar);
    atualizar();
    timer=Timer.periodic(const Duration(seconds:20),(_)=>atualizar());
  }
  @override void dispose(){NotificacaoService().removeListener(atualizar);timer?.cancel();super.dispose();}
  Future<void> atualizar() async {
    if(carregando) return;
    carregando=true;
    try {
      final pedidos=await _pedidos();
      if(!mounted) return;
      final n=pedidos.where((p)=>p['estado']=='wait'||(p['estado']=='approved' && p['arquivado']!=true &&
        widget.venda?.corresponde(p)==true && widget.venda?.especiais[p['produto']]==null)).length;
      if(total!=n) setState(()=>total=n);
      final venda=widget.venda;
      if(venda!=null && ModalRoute.of(context)?.isCurrent==true) {
        for(final d in pedidos.where(venda.corresponde)){
          if(d['estado']=='used'&&venda.aberta!=null) venda.especiais[d['produto']]=d;
          if(d['estado']!='approved'||venda.especiais.containsKey(d['produto'])||!avisados.add(d['pedido'])) continue;
          ScaffoldMessenger.maybeOf(context)?.showSnackBar(SnackBar(
            content:Text('${context.t("six.approved")} · ${d["nome"]}'),
            action:SnackBarAction(label:context.t('six.view'),onPressed:(){
              if(mounted && venda.corresponde(d))abrirAutorizacoes(context,pedido:d['pedido'],venda:venda,incluir:widget.incluir);
            })));
        }
      }
    } catch(e){debugPrint('Autorizações: $e');}
    finally {carregando=false;}
  }
  Future<void> abrir() async {
    await abrirAutorizacoes(context,venda:widget.venda,incluir:widget.incluir);
    if(mounted) await atualizar();
  }
  @override Widget build(BuildContext context){
    final icone=Badge.count(count:total,isLabelVisible:total>0,child:const Icon(Icons.fact_check_outlined));
    if(widget.card) return Card(child:ListTile(leading:widget.imagem==null?icone:Badge.count(count:total,isLabelVisible:total>0,
      child:Image.network(widget.imagem!,width:48,height:48,fit:BoxFit.contain,errorBuilder:(_,__,___)=>const Icon(Icons.fact_check_outlined))),title:Text(context.t('six.requests')),
      trailing:const Icon(Icons.chevron_right),onTap:abrir));
    return IconButton(onPressed:abrir,tooltip:context.t('six.requests'),icon:icone);
  }
}

class _Central extends StatefulWidget {
  const _Central({this.pedido,this.venda});
  final String? pedido;
  final VendaAutorizada? venda;
  @override State<_Central> createState()=>_CentralState();
}

class _CentralState extends State<_Central> {
  List<PedidoPreco> dados=[];
  String filtro='pendingApproval', empresa='',termo='';
  String? foco;
  bool ocupado=false,erro=false;
  Timer? timer;
  @override void initState(){
    super.initState();
    NotificacaoService().addListener(atualizar);
    foco=widget.pedido;
    atualizar();
    timer=Timer.periodic(const Duration(seconds:12),(_)=>atualizar());
  }
  @override void dispose(){NotificacaoService().removeListener(atualizar);timer?.cancel();super.dispose();}
  Future<void> atualizar() async {
    if(ocupado)return;
    setState(()=>ocupado=true);
    try{
      final lista=await _pedidos();
      lista.sort((a,b)=>['empresa','nome','produto','criado'].map((k)=>a[k].toString().compareTo(b[k].toString()))
        .firstWhere((n)=>n!=0,orElse:()=>0));
      if(mounted) setState((){dados=lista;erro=false;});
    } catch(_){if(mounted)setState(()=>erro=true);}
    finally{if(mounted)setState(()=>ocupado=false);}
  }

  Future<void> cadastro(PedidoPreco d) async {
    try {
      final p=ProdutoModel.fromJson(Map<String,dynamic>.from(await ProdutoService().catalogo('detalhado/${d["produto"]}')));
      if(!mounted)return;
      if(kIsWeb){
        await showSubPainelCadastroProduto(context,context.t('six.viewFull'),modoEdicao:true,produtoParaEdicao:p,tipoInicial:p.tipoProduto);
      }else{
        await Navigator.of(context).push<bool>(MaterialPageRoute(builder:(_)=>CadastroProdutoMobileScreen(produtoParaEdicao:p,tipoInicial:p.tipoProduto)));
      }
      if(mounted)await atualizar();
    }catch(_){if(mounted)_aviso(context,'retry');}
  }
  Future<void> decidir(PedidoPreco d,String acao) async {
    if(ocupado)return;
    setState(()=>ocupado=true);
    try {
      String motivo='';
      double? valor;
      bool demais=false;
      if(acao=='reject'){
        final resposta=await _detalhes(context,recusa:true);
        if(resposta==null)return;
        motivo=resposta.$1;
      }else if(acao=='permanent'||acao=='saleOnly'){
        final p=ProdutoModel.fromJson({'id':d['produto'],'nomeProduto':d['nome'],
          'precoVenda':double.tryParse('${d["sugestao"]}'),'codigoDeBarras':d['gtin'],
          'detalhes':{'codigoInterno':d['sku']},'custoReferencia':d['custo']});
        valor=await precoRapido(context,p);
        if(!mounted||valor==null)return;
        if(acao=='permanent' && dados.any((x)=>x['empresa']==d['empresa']&&x['produto']==d['produto']&&
            x['estado']=='wait'&&x['meu']==false&&x['pedido']!=d['pedido'])){
          demais=await confirmarCatalogo(context,context.t('six.also'));
        }
      }else{
        if(!await confirmarCatalogo(context,context.t('six.$acao')))return;
        if(acao=='free')valor=0;
      }
      await ProdutoService().catalogo('autorizacoes/${d["pedido"]}',empresa:d['empresa'],metodo:'PUT',
        dados:{'acao':acao,'valor':valor,'motivo':motivo,'demais':demais});
      if(mounted)setState((){foco=null;filtro='history';});
    } catch(_){if(mounted)_aviso(context,'retry');}
    finally {if(mounted){setState(()=>ocupado=false);await atualizar();}}
  }
  @override Widget build(BuildContext context){
    String t(String k)=>context.t('six.$k');
    final nomes={for(final d in dados)d['empresa'].toString():(d['loja']??d['empresa']).toString()};
    final lojas=nomes.keys.toSet();
    final lista=dados.where((d){
      if(foco!=null)return d['pedido']==foco;
      if(empresa.isNotEmpty&&d['empresa']!=empresa)return false;
      if(!d['nome'].toString().toLowerCase().contains(termo))return false;
      if(filtro=='mine')return d['meu']==true;
      return (filtro=='pendingApproval')==(d['estado']=='wait');
    }).toList();
    return AlertDialog(insetPadding:const EdgeInsets.all(14),
      title:Row(children:[Expanded(child:Text(t('requests'))),
        IconButton(onPressed:ocupado?null:atualizar,icon:const Icon(Icons.refresh)),
        IconButton(onPressed:()=>Navigator.pop(context),icon:const Icon(Icons.close))]),
      content:SizedBox(width:650,height:MediaQuery.sizeOf(context).height*.68,
        child:ListView(children:[
          if(ocupado)const LinearProgressIndicator(),
          if(erro)Text(t('retry')),
          Wrap(spacing:6,children:[for(final k in ['pendingApproval','mine','history']) ChoiceChip(
            label:Text(k=='pendingApproval'?'${t(k)} (${dados.where((d)=>d["estado"]=="wait").length})':t(k)),
            selected:foco==null&&filtro==k,onSelected:(_)=>setState((){foco=null;filtro=k;}))]),
          if(lojas.length>1) DropdownButton<String>(isExpanded:true,value:lojas.contains(empresa)?empresa:'',
            items:[for(final e in ['',...lojas])DropdownMenuItem(value:e,child:Text(e.isEmpty?t('all'):nomes[e]??e))],
            onChanged:(e)=>setState((){foco=null;empresa=e??'';})),
          TextField(decoration:const InputDecoration(prefixIcon:Icon(Icons.search)),
            onChanged:(s)=>setState((){foco=null;termo=s.toLowerCase().trim();})),
          if(lista.isEmpty&&!ocupado)Text(t('empty')),
          for(final d in lista) Card(child:Padding(padding:const EdgeInsets.all(12),child:Column(
            crossAxisAlignment:CrossAxisAlignment.start,children:[
              if(d['foto'] is String && Uri.tryParse(d['foto'])?.scheme=='https')
                Image.network(d['foto'],width:80,height:80,fit:BoxFit.contain,errorBuilder:(_,__,___)=>const SizedBox.shrink()),
              Text('${d["nome"]} × ${d["quantidade"]}',style:Theme.of(context).textTheme.titleMedium),
              Text('${t("company")} · ${d['loja']??d['empresa']}'),
              Text([d['autor'],t(d['estado']),d['motivo'],d['resposta'],d['decisor'],
                if(d['estado']=='wait') '${DateTime.now().difference(DateTime.parse(d["criado"])).inMinutes} min',
                if(d['decidido']!=null) DateTime.parse(d['decidido']).toLocal().toString(),
              ].where((x)=>x!=null&&x!='').join(' · ')),
              if((d['sugestao']??'')!='')Text('${t("hintPrice")} · ${d["sugestao"]}'),
              if((d['valor']??'')!='')Text('${t("price")} · ${d["valor"]}'),
              if(d['editar']==true)TextButton(onPressed:()=>cadastro(d),child:Text(t('viewFull'))),
              if(d['estado']=='wait') Wrap(children:[for(final a in d['acoes'] as List)
                TextButton(onPressed:ocupado?null:()=>decidir(d,a),child:Text(t(a)))]),
              if(d['estado']=='approved'&&widget.venda?.corresponde(d)==true && widget.venda?.especiais[d['produto']]==null)
                FilledButton(onPressed:()=>Navigator.pop(context,d),child:Text(t('include'))),
            ]))),
        ])));
  }
}
