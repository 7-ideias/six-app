import 'package:sixpos/data/models/operacao_models.dart';
import 'package:sixpos/core/utils/limite_entrada.dart';
import 'package:sixpos/presentation/components/catalog_dialog.dart';
import 'catalog_price_choice.dart';
import 'package:sixpos/presentation/screens/notificacoes_mobile_screen.dart';
import 'web/six_web_message_center.dart';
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
import '../../core/services/auth_service.dart';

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
  final auth = AuthService();
  if ((await auth.getEmpresaId() ?? '').isEmpty ||
      (await auth.getAccessToken() ?? '').isEmpty) {
    return const [];
  }
  final api = ProdutoService();
  try {
    final dados = await api.catalogo('autorizacoes').timeout(const Duration(seconds: 15)) as List;
    return dados.map((d) => Map<String,dynamic>.from(d as Map)).toList();
  } finally {
    api.client.close();
  }
}

Future<(String,int,double?)?> _detalhes(BuildContext c, {required String nome, bool recusa=false, int qt=1}) async {
  final locale = c.read<LocaleSettingsProvider>();
  final formato = ProdutoCadastroNumberFormat(decimalSeparator: locale.decimalSeparator,
      thousandSeparator: locale.thousandSeparator);
  final motivo = TextEditingController();
  final quantidade = TextEditingController(text: qt.toString());
  final valor = TextEditingController();
  return showCatalogDialog<(String,int,double?)>(context:c, builder:(ctx) => catalogDialog(
    destructive: recusa,
    icon: Icon(recusa ? Icons.block : Icons.fact_check_outlined),
    scrollable:true, title:Text(ctx.t(recusa?'six.reject':'six.request')),
    content:Column(mainAxisSize:MainAxisSize.min,children:[
      if (nome.isNotEmpty) ...[
        Align(alignment: AlignmentDirectional.centerStart, child: Text(nome, style: Theme.of(ctx).textTheme.titleMedium)),
        const SizedBox(height: 18),
      ],
      if (!recusa) ...[
        TextField(inputFormatters: [const LimiteEntrada(LimiteEntrada.quantidade)], controller:quantidade, keyboardType:TextInputType.number,
          decoration:InputDecoration(labelText:ctx.t('six.quantity'))),
        const SizedBox(height: 16),
        TextField(controller:valor, inputFormatters:[EntradaMonetaria(formato)],
          keyboardType:const TextInputType.numberWithOptions(decimal:true),
          decoration:InputDecoration(labelText:ctx.t('six.hintPrice'))),
      ],
      if (!recusa) const SizedBox(height: 16),
      TextField(controller:motivo,minLines:2,maxLines:4,maxLength:500,decoration:InputDecoration(labelText:ctx.t('six.reason'))),
    ]),actions:[
      TextButton(onPressed:()=>Navigator.pop(ctx),child:Text(ctx.t('six.cancel'))),
      FilledButton(style: recusa ? FilledButton.styleFrom(
        backgroundColor: Theme.of(ctx).colorScheme.error,
        foregroundColor: Theme.of(ctx).colorScheme.onError,
      ) : null, onPressed:(){
        final n=int.tryParse(quantidade.text)??0;
        if(n>=qt) Navigator.pop(ctx,(motivo.text,n,ProdutoCadastroFormUtils.tryParseDecimal(valor.text,numberFormat:formato)));
      },child:Text(ctx.t(recusa?'six.reject':'six.request'))),
    ]));
}

bool precoAutorizadoValido(ProdutoModel produto, PedidoPreco pedido) {
  final valor = double.tryParse(pedido['valor'].toString());
  return valor != null && valor.isFinite &&
      (valor > 0 || (produto.tipoProduto == 'SERVICO' && valor == 0));
}

class VendaAutorizada {
  String id = _idVenda();
  final Map<String,PedidoPreco> especiais = {};
  final Map<String,ProdutoModel> produtos = {};
  // Vincula o incremento lido ao pedido, sem confundir quantidade e teto aprovado.
  final Map<String, int> _lotesPendentes = {};

  Map<String, dynamic> snapshotBloqueio() => {
    'id': id, 'aberta': aberta, 'especiais': especiais, 'lotes': _lotesPendentes,
  };

  void restaurarBloqueio(Map<String, dynamic> dados) {
    id = dados['id'] as String;
    aberta = dados['aberta'] as String?;
    especiais
      ..clear()
      ..addAll(Map<String, PedidoPreco>.from(dados['especiais'] as Map));
    _lotesPendentes
      ..clear()
      ..addAll(Map<String, int>.from(dados['lotes'] as Map));
  }

  int loteAprovado(ProdutoModel produto) {
    final pedido = especiais[produto.id ?? produto.codigoDeBarras]?['pedido'];
    return _lotesPendentes[pedido?.toString()] ?? 1;
  }

  bool _ocupado=false;

  String? aberta;
  bool corresponde(PedidoPreco d)=>d['estoque']!=true && d['meu']==true && d['arquivado']!=true &&
      (aberta!=null ? d['aberta']==aberta : d['venda']==id && d['aberta']==null);

  void retomar(String operacao){
    aberta=operacao.isEmpty?null:operacao;
  }

  void encerrar({bool manter=false}){
    final anterior=id;
    id=_idVenda();
    especiais.clear();
    _lotesPendentes.clear();
    if(!manter && aberta==null) unawaited(_expirar(anterior));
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
    final hora=DateTime.tryParse(d['decidido']??'');
    return [c.t('six.approved'),d['decisor'],if(hora!=null) c.read<LocaleSettingsProvider>().formatTime(hora)].join(' · ');
  }

  Future<ProdutoModel?> preparar(BuildContext c, ProdutoModel p, int qt, {int lote = 1}) async {
    if(_ocupado) return null;
    _ocupado=true;
    final venda=id;
    try {
      final k=p.id??p.codigoDeBarras;
      var d=especiais[k];
      if (d != null && !precoAutorizadoValido(p, d)) {
        especiais.remove(k);
        d = null;
      }
      if(d!=null && qt>(d['quantidade'] as int)){
        if(!await confirmarCatalogo(c,c.t('six.over')) || !c.mounted) return null;
        d=null;
      }
      if(d==null && (p.precoPendente || p.precoVenda<=0 || especiais.containsKey(k))){
        final acesso=c.read<ColaboradorAutorizacoesProvider?>();
        final opcoes=[
          if(p.tipoProduto == 'SERVICO' && permiteCatalogo(c,'VENDA_GRATIS')) 'free',
          if(permiteCatalogo(c,'VENDA_PRECO')) 'saleOnly',
          if(acesso?.podeCadastrarTipo(p.tipoProduto)==true) 'permanent',
          'request',
        ];
        final acao = await escolherPreco(
          c,
          nome: p.nomeProduto,
          codigo: p.sku.isNotEmpty ? p.sku : p.codigoDeBarras,
          quantidade: qt,
          opcoes: opcoes,
        );
        if(acao==null || !c.mounted) return null;
        String motivo='';
        double? valor;
        int quantidade=qt;
        if(acao=='request'){
          final dados=await _detalhes(c,nome:p.nomeProduto,qt:qt);
          if(dados==null) return null;
          (motivo,quantidade,valor)=dados;
        } else {
          valor=acao=='free'?0.0:await precoRapido(c,p,acao:acao);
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
        if (d['estado'] != 'approved') {
          if (lote > 1 && d['pedido'] != null && d['quantidade'] == quantidade) {
            final pedido = d['pedido'].toString();
            _lotesPendentes.putIfAbsent(pedido, () => lote);
          }
          _aviso(c, 'wait');
          return null;
        }
        if (!precoAutorizadoValido(p, d)) {
          _aviso(c, 'invalid');
          return null;
        }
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

Future<void> abrirAutorizacoes(BuildContext c, {String? pedido, VendaAutorizada? venda,
    bool mensagens = false, Future<void> Function(ProdutoModel)? incluir}) async {
  final d = kIsWeb
      ? await abrirCentralWeb(c, pedido: pedido, venda: venda, mensagens: mensagens)
      : await Navigator.of(c).push<PedidoPreco>(MaterialPageRoute<PedidoPreco>(
          builder: (_) => NotificacoesMobileScreen(
            pedido: pedido, venda: venda, abrirMensagens: mensagens,
          ),
        ));
  if(d==null || !c.mounted || venda==null || incluir==null || !venda.corresponde(d)) return;
  var produto=venda.produtos[d['produto']];
  if(produto==null){
    try {
      produto=ProdutoModel.fromJson(Map<String,dynamic>.from(await ProdutoService().catalogo('detalhado/${d["produto"]}')));
    }catch(_){if(c.mounted)_aviso(c,'retry');return;}
  }
  if(!c.mounted || !venda.corresponde(d))return;
  if (!precoAutorizadoValido(produto, d)) {
    _aviso(c, 'invalid');
    return;
  }
  if(!await confirmarCatalogo(c,c.t('six.include')) || !venda.corresponde(d) || !c.mounted) return;
  venda.especiais[d['produto'] as String]=d;
  await incluir(produto);
}

class BotaoAutorizacoes extends StatefulWidget {
  const BotaoAutorizacoes({super.key, this.venda, this.incluir, this.card = false, this.child});
  final VendaAutorizada? venda;
  final Future<void> Function(ProdutoModel)? incluir;
  final bool card;
  final Widget? child;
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
    NotificacaoService().versaoAutorizacoes.addListener(atualizar);
    atualizar();
    timer=Timer.periodic(const Duration(seconds:20),(_)=>atualizar());
  }
  @override void dispose(){NotificacaoService().versaoAutorizacoes.removeListener(atualizar);
    NotificacaoService().removeListener(atualizar);timer?.cancel();super.dispose();}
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
    if (widget.child != null) {
      return Stack(fit: StackFit.expand, children: [
        widget.child!,
        if (total > 0)
          PositionedDirectional(
            end: 12, top: 12,
            child: IgnorePointer(child: Badge.count(count: total)),
          ),
      ]);
    }
    final icone = Badge.count(count: total, isLabelVisible: total > 0,
        child: const Icon(Icons.fact_check_outlined));
    if (widget.card) return Card(child: ListTile(
      leading: icone, title: Text(context.t('six.requests')),
      trailing: const Icon(Icons.chevron_right), onTap: abrir,
    ));
    return IconButton(onPressed:abrir,tooltip:context.t('six.requests'),icon:icone);
  }
}

String tituloCentral(BuildContext context, SixNotificationEvent aviso) =>
    aviso.payload['tipoDeEvento'] == 'NOVA_VENDA'
        ? context.t('saleNotice.title', fallback: aviso.title)
        : aviso.title;

String mensagemCentral(BuildContext context, SixNotificationEvent aviso) {
  final p = aviso.payload;
  final total = p['valorTotal'];
  if (p['tipoDeEvento'] == 'NOVA_VENDA' && total is num) {
    final paid = p['operacaoLiquidada'] == true;
    final template = context.t(
      paid ? 'saleNotice.paid' : 'saleNotice.open',
      fallback: paid ? 'Venda de {amount}. Liquidada.' : 'Venda de {amount}. Não liquidada.',
    );
    return template.replaceAll('{amount}', context.read<LocaleSettingsProvider>().formatCurrency(total));
  }
  final nome = p['nomeItem'];
  if (pedidoDoAviso(p) == null || nome == null) return aviso.description;
  final chave = switch (p['estadoPedido']) {
    'approved' => 'six.approved',
    'rejected' => 'six.rejected',
    _ => 'six.wait',
  };
  return '$nome · ${context.t(chave)}';
}

enum AbaCentral {
  avisos('inbox.notifications', Icons.notifications_outlined),
  pendentes('inbox.pending', Icons.fact_check_outlined),
  meus('six.mine', Icons.outbox_outlined),
  historico('inbox.history', Icons.history_rounded);

  const AbaCentral(this.chave, this.icone);
  final String chave;
  final IconData icone;
}

/// Estado compartilhado pelas duas apresentações. O servidor já delimita
/// as lojas, o histórico e as ações disponíveis para o usuário autenticado.
mixin EstadoCentral<T extends StatefulWidget> on State<T> {
  final avisos = NotificacaoService();
  final busca = TextEditingController();
  final _escopo = NotificacaoService().inbox;
  List<PedidoPreco> dados = [];
  AbaCentral aba = AbaCentral.avisos;
  String empresa = '';
  String? foco;
  bool ocupado = false, erro = false, decidindo = false;
  bool _recarregar = false;
  Timer? _timer;
  bool get mesmoPerfil => identical(avisos.inbox, _escopo);
  bool get emMensagens => aba == AbaCentral.avisos && foco == null;
  bool pendente(PedidoPreco d) => d['estado'] == 'wait' && d['arquivado'] != true;
  int get totalPendentes => dados.where(pendente).length;
  Map<String,String> get lojas => {
    for (final d in dados) d['empresa'].toString(): (d['loja'] ?? d['empresa']).toString(),
  };

  List<PedidoPreco> get resultados {
    final termo = busca.text.trim().toLowerCase();
    final itens = dados.where((d) {
      if (foco != null) return d['pedido'] == foco;
      if (empresa.isNotEmpty && d['empresa'] != empresa) return false;
      if (termo.isNotEmpty && !['nome','sku','gtin','autor','loja','decisor'].any(
          (k) => (d[k] ?? '').toString().toLowerCase().contains(termo))) return false;
      return switch (aba) {
        AbaCentral.avisos => false,
        AbaCentral.pendentes => pendente(d),
        AbaCentral.meus => d['meu'] == true,
        AbaCentral.historico => !pendente(d) && d['estado'] != 'processing',
      };
    }).toList();
    if (aba != AbaCentral.pendentes) {
      String data(PedidoPreco d) => (d['decidido'] ?? d['criado'] ?? '').toString();
      itens.sort((a,b) => data(b).compareTo(data(a)));
    }
    return itens;
  }

  void iniciarCentral({required bool mensagens, String? pedido, bool marcar = true}) {
    aba = mensagens && pedido == null ? AbaCentral.avisos : AbaCentral.pendentes;
    foco = pedido;
    _ultimaMensagem = avisos.ultimaNotificacao?.id;
    avisos.addListener(_receber);
    avisos.versaoAutorizacoes.addListener(atualizar);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !mesmoPerfil) return;
      if (marcar && emMensagens) avisos.marcarTodasComoLidas();
      atualizar();
    });
    _timer = Timer.periodic(const Duration(seconds: 20), (_) {
      if (mounted && ModalRoute.of(context)?.isCurrent == true) atualizar();
    });
  }

  String? _ultimaMensagem;

  void _receber() {
    if (!mounted) return;
    if (!mesmoPerfil) {
      setState(() { dados = []; erro = true; });
      return;
    }
    setState(() {});
    final ultima = avisos.ultimaNotificacao;
    if (ultima != null && ultima.id != _ultimaMensagem && pedidoDoAviso(ultima.payload) != null) {
      _ultimaMensagem = ultima.id;
      atualizar();
    }
  }

  void selecionar(AbaCentral nova, {String? pedido}) {
    if (decidindo) return;
    setState(() {
      aba = nova;
      foco = pedido;
      empresa = '';
      busca.clear();
    });
    if (emMensagens && mesmoPerfil) avisos.marcarTodasComoLidas();
    if (pedido != null || erro || !emMensagens) atualizar();
  }

  @override
  void dispose() {
    avisos.versaoAutorizacoes.removeListener(atualizar);
    avisos.removeListener(_receber);
    _timer?.cancel();
    busca.dispose();
    super.dispose();
  }

  Future<void> atualizar() async {
    if (!mounted || !mesmoPerfil) return;
    if (ocupado) { _recarregar = true; return; }
    setState(() => ocupado = true);
    try {
      final lista = await _pedidos();
      lista.sort((a,b) => ['empresa','nome','produto','criado']
          .map((k) => a[k].toString().compareTo(b[k].toString()))
          .firstWhere((n) => n != 0, orElse: () => 0));
      if (!mounted || !mesmoPerfil) return;
      setState(() {
        dados = lista;
        erro = false;
        if (!lojas.containsKey(empresa)) empresa = '';
      });
    } catch (_) {
      if (mounted) setState(() { erro = true; dados = []; });
    } finally {
      if (mounted) {
        setState(() => ocupado = false);
        if (_recarregar) { _recarregar = false; atualizar(); }
      }
    }
  }

  bool podeIncluir(PedidoPreco d, VendaAutorizada? venda) =>
      d['estado'] == 'approved' && venda != null && venda.corresponde(d) &&
      !venda.especiais.containsKey(d['produto']);

  String situacao(PedidoPreco d) => context.t(d['estado'] == 'cancel'
      ? 'inbox.cancelled' : 'six.${d["estado"]}');

  String detalhesPedido(PedidoPreco d) {
    final locale = context.read<LocaleSettingsProvider>();
    final data = DateTime.tryParse((d['decidido'] ?? d['criado'] ?? '').toString());
    final valor = double.tryParse((d['valor'] ?? d['sugestao'] ?? '').toString());
    return [
      if (d['estoque'] == true) _faltas(context, d),
      d['autor'], d['motivo'], d['resposta'], d['decisor'],
      if (data != null) locale.formatDateTime(data),
      if (pendente(d) && data != null) '${max(0, DateTime.now().difference(data).inMinutes)} min',
      if (valor != null) '${context.t(d["valor"] == null ? "inbox.suggested" : "six.price")} · ${locale.formatCurrency(valor)}',
    ].where((x) => x != null && x != '').join(' · ');
  }

  Future<void> cadastro(PedidoPreco d) async {
    try {
      final p=ProdutoModel.fromJson(Map<String,dynamic>.from(await ProdutoService().catalogo('detalhado/${d["produto"]}')));
      if(!mounted || !mesmoPerfil)return;
      if(kIsWeb){
        await showSubPainelCadastroProduto(context,context.t('six.viewFull'),modoEdicao:true,produtoParaEdicao:p,tipoInicial:p.tipoProduto);
      }else{
        await Navigator.of(context).push<bool>(MaterialPageRoute(builder:(_)=>CadastroProdutoMobileScreen(produtoParaEdicao:p,tipoInicial:p.tipoProduto)));
      }
      if(mounted)await atualizar();
    }catch(_){if(mounted)_aviso(context,'retry');}
  }
  Future<void> decidir(PedidoPreco d,String acao) async {
    if (ocupado || !mesmoPerfil || !pendente(d)) return;
    setState(() { ocupado = true; decidindo = true; });
    try {
      String motivo='';
      double? valor;
      bool demais=false;
      if(acao=='reject'){
        final resposta=await _detalhes(context,nome:d['nome']?.toString() ?? '',recusa:true);
        if(resposta==null)return;
        motivo=resposta.$1;
      }else if(acao=='permanent'||acao=='saleOnly'){
        final p=ProdutoModel.fromJson({'id':d['produto'],'nomeProduto':d['nome'],
          'precoVenda':double.tryParse('${d["sugestao"]}'),'codigoDeBarras':d['gtin'],
          'detalhes':{'codigoInterno':d['sku']},'custoReferencia':d['custo']});
        valor=await precoRapido(context,p,acao:acao);
        if(!mounted||valor==null)return;
        if(acao=='permanent' && dados.any((x)=>x['empresa']==d['empresa']&&x['produto']==d['produto']&&
            x['estado']=='wait'&&x['meu']==false&&x['pedido']!=d['pedido'])){
          demais=await confirmarCatalogo(context,context.t('six.also'));
        }
      }else{
        if(!await confirmarCatalogo(context,context.t('six.$acao')))return;
        if(acao=='free')valor=0;
      }
      if (!mounted || !mesmoPerfil) return;
      await ProdutoService().catalogo(d['estoque']==true
          ? 'estoque/decisoes/${d["pedido"]}' : 'autorizacoes/${d["pedido"]}',empresa:d['empresa'],metodo:'PUT',
        dados:{'acao':acao,'valor':valor,'motivo':motivo,'demais':demais});
      if (!mounted || !mesmoPerfil) return;
      setState(() {
        foco = null;
        aba = d['meu'] == true ? AbaCentral.meus : AbaCentral.historico;
        busca.clear();
      });
      avisos.atualizarAutorizacoes();
    } catch(_){if(mounted)_aviso(context,'retry');}
    finally {
      if (mounted) {
        setState(() { ocupado = false; decidindo = false; _recarregar = false; });
        await atualizar();
      }
    }
  }
}

String tituloPedido(BuildContext context, PedidoPreco d) => d['estoque'] == true
    ? context.t('six.stockShort') : '${d["nome"]} × ${d["quantidade"]}';

String _faltas(BuildContext context, Map dados) {
  final locale = context.read<LocaleSettingsProvider>();
  String numero(dynamic n) => locale.formatDecimal(num.tryParse('$n') ?? 0);
  return (dados['faltas'] as List? ?? []).whereType<Map>().map((item) =>
    [
      item['nome'],
      if (item['saldo'] != null) '${context.t("six.stockBalance")} ${numero(item["saldo"])}',
      '${context.t("six.stockNeeded")} ${numero(item["quantidade"])}',
    ].join(' · ')).join('\n');
}

Map<String,int> quantidadesDaVenda(OperacaoVendaInput input) {
  final itens = <String,int>{};
  for (final i in input.itens.where((i) => !i.ehServico)) {
    itens.update(i.idProduto, (n) => n+i.quantidade, ifAbsent: () => i.quantidade);
  }
  return itens;
}

OperacaoVendaInput cestaRevisada(String operacao,List<ItemVendaAtual> itens) =>
    OperacaoVendaInput(vendaLocal:'aberta/$operacao',descricao:'',idColaborador:'',
        nomeColaborador:'',itens:itens,formasPagamento:const []);

Future<bool> conferirSaldoVenda(BuildContext c, OperacaoVendaInput input) async {
  final itens = quantidadesDaVenda(input);
  if (itens.isEmpty || input.vendaLocal == null) return true;
  final api = ProdutoService();
  final empresa = await AuthService().getEmpresaId();
  final venda=input.vendaLocal!;
  final revisao=venda.startsWith('aberta/');
  Future<Map> enviar(bool solicitar) async => await api.catalogo(revisao?'estoque/revisao':'estoque/venda',
      empresa: empresa, metodo: 'POST', dados: {
        'venda': revisao?venda.substring(7):venda, 'itens': itens, 'solicitar': solicitar,
      }) as Map;
  try {
    var r = await enviar(false);
    if (!c.mounted) return false;
    if (r['estado'] == 'solicitar') {
      if (!await confirmarCatalogo(c, '${c.t("six.stockShort")}\n${_faltas(c,r)}\n${c.t("six.stockAsk")}') ||
          !c.mounted) { return false; }
      r = await enviar(true);
    }
    if (empresa != await AuthService().getEmpresaId() || !c.mounted) return false;
    if (r['estado'] == 'ok') return true;
    final msg = switch (r['estado']) {
      'wait' => 'wait', 'rejected' => 'rejected', 'cancel' => 'cancel',
      _ => 'stockShort',
    };
    ScaffoldMessenger.maybeOf(c)?.showSnackBar(SnackBar(
        content: Text('${c.t("six.$msg")}\n${_faltas(c,r)}')));
  } catch (_) {
    if (c.mounted) _aviso(c,'retry');
  }
  return false;
}
