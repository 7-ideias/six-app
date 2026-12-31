import 'compra_error.dart';
import 'package:sixpos/core/services/session_recovery.dart';
import 'package:sixpos/core/utils/limite_entrada.dart';
import 'package:intl/intl.dart';
import 'package:sixpos/l10n/six_i18n.dart';
import 'package:sixpos/presentation/components/novo_acesso.dart';
import 'package:flutter/material.dart';
import 'package:sixpos/core/services/produto_service.dart';
import 'package:sixpos/data/models/produto_model.dart';
import 'package:sixpos/data/models/fornecedor_usuario_model.dart';
import 'package:sixpos/data/services/fornecedor_usuario/fornecedor_usuario_api_client.dart';
import 'package:sixpos/data/services/compras/compra_api_client.dart';
import 'package:sixpos/presentation/screens/compras/compras_recebimento_page.dart';
import 'package:sixpos/presentation/screens/compras/compras_permissoes_page.dart';
import 'package:sixpos/providers/colaborador_autorizacoes_provider.dart';
import 'package:sixpos/providers/locale_settings_provider.dart';
import 'package:provider/provider.dart';

/// Compras persistentes: títulos a pagar na confirmação; estoque no recebimento.
class ComprasMobileScreen extends StatefulWidget {
  const ComprasMobileScreen({super.key});
  @override
  State<ComprasMobileScreen> createState() => _ComprasMobileScreenState();
}

class _ComprasMobileScreenState extends State<ComprasMobileScreen> {
  final CompraApiClient _api = CompraApiClient();
  List<Map<String, dynamic>> _compras = [];
  CompraAcesso _acesso = CompraAcesso.negado;
  String? _erro;
  bool _loading = true;

  @override
  void initState() {
    super.initState();
    SessionRecovery.instance.resumed.addListener(_onSessionResumed);
    _reload();
  }

  @override
  void dispose() {
    SessionRecovery.instance.resumed.removeListener(_onSessionResumed);
    super.dispose();
  }

  void _onSessionResumed() {
    if (mounted && _erro != null) _reload();
  }

  Future<void> _reload() async {
    if (!mounted) return;
    setState(() { _loading = true; _erro = null; });
    try {
      final acesso = await _api.consultarAcesso();
      if (!acesso.consultar) {
        throw const CompraApiException(403, 'Sem permissão para consultar compras.',);
      }
      final rows = await _api.listar();
      if (mounted) setState(() { _compras = rows; _acesso = acesso; _loading = false; });
    } catch (e) {
      if (mounted) setState(() { _loading = false; _erro = compraError(context, e); });
    }
  }

  Future<void> _abrir([Map<String, dynamic>? compra]) async {
    if (compra == null && !_acesso.criar) return;
    final saved = await Navigator.push<bool>(context, MaterialPageRoute(
      builder: (_) => _CompraMobileEditor(api: _api, inicial: compra, acesso: _acesso,),
    ),);
    if (saved == true && mounted) await _reload();
  }

  Future<void> _editarPermissoes() async {
    await showModalBottomSheet<void>(
      context: context, useSafeArea: true, isScrollControlled: true,
      showDragHandle: true,
      builder: (_) => FractionallySizedBox(
        heightFactor: .92, child: ComprasPermissoesPage(api: _api),),
    );
  }

  @override
  Widget build(BuildContext context) {
    registrarAcessoVisivel(context, _acesso.consultar ? PermissaoColaborador.comprasRead : null);
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(context.t('interface.compras', fallback: 'Compras')),
        actions: [
          IconButton(onPressed: _loading ? null : _reload,
            tooltip: context.t('interface.atualizarCompras', fallback: 'Atualizar compras'), icon: const Icon(Icons.refresh_rounded),),
          if (context.watch<ColaboradorAutorizacoesProvider?>()?.ehAdministrador == true)
            IconButton(onPressed: _editarPermissoes, tooltip: context.t('interface.permissoesDeCompras', fallback: 'Permissões de compras'),
              icon: const Icon(Icons.admin_panel_settings_outlined),),
          if (_acesso.criar)
          IconButton(onPressed: () => _abrir(), tooltip: context.t('interface.novaCompra', fallback: 'Nova compra'),
            icon: const Icon(Icons.add_rounded),),
        ],
      ),
      body: _loading ? const Center(child: CircularProgressIndicator())
          : _erro != null
              ? Center(child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Text(_erro!, textAlign: TextAlign.center),
                  OutlinedButton(onPressed: _reload, child: Text(context.t('interface.tentarNovamente', fallback: 'Tentar novamente')),),
                ],),)
              : RefreshIndicator(
                  onRefresh: _reload,
                  child: ListView(
                    padding: const EdgeInsets.all(16),
                    children: [
                      Text(context.t('interface.comprasDesteComercio', fallback: 'Compras deste comércio'), style: theme.textTheme.titleMedium,),
                      const SizedBox(height: 6),
                      Text(context.t('interface.contasAPagarNaConfirmacaoEntradaDeEstoqueNo', fallback: 'Contas a pagar na confirmação; entrada de estoque no recebimento.'),),
                      const SizedBox(height: 14),
                      if (_compras.isEmpty)
                        Padding(padding: EdgeInsets.all(36),
                          child: Text(context.t('interface.nenhumaCompraCadastrada', fallback: 'Nenhuma compra cadastrada.')),),
                      for (final compra in _compras)
                        Card(
                          margin: const EdgeInsets.only(bottom: 10),
                          child: ListTile(
                            onTap: () => _abrir(compra),
                            leading: const CircleAvatar(child: Icon(Icons.shopping_cart_outlined),),
                            title: NovoAcesso(_acesso.editar && compra['status'] == 'RASCUNHO' ? PermissaoColaborador.comprasEdit : null, child: Text(compra['fornecedorNome']?.toString().isNotEmpty == true
                                ? compra['fornecedorNome'].toString() : context.t('purchases.noSupplier', fallback: 'Rascunho sem fornecedor'),)),
                            subtitle: Text([
                              '${context.t('purchases.status', fallback: 'Status')}: ${_statusLabel(context, compra['status'] ?? '-')}',
                              if (compra['status'] == 'CONFIRMADA')
                                '${context.t('purchases.inventory', fallback: 'Estoque')}: ${_statusLabel(context, compra['statusRecebimento'] ?? 'PENDENTE')}',
                              if (compra['status'] == 'CONFIRMADA' &&
                                  compra['integracaoFinanceiraStatus'] != null)
                                '${context.t('purchases.finance', fallback: 'Financeiro')}: ${_statusLabel(context, compra['integracaoFinanceiraStatus'])}',
                              if (compra['numeroDocumento'] != null)
                                '${context.t('purchases.doc', fallback: 'Documento')}: ${compra['numeroDocumento']}',
                            ].join(' · '),),
                            trailing: Column(mainAxisSize: MainAxisSize.min,
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                Text(context.read<LocaleSettingsProvider>().formatMoneyFor(
              context.read<LocaleSettingsProvider>().parseApiNumber(compra['totalCompra']),
              compra['moeda']?.toString() ?? context.read<LocaleSettingsProvider>().currencyCode),
                                  style: theme.textTheme.labelLarge,),
                                const Icon(Icons.chevron_right_rounded, size: 18),
                              ],),
                          ),
                        ),
                    ],
                  ),
                ),
      floatingActionButton: !_acesso.criar ? null : FloatingActionButton.extended(
        onPressed: () => _abrir(), icon: const Icon(Icons.add_rounded),
        label: NovoAcesso(PermissaoColaborador.comprasCreate, child: Text(context.t('interface.novaCompra', fallback: 'Nova compra'))),
      ),
    );
  }
}

class _CompraMobileEditor extends StatefulWidget {
  const _CompraMobileEditor({required this.api, required this.acesso, this.inicial,});
  final CompraApiClient api;
  final CompraAcesso acesso;
  final Map<String, dynamic>? inicial;
  @override
  State<_CompraMobileEditor> createState() => _CompraMobileEditorState();
}

class _CompraMobileEditorState extends State<_CompraMobileEditor> {
  final fornecedoresApi = HttpFornecedorUsuarioApiClient();
  final produtosApi = ProdutoService();
  final form = GlobalKey<FormState>();
  late final TextEditingController documento, observacoes, frete, desconto,
      acrescimos, cotacao, parcelas, vencimento;
  final List<Map<String, dynamic>> itens = [];
  List<FornecedorUsuario> fornecedores = [];
  List<ProdutoModel> produtos = [];
  String? fornecedorId;
  String moeda = 'BRL';
  String moedaContabil = 'BRL';
  bool gerarContaPagar = true;
  bool busy = false, loading = true;
  String? error;

  bool get readOnly => widget.inicial != null &&
      (widget.inicial!['status'] != 'RASCUNHO' || !widget.acesso.editar);

  @override
  void initState() {
    super.initState();
    final c = widget.inicial ?? {};
    fornecedorId = c['fornecedorId']?.toString();
    moeda = c['moeda']?.toString() ?? 'BRL';
    moedaContabil = c['moedaContabil']?.toString() ?? moeda;
    gerarContaPagar = c['gerarContaPagar'] != false;
    documento = TextEditingController(text: c['numeroDocumento']?.toString() ?? '',);
    observacoes = TextEditingController(text: c['observacoes']?.toString() ?? '',);
    final region = context.read<LocaleSettingsProvider>();
    String input(dynamic v) => region.editableNumber(region.parseApiNumber(v));
    frete = TextEditingController(text: input(c['frete'] ?? 0));
    desconto = TextEditingController(text: input(c['descontoGeral'] ?? 0),);
    acrescimos = TextEditingController(text: input(c['outrosAcrescimos'] ?? 0),);
    cotacao = TextEditingController(text: input(c['cotacao'] ?? 1));
    parcelas = TextEditingController(text: c['quantidadeParcelas']?.toString() ?? '1',);
    final due = DateTime.tryParse(c['primeiroVencimento']?.toString() ?? '') ??
        region.calendarNow.add(const Duration(days: 30));
    vencimento = TextEditingController(text: region.formatDate(due));
    for (final item in (c['itens'] as List? ?? [])) {
      if (item is Map) itens.add(Map<String, dynamic>.from(item));
    }
    _loadReferences();
  }

  Future<void> _loadReferences() async {
    try {
      final vendors = (await widget.api.listarFornecedores())
          .map(FornecedorUsuario.fromJson).toList(growable: false);
      List<ProdutoModel> catalog = [];
      try {
        catalog = await produtosApi.buscarProdutosAtivosParaEstoque();
      } catch (_) {}
      if (mounted) setState(() {
        fornecedores = vendors.where((f) => f.ativo || f.id == fornecedorId).toList();
        produtos = catalog.where((p) => p.ativo).toList();
        loading = false;
      });
    } catch (e) {
      if (mounted) setState(() { loading = false; error = compraError(context, e); });
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (widget.inicial == null) {
      final currency = context.read<LocaleSettingsProvider>().currencyCode;
      moedaContabil = currency;
      if (moeda == 'BRL') moeda = currency;
    }
  }

  @override
  void dispose() {
    for (final c in [documento, observacoes, frete, desconto, acrescimos,
      cotacao, parcelas, vencimento,]) { c.dispose(); }
    super.dispose();
  }

  double number(String value) =>
      context.read<LocaleSettingsProvider>().tryParseAmount(value) ?? 0;

  DateTime? _dueDate() => DateFormat(context.read<LocaleSettingsProvider>().dateFormat, 'en_US')
      .tryParseStrict(vencimento.text.trim());

  Map<String, dynamic> _payload() => {
    'versao': widget.inicial?['versao'],
    'fornecedorId': fornecedorId,
    'tipoDocumento': 'NF-e',
    'numeroDocumento': documento.text.trim(),
    'serieDocumento': '',
    'dataEmissao': context.read<LocaleSettingsProvider>()
        .calendarNow.toIso8601String().substring(0, 10),
    'previsaoRecebimento': context.read<LocaleSettingsProvider>()
        .calendarNow.toIso8601String().substring(0, 10),
    'moeda': moeda,
    'moedaContabil': moedaContabil,
    'cotacao': moeda == moedaContabil ? 1 :
        (cotacao.text.trim().isEmpty ? null : number(cotacao.text)),
    'observacoes': observacoes.text.trim(),
    'itens': itens,
    'frete': number(frete.text),
    'descontoGeral': number(desconto.text),
    'outrosAcrescimos': number(acrescimos.text),
    'gerarContaPagar': gerarContaPagar,
    'jaPago': false,
    'formaPagamento': '',
    'quantidadeParcelas': int.tryParse(parcelas.text) ?? 1,
    'primeiroVencimento': _dueDate()?.toIso8601String().substring(0, 10),
    'intervaloDias': 30,
    'contaFinanceira': '',
    'observacaoFinanceira': '',
  };

  Future<void> _salvar({bool confirmar = false}) async {
    if (!form.currentState!.validate() || busy ||
        (confirmar && !widget.acesso.confirmar) ||
        (widget.inicial == null ? !widget.acesso.criar : !widget.acesso.editar)) return;
    if (confirmar && (fornecedorId == null || itens.isEmpty ||
        documento.text.trim().isEmpty)) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.t('interface.paraConfirmarInformeFornecedorDocumentoEItens', fallback: 'Para confirmar, informe fornecedor, documento e itens.'),),),);
      return;
    }
    setState(() => busy = true);
    try {
      final saved = widget.inicial == null
          ? await widget.api.criar(_payload())
          : await widget.api.atualizar(widget.inicial!['id'].toString(), _payload(),);
      if (confirmar) {
        await widget.api.confirmar(saved['id'].toString());
        confirmarUsoDePermissao(PermissaoColaborador.comprasConfirm);
      }
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context,).showSnackBar(
        SnackBar(content: Text(compraError(context, e))));
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> _receber() async {
    if (widget.inicial == null || !widget.acesso.receber) return;
    try {
      final atual = await widget.api.buscar(widget.inicial!['id'].toString());
      if (!mounted) return;
      final bool? ok = await showModalBottomSheet<bool>(
        context: context, isScrollControlled: true, useSafeArea: true,
        showDragHandle: true,
        builder: (_) => FractionallySizedBox(heightFactor: .94,
          child: ComprasRecebimentoPage(api: widget.api, compra: atual),),
      );
      if (ok == true && mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(compraError(context, e))),);
    }
  }

  Future<void> _confirmarRascunhoExistente() async {
    if (widget.inicial == null || !widget.acesso.confirmar || busy) return;
    setState(() => busy = true);
    try {
      final confirmado = await widget.api.confirmar(widget.inicial!['id'].toString(),);
      confirmarUsoDePermissao(PermissaoColaborador.comprasConfirm);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(confirmado['integracaoFinanceiraStatus'] == 'CONCLUIDA'
            ? context.t('purchases.created', fallback: 'Compra confirmada e contas a pagar geradas.')
            : context.t('purchases.pendingSync', fallback: 'Compra confirmada. Integração financeira pendente.'),),
      ),);
      Navigator.pop(context, true);
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(compraError(context, e))),);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> _reconciliarFinanceiro() async {
    if (widget.inicial == null || busy || !widget.acesso.confirmar) return;
    setState(() => busy = true);
    try {
      final atualizado = await widget.api.reconciliarFinanceiro(
          widget.inicial!['id'].toString(),);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(atualizado['integracaoFinanceiraStatus'] == 'CONCLUIDA'
            ? context.t('purchases.scheduled', fallback: 'Parcelas criadas na Agenda Financeira.')
            : context.t('purchases.retry', fallback: 'Sincronização financeira pendente; reprocessamento automático ativo.'),),
      ),);
      Navigator.pop(context, true);
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(compraError(context, e))),);
    } finally {
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> _cancelar() async {
    if (widget.inicial == null || !widget.acesso.cancelar) return;
    final reason = TextEditingController();
    try {
      final motivo = await showDialog<String>(context: context, builder: (ctx) =>
        AlertDialog(
          title: Text(context.t('interface.cancelarCompra', fallback: 'Cancelar compra')),
          content: TextField(inputFormatters: [const LimiteEntrada(500)], controller: reason,
            decoration: InputDecoration(labelText: context.t('interface.motivoObrigatorio', fallback: 'Motivo obrigatório'),),),
          actions: [
            TextButton(onPressed: () => Navigator.pop(ctx), child: Text(context.t('interface.voltar', fallback: 'Voltar')),),
            FilledButton(onPressed: () => Navigator.pop(ctx, reason.text),
              child: Text(context.t('interface.cancelarCompra', fallback: 'Cancelar compra')),),
          ],
        ),
      );
      if (motivo == null || motivo.trim().isEmpty) return;
      setState(() => busy = true);
      await widget.api.cancelar(widget.inicial!['id'].toString(), motivo);
      if (mounted) confirmarUsoDePermissao(PermissaoColaborador.comprasCancel);
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      if (mounted) ScaffoldMessenger.of(context,).showSnackBar(SnackBar(content: Text(compraError(context, e))));
    } finally {
      reason.dispose();
      if (mounted) setState(() => busy = false);
    }
  }

  Future<void> _adicionarItem() async {
    String? productId;
    final descricao = TextEditingController(), quantidade = TextEditingController(text: '1'),
        custo = TextEditingController(text: '0');
    try {
      final item = await showModalBottomSheet<Map<String, dynamic>>(
        context: context, isScrollControlled: true, useSafeArea: true,
        builder: (ctx) => StatefulBuilder(builder: (ctx, update) {
          return Padding(
            padding: EdgeInsets.fromLTRB(16, 16, 16,
                MediaQuery.viewInsetsOf(ctx).bottom + 16,),
            child: SingleChildScrollView(child: Column(mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Text(context.t('interface.adicionarItem', fallback: 'Adicionar item'), style: Theme.of(ctx).textTheme.titleLarge,),
                const SizedBox(height: 12),
                DropdownButtonFormField<String>(
                  value: productId,
                  decoration: InputDecoration(labelText: context.t('interface.produtoCadastradoOpcional', fallback: 'Produto cadastrado (opcional)'),),
                  items: [DropdownMenuItem(value: '', child: Text(context.t('interface.itemAvulso', fallback: 'Item avulso')),),
                    ...produtos.where((p) => p.id != null).map((p) =>
                      DropdownMenuItem(value: p.id!, child: Text(p.nomeProduto,
                          overflow: TextOverflow.ellipsis,),),),],
                  onChanged: (id) => update(() {
                    productId = id;
                    final match = produtos.where((p) => p.id == id);
                    if (match.isNotEmpty) descricao.text = match.first.nomeProduto;
                  }),
                ),
                TextField(inputFormatters: [const LimiteEntrada(255)], controller: descricao,
                  decoration: InputDecoration(labelText: context.t('interface.descricao', fallback: 'Descrição'),),),
                TextField(inputFormatters: [const LimiteEntrada(LimiteEntrada.quantidade)], controller: quantidade, keyboardType: TextInputType.number,
                  decoration: InputDecoration(labelText: context.t('interface.quantidade', fallback: 'Quantidade'),),),
                TextField(inputFormatters: [const LimiteEntrada(LimiteEntrada.valor)], controller: custo, keyboardType: TextInputType.number,
                  decoration: InputDecoration(labelText: context.t('interface.custoUnitario', fallback: 'Custo unitário'),),),
                const SizedBox(height: 12),
                FilledButton(onPressed: () {
                  if (descricao.text.trim().isEmpty || number(quantidade.text) <= 0) return;
                  Navigator.pop(ctx, {
                    'id':
                                  'item-${context.read<LocaleSettingsProvider>().calendarNow.microsecondsSinceEpoch}',
                    'produtoId': productId == '' ? null : productId,
                    'descricao': descricao.text.trim(),
                    'codigo': '', 'unidade': 'UN',
                    'quantidade': number(quantidade.text),
                    'valorUnitario': number(custo.text),
                    'desconto': 0, 'acrescimo': 0,
                    'movimentaEstoque': productId != null && productId!.isNotEmpty,
                  });
                }, child: Text(context.t('interface.adicionarItem', fallback: 'Adicionar item')),),
              ],),),
          );
        },),
      );
      if (item != null && mounted) setState(() => itens.add(item));
    } finally {
      descricao.dispose(); quantidade.dispose(); custo.dispose();
    }
  }

  Widget _field(int limite, TextEditingController c, String title,
      {bool mandatory = false, TextInputType? keyboard,}) => TextFormField(
    inputFormatters: [LimiteEntrada(limite)],
    controller: c, enabled: !readOnly,
    keyboardType: keyboard,
    decoration: InputDecoration(labelText: title, border: const OutlineInputBorder(),),
    validator: (v) => mandatory && (v?.trim().isEmpty ?? true) ? context.t('purchases.required', fallback: 'Obrigatório') : null,
  );

  @override
  Widget build(BuildContext context) {
    final region = context.watch<LocaleSettingsProvider>();
    registrarAcessoVisivel(context, widget.inicial == null ? PermissaoColaborador.comprasCreate : readOnly ? null : PermissaoColaborador.comprasEdit);
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(widget.inicial == null ? context.t('interface.novaCompra', fallback: 'Nova compra') :
        '${context.t('purchases.purchase', fallback: 'Compra')} ${widget.inicial!['numero'] ?? ''}',),),
      body: loading ? const Center(child: CircularProgressIndicator()) :
        error != null ? Center(child: Text(error!)) :
        Form(key: form, child: ListView(padding: const EdgeInsets.all(16), children: [
          Text(context.t('interface.aoConfirmarContasAPagarNaAgendaEstoqueSomente', fallback: 'Ao confirmar: contas a pagar na Agenda. Estoque somente ao registrar a entrega.'),),
          const SizedBox(height: 16),
          DropdownButtonFormField<String>(
            value: fornecedorId,
            decoration: InputDecoration(labelText: context.t('interface.fornecedor', fallback: 'Fornecedor'), border: OutlineInputBorder(),),
            items: fornecedores.map((f) => DropdownMenuItem(
              value: f.id, child: Text(f.nome, overflow: TextOverflow.ellipsis,),),).toList(),
            onChanged: readOnly ? null : (v) => setState(() => fornecedorId = v),
          ),
          const SizedBox(height: 12),
          _field(100, documento, context.t('compras.field.documentNumber', fallback: 'Número do documento fiscal')),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            value: moeda,
            decoration: InputDecoration(labelText: context.t('interface.moedaDaCompra', fallback: 'Moeda da compra'),),
            items: [moeda, moedaContabil,
                if (context.watch<LocaleSettingsProvider>().allowMultipleCurrencies)
                  ...const ['BRL', 'USD', 'EUR', 'PLN', 'ARS', 'MXN', 'COP', 'CLP']]
                .toSet().map((c) => DropdownMenuItem(value: c, child: Text(c)),).toList(),
            onChanged: readOnly ? null : (v) => setState(() {
              moeda = v ?? moeda;
              if (widget.inicial == null || moeda != moedaContabil) {
                cotacao.clear();
              }
            }),
          ),
          if (moeda != moedaContabil) ...[
            const SizedBox(height: 12),
            _field(LimiteEntrada.valor, cotacao, '${context.t('purchases.rate', fallback: 'Cotação')} · $moedaContabil', mandatory: true,
              keyboard: const TextInputType.numberWithOptions(decimal: true,),),
          ],
          const SizedBox(height: 16),
          Row(children: [
            Expanded(child: Text('${context.t('interface.itens', fallback: 'Itens')} (${itens.length})', style: theme.textTheme.titleMedium,),),
            if (!readOnly) IconButton(onPressed: _adicionarItem,
              icon: const Icon(Icons.add_circle_outline_rounded),),
          ],),
          for (int i = 0; i < itens.length; i++)
            Card(child: ListTile(
              title: Text(itens[i]['descricao']?.toString() ?? ''),
              subtitle: Text("${context.t('interface.quantidade', fallback: 'Quantidade')} ${region.formatQuantity(region.parseApiNumber(itens[i]['quantidade']))} · ${region.formatMoneyFor(region.parseApiNumber(itens[i]['valorUnitario']), moeda)}" ,),
              trailing: readOnly ? null : IconButton(icon: const Icon(Icons.delete_outline),
                onPressed: () => setState(() => itens.removeAt(i)),),
            ),),
          const SizedBox(height: 16),
          _field(LimiteEntrada.valor, frete, context.t('compras.field.freight', fallback: 'Frete'), keyboard: TextInputType.number),
          const SizedBox(height: 12),
          _field(LimiteEntrada.valor, desconto, context.t('compras.field.generalDiscount', fallback: 'Desconto geral'), keyboard: TextInputType.number,),
          const SizedBox(height: 12),
          _field(LimiteEntrada.valor, acrescimos, context.t('compras.field.otherAdditions', fallback: 'Outros acréscimos'), keyboard: TextInputType.number,),
          SwitchListTile.adaptive(
            title: Text(context.t('interface.previsaoDeContasAPagar', fallback: 'Previsão de contas a pagar')),
            subtitle: Text(context.t('purchases.payments', fallback: 'Ao confirmar, gera títulos na Agenda. Registre os pagamentos na Agenda Financeira.')),
            value: gerarContaPagar, onChanged: readOnly ? null :
              (v) => setState(() => gerarContaPagar = v),
          ),
          if (gerarContaPagar) ...[
            _field(2, parcelas, context.t('compras.field.installments', fallback: 'Quantidade de parcelas'), keyboard: TextInputType.number,),
            const SizedBox(height: 12),
            TextFormField(inputFormatters: [const LimiteEntrada(LimiteEntrada.data)], controller: vencimento, enabled: !readOnly,
              decoration: InputDecoration(labelText: context.t('compras.field.firstDueDate', fallback: 'Primeiro vencimento'),
                hintText: region.dateFormat, border: const OutlineInputBorder()),
              validator: (_) => _dueDate() == null ? region.dateFormat : null),
          ],
          const SizedBox(height: 12),
          _field(2000, observacoes, context.t('compras.field.notes', fallback: 'Observações')),
          const SizedBox(height: 24),
          if (!readOnly) ...[
            OutlinedButton(onPressed: busy ? null : _salvar, child: Text(context.t('interface.salvarRascunho', fallback: 'Salvar rascunho')),),
            const SizedBox(height: 10),
            if (widget.acesso.confirmar)
            FilledButton(onPressed: busy ? null : () => _salvar(confirmar: true),
              child: NovoAcesso(PermissaoColaborador.comprasConfirm, child: Text(busy ? context.t('purchases.saving', fallback: 'Salvando...') : context.t('purchases.confirmPurchase', fallback: 'Confirmar compra'),)),),
          ],
          if (readOnly && widget.inicial != null &&
              widget.inicial!['status'] == 'RASCUNHO' && widget.acesso.confirmar) ...[
            FilledButton.icon(
              onPressed: busy ? null : _confirmarRascunhoExistente,
              icon: const Icon(Icons.check_circle_outline),
              label: NovoAcesso(PermissaoColaborador.comprasConfirm, child: Text(context.t('interface.confirmarRascunho', fallback: 'Confirmar rascunho'))),
            ),
          ],
          if (widget.inicial != null && widget.inicial!['status'] == 'CONFIRMADA') ...[
            const SizedBox(height: 16),
            Card(child: Padding(
              padding: const EdgeInsets.all(12),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('${context.t('purchases.finance', fallback: 'Financeiro')}: ${_statusLabel(context, widget.inicial!['integracaoFinanceiraStatus'] ?? 'Compra legada')}',),
                const SizedBox(height: 5),
                Text('${context.t('purchases.inventory', fallback: 'Estoque')}: ${_statusLabel(context, widget.inicial!['statusRecebimento'] ?? 'PENDENTE')}',),
              ],),
            ),),
            const SizedBox(height: 8),
            if (widget.acesso.receber)
            FilledButton.icon(
              onPressed: busy ? null : _receber,
              icon: const Icon(Icons.inventory_2_outlined),
              label: NovoAcesso(PermissaoColaborador.comprasReceive, child: Text(context.t('interface.receberMercadorias', fallback: 'Receber mercadorias'))),
            ),
            if (widget.acesso.confirmar && <String>['PENDENTE', 'ERRO']
                .contains(widget.inicial!['integracaoFinanceiraStatus'],)) ...[
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: busy ? null : _reconciliarFinanceiro,
                icon: const Icon(Icons.sync_rounded),
                label: Text(context.t('interface.reprocessarFinanceiro', fallback: 'Reprocessar financeiro')),
              ),
            ],
          ],
          if (widget.acesso.cancelar && widget.inicial != null && widget.inicial!['status'] != 'CANCELADA') ...[
            const SizedBox(height: 12),
            TextButton(onPressed: busy ? null : _cancelar,
              child: NovoAcesso(PermissaoColaborador.comprasCancel, child: Text(context.t('interface.cancelarCompra', fallback: 'Cancelar compra'))),),
          ],
        ],),),
    );
  }
}

String _statusLabel(BuildContext context, Object? code) => switch (code) {
  'RASCUNHO' => context.t('purchases.rascunho', fallback: 'Rascunho'),
  'CONFIRMADA' => context.t('purchases.confirmada', fallback: 'Confirmada'),
  'CANCELADA' => context.t('purchases.cancelada', fallback: 'Cancelada'),
  'PENDENTE' => context.t('purchases.pendente', fallback: 'Pendente'),
  'PARCIAL' => context.t('purchases.parcial', fallback: 'Parcial'),
  'RECEBIDA' => context.t('purchases.recebida', fallback: 'Recebida'),
  'TOTAL' => context.t('purchases.total', fallback: 'Total'),
  'CONCLUIDA' => context.t('purchases.concluida', fallback: 'Concluída'),
  'NAO_APLICAVEL' => context.t('purchases.nao_aplicavel', fallback: 'Não aplicável'),
  'ERRO' => context.t('purchases.erro', fallback: 'Erro'),
  'Compra legada' => context.t('purchases.compra_legada', fallback: 'Compra legada'),
  _ => code?.toString() ?? '—',
};
