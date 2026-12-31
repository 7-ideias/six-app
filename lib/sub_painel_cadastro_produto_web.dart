import 'package:sixpos/core/utils/revisao_cadastro_produto.dart';
import 'package:sixpos/data/services/produtos/listagem_produtos_web.dart';
import 'package:sixpos/presentation/components/entrega_digital_produto.dart';
import 'package:sixpos/presentation/screens/stock_movement_web_dialog.dart';
import 'package:sixpos/data/models/stock_movement_model.dart';
import 'package:sixpos/core/utils/composicao_produto.dart';
import 'package:sixpos/presentation/components/gestao_catalogo_six.dart' show confirmarCatalogo;
import 'package:sixpos/presentation/components/web/six_web_multi_select_field.dart';
import 'package:sixpos/presentation/components/modelo_compativel.dart';
import 'package:sixpos/core/utils/grade_produto.dart';
import 'package:sixpos/presentation/components/ajuste_foto_produto.dart';
import 'package:sixpos/presentation/components/saida_cadastro_produto.dart';
import 'package:sixpos/core/utils/entrada_produto.dart';
import 'package:sixpos/core/utils/entrada_pessoa.dart';
import 'package:sixpos/presentation/components/six_cached_network_image.dart';
import 'package:sixpos/presentation/components/web/six_web_catalog_dialog.dart';
import 'package:sixpos/presentation/components/concorrencia_catalogo.dart';
import 'package:sixpos/presentation/components/modo_catalogo.dart';
import 'package:sixpos/core/utils/catalogo_comercial.dart';
import 'package:sixpos/presentation/components/rascunhos_produto_dialog.dart';
import 'package:sixpos/presentation/components/validacao_codigo_produto.dart';
import 'package:sixpos/presentation/components/web/six_web_animated_dialog.dart';
import 'package:sixpos/presentation/components/produto_markup.dart';
import 'package:sixpos/presentation/components/historico_comercial_produto.dart';
import 'package:sixpos/presentation/components/duplicar_produto_seletivo.dart';
import 'package:sixpos/core/utils/codigo_produto.dart';
import 'package:sixpos/presentation/components/nova_categoria_produto_dialog.dart';
import 'package:sixpos/presentation/components/novo_acesso.dart';
import 'package:sixpos/presentation/components/web/six_web_modal_header.dart';
import 'package:sixpos/presentation/components/web/six_web_modal_route.dart';
import 'package:sixpos/presentation/components/web/catalogo_unidades_web.dart';
import 'package:sixpos/presentation/components/web/six_web_select_field.dart';
import 'package:sixpos/presentation/components/unidades_status.dart';
import 'package:sixpos/presentation/components/unidade_selecao_state.dart';
import 'package:sixpos/data/services/unidades/catalogo_unidades.dart';
import 'package:sixpos/providers/colaborador_autorizacoes_provider.dart';

import 'dart:async';
import 'dart:convert';

import 'package:sixpos/core/services/produto_service.dart';
import 'package:sixpos/core/services/http_client_factory.dart';
import 'package:sixpos/core/utils/produto_cadastro_form_utils.dart';
import 'package:sixpos/data/models/imagem_sugestao_model.dart';
import 'package:sixpos/data/models/produto_imagem_model.dart';
import 'package:sixpos/data/models/produto_model.dart';
import 'package:sixpos/data/models/categoria_catalogo_model.dart';
import 'package:sixpos/data/services/imagem_sugestao/imagem_sugestao_api_client.dart';
import 'package:sixpos/data/services/categoria_catalogo/categoria_catalogo_api_client.dart';
import 'package:sixpos/domain/services/produto/produto_quick_update_service.dart';
import 'package:sixpos/presentation/components/imagem_sugestoes_section.dart';
import 'package:sixpos/presentation/components/produto_web_image.dart';
import 'package:sixpos/presentation/components/six_top_notice.dart';
import 'package:sixpos/presentation/theme/web_theme_tokens.dart';
import 'package:sixpos/providers/locale_settings_provider.dart';
import 'package:image_picker/image_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;
import 'package:provider/provider.dart';

import 'l10n/six_i18n.dart';

class SubPainelCadastroProduto extends StatelessWidget {
  const SubPainelCadastroProduto({
    super.key,
    required this.body,
    required this.textoDaAppBar,
  });

  final Widget body;
  final String textoDaAppBar;

  void _fecharSubPainel(BuildContext context) {
    final NavigatorState navigator = Navigator.of(context);
    if (navigator.canPop()) {
      navigator.maybePop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final WebThemeTokens tokens = WebThemeTokens.of(context);
    final ColorScheme modalColorScheme = theme.colorScheme.copyWith(
      surface: tokens.surface,
      surfaceContainer: tokens.surfaceMuted,
      surfaceContainerHigh: tokens.surfaceElevated,
      surfaceContainerHighest: tokens.inputBackground,
      onSurface: tokens.primaryText,
      onSurfaceVariant: tokens.secondaryText,
      outline: tokens.cardBorder,
      outlineVariant: tokens.cardBorder,
    );
    final ThemeData modalTheme = theme.copyWith(
      colorScheme: modalColorScheme,
      scaffoldBackgroundColor: tokens.surfaceElevated,
      canvasColor: tokens.surfaceElevated,
      cardColor: tokens.surface,
      dialogTheme: theme.dialogTheme.copyWith(
        backgroundColor: tokens.surfaceElevated,
        surfaceTintColor: Colors.transparent,
      ),
      inputDecorationTheme: theme.inputDecorationTheme.copyWith(
        filled: true,
        fillColor: tokens.inputBackground,
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: tokens.cardBorder),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(16),
          borderSide: BorderSide(color: tokens.info, width: 1.4),
        ),
      ),
    );
    final Size size = MediaQuery.of(context).size;

    return CallbackShortcuts(
      bindings: <ShortcutActivator, VoidCallback>{
        const SingleActivator(LogicalKeyboardKey.escape):
            () => _fecharSubPainel(context),
      },
      child: Focus(
        autofocus: true,
        child: Center(
          child: AnimatedSize(
            duration: MediaQuery.disableAnimationsOf(context) ||
                    MediaQuery.accessibleNavigationOf(context)
                ? Duration.zero
                : const Duration(milliseconds: 260),
            curve: Curves.easeOutCubic,
            child: Container(
              constraints: BoxConstraints(
                maxWidth: size.width * 0.9,
                maxHeight: size.height * 0.9,
              ),
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                color: tokens.surfaceElevated,
                borderRadius: BorderRadius.circular(22),
                border: Border.all(color: tokens.cardBorder),
                boxShadow: <BoxShadow>[
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.14),
                    blurRadius: 32,
                    offset: const Offset(0, 18),
                  ),
                ],
              ),
              child: Theme(
                data: modalTheme,
                child: Material(color: tokens.surfaceElevated, child: body),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

Future<bool?> showSubPainelCadastroProduto(
  BuildContext context,
  String textoDaAppBar, {
  ProdutoModel? produtoParaEdicao,
  bool modoEdicao = false,
  String tipoInicial = 'PRODUTO',
  ValueChanged<ProdutoModel>? onCriado,
}) {
  final WebThemeTokens tokens = WebThemeTokens.of(context);
  final double barrierAlpha =
      Theme.of(context).brightness == Brightness.dark ? 0.70 : 0.42;
  return showSixWebDialog<bool>(
    context: context,
    barrierDismissible: false,
    barrierColor: tokens.workspaceBackground.withValues(alpha: barrierAlpha),
    builder: (BuildContext dialogContext) {
      return SubPainelCadastroProduto(
        textoDaAppBar: textoDaAppBar,
        body: CadastroProdutoWebBody(
          produtoParaEdicao: produtoParaEdicao,
          modoEdicao: modoEdicao,
          tipoInicial: tipoInicial,
          onCriado: onCriado,
        ),
      );
    },
  );
}

class CadastroProdutoWebBody extends StatefulWidget {
  const CadastroProdutoWebBody({
    super.key,
    this.produtoParaEdicao,
    this.onCriado,
    this.tipoInicial = 'PRODUTO',
    this.modoEdicao = false,
    this.produtoService,
    this.imagemSugestaoApiClient,
    this.categoriaApiClient,
    this.carregarCatalogoUnidades,
  });

  final ValueChanged<ProdutoModel>? onCriado;
  final String tipoInicial;
  final ProdutoModel? produtoParaEdicao;
  final bool modoEdicao;
  final ProdutoService? produtoService;
  final ImagemSugestaoApiClient? imagemSugestaoApiClient;
  final CategoriaCatalogoApiClient? categoriaApiClient;
  final Future<CatalogoUnidades> Function()? carregarCatalogoUnidades;

  @override
  State<CadastroProdutoWebBody> createState() => _CadastroProdutoWebBodyState();
}

class _ProdutoImagemSlot {
  _ProdutoImagemSlot();

  ProdutoImagemModel? image;
  Uint8List? previewBytes;
  bool isLoading = false;

  void reset() {
    image = null;
    previewBytes = null;
    isLoading = false;
  }
}

class _CadastroProdutoWebBodyState extends State<CadastroProdutoWebBody>
    with UnidadeSelecaoState<CadastroProdutoWebBody>, ValidacaoCodigoProduto<CadastroProdutoWebBody> {
  @override
  TextEditingController get campoCodigo => _codigoBarrasController;
  @override
  ProdutoService get servicoCodigo => _produtoService;
  @override
  String get tipoCodigo => _tipoSelecionado;
  @override
  String? get codigoOriginal =>
      _isModoEdicao ? widget.produtoParaEdicao?.codigoDeBarras : null;
  @override
  void voltarAoCodigo() => _etapaAtual = 0;

  @override
  Future<void> mostrarConflito(String mensagem) async {
    await showSixWebAnimatedDialog<void>(
      context: context,
      barrierDismissible: false,
      barrierLabel: context.t('productCode.correct'),
      builder: (dialog) => SixWebCatalogDialog(
        scrollable: true,
        icon: const Icon(Icons.info_outline),
        title: Text(dialog.t('productCode.duplicateTitle')),
        content: Text(mensagem),
        actions: [
          FilledButton(
            onPressed: () => Navigator.of(dialog).pop(),
            child: Text(dialog.t('productCode.correct')),
          ),
        ],
      ),
    );
  }

  static const String _novaCategoriaMenuId = '__nova_categoria__';
  static const String _categoriaSemCategoriaMenuId = '__sem_categoria__';

  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final ProdutoService _produtoService =
      widget.produtoService ?? ProdutoService();
  late final ProdutoQuickUpdateService _produtoQuickUpdateService =
      ProdutoQuickUpdateService(produtoService: _produtoService);
  late final ImagemSugestaoApiClient _imagemSugestaoApiClient =
      widget.imagemSugestaoApiClient ?? HttpImagemSugestaoApiClient();
  late final CategoriaCatalogoApiClient _categoriaApiClient =
      widget.categoriaApiClient ?? HttpCategoriaCatalogoApiClient();
  late final Listenable _qualidadeListenable;

  final TextEditingController _codigoBarrasController = TextEditingController();
  final TextEditingController _nomeProdutoController = TextEditingController();
  final TextEditingController _grupoProdutoController = TextEditingController();
  final TextEditingController _tempoGarantiaController =
      TextEditingController();
  final TextEditingController _modeloProdutoController = TextEditingController(
    text: ProdutoCadastroFormUtils.modeloPadrao,
  );
  final _estoqueMaximoController = TextEditingController();
  final _estoqueMinimoController = TextEditingController();
  final _precoVendaController = TextEditingController();
  final _valorComissaoController = TextEditingController();
  final _quantidadeEntradaController = TextEditingController();
  final _valorCustoController = TextEditingController();
  final TextEditingController _descricaoController = TextEditingController();
  final TextEditingController _codigoInternoController =
      TextEditingController();
  final TextEditingController _marcaController = TextEditingController();
  final TextEditingController _fabricanteController = TextEditingController();
  final TextEditingController _unidadeMedidaController = TextEditingController();
  final TextEditingController _quantidadeMinimaVendaController =
      TextEditingController();
  final TextEditingController _ncmController = TextEditingController();
  final TextEditingController _cestController = TextEditingController();
  final TextEditingController _cfopController = TextEditingController();
  final TextEditingController _origemMercadoriaController =
      TextEditingController();
  final TextEditingController _cstIcmsController = TextEditingController();
  final TextEditingController _csosnController = TextEditingController();
  final TextEditingController _cstPisController = TextEditingController();
  final TextEditingController _cstCofinsController = TextEditingController();

  bool _ativo = true;
  bool _favorito = false;
  bool _disponivelParaCatalogo = false;
  bool _favoritoAtualizando = false;
  bool _catalogoAtualizando = false;
  bool _podeAlterarValorNaHora = false;
  bool _produtoTemComissaoEspecial = false;
  bool _isLoading = false;
  String _tipoCadastro = 'RESUMIDO';
  int _etapaAtual = 0;
  bool _jornadaIniciada = false;
  bool _seletorTipoCadastroExpandido = true;
  String _categoriaUnidadeMedida = 'UNIDADE';
  bool _controlaEstoque = true;
  bool _permiteVendaFracionada = false;
  bool _permiteEstoqueNegativo = false;
  String _tipoSelecionado = ProdutoCadastroFormUtils.tipoProduto;
  List<CategoriaCatalogoModel> _categoriasCatalogo =
      const <CategoriaCatalogoModel>[];
  bool _carregandoCategorias = false;
  String? _erroCategorias;
  String? _categoriaSelecionadaId;
  String? _categoriaSelecionadaNome;

  static const int _maxImageSlots = 5;
  final List<_ProdutoImagemSlot> _imagemSlots =
      List<_ProdutoImagemSlot>.generate(
        _maxImageSlots,
        (_) => _ProdutoImagemSlot(),
        growable: false,
      );

  bool _isSugestoesLoading = false;
  bool _jaBuscouSugestoes = false;
  String? _erroSugestoes;
  List<ImagemSugestao> _imagensSugeridas = const <ImagemSugestao>[];
  Timer? _debounceSugestoesTimer;
  http.Client? _sugestoesHttpClient;
  int _sugestoesRequestId = 0;
  String? _produtoEmEdicaoId;
  int _slotSelecionadoIndex = 0;

  bool get _lendoFoto => _imagemSlots.any((slot) => slot.isLoading);

  int get _totalImagensSelecionadas =>
      _imagemSlots.where((slot) => slot.image != null).length;

  List<ProdutoImagemModel> get _imagensParaEnvio => _imagemSlots
      .map((slot) => slot.image)
      .whereType<ProdutoImagemModel>()
      .toList(growable: false);

  Set<int> get _sugestoesAplicadasIds =>
      _imagemSlots
          .map((slot) => slot.image?.sugestaoId)
          .whereType<int>()
          .toSet();

  int get _indicePrimeiroSlotLivre =>
      _imagemSlots.indexWhere((slot) => slot.image == null);

  bool get _temSlotLivre => _indicePrimeiroSlotLivre != -1;

  _ProdutoImagemSlot get _slotSelecionado =>
      _imagemSlots[_slotSelecionadoIndex];

  bool get _isModoEdicao =>
      widget.modoEdicao && widget.produtoParaEdicao != null;

  String _t(String key, String fallback) => context.t(key, fallback: fallback);

  ProdutoCadastroNumberFormat _numberFormat() {
    final localeSettings = context.read<LocaleSettingsProvider>();
    return ProdutoCadastroNumberFormat(
      decimalSeparator: localeSettings.decimalSeparator,
      thousandSeparator: localeSettings.thousandSeparator,
    );
  }

  String _decimalInputHint({int decimalPlaces = 2}) {
    final decimalSeparator =
        context.read<LocaleSettingsProvider>().decimalSeparator;
    return '0$decimalSeparator${'0' * decimalPlaces}';
  }

  String _tipoLabel(String tipo) {
    return ProdutoCadastroFormUtils.normalizarTipo(tipo) ==
            ProdutoCadastroFormUtils.tipoServico
        ? _t('produto.web.typeService', 'Serviço')
        : _t('produto.web.typeProduct', 'Produto');
  }

  String _categoriaDisplayName(CategoriaCatalogoModel categoria) {
    final caminho = categoria.caminho(_categoriasCatalogo);
    if (categoria.ativo) return caminho;
    return '$caminho (${_t('common.inactive', 'Inativa')})';
  }

  bool _entrada = false;
  bool _limites = false;
  bool _herdar = true;
  bool _revisando = false;
  bool _saiu = false;
  bool _alterado = false;
  bool _estoquePadrao=true,_fracaoPadrao=false,_negativoPadrao=false;
  bool _avancado = false;
  final _extras = {
    for (final chave in const ['codigos', 'referencias', 'etiquetas', 'ficha'])
      chave: TextEditingController(),
  };
  final _obrigatorios = <String>{};
  bool _podeAjustar=false, _podeConsultar=false;

  Future<void> _ajustarSaldo(StockMovementType tipo) async {
    final produto=_recarregado??widget.produtoParaEdicao;
    if (produto==null || _ocupadoNaSaida) return;
    final ok=await showStockMovementWebDialog(context:context, type:tipo, produtoService:_produtoService, produto:produto);
    if (!mounted || ok!=true) return;
    try {
      final r=await _produtoService.catalogo('detalhado/${produto.id}');
      if (!mounted) return;
      final atualizado=ProdutoModel.fromJson(Map<String,dynamic>.from(r));
      setState(() {
        _recarregado=atualizado;
        if (atualizado.versaoCatalogo==(_versao??0)+1) _versao=atualizado.versaoCatalogo;
      });
    } catch (_) { if (mounted) _notificar('retry'); }
  }

  Widget _saldoAtual() {
    final p=_recarregado??widget.produtoParaEdicao;
    if (!_isModoEdicao || p==null || !_podeConsultar || !_controlaEstoque ||
        _servicoAtual || !_kit.simples) { return const SizedBox.shrink(); }
    final saldo=p.objEntradaSaidaProduto?.fold<double>(0,(s,m)=>s+m.quantidade)??0;
    return Column(crossAxisAlignment:CrossAxisAlignment.start,children:[
      Text('${_rotulo("stockBalance")} · ${numeroCatalogo(saldo,_numberFormat())}',
        style:Theme.of(context).textTheme.titleMedium),
      if (_podeAjustar) Wrap(spacing:8,runSpacing:6,children:[
        for (final t in [StockMovementType.entry,StockMovementType.exit])
          OutlinedButton.icon(onPressed:_isLoading?null:()=>_ajustarSaldo(t),
            icon:Icon(t==StockMovementType.entry?Icons.add:Icons.remove),
            label:Text(context.t('stockMovement.${t.name}.title'))),
      ]),
    ]);
  }

  final _kit = ComposicaoProduto();
  List<Map> _encontradosKit = [];
  bool _ocupadoKit = false;
  Map? _disponibilidade;

  Future<void> _executarKit({bool montar = false}) async {
    if (_ocupadoKit || _isLoading) return;
    setState(() => _ocupadoKit = true);
    try {
      if (!_isModoEdicao) {
        final r = await _produtoService.catalogo('componentes',consulta:{'busca':_kit.busca.trim()});
        if (mounted) setState(() => _encontradosKit = (r as List).whereType<Map>().toList());
        return;
      }
      final id = widget.produtoParaEdicao!.id;
      if (montar) {
        final qt = int.tryParse(_kit.montar);
        if (qt == null || qt<1 || qt>1000000) { _notificar('invalid'); return; }
        if (!await confirmarCatalogo(context,'${_rotulo("assembleConfirm")} × $qt') || !mounted) return;
        await _produtoService.catalogo('kits',metodo:'POST',dados:{
          'produto':id,'chave':_kit.chave,'quantidade':qt,
        });
        if (!mounted) return;
        _notificar('done');
        _kit.chave = ComposicaoProduto().chave;
        final atualizado = await _produtoService.catalogo('detalhado/$id');
        if (mounted) _recarregado = ProdutoModel.fromJson(Map<String,dynamic>.from(atualizado));
      }
      final dados = await _produtoService.catalogo('kits/$id');
      if (mounted) setState(() => _disponibilidade = dados);
    } catch (_) {
      if (mounted) _notificar('retry');
    } finally {
      if (mounted) setState(() => _ocupadoKit = false);
    }
  }

  final _conteudoDigital = TextEditingController();
  String _vendaDigital = '';
  Map? _estadoDigital;
  bool _digitalOcupado=false;

  Future<void> _gerenciarEntrega({bool salvar=false}) async {
    if (_digitalOcupado || _ocupadoNaSaida || !_isModoEdicao) return;
    final id=widget.produtoParaEdicao!.id;
    if (salvar && _conteudoDigital.text.trim().isEmpty) { _notificar('invalid');return; }
    setState(()=>_digitalOcupado=true);
    try {
      final r=await _produtoService.catalogo('digital/$id',metodo:salvar?'PUT':'GET',
        dados:salvar?{'versao':_estadoDigital?['versao'],'conteudo':_conteudoDigital.text.trim()}:null);
      if (!mounted) return;
      setState(()=>_estadoDigital=r as Map);
      if (salvar) {
        _conteudoDigital.clear();
        _notificar('digitalSaved');
      }
    } catch (_) {
      if (mounted) _notificar(salvar?'digitalInvalid':'retry');
    } finally { if(mounted) setState(()=>_digitalOcupado=false); }
  }

  Widget _digital() {
    final formas={for(final t in ['LICENCA','LINK','INSTRUCOES']) _rotulo(t):t};
    void selecionar(String forma)=>setState((){_kit.entrega=forma;_alterado=true;});
    final admin=context.read<ColaboradorAutorizacoesProvider?>()?.ehAdministrador==true;
    final codigos=_kit.entrega=='LICENCA';
    return Padding(padding:const EdgeInsets.only(top:12),child:Column(
      crossAxisAlignment:CrossAxisAlignment.stretch,children:[
        if (!_isModoEdicao) SixWebSelectField(label:_rotulo('deliveryMode'),value:_rotulo(_kit.entrega),
          icon:Icons.key_outlined, items:formas.keys.toList(),enabled:!_isLoading,
          onSelected:(v)=>selecionar(formas[v]!))
        else Text(_rotulo(_kit.entrega)),
        Text(_rotulo('digitalAfter')),
        if (_isModoEdicao && admin) ...[
          OutlinedButton.icon(onPressed:_digitalOcupado?null:()=>_gerenciarEntrega(),
            icon:const Icon(Icons.key),label:Text(_rotulo('digitalManager'))),
          if (_digitalOcupado) const LinearProgressIndicator(),
          if (_estadoDigital?['habilitado']==false) Text(_rotulo('digitalDisabled')),
          if (_estadoDigital?['habilitado']==true) ...[
            if (codigos) Text('${_rotulo("digitalLicenseCount")} · ${_estadoDigital!["disponiveis"]}')
            else if (_estadoDigital?['configurado']==true) Text(_rotulo('digitalSaved')),
            TextField(controller:_conteudoDigital,autocorrect:false,enableSuggestions:false,
              enabled:!_digitalOcupado,maxLines:codigos?5:3,maxLength:codigos?100000:2048,
              decoration:InputDecoration(labelText:_rotulo(codigos?'licenseLines':_kit.entrega))),
            FilledButton(onPressed:_digitalOcupado?null:()=>_gerenciarEntrega(salvar:true),
              child:Text(_rotulo('digitalUpdate'))),
          ],
        ],
        if (_isModoEdicao) ...[
          TextField(maxLength:64,decoration:InputDecoration(labelText:_rotulo('digitalOrder')),
            onChanged:(v)=>_vendaDigital=v.trim()),
          OutlinedButton(onPressed:(){
            if(_vendaDigital.isEmpty){_notificar('invalid');return;}
            final p=widget.produtoParaEdicao!;
            entregarProdutoDigital(context,p.id!,p.nomeProduto,_vendaDigital);
          },child:Text(_rotulo('digitalIssue'))),
        ],
      ]));
  }

  Widget _estruturaProduto() {
    if (_servicoAtual || _comGrade || (_isModoEdicao && _kit.simples)) return const SizedBox.shrink();
    final tipos = {for (final t in ['SIMPLES','VIRTUAL','MONTADO','DIGITAL']) _rotulo(t):t};
    void selecionar(String tipo) => setState(() {
      _kit.tipo=tipo;
      _alterado=true;
      if (!_kit.simples) _entrada=false;
    });
    return Padding(padding: const EdgeInsets.symmetric(vertical:16),child:Column(
      crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (!_isModoEdicao) SixWebSelectField(label: _rotulo('productStructure'), value: _rotulo(_kit.tipo),
          icon: Icons.category_outlined, items: tipos.keys.toList(), enabled: !_isLoading,
          onSelected: (v) => selecionar(tipos[v]!))
      else Text(_rotulo(_kit.tipo),style:Theme.of(context).textTheme.titleMedium),
      if (_kit.tipo=='DIGITAL') _digital(),
      if (_kit.kit) ...[
        const SizedBox(height:12),
        Text(_rotulo('kit${_kit.tipo}')),
        if (_isModoEdicao) Text(_rotulo('kitLocked')),
        if (!_isModoEdicao) ...[
          TextFormField(initialValue:_kit.busca, maxLength:100,
            onChanged:(v)=>_kit.busca=v, onFieldSubmitted:(_)=>_executarKit(),
            decoration:InputDecoration(labelText:_rotulo('partSearch'),
              suffixIcon:IconButton(tooltip:_rotulo('partSearch'),icon:const Icon(Icons.search),
                onPressed:_ocupadoKit?null:()=>_executarKit()))),
          for (final e in _encontradosKit.where((e)=>!_kit.quantidades.containsKey(e['produto'])))
            ListTile(leading:const Icon(Icons.add_circle_outline),
              title: Text('${e["nome"]} · ${e["sku"]}'),onTap:()=>setState((){
                _kit.nomes[e['produto']]='${e["nome"]} · ${e["sku"]}';
                _kit.quantidades[e['produto']]='1';
                _alterado=true;
              })),
        ],
        for (final id in _kit.quantidades.keys) Padding(padding:const EdgeInsets.only(top:8),
          child:Wrap(spacing:8,runSpacing:6,crossAxisAlignment:WrapCrossAlignment.center,children:[
            SizedBox(width:220,child:Text(_kit.nomes[id]??id)),
            SizedBox(width:180,child:TextFormField(key:ValueKey(('parte',id)),readOnly:_isModoEdicao,
              keyboardType:const TextInputType.numberWithOptions(decimal:true),
              initialValue:_kit.quantidades[id],maxLength:14,
              onChanged:(v){_kit.quantidades[id]=v;_alterado=true;},
              decoration:InputDecoration(labelText:_rotulo('qtyKit')))),
            if (!_isModoEdicao) IconButton(tooltip:_rotulo('delete'),icon:const Icon(Icons.remove_circle_outline),
              onPressed:()=>setState((){_kit.nomes.remove(id);_kit.quantidades.remove(id);_alterado=true;})),
          ])),
        if (_isModoEdicao && _podeConsultar) ...[
          OutlinedButton.icon(icon:const Icon(Icons.refresh),onPressed:_ocupadoKit?null:()=>_executarKit(),
            label:Text(_rotulo('kitAvailable'))),
          if (_disponibilidade!=null) Text('${_rotulo("kitAvailable")} · ${_disponibilidade!["disponivel"]}'),
          if (_kit.tipo=='MONTADO' && _podeAjustar) ...[
            if (_disponibilidade!=null) Text('${_rotulo("stockBalance")} · ${_disponibilidade!["saldo"]}'),
            TextFormField(initialValue:_kit.montar,maxLength:7,keyboardType:TextInputType.number,
              decoration:InputDecoration(labelText:_rotulo('assembleQty')),onChanged:(v)=>_kit.montar=v),
            FilledButton(onPressed:_ocupadoKit?null:()=>_executarKit(montar:true),child:Text(_rotulo('assembleKit'))),
          ],
        ],
        if (_ocupadoKit) const LinearProgressIndicator(),
      ],
    ]));
  }

  final _grade = GradeProduto();
  int _revisaoGrade = 0;
  int _versaoFicha = 0;
  int _versaoCampoGrade = 0;
  bool get _comGrade => !_isModoEdicao && (_grade.texto.trim().isNotEmpty || _grade.linhas.isNotEmpty);
  bool get _saldoVariacao => _controlaEstoque && _pode('ESTOQUE_INICIAL');

  Widget _campoGrade(LinhaGrade linha, String chave) {
    final moeda = chave == 'price' || chave == 'cost';
    final codigo = chave == 'gtin' || chave == 'sku';
    return SizedBox(width: 185, child: TextFormField(
      key: ValueKey((linha.chave, chave, _revisaoGrade)),
      initialValue: linha.campos[chave] ?? '',
      enabled: !_isLoading && linha.produtoId == null,
      maxLength: codigo ? 64 : 16,
      keyboardType: codigo ? TextInputType.text : const TextInputType.numberWithOptions(decimal:true),
      inputFormatters: moeda ? [EntradaMonetaria(_numberFormat())] :
          codigo ? null : [EntradaProduto.quantidade.filtro(context)],
      decoration: InputDecoration(labelText: _rotulo(chave),
        hintText: chave == 'sku' ? _rotulo('autoSku') : null),
      onChanged: (v) => linha.campos[chave] = v,
    ));
  }

  Widget _variacoes() {
    final grupo = (_recarregado ?? widget.produtoParaEdicao)?.objAgrupamento;
    if (_isModoEdicao && grupo != null && grupo.atributos.isNotEmpty) {
      return Wrap(spacing: 8, children: [
        for (final e in grupo.atributos.entries) Chip(label: Text('${e.key} · ${e.value}')),
      ]);
    }
    if (_isModoEdicao || _servicoAtual || widget.onCriado != null) return const SizedBox.shrink();
    final conteudo = ExpansionTile(
      key: ValueKey(('grade', _grade.id)), initiallyExpanded: _comGrade,
      title: Text(_rotulo('gradeTitle')),
      subtitle: _grade.linhas.isEmpty ? null : Text('${_grade.salvas} / ${_grade.linhas.length}'),
      childrenPadding: const EdgeInsets.all(12),
      children: [
        Text(_rotulo('gradeHint')),
        if (!_grade.iniciada && _categoriaSelecionadaEncontrada != null)
          Wrap(spacing: 8, children: [
            for (final nome in _categoriaSelecionadaEncontrada!.ficha(_categoriasCatalogo))
              ActionChip(tooltip: _rotulo('atributoGrade'), label: Text(nome),
                onPressed: _isLoading ? null : () => setState(() {
                  final inicio = _grade.texto.trim();
                  _grade.texto = [if (inicio.isNotEmpty) inicio, '$nome = '].join('\n');
                  _versaoCampoGrade++;
                  _alterado = true;
                })),
          ]),
        TextFormField(
          key: ValueKey((_grade.id, _versaoCampoGrade)), initialValue: _grade.texto, minLines: 2, maxLines: 5,
          enabled: !_isLoading && !_grade.iniciada, maxLength: 1500,
          decoration: InputDecoration(labelText: _rotulo('gradeTitle'), hintText: _rotulo('gradeExample')),
          onChanged: (v) => _grade.texto = v,
        ),
        Wrap(spacing: 12, children: [
          if (!_grade.iniciada) OutlinedButton(
            onPressed: _isLoading ? null : () {
              try {
                _grade.gerar();
                setState(() { _alterado = true; _revisaoGrade++; });
              } on FormatException catch (e) { _notificar(e.message); }
            }, child: Text(_rotulo('gradeGenerate'))),
          if (_grade.linhas.isNotEmpty && !_grade.iniciada)
            TextButton(onPressed: _isLoading ? null : () => setState(() => _grade.recuperar(null)),
              child: Text(_rotulo('cancel'))),
          if (_grade.linhas.isNotEmpty) TextButton(
            onPressed: _isLoading ? null : () => setState(() {
              _grade.aplicar({
                'price': _precoVendaController.text,
                if (_custoEditavel) 'cost': _valorCustoController.text,
                if (_saldoVariacao && _entrada) 'qty': _quantidadeEntradaController.text,
              });
              _alterado = true;
              _revisaoGrade++;
            }), child: Text(_rotulo('gradeBulk'))),
        ]),
        for (final linha in _grade.linhas)
          Column(key: ValueKey(linha.chave), children: [
            CheckboxListTile(
              title: Text(linha.titulo),
              secondary: linha.produtoId == null ? null : const Icon(Icons.check_circle_outline),
              value: linha.selecionada,
              onChanged: _isLoading || linha.produtoId != null ? null :
                  (v) => setState(() => linha.selecionada = v == true),
            ),
            Wrap(spacing: 12, runSpacing: 8, children: [
              _campoGrade(linha, 'sku'), _campoGrade(linha, 'gtin'),
              _campoGrade(linha, 'price'),
              if (_custoEditavel) _campoGrade(linha, 'cost'),
              if (_saldoVariacao) _campoGrade(linha, 'qty'),
              SizedBox(width:310,child:TextFormField(
                key:ValueKey((linha.chave,'variantCodes')),initialValue:linha.campos['variantCodes'],
                enabled:!_isLoading && linha.produtoId==null,maxLength:2079,
                decoration:InputDecoration(labelText:_rotulo('variantCodes')),
                onChanged:(v){linha.campos['variantCodes']=v;_alterado=true;},
              )),
            ]),
            if (_imagensParaEnvio.isNotEmpty || linha.fotos.isNotEmpty) ...[
              Text(_rotulo('variantPhotos')),
              Wrap(spacing:8,runSpacing:4,children:[
                for (final (i,foto) in _imagensParaEnvio.indexed)
                  FilterChip(label:Text('${i+1}'),tooltip:foto.nomeArquivo,
                    selected:linha.fotos.contains(LinhaGrade.chaveFoto(foto)),
                    onSelected:_isLoading || linha.produtoId!=null?null:(v)=>setState((){
                      final k=LinhaGrade.chaveFoto(foto);
                      if(v){linha.fotos.add(k);}else{linha.fotos.remove(k);}
                      _alterado=true;
                    })),
                if (linha.fotos.isNotEmpty && linha.produtoId==null)
                  IconButton(tooltip:_rotulo('cancel'),icon:const Icon(Icons.restart_alt),
                    onPressed:()=>setState((){linha.fotos.clear();_alterado=true;})),
              ]),
            ],
            const Divider(),
          ]),
      ],
    );
    return conteudo;
  }

  Future<void> _salvarGrade(ProdutoModel base) async {
    try {
      if (_servicoAtual || widget.onCriado != null) throw const FormatException('gradeFormat');
      final lote = _grade.preparar(base, _numberFormat(), custo: _custoEditavel,
        estoque: _saldoVariacao, fracao: _permiteVendaFracionada,
        gtin: _obrigatorios.contains('exigirGtin'));
      var indice = 0;
      await for (final cadastrado in _produtoService.cadastrarGrade(lote.map((par) => par.$2))) {
        final linha = lote[indice++].$1;
        if (!mounted) return;
        linha.produtoId = cadastrado.id;
        linha.campos['sku'] = cadastrado.sku;
        setState(() => _revisaoGrade++);
      }
      if (_grade.salvas != _grade.linhas.length) throw StateError('gradeLocked');
      if (mounted) await _sucesso(base, fechar: true);
    } on FormatException catch (e) {
      _notificar(e.message.startsWith('grade') || ['invalid','duplicados','exigirGtin'].contains(e.message)
          ? e.message : 'retry');
    } on CodigoProdutoDuplicado {
      _notificar('duplicados');
    } catch (_) {
      _notificar(_grade.iniciada ? 'gradeLocked' : 'retry');
    }
  }

  bool _progressivo = false;
  final _buscaFoto = TextEditingController();

  void _desfazer() {
    if (_ocupadoNaSaida || !_isModoEdicao) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _preencherCamposSeModoEdicao();
      _versaoFicha++;
      _tipoCadastro = 'COMPLETO';
      _etapaAtual = 0;
      _erroSku = null;
      _alterado = false;
      _herdar = (_recarregado ?? widget.produtoParaEdicao)?.herdarRegras ?? true;
      _slotSelecionadoIndex = 0;
      _marcarInicio();
    });
  }

  Widget _refinarFotos() => TextField(
    controller: _buscaFoto,
    maxLength: 100,
    decoration: InputDecoration(prefixIcon: const Icon(Icons.search),
        labelText: _rotulo('refinar')),
    onChanged: (_) => _onCamposSugestoesAlterados(),
  );

  List<String> _linhas(String chave) => _extras[chave]!.text
      .split('\n').map((s) => s.trim()).where((s) => s.isNotEmpty).toList();

  String? _erroExtras(String chave) {
    final linhas = _linhas(chave);
    final limite = const {'codigos': 64, 'referencias': 100, 'etiquetas': 40, 'ficha': 180}[chave]!;
    if (linhas.length > 32 || linhas.toSet().length != linhas.length ||
        linhas.any((linha) => linha.runes.length > limite)) {
      return '${_rotulo('limiteLista')} $limite';
    }
    if (chave == 'codigos' && (linhas.contains(campoCodigo.text.trim()) ||
        linhas.contains(_codigoInternoController.text.trim()))) return _rotulo('duplicados');
    return null;
  }

  final _modelos = <String, ModeloCompativel>{};
  final _resultadosModelos = <String, ModeloCompativel>{};
  bool _consultandoModelos = false;
  String _termoModelo = '';

  void _selecionarModelos(Set<String> ids) {
    if (ids.length > 50) { _notificar('maxModelos'); return; }
    final todos = {..._modelos, ..._resultadosModelos};
    setState(() {
      _modelos..clear()..addEntries(todos.entries.where((e) => ids.contains(e.key)));
      _alterado = true;
    });
  }

  Future<void> _consultarModelos({bool criar = false}) async {
    if (_consultandoModelos || _ocupadoNaSaida) return;
    setState(() => _consultandoModelos = true);
    try {
      if (criar) {
        if (_modelos.length >= 50) { _notificar('maxModelos'); return; }
        final dados = await novoModeloCompativel(context,
            global: context.read<ColaboradorAutorizacoesProvider?>()?.ehSuperUsuario == true);
        if (dados == null || !mounted) return;
        final item = ModeloCompativel.fromJson(await _produtoService.catalogo(
          'compatibilidade', metodo: 'POST', dados: dados));
        if (mounted) setState(() { _modelos[item.id] = item; _alterado = true; });
      } else {
        final termo = _termoModelo;
        final dados = await _produtoService.catalogo('compatibilidade',
          consulta: {'busca': termo}) as List;
        final itens = dados.whereType<Map>().map(ModeloCompativel.fromJson);
        if (!mounted || termo != _termoModelo) return;
        setState(() {
          _resultadosModelos..clear()..addEntries(itens.map((m) => MapEntry(m.id, m)));
        });
        if (dados.isEmpty) _notificar('empty');
      }
    } catch (_) { _notificar('retry'); }
    finally { if (mounted) setState(() => _consultandoModelos = false); }
  }

  Widget _compatibilidade() {
    final opcoes = {..._modelos, ..._resultadosModelos};
    final nomes = _modelos.isEmpty ? _rotulo('semModelos') : _modelos.values.map((m)=>m.nome).join(', ');
    return ExpansionTile(title: Text(_rotulo('compativeis')),
      subtitle: Text(nomes, maxLines: 1, overflow: TextOverflow.ellipsis),
      childrenPadding: const EdgeInsets.all(12), children: [
        TextField(maxLength: 80, onChanged: (v) => _termoModelo = v,
          decoration: InputDecoration(labelText: context.t('common.search'),
            suffixIcon: IconButton(tooltip: context.t('common.search'),
              onPressed: _consultandoModelos ? null : _consultarModelos, icon: const Icon(Icons.search))),
          onSubmitted: (_) => _consultarModelos()),
        if (_consultandoModelos) const LinearProgressIndicator(),
        if (opcoes.isNotEmpty) SixWebMultiSelectField(
            label: _rotulo('compativeis'), value: nomes,
            icon: Icons.devices_outlined, allLabel: _rotulo('semModelos'),
            searchHint: context.t('common.search'), emptyLabel: _rotulo('empty'),
            enabled: !_ocupadoNaSaida, selectedValues: _modelos.keys.toSet(),
            options: [for (final m in opcoes.values) SixWebMultiSelectOption(
              value: m.id, label: m.nome, badge: _rotulo(m.global ? 'global' : 'local'))],
            onChanged: _selecionarModelos,
          ),
        Wrap(spacing: 8, children: [
          for (final m in _modelos.values)
            InputChip(label: Text(m.nome), onDeleted: _ocupadoNaSaida ? null :
              () => setState(() { _modelos.remove(m.id); _alterado = true; })),
        ]),
        TextButton.icon(icon: const Icon(Icons.add), label: Text(_rotulo('novoModelo')),
          onPressed: _consultandoModelos ? null : () => _consultarModelos(criar: true)),
      ]);
  }

  Widget _fichaDaCategoria() {
    final categoria = _categoriaSelecionadaEncontrada;
    if (categoria == null || _servicoAtual) return const SizedBox.shrink();
    final nomes = categoria.ficha(_categoriasCatalogo);
    if (nomes.isEmpty) return const SizedBox.shrink();
    return Wrap(spacing: 12, runSpacing: 8, children: [
      for (final nome in nomes)
        SizedBox(width: 260, child: TextFormField(
          key: ValueKey((categoria.id, nome, _versao, _versaoFicha)),
          initialValue: _linhas('ficha').where((s) => s.startsWith('$nome = '))
              .firstOrNull?.substring(nome.length + 3),
          maxLength: 130,
          decoration: InputDecoration(labelText: nome),
          onChanged: (valor) {
            final linhas = _linhas('ficha').where((s) => !s.startsWith('$nome = '));
            _extras['ficha']!.text = [...linhas, if (valor.trim().isNotEmpty) '$nome = ${valor.trim()}'].join('\n');
          },
        )),
    ]);
  }

  Widget _lista(String chave) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 8),
    child: TextFormField(
      onChanged: chave == 'ficha' ? (_) => setState(() => _versaoFicha++) : null,
      controller: _extras[chave], minLines: 1, maxLines: 5,
      decoration: InputDecoration(labelText: _rotulo(chave),
        helperText: _rotulo(chave == 'ficha' ? 'linhasFicha' : 'linhas'),
        helperMaxLines: 3, errorMaxLines: 3),
      validator: (_) => _erroExtras(chave),
    ),
  );

  Future<void> _recuperar() async {
    try {
      final lista = await _produtoService.catalogo('rascunhos') as List;
      if (!mounted || _alterado || _ocupadoNaSaida) return;
      if (lista.isEmpty) { _notificar('drafts.empty'); return; }
      await _abrirRascunhos(lista);
    } on Exception { _notificar('retry'); }
  }
  int? _versao;
  bool _conflitoRevisado=false;
  ProdutoModel? _recarregado;
  String? _rascunho;
  String? _erroSku;
  List<dynamic>? _nomeIgual;
  final _focoSku = FocusNode();
  final _focoNome = FocusNode();
  bool get _servicoAtual => _tipoSelecionado == 'SERVICO';
  bool _pode(String acao) => permiteCatalogo(context, acao);
  bool get _custoEditavel => _pode('CUSTO_VER') && _pode('CUSTO_EDITAR');
  String _rotulo(String chave) => context.t('six.$chave');

  void _notificar(String chave) {
    if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(_rotulo(chave))));
  }

  Future<void> _iniciarCatalogo() async {
    _progressivo = !_servicoAtual;
    if (_progressivo) {
      _tipoCadastro = 'COMPLETO';
      if (!_isModoEdicao && _unidadeMedidaController.text.isEmpty) {
        _unidadeMedidaController.text = 'UN';
      }
    }
    _jornadaIniciada = _progressivo || widget.produtoParaEdicao != null;
    _seletorTipoCadastroExpandido = !_jornadaIniciada;
    _avancado = _cadastroCompleto;
    _versao = _isModoEdicao ? widget.produtoParaEdicao?.versaoCatalogo ?? 0 : null;
    _herdar = widget.produtoParaEdicao?.herdarRegras ?? true;
    _focoSku.addListener(() {
      if (!_focoSku.hasFocus) _verificarSku();
    });
    _focoNome.addListener(() async {
      final nome = _nomeProdutoController.text.trim();
      if (_focoNome.hasFocus || nome.isEmpty) {
        if (mounted && _nomeIgual != null) setState(() => _nomeIgual = null);
        return;
      }
      final tipo = _tipoSelecionado;
      try {
        final itens = await _produtoService.catalogo('nomes', consulta: {'nome': nome, 'tipo': tipo}) as List;
        if (!mounted || tipo != _tipoSelecionado || _focoNome.hasFocus || nome != _nomeProdutoController.text.trim()) return;
        final outros = itens.where((p) => p['_id'] != _produtoEmEdicaoId);
        setState(() => _nomeIgual = outros.isEmpty ? null : outros.toList());
      } on Exception { /* O aviso de nome é opcional. */ }
    });
    try {
      if (_isModoEdicao && !_servicoAtual) {
        final acesso = await _produtoService.catalogo('estoque/acesso');
        if (!mounted) return;
        setState(() {
          _podeAjustar = acesso is Map && acesso['movimentar']==true;
          _podeConsultar = acesso is Map && acesso['consultar']==true;
        });
      }
      final regras = await _produtoService.catalogo('regras');
      if (!mounted) return;
      setState(() {
        for (final k in ['exigirMarca', 'exigirGtin', 'exigirCategoria']) {
          if (regras[k] == true) _obrigatorios.add(k);
        }
        _limites = regras['limites'] == true;
        _estoquePadrao=regras['estoque']==true;
        _negativoPadrao=regras['negativo']==true;
        _fracaoPadrao=regras['fracionada']==true;
        if (_herdar) {
          _controlaEstoque = regras['estoque'] == true;
          _permiteVendaFracionada = regras['fracionada'] == true;
          _permiteEstoqueNegativo = regras['negativo'] == true;
        }
      });
    } on Exception {
      if (mounted) _notificar('retry');
    }
  }

  Future<bool> _verificarSku() async {
    final sku = _codigoInternoController.text.trim();
    if (sku.isEmpty || sku == widget.produtoParaEdicao?.sku) return true;
    try {
      final erro = await _produtoService.consultarCodigo(sku, _tipoSelecionado)
          .timeout(const Duration(seconds: 4));
      if (!mounted || sku != _codigoInternoController.text.trim()) return false;
      setState(() => _erroSku = erro == null ? null : erro.nomeProduto == null
          ? context.t('productCode.duplicate')
          : context.t('productCode.duplicateNamed').replaceAll('{nome}', erro.nomeProduto!));
      if (!_confirmandoSaida && erro?.restaurarId != null) await oferecerRestauracao(erro);
      return erro == null;
    } on Exception { return true; }
  }

  Widget _campoSku() => TextFormField(
    controller: _codigoInternoController, focusNode: _focoSku,
    maxLength: EntradaProduto.sku.limite,
    buildCounter: EntradaProduto.sku.contador(_codigoInternoController),
    inputFormatters: [EntradaProduto.sku.filtro(context)],
    enabled: !_isLoading,
    decoration: InputDecoration(labelText: _rotulo('sku'), errorText: _erroSku, errorMaxLines: 4,
      hintText: _rotulo('autoSku'),
      suffixIcon: IconButton(tooltip: _rotulo('autoSku'), onPressed: () => setState(() {
        _codigoInternoController.clear(); _erroSku = null; _alterado = true;
      }),
        icon: const Icon(Icons.auto_awesome_outlined))),
    validator: (s) => CodigoProduto.excedeLimite(s) ? context.t('productCode.tooLong') : null,
    onChanged: (_) => setState(() => _erroSku = null),
  );

  Widget _moverCodigo() => TextButton.icon(
    icon: const Icon(Icons.arrow_forward), label: Text(_rotulo('move')),
    onPressed: () => setState(() {
      _codigoInternoController.text = campoCodigo.text.trim();
      campoCodigo.clear();
      codigoAlterado('');
      _erroSku = null;
      _alterado = true;
      _focoSku.requestFocus();
    }),
  );

  double? _numero(TextEditingController c) =>
      ProdutoCadastroFormUtils.tryParseDecimal(c.text, numberFormat: _numberFormat());

  Widget _valor(TextEditingController c, String chave, {bool dinheiro = true, bool habilitado = true}) {
    final entrada = dinheiro ? EntradaProduto.moeda : EntradaProduto.quantidade;
    return TextFormField(
      maxLength: dinheiro ? null : entrada.limite,
      // A máscara monetária já limita os dígitos, sem contar separadores.
      buildCounter: entrada.contador(c),
      controller: c, enabled: habilitado, keyboardType: const TextInputType.numberWithOptions(decimal: true),
      inputFormatters: dinheiro
          ? [EntradaMonetaria(_numberFormat(), aoExceder: (n) => entrada.avisar(context, n))]
          : [entrada.filtro(context)],
      decoration: InputDecoration(labelText: _rotulo(chave), hintText: dinheiro ? _decimalInputHint() : null),
      validator: (s) {
        final excesso = entrada.erro(context, c.text);
        if (excesso != null) return excesso;
        final n = _numero(c);
        if ((s ?? '').trim().isEmpty && chave != 'qty') return null;
        if (n == null || !n.isFinite || n < 0 || (chave == 'qty' && n == 0) ||
            (!dinheiro && !_permiteVendaFracionada && n != n.truncate()) ||
            (chave == 'max' && n < (_numero(_estoqueMinimoController) ?? 0))) return _rotulo('invalid');
        return null;
      });
  }

  Future<bool> _confirmarFoto(String url) async=>await showSixWebAnimatedDialog<bool>(context:context,
    builder:(ctx)=>SixWebCatalogDialog(
        icon: const Icon(Icons.image_outlined),
        scrollable:true,title:Text(_rotulo('confirmPhoto')),
      content:SixCachedNetworkImage(imageUrl: url,height:230,fit:BoxFit.contain,errorBuilder:(_,__,___)=>const Icon(Icons.broken_image_outlined)),
      actions:[
        TextButton(onPressed:()=>Navigator.pop(ctx),child:Text(_rotulo('cancel'))),
        FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:Text(_rotulo('apply')))]))??false;

  Widget _revisarEtapas() => Column(children: [
    if (!_cadastroCompleto && _avancado)...[
      Text(_rotulo('advanced')),
      TextButton(onPressed:()=>setState((){_tipoCadastro='COMPLETO';_etapaAtual=2;_revisando=true;}),
        child:Text(_rotulo('reviewAdvanced'))),
    ],
    Wrap(spacing:8,children:[
      for(final melhoria in _qualidadeCadastro.melhorias)ActionChip(
        label:Text(_rotuloMelhoria(melhoria.criterio)),
        onPressed:()=>setState((){
          _revisando=true;
          _etapaAtual=switch(melhoria.criterio){
            CriterioQualidadeCadastroProduto.preco || CriterioQualidadeCadastroProduto.estoque=>1,
            CriterioQualidadeCadastroProduto.regrasOperacionais=>_cadastroCompleto?2:0,
            CriterioQualidadeCadastroProduto.dadosFiscais=>_cadastroCompleto?3:0,
            _=>0,
          };
        })),
    ]),
    if (_precoVendaController.text.isEmpty) Text(_rotulo('noPrice')),
    if (_pode('CUSTO_VER') && _valorCustoController.text.isEmpty) Text(_rotulo('noCost')),
    if (_pode('CUSTO_VER') && (_numero(_precoVendaController) ?? double.infinity) < (_numero(_valorCustoController) ?? 0))
      Text(_rotulo('below')),
    for (int etapa = 0; etapa < _totalEtapas - 1; etapa++)
      SixWebCatalogCard(child: ListTile(
          leading: Icon(switch (etapa) {
            0 => Icons.inventory_2_outlined,
            1 => Icons.sell_outlined,
            2 => Icons.tune,
            _ => Icons.receipt_long_outlined,
          }, color: WebThemeTokens.of(context).info),
        title: Text(_rotulosEtapas[etapa]),
        subtitle: etapa == 0 ? Text(_nomeProdutoController.text) : etapa == 1 ? Text(_precoVendaController.text.isEmpty ? _rotulo('noPrice') : _precoVendaController.text) : null,
        trailing: IconButton(tooltip: _rotulo('edit'), icon: const Icon(Icons.edit_outlined),
            onPressed: () => setState(() { _revisando = true; _etapaAtual = etapa; })),
      )),
  ]);

  final _abertos = <String>{};
  int _revisaoErro = 0;
  Widget _expansivel(String chave, Widget conteudo) => SixWebCatalogCard(child: ExpansionTile(
    shape: const Border(),
    collapsedShape: const Border(),
    key: ValueKey((chave, _revisaoErro)), maintainState: true,
    initiallyExpanded: _abertos.contains(chave),
    onExpansionChanged: (aberto) {
      if (aberto) { _abertos.add(chave); } else { _abertos.remove(chave); }
    },
      title: Text(context.t(chave)),subtitle:Text(chave.contains('fiscal')?
        [_ncmController.text,_cfopController.text,_cestController.text].where((s)=>s.isNotEmpty).join(' · '):_rotulo('rulesSummary')),
      children: [conteudo]));

  void _herdarPadroes(bool valor)=>setState((){
    _alterado=true;
    _herdar=valor;
    if(valor){
      _controlaEstoque=_estoquePadrao;
      _permiteVendaFracionada=_fracaoPadrao;
      _permiteEstoqueNegativo=_negativoPadrao;
    }
  });

  Widget _regrasDoItem(Widget card) => Column(children: [
    SwitchListTile(title: Text(_rotulo('inherited')), value: _herdar,
        onChanged: !_pode('REGRAS_PRODUTO') ? null : _herdarPadroes),
    if(!_herdar && _pode('REGRAS_PRODUTO'))TextButton(onPressed:()=>_herdarPadroes(true),child:Text(_rotulo('restoreRules'))),
    if (!_herdar) AbsorbPointer(absorbing: !_pode('REGRAS_PRODUTO'), child: card),
    SwitchListTile(title: Text(context.t('produto.web.specialCommissionTitle')),
        value: _produtoTemComissaoEspecial,
        onChanged: (v) => setState(() => _produtoTemComissaoEspecial = v)),
    if (_produtoTemComissaoEspecial) _valor(_valorComissaoController, 'commission'),
  ]);

  Future<bool> _confirmarInativacao() async {
    final anterior = widget.produtoParaEdicao;
    if (anterior == null || _ativo || !anterior.ativo) return true;
    final saldo = anterior.objEntradaSaidaProduto?.fold<double>(0, (s, m) => s + m.quantidade) ?? 0;
    if (saldo == 0) return true;
    return await showSixWebAnimatedDialog<bool>(context: context, builder: (ctx) => SixWebCatalogDialog(
        icon: const Icon(Icons.pause_circle_outline),
      title: Text(_rotulo('inactivate')), content: Text(numeroCatalogo(saldo, _numberFormat())),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(_rotulo('cancel'))),
        FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(_rotulo('applyStatus'))),
      ])) ?? false;
  }

  Map<String, TextEditingController> get _campos => {
    'nome': _nomeProdutoController, 'codigo': campoCodigo, 'sku': _codigoInternoController,
    'modelo': _modeloProdutoController, 'grupo': _grupoProdutoController, 'garantia': _tempoGarantiaController,
    'unidade': _unidadeMedidaController, 'min': _estoqueMinimoController, 'max': _estoqueMaximoController,
    'preco': _precoVendaController, 'quantidade': _quantidadeEntradaController,
    if (_custoEditavel) 'custo': _valorCustoController,
    'comissao': _valorComissaoController, 'descricao': _descricaoController,
    'marca': _marcaController, 'fabricante': _fabricanteController,
    'minVenda': _quantidadeMinimaVendaController, 'ncm': _ncmController,
    'cest': _cestController, 'cfop': _cfopController, 'origem': _origemMercadoriaController,
    'icms': _cstIcmsController, 'csosn': _csosnController, 'pis': _cstPisController,
    'cofins': _cstCofinsController,
  };

  // Rascunhos, leitura e valores calculados podem ignorar os formatadores.
  bool _validarTamanhos() {
    final erro = EntradaProduto.excesso(_campos, servico: _servicoAtual);
    if (erro == null) return true;
    setState(() {
      if (erro.completo) {
        _tipoCadastro = 'COMPLETO';
        _avancado = true;
      }
      _etapaAtual = erro.etapa;
      if (_etapaAtual >= 2) {
        _abertos.add(_etapaAtual == 2
            ? 'produto.journey.operationalRulesTitle'
            : 'produto.journey.fiscalTitle');
        _revisaoErro++;
      }
    });
    erro.regra.avisar(context, erro.total);
    return false;
  }

  bool _confirmandoSaida = false;
  Timer? _timerRascunho;
  bool _salvandoRascunho = false;
  String? _ultimoRascunho;
  bool _falhaRascunho = false;
  bool _conflitoRascunho = false;
  String? _revisaoRascunho;

  // Rascunho automático nunca cadastra um produto nem altera um existente.
  Future<void> _autoGuardar() async {
    if (!mounted || !_progressivo || _isModoEdicao || _saiu ||
        _confirmandoSaida || _ocupadoNaSaida || _conflitoRascunho ||
        widget.onCriado != null || ModalRoute.of(context)?.isCurrent != true ||
        _nomeProdutoController.text.trim().isEmpty || (_rascunho == null && !_temMudancas) ||
        EntradaProduto.excesso(_campos, servico: _servicoAtual) != null) return;
    final assinatura = _estadoRascunho();
    if (assinatura == _ultimoRascunho) return;
    setState(() => _salvandoRascunho = true);
    try {
      await _guardar(_nomeProdutoController.text.trim(), automatico: true);
      if (!mounted) return;
      _ultimoRascunho = assinatura;
      _alterado = true;
      _falhaRascunho = false;
    } on ConflitoVersao {
      _conflitoRascunho = true;
      _rascunho = null;
      _revisaoRascunho = null;
      _falhaRascunho = true;
    } catch (_) {
      _falhaRascunho = true;
    } finally {
      if (mounted) setState(() => _salvandoRascunho = false);
    }
  }

  String _estadoRascunho() => jsonEncode([
    _dadosCadastro(), _secaoProduto,
    _imagensParaEnvio.map((i) => i.toJson()).toList(),
  ]);

  Widget _estadoDoRascunho() {
    if (!_salvandoRascunho && _ultimoRascunho == null && !_falhaRascunho) {
      return const SizedBox.shrink();
    }
    return Semantics(liveRegion: true, child: Text(context.t(
      _salvandoRascunho ? 'produto.sections.draftSaving' :
      _conflitoRascunho ? 'produto.sections.draftConflict' :
      _falhaRascunho ? 'produto.sections.draftFailed' :
      'produto.sections.draftSaved')));
  }
  late String _estadoInicial;
  late List<ProdutoImagemModel> _fotosIniciais;

  bool get _ocupadoNaSaida => _isLoading || _salvandoRascunho ||
      _imagemSlots.any((slot) => slot.isLoading);

  Map<String, dynamic> _dadosCadastro() => {
      'modelos': _modelos.values.map((m) => m.toJson()).toList(),
      'composicao': _kit.rascunho(),
      if (_comGrade) 'grade': _grade.toJson(),
      'extras': _extras.map((k, v) => MapEntry(k, v.text)),
      'campos': _campos.map<String, String>((k, v) => MapEntry(k, v.text)),
      'ativo': _ativo, 'favorito': _favorito, 'catalogo': _disponivelParaCatalogo,
      'modo': _tipoCadastro, 'avancado':_avancado, 'categoria': _categoriaSelecionadaId,
      'categoriaNome': _categoriaSelecionadaNome, 'unidade': _categoriaUnidadeMedida,
      'entrada': _entrada, 'herdar': _herdar, 'comissao': _produtoTemComissaoEspecial,
      'estoque': _controlaEstoque, 'fracao': _permiteVendaFracionada,
      'negativo': _permiteEstoqueNegativo, 'alterar': _podeAlterarValorNaHora,
  };

  // Trocar de etapa ou receber as regras padrão do comércio não é uma edição.
  String _estadoAtual() {
    final dados = _dadosCadastro()
      ..remove('categoriaNome')
      ..remove('avancado')
      ..['tipo'] = _tipoSelecionado;
    final campos = dados['campos'] as Map<String, String>;
    campos.updateAll((_, valor) => valor.trim());
    if (!_isModoEdicao && _rascunho == null) dados.remove('modo');
    if (_herdar) {
      dados.removeWhere((k, _) => const {'estoque', 'fracao', 'negativo'}.contains(k));
    }
    return jsonEncode(dados);
  }

  void _marcarInicio() {
    _estadoInicial = _estadoAtual();
    _fotosIniciais = _imagensParaEnvio;
  }

  bool get _temMudancas {
    // Um produto duplicado já começa preenchido e ainda não foi persistido.
    if (_conflitoRevisado || (!_isModoEdicao && _rascunho == null &&
        widget.produtoParaEdicao != null && _campos['nome']!.text.trim().isNotEmpty)) {
      return true;
    }
    if (_estadoInicial != _estadoAtual()) return true;
    final fotos = _imagensParaEnvio;
    if (fotos.length != _fotosIniciais.length) return true;
    for (var i = 0; i < fotos.length; i++) {
      if (!identical(fotos[i], _fotosIniciais[i])) return true;
    }
    return false;
  }

  Future<void> _guardar(String nome, {bool automatico = false}) async {
    if (!mounted || _isModoEdicao || (!automatico && _ocupadoNaSaida) || nome.isEmpty) {
      throw StateError('draft.unavailable');
    }
    if (!automatico && _nomeProdutoController.text.trim() != nome) _nomeProdutoController.text = nome;
    if (!automatico && !_validarTamanhos()) throw StateError('draft.invalid');
    await _guardarOriginais();
    final dados = _dadosCadastro()
      ..['secaoProduto'] = _secaoProduto
      ..['imagens'] = _imagensParaEnvio.map((i) => i.toJson()).toList();
    final resposta = await _produtoService.catalogo('rascunhos', metodo: 'POST', dados: {
      'id': _rascunho, 'tipo': _tipoSelecionado, 'etapa': _etapaAtual,
      if (_rascunho != null && _revisaoRascunho != null) 'revisao': _revisaoRascunho,
      'nome': nome, 'dados': jsonEncode(dados),
      'restrito': _grade.temCusto || (_custoEditavel && _valorCustoController.text.isNotEmpty),
    });
    final id = resposta['id'];
    if (id is! String || id.isEmpty) throw StateError('draft.missingId');
    _rascunho = id;
    _revisaoRascunho = resposta['revisao'] as String?;
    _conflitoRascunho = false;
  }

  Future<void> _abrirRascunhos(List<dynamic> lista) async {
    try {
      if (!mounted) return;
      final id = await mostrarRascunhosProduto(
        context: context,
        lista: lista,
        excluir: (id) async {
          await _produtoService.catalogo('rascunhos/$id', metodo: 'DELETE');
        },
      );
      if (id == null || !mounted) return;
      final r = await _produtoService.catalogo('rascunhos/$id');
      if (!mounted) return;
      final d = jsonDecode(r['dados']);
      if (widget.onCriado != null && d['grade'] != null) {
        _notificar('gradeFormat');
        return;
      }
      _modelos.clear();
      for (final dados in (d['modelos'] as List? ?? const []).whereType<Map>()) {
        final item = ModeloCompativel.fromJson(dados);
        _modelos[item.id] = item;
      }
      _kit.recuperar(d['composicao']);
      _grade.recuperar(d['grade']);
      _versaoFicha++;
      for (final campo in _extras.entries) {
        campo.value.text = d['extras']?[campo.key] ?? '';
      }
      final campos = _campos;
      for (final entry in campos.entries) { entry.value.text = d['campos'][entry.key] ?? ''; }
      setState(() {
        _rascunho = id;
        _revisaoRascunho = r['revisao'] as String? ?? '';
        _conflitoRascunho = false;
        _tipoSelecionado = r['tipo'];
        _tipoCadastro = _progressivo ? 'COMPLETO' : d['modo'];
        _avancado = _cadastroCompleto || d['avancado']==true;
        _etapaAtual = _progressivo ? 0 : r['etapa'];
        final secao = d['secaoProduto'];
        _secaoProduto = secao is int && secao >= 0 && secao < 7 ? secao : 0;
        _jornadaIniciada = true;
        _seletorTipoCadastroExpandido = false;
        _ativo = d['ativo']; _favorito = d['favorito']; _disponivelParaCatalogo = d['catalogo'];
        _entrada = d['entrada'] && _pode('ESTOQUE_INICIAL');
        _herdar = d['herdar'] || !_pode('REGRAS_PRODUTO');
        _controlaEstoque = d['estoque']; _permiteVendaFracionada = d['fracao'];
        _permiteEstoqueNegativo = d['negativo']; _podeAlterarValorNaHora = d['alterar'];
        _produtoTemComissaoEspecial = d['comissao'];
        _categoriaUnidadeMedida = d['unidade'];
        _categoriaSelecionadaId = d['categoria']; _categoriaSelecionadaNome = d['categoriaNome'];
        final fotos = d['imagens'] as List;
        for (int i = 0; i < _imagemSlots.length; i++) {
          _imagemSlots[i].image = i < fotos.length ? ProdutoImagemModel.fromJson(fotos[i]) : null;
        }
        _alterado = false;
      });
      _marcarInicio();
      _ultimoRascunho = _estadoRascunho();
      _falhaRascunho = false;
      if (_progressivo) WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _irParaSecao(_secaoProduto);
      });
      _carregarCategoriasCatalogo();
    } on Exception { _notificar('retry'); }
  }

  Future<void> _sair({bool direto = false}) async {
    if (_saiu || _confirmandoSaida || _ocupadoNaSaida) return;
    if (direto && !_validarTamanhos()) return;
    _confirmandoSaida = true;
    try {
      if (direto || _temMudancas) {
        FocusScope.of(context).unfocus();
        final sair = await confirmarSaidaProduto(
          context: context,
          web: true,
          nome: _nomeProdutoController.text,
          etapa: _progressivo ? _secoesProduto[_secaoProduto] : _rotulosEtapas[_etapaAtual],
          rotuloNome: _servicoAtual ? _rotulo('serviceName') : context.t('six.exit.name'),
          direto: direto,
          salvar: _isModoEdicao ? null : (nome) async {
            try {
              await _guardar(nome);
            } on ConflitoVersao {
              _conflitoRascunho = true;
              _falhaRascunho = true;
              _rascunho = null;
              _revisaoRascunho = null;
              if (mounted) setState(() {});
              rethrow;
            }
          },
          descartar: _rascunho == null ? null : () async {
            final id = _rascunho;
            if (id == null) return;
            await _produtoService.catalogo('rascunhos/$id', metodo: 'DELETE',
              consulta: _revisaoRascunho == null ? null : {'revisao': _revisaoRascunho!});
            _rascunho = null;
            _ultimoRascunho = null;
          },
        );
        if (!mounted || !sair) return;
      }
      if (mounted) {
        _saiu = true;
        Navigator.of(context).pop(false);
      }
    } finally {
      _confirmandoSaida = false;
    }
  }

  Future<void> _sucesso(ProdutoModel produto, {required bool fechar}) async {
    if (_rascunho != null) {
      try { await _produtoService.catalogo('rascunhos/$_rascunho', metodo: 'DELETE',
        consulta: _revisaoRascunho == null ? null : {'revisao': _revisaoRascunho!}); }
      on Exception { _notificar('retry'); }
    }
    if (!mounted) return;
    if (!fechar && widget.onCriado == null && !_isModoEdicao) {
      final acao = await showSixWebAnimatedDialog<String>(context: context, barrierDismissible: false,
          builder: (ctx) => SixWebCatalogDialog(accent: WebThemeTokens.of(ctx).success, scrollable: true, icon: const Icon(Icons.check_circle_outline),
            title: Text(_rotulo('saved')), content: Text(produto.nomeProduto), actions: [
              TextButton(onPressed: () => Navigator.pop(ctx,'again'), child: Text(_rotulo('again'))),
              TextButton(onPressed: () => Navigator.pop(ctx,'view'), child: Text(_rotulo('view'))),
              FilledButton(onPressed: () => Navigator.pop(ctx,'done'), child: Text(_rotulo('done'))),
            ]));
      if (!mounted) return;
      if (acao == 'view') {
        await showSixWebAnimatedDialog<void>(context: context, builder: (ctx) => SixWebCatalogDialog(
        icon: const Icon(Icons.inventory_2_outlined),
          scrollable: true, title: Text(produto.nomeProduto),
          content: Text([produto.sku, produto.codigoDeBarras, _unidadeMedidaController.text,
              _precoVendaController.text, _quantidadeEntradaController.text].where((s) => s.isNotEmpty).join('\n')),
          actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: Text(_rotulo('done')))]));
      }
      if (acao == 'again') {
        _modelos.clear();
        _kit.recuperar(null);
        _resultadosModelos.clear();
        _buscaFoto.clear();
        for (final campo in [..._campos.values, ..._extras.values]) { campo.clear(); }
        if (_progressivo) _unidadeMedidaController.text = 'UN';
        for (final slot in _imagemSlots) { slot.reset(); }
        codigoAlterado('');
        setState(() {
          _rascunho = null; _revisaoRascunho = null; _conflitoRascunho = false; _ultimoRascunho = null; _falhaRascunho = false; _secaoProduto = 0; _etapaAtual = 0; _entrada = false; _ativo = true;
          _favorito = false; _disponivelParaCatalogo = false; _produtoTemComissaoEspecial = false;
          _categoriaSelecionadaId = null; _categoriaSelecionadaNome = null;
          _nomeIgual = null; _erroSku = null; _herdar = true; _revisando = false;
          _alterado = false; _avancado = _cadastroCompleto;
        });
        _marcarInicio();
        return;
      }
    }
    if (mounted) { _saiu = true; Navigator.of(context).pop(true); }
  }

  Widget _estoqueCatalogo() => Column(
    crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (!_servicoAtual && _kit.simples && _controlaEstoque && (_limites || (!_isModoEdicao && _pode('ESTOQUE_INICIAL')))) ...[
        const SizedBox(height: 16),
        _buildSectionCard(context: context,
          title: _rotulo('stock'), subtitle: _rotulo('reference'), icon: Icons.inventory_2_outlined,
          child: Column(children: [
            if (!_isModoEdicao && _pode('ESTOQUE_INICIAL')) ...[
              SwitchListTile.adaptive(contentPadding: EdgeInsets.zero, value: _entrada,
                  title: Text(_rotulo('initial')), onChanged: (v) => setState(() { _alterado=true;_entrada = v; })),
              if (_entrada) _valor(_quantidadeEntradaController,'qty',dinheiro: false),
            ],
            if (_limites) Wrap(spacing: 14, runSpacing: 14, children: [
              SizedBox(width: 260, child: _valor(_estoqueMinimoController,'min',dinheiro: false)),
              SizedBox(width: 260, child: _valor(_estoqueMaximoController,'max',dinheiro: false)),
            ]),
          ])),
      ],
  ]);

  Widget _comercialCatalogo({bool incluirEstoque = true}) {
    final ver = _pode('CUSTO_VER');
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      _buildSectionCard(context: context,
        title: _rotulo('pricing'), subtitle: _rotulo('commercial'), icon: Icons.sell_outlined,
        child: Wrap(runSpacing: 14, spacing: 14, crossAxisAlignment: WrapCrossAlignment.center, children: [
          SizedBox(width: 260, child: _valor(_precoVendaController, _servicoAtual ? 'servicePrice' : 'price')),
          if (ver) SizedBox(width: 260, child: _valor(_valorCustoController,
              _servicoAtual ? 'serviceCost' : 'cost', habilitado: _custoEditavel)),
          if (ver) OutlinedButton.icon(onPressed: () =>
              calcularPreco(context, _valorCustoController, _precoVendaController, _numberFormat()),
              icon: const Icon(Icons.calculate_outlined), label: Text(_rotulo('calc'))),
          if (ver) ProdutoMarkup(custo: _valorCustoController, venda: _precoVendaController, formato: _numberFormat()),
          if (ver && widget.produtoParaEdicao?.margemReduzida == true)
            Chip(label: Text(_rotulo('reduced'))),
        ])),
      if (incluirEstoque) _estoqueCatalogo(),
      const SizedBox(height: 16),
      _buildSectionCard(context: context,
        title: _rotulo('availability'), subtitle: _tipoLabel(_tipoSelecionado), icon: Icons.visibility_outlined,
        child: Column(children: [
          SwitchListTile.adaptive(value: _ativo, title: Text(_rotulo(_servicoAtual ? 'enabledService' : 'enabled')),
              onChanged: (v) => setState(() { _alterado=true;_ativo = v; })),
          SwitchListTile.adaptive(value: _podeAlterarValorNaHora, title: Text(_rotulo('changeAtSale')),
              onChanged: (v) => setState(() => _podeAlterarValorNaHora = v)),
          _buildTextField(context: context, controller: _tempoGarantiaController, label: _rotulo('warranty')),
        ])),
    ]);
  }

  @override
  void initState() {
    super.initState();
    _qualidadeListenable = Listenable.merge(<Listenable>[
      _nomeProdutoController,
      _codigoBarrasController,
      _grupoProdutoController,
      _precoVendaController,
      _estoqueMinimoController,
      _estoqueMaximoController,
      _descricaoController,
      _codigoInternoController,
      _marcaController,
      _fabricanteController,
      _unidadeMedidaController,
      _ncmController,
      _cestController,
      _cfopController,
      _origemMercadoriaController,
      _cstIcmsController,
      _csosnController,
      _cstPisController,
      _cstCofinsController,
    ]);
    _tipoSelecionado = widget.tipoInicial;
    final acesso = context.read<ColaboradorAutorizacoesProvider?>();
    if (!_isModoEdicao &&
        acesso != null &&
        !acesso.podeCadastrarTipo(_tipoSelecionado)) {
      if (acesso.podeCadastrarServico) _tipoSelecionado = 'SERVICO';
      if (acesso.podeCadastrarProduto) _tipoSelecionado = 'PRODUTO';
    }
    _preencherCamposSeModoEdicao();
    _iniciarCatalogo();
    _marcarInicio();
    if (_progressivo) _restaurarMenuProduto();
    _timerRascunho = Timer.periodic(const Duration(seconds: 15), (_) => _autoGuardar());
    carregarUnidades();
    _carregarCategoriasCatalogo();
    _nomeProdutoController.addListener(_onCamposSugestoesAlterados);
    _grupoProdutoController.addListener(_onCamposSugestoesAlterados);
    _modeloProdutoController.addListener(_onCamposSugestoesAlterados);
    _tempoGarantiaController.addListener(_onCamposSugestoesAlterados);
    if (_camposMinimosParaSugestao) {
      _onCamposSugestoesAlterados();
    }
  }

  @override
  void dispose() {
    _timerRascunho?.cancel();
    _preferenciaCadastroWeb.dispose();
    _conteudoDigital.dispose();
    _debounceSugestoesTimer?.cancel();
    _sugestoesHttpClient?.close();
    _focoSku.dispose();
    _focoNome.dispose();
    _nomeProdutoController.removeListener(_onCamposSugestoesAlterados);
    _grupoProdutoController.removeListener(_onCamposSugestoesAlterados);
    _modeloProdutoController.removeListener(_onCamposSugestoesAlterados);
    _tempoGarantiaController.removeListener(_onCamposSugestoesAlterados);
    _codigoBarrasController.dispose();
    _nomeProdutoController.dispose();
    _grupoProdutoController.dispose();
    _tempoGarantiaController.dispose();
    _modeloProdutoController.dispose();
    _estoqueMaximoController.dispose();
    _estoqueMinimoController.dispose();
    _precoVendaController.dispose();
    _valorComissaoController.dispose();
    _quantidadeEntradaController.dispose();
    _valorCustoController.dispose();
    _descricaoController.dispose();
    _codigoInternoController.dispose();
    for (final campo in _extras.values) { campo.dispose(); }
    _buscaFoto.dispose();
    _marcaController.dispose();
    _fabricanteController.dispose();
    _unidadeMedidaController.dispose();
    _quantidadeMinimaVendaController.dispose();
    _ncmController.dispose();
    _cestController.dispose();
    _cfopController.dispose();
    _origemMercadoriaController.dispose();
    _cstIcmsController.dispose();
    _csosnController.dispose();
    _cstPisController.dispose();
    _cstCofinsController.dispose();
    super.dispose();
  }

  InputDecoration _inputDecoration(
    BuildContext context,
    String label, {
    String? hintText,
    Widget? suffixIcon,
  }) {
    final ThemeData theme = Theme.of(context);
    final WebThemeTokens tokens = WebThemeTokens.of(context);

    return InputDecoration(
      labelText: label,
      hintText: hintText,
      suffixIcon: suffixIcon,
      filled: true,
      fillColor: tokens.inputBackground,
      hintStyle: theme.textTheme.bodyMedium?.copyWith(color: tokens.mutedText),
      labelStyle: theme.textTheme.bodyMedium?.copyWith(
        color: tokens.secondaryText,
        fontWeight: FontWeight.w700,
      ),
      floatingLabelStyle: theme.textTheme.bodyMedium?.copyWith(
        color: tokens.info,
        fontWeight: FontWeight.w800,
      ),
      suffixIconColor: tokens.secondaryText,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 16),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: tokens.cardBorder),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: tokens.selectedBorder, width: 1.4),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: tokens.danger),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: tokens.danger, width: 1.4),
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: tokens.cardBorder),
      ),
    );
  }

  Widget _buildTextField({
    required BuildContext context,
    required TextEditingController controller,
    required String label,
    String? hintText,
    TextInputType keyboardType = TextInputType.text,
    bool requiredField = false,
    bool codigoProduto = false,
    int maxLines = 1,
  }) {
    final entrada = EntradaProduto.doCampo(_campos, controller);
    return TextFormField(
      controller: controller,
      maxLength: entrada.limite,
      buildCounter: EntradaPessoa.contador,
      inputFormatters: entrada.integral ? [entrada.filtro(context)] : null,
      keyboardType: keyboardType,
      maxLines: maxLines,
      focusNode: codigoProduto ? focoCodigo : controller == _nomeProdutoController ? _focoNome : null,
      onChanged: codigoProduto ? (s) { codigoAlterado(s); setState(() {}); } : null,
      decoration: _inputDecoration(context, label, hintText: hintText)
          .copyWith(
            errorText: codigoProduto ? erroCodigo : null,
            errorMaxLines: 5,
            suffixIcon: codigoProduto && consultandoCodigo
                ? const Padding(
                    padding: EdgeInsets.all(14),
                    child: SizedBox.square(
                      dimension: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  )
                : null,
          ),
      autovalidateMode: codigoProduto ? AutovalidateMode.onUserInteraction : null,
      validator: (value) {
        final excesso = entrada.erro(context, value ?? '');
        if (excesso != null) return excesso;
        if (codigoProduto && (value ?? '').trim().isNotEmpty &&
            value != codigoOriginal && !gtinValido(value!.trim())) return _rotulo('badCode');
        if (codigoProduto && CodigoProduto.excedeLimite(
          value, original: widget.produtoParaEdicao?.codigoDeBarras,
        )) {
          return context.t('productCode.tooLong');
        }
        if (requiredField && (value == null || value.trim().isEmpty)) {
          return _t('common.required', 'Campo obrigatório');
        }
        return null;
      },
    );
  }

  bool get _camposMinimosParaSugestao {
    return _nomeProdutoController.text.trim().isNotEmpty &&
        (_tipoSelecionado == ProdutoCadastroFormUtils.tipoProduto ||
            _tipoSelecionado == ProdutoCadastroFormUtils.tipoServico);
  }

  void _onCamposSugestoesAlterados() {
    _debounceSugestoesTimer?.cancel();

    if (mounted && (_isSugestoesLoading || _jaBuscouSugestoes || _imagensSugeridas.isNotEmpty)) {
      _sugestoesRequestId++;
      _sugestoesHttpClient?.close();
      _sugestoesHttpClient = null;
      setState(() {
        _isSugestoesLoading = false;
        _jaBuscouSugestoes = false;
        _erroSugestoes = null;
        _imagensSugeridas = const <ImagemSugestao>[];
      });
      return;
    }

  }

  ImagemSugestaoRequest? _montarRequisicaoSugestao() {
    if (!_camposMinimosParaSugestao) {
      return null;
    }

    final String descricao = <String>[
      _tempoGarantiaController.text.trim(),
      _modeloProdutoController.text.trim(),
      _grupoProdutoController.text.trim(),
    ].where((String value) => value.isNotEmpty).join(' | ');

    return ImagemSugestaoRequest(
      titulo: _buscaFoto.text.trim().isEmpty ? _nomeProdutoController.text.trim() : _buscaFoto.text.trim(),
      descricao: descricao,
      categoria:
          _categoriaSelecionadaNome ?? _grupoProdutoController.text.trim(),
      tipo:
          _tipoSelecionado == ProdutoCadastroFormUtils.tipoServico
              ? 'servico'
              : 'produto',
      quantidade: 6,
    );
  }

  Future<void> _buscarSugestoesImagem({bool manual = false}) async {
    final ImagemSugestaoRequest? request = _montarRequisicaoSugestao();
    if (request == null) {
      if (manual && mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(context.t('interface.preenchaTituloETipoParaGerarSugestoes', fallback: 'Preencha título e tipo para gerar sugestões.')),
          ),
        );
      }
      return;
    }

    final int requestId = ++_sugestoesRequestId;

    _sugestoesHttpClient?.close();
    final http.Client currentClient = createHttpClient();
    _sugestoesHttpClient = currentClient;

    setState(() {
      _isSugestoesLoading = true;
      _jaBuscouSugestoes = true;
      _erroSugestoes = null;
    });

    try {
      final ImagemSugestaoResponse response = await _imagemSugestaoApiClient
          .buscarSugestoes(request, httpClient: currentClient);

      if (!mounted || requestId != _sugestoesRequestId) {
        return;
      }

      setState(() {
        _imagensSugeridas = response.imagens;
        _isSugestoesLoading = false;
      });
    } on ImagemSugestaoApiException catch (e) {
      if (!mounted || requestId != _sugestoesRequestId) {
        return;
      }
      setState(() {
        _isSugestoesLoading = false;
        _imagensSugeridas = const <ImagemSugestao>[];
        _erroSugestoes =
            'Não foi possível gerar sugestões no momento (HTTP ${e.statusCode}).';
      });
    } catch (_) {
      if (!mounted || requestId != _sugestoesRequestId) {
        return;
      }
      setState(() {
        _isSugestoesLoading = false;
        _imagensSugeridas = const <ImagemSugestao>[];
        _erroSugestoes = 'Falha ao gerar sugestões. Tente novamente.';
      });
    } finally {
      if (_sugestoesHttpClient == currentClient) {
        _sugestoesHttpClient = null;
      }
      currentClient.close();
    }
  }

  Future<void> _aplicarSugestaoEmSlot(ImagemSugestao sugestao) async {
    if(!await _confirmarFoto(sugestao.urlAlta)||!mounted)return;
    if (_lendoFoto) return;
    if (!_temSlotLivre && _slotSelecionado.image != null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            context.t('interface.voceJaAtingiuOLimiteDe5ImagensRemova', fallback: 'Você já atingiu o limite de 5 imagens. Remova uma para adicionar outra.'),
          ),
        ),
      );
      return;
    }


    final int slotIndex =
        _indicePrimeiroSlotLivre;
    setState(() {
      final slot = _imagemSlots[slotIndex];
      slot.image = ProdutoImagemModel(
        origem: 'SUGESTAO',
        nomeArquivo: 'Sugestão por IA',
        url: sugestao.urlAlta,
        urlMiniatura: sugestao.urlMiniatura,
        sugestaoId: sugestao.id,
      );
      slot.previewBytes = null;
      _alterado=true;
      _slotSelecionadoIndex = slotIndex;
    });
  }

  void _preencherCamposSeModoEdicao() {
    if (widget.produtoParaEdicao == null) {
      return;
    }

    final ProdutoModel produto = _recarregado ?? widget.produtoParaEdicao!;
    _produtoEmEdicaoId = _isModoEdicao ? produto.id : null;
    _codigoBarrasController.text = produto.codigoDeBarras;
    _nomeProdutoController.text = produto.nomeProduto;
    _tipoSelecionado = ProdutoCadastroFormUtils.normalizarTipo(
      produto.tipoProduto,
    );
    _grupoProdutoController.text = produto.objAgrupamento?.grupoDoProduto ?? '';
    _categoriaSelecionadaId = produto.objCategoria?.idCategoria;
    _categoriaSelecionadaNome = produto.objCategoria?.nomeCategoria;
    _modeloProdutoController.text =
        produto.modeloProduto.trim().isEmpty
            ? ProdutoCadastroFormUtils.modeloPadrao
            : produto.modeloProduto;
    _estoqueMinimoController.text = numeroCatalogo(produto.limiteMinimo, _numberFormat());
    _estoqueMaximoController.text = numeroCatalogo(produto.limiteMaximo, _numberFormat());
    _precoVendaController.text = produto.precoPendente ? '' : numeroCatalogo(produto.precoVenda, _numberFormat(), moeda: true);
    _valorComissaoController.text = numeroCatalogo(produto.objComissao.valorFixoDeComissaoParaEsseProduto, _numberFormat(), moeda: true);
    _produtoTemComissaoEspecial =
        produto.objComissao.produtoTemComissaoEspecial;
    _ativo = produto.ativo;
    _favorito = produto.favorito;
    _disponivelParaCatalogo = produto.disponivelParaCatalogo;
    _tipoCadastro =
        produto.tipoCadastro.toUpperCase() == 'COMPLETO'
            ? 'COMPLETO'
            : 'RESUMIDO';

    if (produto.objetoServico != null) {
      _tempoGarantiaController.text = produto.objetoServico!.tempoDaGarantia;
      _podeAlterarValorNaHora = produto.objetoServico!.podeAlterarOValorNaHora;
    }

    _valorCustoController.text = numeroCatalogo(produto.custoReferencia, _numberFormat(), moeda: true);

    final ProdutoDetalhesModel? detalhes = produto.detalhes;
    _descricaoController.text = detalhes?.descricao ?? '';
    _codigoInternoController.text = detalhes?.codigoInterno ?? '';
    _kit.editar(detalhes, _numberFormat());
    _modelos..clear()..addEntries((detalhes?.compatibilidades ?? const <ModeloCompativel>[])
        .map((m) => MapEntry(m.id, m)));
    _extras['codigos']!.text = detalhes?.codigos.join('\n') ?? '';
    _extras['referencias']!.text = detalhes?.referencias.join('\n') ?? '';
    _extras['etiquetas']!.text = detalhes?.etiquetas.join('\n') ?? '';
    _extras['ficha']!.text = detalhes?.ficha.join('\n') ?? '';
    _marcaController.text = detalhes?.marca ?? '';
    _fabricanteController.text = detalhes?.fabricante ?? '';

    final ProdutoRegrasOperacionaisModel? regras = produto.regrasOperacionais;
    _categoriaUnidadeMedida = regras?.categoriaUnidadeMedida ?? 'UNIDADE';
    _unidadeMedidaController.text = regras?.unidadeMedida ?? 'UN';
    _controlaEstoque = regras?.controlaEstoque ?? true;
    _permiteVendaFracionada = regras?.permiteVendaFracionada ?? false;
    _permiteEstoqueNegativo = regras?.permiteEstoqueNegativo ?? false;
    _quantidadeMinimaVendaController.text =
        regras == null || regras.quantidadeMinimaVenda == 0
            ? ''
            : regras.quantidadeMinimaVenda.toString();

    final ProdutoDadosFiscaisModel? fiscais = produto.dadosFiscais;
    _ncmController.text = fiscais?.ncm ?? '';
    _cestController.text = fiscais?.cest ?? '';
    _cfopController.text = fiscais?.cfop ?? '';
    _origemMercadoriaController.text = fiscais?.origemMercadoria ?? '';
    _cstIcmsController.text = fiscais?.cstIcms ?? '';
    _csosnController.text = fiscais?.csosn ?? '';
    _cstPisController.text = fiscais?.cstPis ?? '';
    _cstCofinsController.text = fiscais?.cstCofins ?? '';

    for (final slot in _imagemSlots) {
      slot.reset();
    }

    final List<ProdutoImagemModel> imagensDoProduto =
        produto.imagens ?? const <ProdutoImagemModel>[];

    for (
      int i = 0;
      i < imagensDoProduto.length && i < _imagemSlots.length;
      i++
    ) {
      _imagemSlots[i].image = imagensDoProduto[i];
    }
  }

  Future<void> _carregarCategoriasCatalogo() async {
    setState(() {
      _carregandoCategorias = true;
      _erroCategorias = null;
    });

    try {
      final CategoriaCatalogoListResponse response =
          await _categoriaApiClient.listarCategorias();

      if (!mounted) return;

      setState(() {
        _categoriasCatalogo = response.categorias;
        if(!_isModoEdicao && _categoriasCatalogo.any((c)=>c.id==_categoriaSelecionadaId&&!c.ativo)){
          _categoriaSelecionadaId=null;_categoriaSelecionadaNome=null;
        }
        _carregandoCategorias = false;
        _validarCategoriaSelecionadaComTipoAtual();
        _sincronizarNomeCategoriaSelecionada();
      });
    } on CategoriaCatalogoApiException catch (error) {
      if (!mounted) return;
      setState(() {
        _carregandoCategorias = false;
        _erroCategorias =
            '${_t('produto.web.categoryLoadHttpError', 'Erro ao carregar categorias')} '
            '(HTTP ${error.statusCode}).';
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _carregandoCategorias = false;
        _erroCategorias = _t(
          'produto.web.categoryLoadError',
          'Não foi possível carregar categorias.',
        );
      });
    }
  }

  void _sincronizarNomeCategoriaSelecionada() {
    final CategoriaCatalogoModel? categoria = _categoriaSelecionadaEncontrada;
    if (categoria != null) {
      _categoriaSelecionadaNome = categoria.nome;
    }
  }

  CategoriaCatalogoModel? get _categoriaSelecionadaEncontrada {
    return ProdutoCadastroFormUtils.encontrarCategoriaPorId(
      _categoriasCatalogo,
      _categoriaSelecionadaId,
    );
  }

  List<CategoriaCatalogoModel> get _categoriasCompativeis {
    return _categoriasCatalogo
        .where(
          (CategoriaCatalogoModel categoria) =>
              categoria.ativo || (_isModoEdicao && categoria.id == _categoriaSelecionadaId),
        )
        .where(_categoriaCompativelComTipoAtual)
        .toList(growable: false);
  }

  bool _categoriaCompativelComTipoAtual(CategoriaCatalogoModel categoria) {
    return ProdutoCadastroFormUtils.categoriaCompativelComTipo(
      categoria,
      _tipoSelecionado,
    );
  }

  void _validarCategoriaSelecionadaComTipoAtual() {
    final String? id = _categoriaSelecionadaId;
    if (id == null || id.trim().isEmpty) {
      return;
    }

    final CategoriaCatalogoModel? categoria = _categoriaSelecionadaEncontrada;
    if (categoria == null && _categoriasCatalogo.isNotEmpty) {
      _categoriaSelecionadaId = null;
      _categoriaSelecionadaNome = null;
      return;
    }

    if (categoria != null && !_categoriaCompativelComTipoAtual(categoria)) {
      _categoriaSelecionadaId = null;
      _categoriaSelecionadaNome = null;
    }
  }

  Widget _buildTipoDropdown(BuildContext context, double width) {
    final String label = _t('produto.web.typeLabel', 'Tipo');

    return SizedBox(
      width: width,
      child: _SixWebDropdownField(
        label: label,
        value: _tipoSelecionado,
        icon: Icons.inventory_2_outlined,
        tooltip: '${_t('common.select', 'Selecionar')} $label',
        options: <_SixWebDropdownOption>[
          if (_isModoEdicao ||
              (context
                      .watch<ColaboradorAutorizacoesProvider?>()
                      ?.podeCadastrarProduto ??
                  true))
            _SixWebDropdownOption(
              value: ProdutoCadastroFormUtils.tipoProduto,
              label: _t('produto.web.typeProduct', 'Produto'),
              icon: Icons.inventory_2_outlined,
            ),
          if (_isModoEdicao ||
              (context
                      .watch<ColaboradorAutorizacoesProvider?>()
                      ?.podeCadastrarServico ??
                  true))
            _SixWebDropdownOption(
              value: ProdutoCadastroFormUtils.tipoServico,
              label: _t('produto.web.typeService', 'Serviço'),
              icon: Icons.handyman_outlined,
            ),
        ],
        onSelected: (String value) {
          setState(() {
            _tipoSelecionado = ProdutoCadastroFormUtils.normalizarTipo(value);
            _validarCategoriaSelecionadaComTipoAtual();
          });
          _onCamposSugestoesAlterados();
        },
      ),
    );
  }

  Future<void> _criarCategoriaNaEdicao() async {
    if (_isLoading || _carregandoCategorias) return;
    final categoria = await showSixWebDialog<CategoriaCatalogoModel>(
      context: context,
      barrierDismissible: false,
      builder: (_) => NovaCategoriaProdutoDialog(api: _categoriaApiClient, tipo: _tipoSelecionado, pai: _categoriaSelecionadaEncontrada),
    );
    if (!mounted || categoria == null) return;
    setState(() {
      _categoriasCatalogo = [
        ..._categoriasCatalogo.where((item) => item.id != categoria.id),
        categoria,
      ];
      _categoriaSelecionadaId = categoria.id;
      _categoriaSelecionadaNome = categoria.nome;
    });
    _onCamposSugestoesAlterados();
  }

  Widget _buildCategoriaDropdown(BuildContext context, double width) {
    final List<CategoriaCatalogoModel> categorias = _categoriasCompativeis;
    final bool categoriaSelecionadaExiste = categorias.any(
      (CategoriaCatalogoModel categoria) =>
          categoria.id == _categoriaSelecionadaId,
    );
    final String? valor =
        categoriaSelecionadaExiste ? _categoriaSelecionadaId : null;
    final String label = _t('produto.web.categoryLabel', 'Categoria');

    return SizedBox(
      width: width,
      child: _SixWebDropdownField(
        label: label,
        value: valor ?? _categoriaSemCategoriaMenuId,
        icon: Icons.category_outlined,
        enabled: !_carregandoCategorias,
        placeholder:
            _carregandoCategorias
                ? _t('common.loading', 'Carregando...')
                : _t('produto.web.categoryHint', 'Selecione uma categoria'),
        showPlaceholder: _carregandoCategorias,
        errorText: _carregandoCategorias ? null : _erroCategorias,
        tooltip: '${_t('common.select', 'Selecionar')} $label',
        options: <_SixWebDropdownOption>[
          _SixWebDropdownOption(
            value: _categoriaSemCategoriaMenuId,
            label: _t('produto.web.categoryNone', 'Sem categoria'),
            icon: Icons.remove_circle_outline_rounded,
          ),
          if (_pode('CATEGORIA_CRIAR'))
            _SixWebDropdownOption(
              value: _novaCategoriaMenuId,
              label: context.t('catalogCategories.newCategory'),
              icon: Icons.add_rounded,
            ),
          ...categorias.map(
            (CategoriaCatalogoModel categoria) => _SixWebDropdownOption(
              value: categoria.id,
              label: _categoriaDisplayName(categoria),
              icon:
                  categoria.ativo
                      ? Icons.label_outline_rounded
                      : Icons.visibility_off_outlined,
            ),
          ),
        ],
        onSelected: (String selectedValue) {
          if (selectedValue == _novaCategoriaMenuId) {
            _criarCategoriaNaEdicao();
            return;
          }
          final String? value =
              selectedValue == _categoriaSemCategoriaMenuId
                  ? null
                  : selectedValue;
          setState(() {
            _categoriaSelecionadaId = value;
            final CategoriaCatalogoModel? categoria =
                _categoriaSelecionadaEncontrada;
            _categoriaSelecionadaNome = categoria?.nome;
          });
          _onCamposSugestoesAlterados();
        },
      ),
    );
  }

  ProdutoModel _montarProduto() {
    return ProdutoCadastroFormUtils.montarProduto(
      ProdutoCadastroFormData(
        id: _produtoEmEdicaoId,
        versaoCatalogo: _versao,
        herdarRegras: _herdar,
        limitesInformados: !_servicoAtual && _limites,
        ativo: _ativo,
        favorito: _favorito,
        disponivelParaCatalogo: _disponivelParaCatalogo,
        codigoDeBarras: _servicoAtual ? '' : campoCodigo.text,
        nomeProduto: _nomeProdutoController.text,
        tipoProduto: _tipoSelecionado,
        categoriaSelecionadaId: _categoriaSelecionadaId,
        categoriaSelecionadaNome: _categoriaSelecionadaNome,
        categoriaSelecionada: _categoriaSelecionadaEncontrada,
        grupoProduto: _grupoProdutoController.text,
        tempoGarantia: _tempoGarantiaController.text,
        podeAlterarValorNaHora: _podeAlterarValorNaHora,
        modeloProduto: _modeloProdutoController.text,
        estoqueMaximo: _estoqueMaximoController.text,
        estoqueMinimo: _estoqueMinimoController.text,
        precoVenda: _precoVendaController.text,
        produtoTemComissaoEspecial: _produtoTemComissaoEspecial,
        valorComissao: _valorComissaoController.text,
        quantidadeEntrada: _kit.simples && _entrada && !_servicoAtual && _controlaEstoque && _pode('ESTOQUE_INICIAL') ? _quantidadeEntradaController.text : '',
        valorCusto: _custoEditavel ? _valorCustoController.text : '',
        valorVendaEntrada: _precoVendaController.text,
        imagens: _imagensParaEnvio,
        numberFormat: _numberFormat(),
        tipoCadastro: _tipoCadastro,
        descricao: _descricaoController.text,
        entregaDigital: _kit.tipo=='DIGITAL'?_kit.entrega:null,
        estrutura: _servicoAtual ? 'SIMPLES' : _kit.tipo,
        componentes: _servicoAtual ? const [] : _kit.componentes(_numberFormat()),
        compatibilidades: _servicoAtual ? const [] : _modelos.values.toList(),
        codigos: _linhas('codigos'),
        referencias: _linhas('referencias'),
        etiquetas: _linhas('etiquetas'),
        ficha: _linhas('ficha'),
        codigoInterno: _codigoInternoController.text,
        marca: _marcaController.text,
        fabricante: _fabricanteController.text,
        categoriaUnidadeMedida: _categoriaUnidadeMedida,
        unidadeMedida: _unidadeMedidaController.text,
        controlaEstoque: _controlaEstoque,
        permiteVendaFracionada: _permiteVendaFracionada,
        permiteEstoqueNegativo: _permiteEstoqueNegativo,
        quantidadeMinimaVenda: _quantidadeMinimaVendaController.text,
        ncm: _ncmController.text,
        cest: _cestController.text,
        cfop: _cfopController.text,
        origemMercadoria: _origemMercadoriaController.text,
        cstIcms: _cstIcmsController.text,
        csosn: _csosnController.text,
        cstPis: _cstPisController.text,
        cstCofins: _cstCofinsController.text,
      ),
    );
  }

  Future<void> _selecionarFotoParaSlot(int slotIndex, {ImageSource origem = ImageSource.gallery}) async {
    if (_isLoading || _lendoFoto || slotIndex < 0 || slotIndex >= _maxImageSlots) return;
    final slot = _imagemSlots[slotIndex];
    setState(() => slot.isLoading = true);
    try {
      final arquivo = await ImagePicker().pickImage(source: origem);
      if (arquivo == null || !mounted) return;
      final imagem = await prepararFotoProduto(arquivo);
      if (!mounted) return;
      final bytes = base64Decode(imagem.imagemBase64!);
      setState(() {
        _slotSelecionadoIndex = slotIndex;
        slot.image = imagem;
        _alterado=true;
        slot.previewBytes = bytes;
      });
    } catch (_) {
      if (mounted) {
        SixTopNotice.show(
          context,
          message: context.t('produto.web.photoReadError'),
          icon: Icons.error_outline_rounded,
        );
      }
    } finally {
      if (mounted) setState(() => slot.isLoading = false);
    }
  }

  int get _livre => _imagemSlots.indexWhere((s) => s.image == null);

  Future<void> _adicionarFotos() async {
    if (_ocupadoNaSaida || _livre < 0) return;
    final inicio = _livre;
    final slot = _imagemSlots[inicio];
    setState(() => slot.isLoading = true);
    try {
      final novas = await adicionarFotos(ImagePicker(), _imagemSlots.where((s) => s.image == null).length);
      if (!mounted || novas.isEmpty) return;
      setState(() {
        for (final foto in novas) {
          final destino = _imagemSlots[_livre];
          destino.image = foto;
          destino.previewBytes = base64Decode(foto.imagemBase64!);
        }
        _slotSelecionadoIndex = inicio;
        _alterado = true;
      });
    } on FormatException {
      _notificar('fotosLimite');
    } catch (_) {
      _notificar('retry');
    } finally {
      if (mounted) setState(() => slot.isLoading = false);
    }
  }

  Future<void> _guardarOriginais() async {
    for (final slot in _imagemSlots) {
      final foto=slot.image;
      if (foto==null || foto.originalBase64==null || foto.originalId!=null) continue;
      final salva=await guardarOriginalProduto(foto,_produtoService,_servicoAtual?'SERVICO':'PRODUTO');
      if (!mounted || !identical(foto,slot.image)) throw StateError('photos.changed');
      slot.image=salva;
    }
  }

  Future<void> _ajustarFoto() async {
    if (_ocupadoNaSaida) return;
    final slot = _slotSelecionado;
    setState(() => slot.isLoading = true);
    try {
      final foto = await ajustarFotoProduto(context, slot.image!,api:_produtoService,
          tipo:_servicoAtual?'SERVICO':'PRODUTO');
      if (foto != null && mounted) {
        setState(() {
          slot.image = foto;
          slot.previewBytes = base64Decode(foto.imagemBase64!);
          _alterado = true;
        });
      }
    } catch (_) {
      _notificar('retry');
    } finally {
      if (mounted) setState(() => slot.isLoading = false);
    }
  }

  void _moverFoto(int destino) {
    if (_ocupadoNaSaida) return;
    setState(() {
      final ordem = _imagemSlots.toList();
      ordem.insert(destino, ordem.removeAt(_slotSelecionadoIndex));
      _imagemSlots.setAll(0, ordem);
      _slotSelecionadoIndex = destino;
      _alterado = true;
    });
  }

  void _removerImagemDoSlot(int slotIndex) {
    if (_ocupadoNaSaida) return;
    if (_isLoading || slotIndex < 0 || slotIndex >= _maxImageSlots) {
      return;
    }

    setState(() {
      _alterado=true;
      final ordem = _imagemSlots.toList()..removeAt(slotIndex);
      _imagemSlots.setAll(0, [...ordem, _ProdutoImagemSlot()]);
      if (_slotSelecionado.image == null && _slotSelecionadoIndex > 0) _slotSelecionadoIndex--;
      if (_slotSelecionadoIndex >= _maxImageSlots) {
        _slotSelecionadoIndex = 0;
      }
    });
  }

  Future<void> _salvarProduto({bool fechar = false}) async {
    if (!_validarTamanhos()) return;
    if (!_servicoAtual && !_kit.valido(_numberFormat())) {
      if (_progressivo) _irParaSecao(0);
      _notificar('kitComponentRequired');
      return;
    }
    if (_lendoFoto || _isLoading) return;
    if (_nomeProdutoController.text.trim().isEmpty ||
        (!_servicoAtual && campoCodigo.text.trim().isNotEmpty && campoCodigo.text.trim()!=codigoOriginal && !gtinValido(campoCodigo.text.trim()))) {
      setState(()=>_etapaAtual=0);
      if (_progressivo) _irParaSecao(0);
      _notificar('invalid');return;
    }
    if(!_servicoAtual && _controlaEstoque){
      final min=_numero(_estoqueMinimoController);
      final max=_numero(_estoqueMaximoController);
      final qtd=_numero(_quantidadeEntradaController);
      if((_limites && ((min??0)<0 || max!=null && max<(min??0))) ||
        (_entrada && ((qtd??0)<=0 || !_permiteVendaFracionada && qtd!=null && qtd!=qtd.truncate()))){
        setState(()=>_etapaAtual=1);
        if (_progressivo) _irParaSecao(3);
        _notificar('invalid');return;
      }
    }
    if(_produtoTemComissaoEspecial && (_numero(_valorComissaoController)??0)<=0){
      setState((){_tipoCadastro='COMPLETO';_etapaAtual=2;});
      if (_progressivo) _irParaSecao(6);
      _notificar('invalid');return;
    }
    for (final chave in _extras.keys) {
      final erro = _erroExtras(chave);
      if (erro != null) {
        if (_progressivo) _irParaSecao(4);
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('${_rotulo(chave)} · $erro')));
        return;
      }
    }
    if (!_isModoEdicao && !_servicoAtual) {
      if (_obrigatorios.contains('exigirCategoria') && (_categoriaSelecionadaId ?? '').isEmpty) {
        if (_progressivo) _irParaSecao(0);
        _notificar('exigirCategoria'); return;
      }
      if (_obrigatorios.contains('exigirMarca') && _marcaController.text.trim().isEmpty) {
        if (_progressivo) _irParaSecao(4);
        _notificar('exigirMarca'); return;
      }
      if (!_comGrade && _obrigatorios.contains('exigirGtin') && campoCodigo.text.trim().isEmpty) {
        if (_progressivo) _irParaSecao(0);
        _notificar('exigirGtin'); return;
      }
    }
    if (!await _confirmarInativacao() || !mounted) return;
    if (!_formKey.currentState!.validate() || !_validarUnidade()) {
      return;
    }

    setState(() {
      _isLoading = true;
    });

    try {
      final permissoes = context.read<ColaboradorAutorizacoesProvider?>();
      if (!_isModoEdicao &&
          permissoes != null &&
          !permissoes.podeCadastrarTipo(_tipoSelecionado)) {
        throw StateError(context.t('pdv.empty.askAdmin'));
      }
      if (catalogo == null || erroUnidades) throw StateError(context.t('units.retry'));
      if (_progressivo) {
        if (!_servicoAtual && !await validarAntesDeAvancar()) return;
        if (!mounted || !await _verificarSku() || !mounted) return;
      }
      await _guardarOriginais();
      if (!mounted) return;
      var produto = _montarProduto()..conflitoRevisado=_conflitoRevisado;
      if (_comGrade) {
        await _salvarGrade(produto);
        return;
      }
      if (_isModoEdicao) {
        await _produtoService.atualizarProduto(produto);
      } else {
        produto = await _produtoService.cadastrarComIdentificacao(produto);
        if (mounted) widget.onCriado?.call(produto);
      }

      if (!mounted) return;

      await _sucesso(produto, fechar: fechar);
    } on ProdutoVinculado {
      if(!mounted)return;
      final duplicar=await showSixWebAnimatedDialog<bool>(context:context,builder:(ctx)=>SixWebCatalogDialog(
        icon: const Icon(Icons.content_copy),
        title:Text(_rotulo('blockedType')),actions:[
          TextButton(onPressed:()=>Navigator.pop(ctx),child:Text(_rotulo('cancel'))),
          FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:Text(_rotulo('duplicate')))]));
      if(duplicar==true&&mounted){
        final p=_montarProduto();
        final copia=ProdutoModel.fromJson({...p.toJson(),'id':null,'objEntradaSaidaProduto':[],
          'codigoDeBarras':'','detalhes':{...?p.detalhes?.toJson(),'codigoInterno':'','codigos':[]},'imagens':[]});
        final salvo=await showSubPainelCadastroProduto(context,_rotulo('duplicate'),produtoParaEdicao:copia,tipoInicial:p.tipoProduto);
        if(salvo==true&&mounted){_saiu=true;Navigator.pop(context,true);}
      }
    } on ConflitoVersao {
      if(!mounted || !_isModoEdicao) return;
      try {
        final escolha=await compararCatalogo(context,_produtoService,_recarregado??widget.produtoParaEdicao!,_montarProduto(),true);
        if(!mounted||escolha==null)return;
        setState((){
          _recarregado=escolha.$1;
          _conflitoRevisado=escolha.$2;
          _versao=escolha.$1.versaoCatalogo;
          _herdar=escolha.$1.herdarRegras;
          for(final s in _imagemSlots){s.reset();}
          _preencherCamposSeModoEdicao();
          _marcarInicio();
          _etapaAtual=0;
          _alterado=escolha.$2;
        });
      } catch(_){if(mounted)_notificar('retry');}
    } on CodigoProdutoDuplicado catch (conflito) {
      if(!mounted)return;
      if(!await _verificarSku()){
        if(mounted){setState(()=>_etapaAtual=0);_focoSku.requestFocus();}
      } else if (_linhas('codigos').isNotEmpty) {
        _notificar('duplicados');
      } else {
        await corrigirConflito(conflito);
      }
    } catch (e) {
      if (!mounted) return;

      showSixWebDialog<void>(
        context: context,
        builder: (context) {
          return AlertDialog(
            title: SixWebAlertTitle(
              onClose: () => Navigator.of(context).pop(),
              child: Text(
              _isModoEdicao
                  ? _t('produto.web.updateErrorTitle', 'Erro ao atualizar')
                  : _t('produto.web.createErrorTitle', 'Erro ao cadastrar'),
            ),
            ),
            content: Text(e.toString()),
            actions: <Widget>[
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: Text(_t('common.close', 'Fechar')),
              ),
            ],
          );
        },
      );
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  Future<void> _alternarFavorito() async {
    if (_isLoading || _favoritoAtualizando) return;

    final bool novoValor = !_favorito;
    if (!_isModoEdicao || _produtoEmEdicaoId == null) {
      setState(() {
        _favorito = novoValor;
      });
      _mostrarFeedbackFavorito(novoValor);
      return;
    }

    setState(() {
      _favoritoAtualizando = true;
    });

    try {
      await _produtoQuickUpdateService.atualizarFavorito(
        produtoId: _produtoEmEdicaoId!,
        ativo: _ativo,
        favorito: novoValor,
      );
      if (!mounted) return;
      setState(() {
        _favorito = novoValor;
      });
      _mostrarFeedbackFavorito(novoValor);
    } catch (_) {
      if (!mounted) return;
      SixTopNotice.show(
        context,
        message: _t(
          'produto.favorite.updateError',
          'Não foi possível atualizar o favorito do produto.',
        ),
        icon: Icons.error_outline_rounded,
      );
    } finally {
      if (mounted) {
        setState(() {
          _favoritoAtualizando = false;
        });
      }
    }
  }

  Future<void> _alternarDisponivelParaCatalogo() async {
    if (_isLoading || _catalogoAtualizando) return;

    final bool novoValor = !_disponivelParaCatalogo;
    if (!_isModoEdicao || _produtoEmEdicaoId == null) {
      setState(() {
        _disponivelParaCatalogo = novoValor;
      });
      _mostrarFeedbackCatalogo(novoValor);
      return;
    }

    setState(() {
      _catalogoAtualizando = true;
    });

    try {
      await _produtoQuickUpdateService.atualizarDisponivelParaCatalogo(
        produtoId: _produtoEmEdicaoId!,
        ativo: _ativo,
        disponivelParaCatalogo: novoValor,
      );
      if (!mounted) return;
      setState(() {
        _disponivelParaCatalogo = novoValor;
      });
      _mostrarFeedbackCatalogo(novoValor);
    } catch (_) {
      if (!mounted) return;
      SixTopNotice.show(
        context,
        message: _t(
          'produto.catalog.updateError',
          'Não foi possível atualizar a disponibilidade no catálogo.',
        ),
        icon: Icons.error_outline_rounded,
      );
    } finally {
      if (mounted) {
        setState(() {
          _catalogoAtualizando = false;
        });
      }
    }
  }

  void _mostrarFeedbackFavorito(bool favorito) {
    SixTopNotice.show(
      context,
      message:
          favorito
              ? _t('produto.favorite.enabledFeedback', 'Favorito ativado')
              : _t('produto.favorite.disabledFeedback', 'Favorito desativado'),
      icon: favorito ? Icons.favorite_rounded : Icons.favorite_border_rounded,
    );
  }

  void _mostrarFeedbackCatalogo(bool disponivelParaCatalogo) {
    SixTopNotice.show(
      context,
      message:
          disponivelParaCatalogo
              ? _t(
                'produto.catalog.enabledFeedback',
                'Disponível para catálogo ativado',
              )
              : _t(
                'produto.catalog.disabledFeedback',
                'Disponível para catálogo desativado',
              ),
      icon:
          disponivelParaCatalogo
              ? Icons.storefront_rounded
              : Icons.storefront_outlined,
    );
  }

  Widget _buildHeaderToggleButton(
    BuildContext context, {
    required bool active,
    required VoidCallback? onPressed,
    required String tooltip,
    required IconData icon,
  }) {
    final WebThemeTokens tokens = WebThemeTokens.of(context);

    return Tooltip(
      message: tooltip,
      child: IconButton.filledTonal(
        onPressed: onPressed,
        icon: Icon(icon, size: 20),
        style: IconButton.styleFrom(
          backgroundColor: active ? tokens.selectedBackground : tokens.surface,
          foregroundColor: active ? tokens.info : tokens.secondaryText,
          disabledBackgroundColor: tokens.disabledBackground,
          disabledForegroundColor: tokens.disabledForeground,
        ),
      ),
    );
  }

  Widget _buildHeader(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final WebThemeTokens tokens = WebThemeTokens.of(context);
    final Widget favoritoAction = _buildHeaderToggleButton(
      context,
      active: _favorito,
      onPressed:
          (_isLoading || _favoritoAtualizando)
              ? null
              : () {
                _alternarFavorito();
              },
      tooltip:
          _favorito
              ? _t('produto.favorite.removeTooltip', 'Remover dos favoritos')
              : _t('produto.favorite.addTooltip', 'Marcar como favorito'),
      icon: _favorito ? Icons.favorite_rounded : Icons.favorite_border_rounded,
    );

    final Widget catalogoAction = _buildHeaderToggleButton(
      context,
      active: _disponivelParaCatalogo,
      onPressed:
          (_isLoading || _catalogoAtualizando)
              ? null
              : () {
                _alternarDisponivelParaCatalogo();
              },
      tooltip:
          _disponivelParaCatalogo
              ? _t(
                'produto.catalog.disableTooltip',
                'Retirar da disponibilidade para catálogo',
              )
              : _t(
                'produto.catalog.enableTooltip',
                'Disponibilizar para catálogo',
              ),
      icon:
          _disponivelParaCatalogo
              ? Icons.storefront_rounded
              : Icons.storefront_outlined,
    );
    final Widget closeButton = IconButton.filledTonal(
              onPressed: _ocupadoNaSaida ? null : () => _sair(),
      tooltip: _t('common.close', 'Fechar'),
      icon: const Icon(Icons.close_rounded),
      style: IconButton.styleFrom(
        backgroundColor: tokens.surfaceMuted,
        foregroundColor: tokens.info,
        disabledBackgroundColor: tokens.disabledBackground,
        disabledForegroundColor: tokens.disabledForeground,
      ),
    );

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
      decoration: BoxDecoration(
        color: tokens.surfaceMuted,
        border: Border(bottom: BorderSide(color: tokens.cardBorder)),
      ),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Text(
              _isModoEdicao
                  ? _t('produto.web.editProductTitle', 'Editar produto')
                  : context.t('produto.journey.create'),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.titleLarge?.copyWith(
                color: tokens.primaryText,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            alignment: WrapAlignment.end,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: <Widget>[favoritoAction, catalogoAction],
          ),
          const SizedBox(width: 10),
          closeButton,
        ],
      ),
    );
  }

  Widget _buildSectionCard({
    required BuildContext context,
    required String title,
    required String subtitle,
    required IconData icon,
    required Widget child,
  }) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colorScheme = theme.colorScheme;
    final WebThemeTokens tokens = WebThemeTokens.of(context);
    final bool dark = theme.brightness == Brightness.dark;
    final Color cardBackground =
        dark ? tokens.cardBackground : colorScheme.surface;
    final Color iconSurface =
        dark
            ? tokens.surfaceMuted
            : colorScheme.primary.withValues(alpha: 0.10);
    final Color shadowColor =
        dark
            ? const Color(0xFF020617).withValues(alpha: 0.20)
            : Colors.black.withValues(alpha: 0.035);

    return TweenAnimationBuilder<double>(
      tween: Tween<double>(begin: 0, end: 1),
      duration: const Duration(milliseconds: 420),
      curve: Curves.easeOutCubic,
      builder: (BuildContext context, double value, Widget? animatedChild) {
        return Opacity(
          opacity: value,
          child: Transform.translate(
            offset: Offset(0, 10 * (1 - value)),
            child: animatedChild,
          ),
        );
      },
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(
          color: cardBackground,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: colorScheme.outlineVariant),
          boxShadow: <BoxShadow>[
            BoxShadow(
              color: shadowColor,
              blurRadius: dark ? 24 : 16,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: iconSurface,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(icon, color: colorScheme.primary, size: 22),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleMedium?.copyWith(
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        subtitle,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: colorScheme.onSurfaceVariant,
                          height: 1.35,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            const SizedBox(height: 20),
            child,
          ],
        ),
      ),
    );
  }

  Widget _buildSwitchTile({
    required BuildContext context,
    required String title,
    required String subtitle,
    required bool value,
    required ValueChanged<bool> onChanged,
  }) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colorScheme = theme.colorScheme;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      curve: Curves.easeOutCubic,
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color:
            value
                ? colorScheme.primary.withValues(alpha: 0.045)
                : colorScheme.surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color:
              value
                  ? colorScheme.primary.withValues(alpha: 0.28)
                  : colorScheme.outlineVariant,
        ),
      ),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: colorScheme.onSurfaceVariant,
                    height: 1.35,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 12),
          Switch(value: value, onChanged: onChanged),
        ],
      ),
    );
  }

  Widget _buildFotoCard(BuildContext context) {
    final WebThemeTokens tokens = WebThemeTokens.of(context);
    final _ProdutoImagemSlot slotAtivo = _slotSelecionado;

    return _buildSectionCard(
      context: context,
      title: _t('produto.web.productPhotosTitle', 'Fotos do produto'),
      subtitle: context.t('produto.catalogo.photoGuide'),
      icon: Icons.photo_camera_back_outlined,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Wrap(
            spacing: 10,
            runSpacing: 8,
            crossAxisAlignment: WrapCrossAlignment.center,
            children: <Widget>[
              _buildMetaChip(
                context: context,
                icon: Icons.photo_library_outlined,
                label:
                    '${_t('produto.web.selectedImagesLabel', 'Selecionadas')}: '
                    '$_totalImagensSelecionadas / $_maxImageSlots',
              ),
              _buildMetaChip(
                context: context,
                icon: Icons.adjust_rounded,
                label:
                    '${context.t('produto.catalogo.selectedPhoto')}: '
                    '${_slotSelecionadoIndex + 1}',
                highlighted: true,
              ),
            ],
          ),
          const SizedBox(height: 14),
          _buildImagemAtiva(context, slotAtivo),
          if(_slotSelecionadoIndex>0 && slotAtivo.image!=null)
            TextButton.icon(icon:const Icon(Icons.star_outline),label:Text(_rotulo('setPrimary')),
              onPressed: _ocupadoNaSaida ? null : () => _moverFoto(0)),
          Wrap(children: [
            if (ajustavel(_slotSelecionado.image))
              TextButton.icon(onPressed: _ocupadoNaSaida ? null : _ajustarFoto,
                icon: const Icon(Icons.crop), label: Text(_rotulo('ajustarFoto'))),
            if (_slotSelecionado.image != null && _slotSelecionadoIndex > 0)
              IconButton(tooltip: _rotulo('esquerda'), icon: const Icon(Icons.arrow_back),
                onPressed: _ocupadoNaSaida ? null : () => _moverFoto(_slotSelecionadoIndex-1)),
            if (_slotSelecionado.image != null && _slotSelecionadoIndex + 1 < _imagensParaEnvio.length)
              IconButton(tooltip: _rotulo('direita'), icon: const Icon(Icons.arrow_forward),
                onPressed: _ocupadoNaSaida ? null : () => _moverFoto(_slotSelecionadoIndex+1)),
          ]),
          const SizedBox(height: 12),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: <Widget>[
              FilledButton.icon(onPressed: _ocupadoNaSaida || _livre < 0 ? null : _adicionarFotos,
                icon: const Icon(Icons.add_photo_alternate_outlined),
                label: Text(context.t('produto.catalogo.addPhoto'))),
              if (slotAtivo.image != null)
                OutlinedButton.icon(onPressed: _ocupadoNaSaida ? null : () => _selecionarFotoParaSlot(_slotSelecionadoIndex),
                  icon: const Icon(Icons.swap_horiz), label: Text(_t('produto.web.changeImage', 'Trocar imagem'))),
              OutlinedButton.icon(
                  onPressed: _ocupadoNaSaida || _livre < 0 ? null : () =>
                      _selecionarFotoParaSlot(_livre, origem: ImageSource.camera),
                  icon: const Icon(Icons.photo_camera_outlined),
                  label: Text(context.t('procedimentos.previewTakePhoto')),
                ),
                OutlinedButton.icon(
                onPressed:
                    _isLoading || _lendoFoto || slotAtivo.image == null
                        ? null
                        : () => _removerImagemDoSlot(_slotSelecionadoIndex),
                icon: const Icon(Icons.delete_outline),
                label: Text(
                  context.t('produto.catalogo.removePhoto'),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Text(
            context.t('produto.catalogo.photos'),
            style: TextStyle(
              fontWeight: FontWeight.w800,
              color: tokens.primaryText,
            ),
          ),
          const SizedBox(height: 10),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: List<Widget>.generate(
                _maxImageSlots,
                (int index) => Padding(
                  padding: EdgeInsets.only(
                    right: index == _maxImageSlots - 1 ? 0 : 10,
                  ),
                  child: _buildMiniaturaSlot(context, index),
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Text(
            _temSlotLivre
                ? context.t('produto.catalogo.aiPhoto')
                : _t(
                  'produto.web.imageLimitReachedHint',
                  'Limite de imagens atingido. Remova uma miniatura para continuar.',
                ),
            style: TextStyle(
              fontSize: 12,
              color: tokens.secondaryText,
              height: 1.35,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMetaChip({
    required BuildContext context,
    required IconData icon,
    required String label,
    bool highlighted = false,
  }) {
    final WebThemeTokens tokens = WebThemeTokens.of(context);

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: highlighted ? tokens.selectedBackground : tokens.surfaceMuted,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: highlighted ? tokens.selectedBorder : tokens.cardBorder,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(
            icon,
            size: 15,
            color: highlighted ? tokens.info : tokens.secondaryText,
          ),
          const SizedBox(width: 6),
          Text(
            label,
            style: TextStyle(
              fontSize: 11,
              fontWeight: FontWeight.w800,
              color: highlighted ? tokens.info : tokens.secondaryText,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildImagemAtiva(BuildContext context, _ProdutoImagemSlot slotAtivo) {
    final WebThemeTokens tokens = WebThemeTokens.of(context);
    final bool hasImage = slotAtivo.image != null;
    final bool isSugestao = slotAtivo.image?.origem == 'SUGESTAO';

    final Widget imageContent =
        hasImage
            ? _buildImageContent(
              context,
              slotAtivo,
              fit: BoxFit.cover,
              brokenIconSize: 34,
            )
            : Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                Icon(
                  Icons.photo_camera_back_outlined,
                  size: 38,
                  color: tokens.info,
                ),
                const SizedBox(height: 8),
                Text(
                  context.t('produto.catalogo.empty'),
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: tokens.primaryText,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  context.t('interface.useOBotaoDeUploadOuEscolhaUmaSugestao', fallback: 'Use o botão de upload ou escolha uma sugestão por IA.'),
                  style: TextStyle(fontSize: 12, color: tokens.secondaryText),
                ),
              ],
            );

    return Container(
      width: double.infinity,
      height: 220,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: isSugestao ? tokens.selectedBorder : tokens.cardBorder,
          width: isSugestao ? 2 : 1,
        ),
        color: tokens.surfaceMuted,
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: <Widget>[
          Positioned.fill(child: imageContent),
          if (slotAtivo.isLoading)
            Positioned.fill(
              child: Container(
                color: tokens.workspaceBackground.withValues(alpha: 0.48),
                child: const Center(
                  child: CircularProgressIndicator(strokeWidth: 2),
                ),
              ),
            ),
          if (hasImage)
            Positioned(
              left: 10,
              bottom: 10,
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 10,
                  vertical: 6,
                ),
                decoration: BoxDecoration(
                  color: tokens.workspaceBackground.withValues(alpha: 0.82),
                  borderRadius: BorderRadius.circular(999),
                  border: Border.all(
                    color: tokens.cardBorder.withValues(alpha: 0.72),
                  ),
                ),
                child: Text(
                  isSugestao ? 'Origem: IA' : 'Origem: Upload',
                  style: TextStyle(
                    color: tokens.primaryText,
                    fontSize: 11,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildMiniaturaSlot(BuildContext context, int index) {
    final WebThemeTokens tokens = WebThemeTokens.of(context);
    final _ProdutoImagemSlot slot = _imagemSlots[index];
    final bool hasImage = slot.image != null;
    final bool isAtivo = index == _slotSelecionadoIndex;

    final Widget thumb =
        hasImage
            ? _buildImageContent(
              context,
              slot,
              fit: BoxFit.cover,
              brokenIconSize: 20,
              loadingSize: 18,
              preferThumbnail: true,
            )
            : Icon(Icons.add_photo_alternate_outlined, color: tokens.mutedText);

    return InkWell(
      onTap: () => setState(() => _slotSelecionadoIndex = index),
      borderRadius: BorderRadius.circular(14),
      child: Container(
        width: 90,
        padding: const EdgeInsets.all(6),
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(14),
          border: Border.all(
            color: isAtivo ? tokens.selectedBorder : tokens.cardBorder,
            width: isAtivo ? 2 : 1,
          ),
          color: isAtivo ? tokens.selectedBackground : tokens.cardBackground,
        ),
        child: Column(
          children: <Widget>[
            Container(
              width: 78,
              height: 66,
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(10),
                color: tokens.surfaceMuted,
              ),
              clipBehavior: Clip.antiAlias,
              child:
                  slot.isLoading
                      ? const Center(
                        child: SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        ),
                      )
                      : Center(child: thumb),
            ),
            const SizedBox(height: 6),
            Text(
              '${context.t('produto.catalogo.photo')} ${index + 1}',
              style: TextStyle(
                fontSize: 11,
                fontWeight: FontWeight.w700,
                color: tokens.primaryText,
              ),
            ),
            Text(
              hasImage ? 'OK' : 'Vazio',
              style: TextStyle(fontSize: 10, color: tokens.secondaryText),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildImageContent(
    BuildContext context,
    _ProdutoImagemSlot slot, {
    required BoxFit fit,
    double brokenIconSize = 24,
    double loadingSize = 24,
    bool preferThumbnail = false,
  }) {
    final WebThemeTokens tokens = WebThemeTokens.of(context);

    return ProdutoWebImage(
      image: slot.image,
      previewBytes: slot.previewBytes,
      fit: fit,
      loadingSize: loadingSize,
      preferThumbnail: preferThumbnail,
      fallback: Center(
        child: Icon(
          Icons.broken_image_outlined,
          color: tokens.mutedText,
          size: brokenIconSize,
        ),
      ),
    );
  }

  Widget _revisaoAlteracoesProduto() {
    if (!_isModoEdicao || !_progressivo) return const SizedBox.shrink();
    return AnimatedBuilder(
      animation: Listenable.merge([..._campos.values, ..._extras.values]),
      builder: (context, _) {
        final fotos = _imagensParaEnvio;
        final mudouFoto = fotos.length != _fotosIniciais.length ||
            List.generate(fotos.length, (i) => i).any((i) =>
              i >= _fotosIniciais.length || !identical(fotos[i], _fotosIniciais[i]));
        final secoes = secoesAlteradasProduto(_estadoInicial, _estadoAtual(),
            fotosAlteradas: mudouFoto).toList()..sort();
        return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Text(context.t(secoes.isEmpty
              ? 'produto.sections.noChanges' : 'produto.sections.changedSections'),
              style: Theme.of(context).textTheme.titleSmall),
          Wrap(spacing: 8, runSpacing: 4, children: [
            for (final i in secoes)
              OutlinedButton(onPressed: () => _irParaSecao(i), child: Text(_secoesProduto[i])),
          ]),
        ]);
      },
    );
  }

  Widget _buildResumoCard(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final localeSettings = context.watch<LocaleSettingsProvider>();

    final double precoVenda = ProdutoCadastroFormUtils.parseDecimal(
      _precoVendaController.text,
      numberFormat: ProdutoCadastroNumberFormat(
        decimalSeparator: localeSettings.decimalSeparator,
        thousandSeparator: localeSettings.thousandSeparator,
      ),
    );
    final String preco = _precoVendaController.text.trim().isEmpty
        ? _t('common.notInformed', 'Não informado')
        : localeSettings.formatCurrency(precoVenda);

    return _buildSectionCard(
      context: context,
      title: _t('produto.web.quickSummaryTitle', 'Resumo rápido'),
      subtitle: _t(
        'produto.web.quickSummarySubtitle',
        'Leitura objetiva para conferir antes de salvar.',
      ),
      icon: Icons.summarize_outlined,
      child: Column(
        children: <Widget>[
          _buildInfoRow(
            context,
            _t('produto.web.nameLabel', 'Nome'),
            _nomeProdutoController.text.trim().isEmpty
                ? '-'
                : _nomeProdutoController.text.trim(),
          ),
          _buildInfoRow(
            context,
            _t('produto.web.typeLabel', 'Tipo'),
            _tipoLabel(_tipoSelecionado),
          ),
          _buildInfoRow(
            context,
            _t('produto.web.categoryLabel', 'Categoria'),
            _categoriaSelecionadaNome == null ||
                    _categoriaSelecionadaNome!.trim().isEmpty
                ? '-'
                : _categoriaSelecionadaNome!,
          ),
          if (_tipoSelecionado == ProdutoCadastroFormUtils.tipoProduto)
          _buildInfoRow(
            context,
            _t('produto.web.modelLabel', 'Modelo'),
            _modeloProdutoController.text.trim().isEmpty
                ? '-'
                : _modeloProdutoController.text.trim(),
          ),
          _buildInfoRow(context, context.t('units.title'), catalogo?.buscar(_unidadeMedidaController.text)?.label(Localizations.localeOf(context).languageCode) ?? _unidadeMedidaController.text),
          _buildInfoRow(context, _t('produto.web.priceLabel', 'Preço'), preco),
          _buildInfoRow(
            context,
            _t('produto.web.groupLabel', 'Grupo'),
            _grupoProdutoController.text.trim().isEmpty
                ? '-'
                : _grupoProdutoController.text.trim(),
          ),
          _buildInfoRow(
            context,
            _t('produto.web.statusLabel', 'Status'),
            _ativo
                ? _t('common.active', 'Ativo')
                : _t('common.inactive', 'Inativo'),
            isLast: true,
          ),
          const SizedBox(height: 14),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: colorScheme.primary.withOpacity(0.05),
              borderRadius: BorderRadius.circular(18),
            ),
            child: Text(
              _tipoSelecionado == ProdutoCadastroFormUtils.tipoServico
                  ? _t(
                    'produto.web.serviceModeSummary',
                    'Modo serviço ligado: destaque maior para garantia e alteração de valor.',
                  )
                  : _t(
                    'produto.web.productModeSummary',
                    'Modo produto ligado: foco em estoque, custo e preço de venda.',
                  ),
              style: TextStyle(
                color: colorScheme.onSurface.withOpacity(0.74),
                fontSize: 12,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSugestoesImagemCard(BuildContext context) {
    return _buildSectionCard(
      context: context,
      title: _rotulo('refinar'),
      subtitle: 'Pexels',
      icon: Icons.auto_awesome_outlined,
      child: Column(children: [_refinarFotos(), ImagemSugestoesSection(
        isLoading: _isSugestoesLoading,
        hasSearched: _jaBuscouSugestoes,
        canGenerate: _camposMinimosParaSugestao && !_isLoading,
        sugestoes: _imagensSugeridas,
        errorMessage: _erroSugestoes,
        usedSuggestionIds: _sugestoesAplicadasIds,
        onGerarSugestoes: () => _buscarSugestoesImagem(manual: true),
        onSelecionarSugestao: _aplicarSugestaoEmSlot,
      )]),
    );
  }

  Widget _buildInfoRow(
    BuildContext context,
    String label,
    String value, {
    bool isLast = false,
  }) {
    final WebThemeTokens tokens = WebThemeTokens.of(context);

    return Container(
      padding: EdgeInsets.only(bottom: isLast ? 0 : 12, top: 12),
      decoration: BoxDecoration(
        border:
            isLast
                ? null
                : Border(
                  bottom: BorderSide(
                    color: tokens.cardBorder.withValues(alpha: 0.72),
                  ),
                ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          SizedBox(
            width: 86,
            child: Text(
              label,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 12,
                color: tokens.secondaryText,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              textAlign: TextAlign.right,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w700,
                color: tokens.primaryText,
              ),
            ),
          ),
        ],
      ),
    );
  }

  bool get _cadastroCompleto => _tipoCadastro == 'COMPLETO';

  QualidadeCadastroProduto get _qualidadeCadastro {
    final bool servico =
        _tipoSelecionado == ProdutoCadastroFormUtils.tipoServico;
    final bool estoqueConfigurado =
        servico || !_limites ||
        !_controlaEstoque ||
        _estoqueMinimoController.text.trim().isNotEmpty ||
        _estoqueMaximoController.text.trim().isNotEmpty;
    final bool detalhesInformados = <String>[
      _descricaoController.text,
      _marcaController.text,
      _fabricanteController.text,
    ].any((String value) => value.trim().isNotEmpty);
    final bool dadosFiscaisInformados = <String>[
      _ncmController.text,
      _cestController.text,
      _cfopController.text,
      _origemMercadoriaController.text,
      _cstIcmsController.text,
      _csosnController.text,
      _cstPisController.text,
      _cstCofinsController.text,
    ].any((String value) => value.trim().isNotEmpty);

    return ProdutoCadastroFormUtils.calcularQualidadeCadastro(
      tipoCadastro: _tipoCadastro,
      entrada: EntradaQualidadeCadastroProduto(
        nomeInformado: _nomeProdutoController.text.trim().isNotEmpty,
        precoInformado:
            ProdutoCadastroFormUtils.parseDecimal(
              _precoVendaController.text,
              numberFormat: _numberFormat(),
            ) >
            0,
        categoriaInformada: _categoriaSelecionadaId?.trim().isNotEmpty == true,
        identificadorInformado:
            _codigoBarrasController.text.trim().isNotEmpty ||
            _codigoInternoController.text.trim().isNotEmpty,
        organizacaoInformada: _grupoProdutoController.text.trim().isNotEmpty,
        estoqueConfigurado: estoqueConfigurado,
        possuiImagem: _totalImagensSelecionadas > 0,
        detalhesInformados: detalhesInformados,
        regrasOperacionaisConfiguradas:
            _categoriaUnidadeMedida.trim().isNotEmpty &&
            _unidadeMedidaController.text.trim().isNotEmpty,
        dadosFiscaisInformados: dadosFiscaisInformados,
      ),
    );
  }

  String _rotuloNivelQualidade(NivelQualidadeCadastroProduto nivel) {
    return switch (nivel) {
      NivelQualidadeCadastroProduto.essencial => context.t(
        'produto.quality.levelEssential',
      ),
      NivelQualidadeCadastroProduto.prontoParaVender => context.t(
        'produto.quality.levelReady',
      ),
      NivelQualidadeCadastroProduto.bemPreparado => context.t(
        'produto.quality.levelPrepared',
      ),
      NivelQualidadeCadastroProduto.excelente => context.t(
        'produto.quality.levelExcellent',
      ),
    };
  }

  String _rotuloMelhoria(CriterioQualidadeCadastroProduto criterio) {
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

  int get _totalEtapas => _cadastroCompleto ? 5 : 3;

  List<String> get _rotulosEtapas =>
      _cadastroCompleto
          ? <String>[
            _t('produto.journey.identification', 'Identificação'),
            _t('produto.journey.commercial', 'Comercial'),
            _t('produto.journey.operation', 'Operação'),
            _t('produto.journey.fiscal', 'Fiscal'),
            _t('produto.journey.review', 'Revisão'),
          ]
          : <String>[
            _t('produto.journey.identification', 'Identificação'),
            _t('produto.journey.commercial', 'Comercial'),
            _t('produto.journey.review', 'Revisão'),
          ];

  void _selecionarTipoCadastro(String tipo) {
    if (_isLoading) return;
    setState(() {
      if (tipo != _tipoCadastro) _etapaAtual = 0;
      _tipoCadastro = tipo;
      _avancado = _avancado || _cadastroCompleto;
      _jornadaIniciada = true;
      _seletorTipoCadastroExpandido = false;
    });
  }

  String get _rotuloTipoCadastroSelecionado =>
      _cadastroCompleto
          ? _t('produto.journey.completeTitle', 'Cadastro completo')
          : _t('produto.journey.summaryTitle', 'Cadastro resumido');

  void _abrirSeletorTipoCadastro() {
    if (_isLoading || _seletorTipoCadastroExpandido) return;
    setState(() => _seletorTipoCadastroExpandido = true);
  }

  Duration _duracaoMovimento(Duration duration) {
    final MediaQueryData? mediaQuery = MediaQuery.maybeOf(context);
    final bool reduzirMovimento =
        (mediaQuery?.disableAnimations ?? false) ||
        (mediaQuery?.accessibleNavigation ?? false);
    return reduzirMovimento ? Duration.zero : duration;
  }

  Widget _buildTipoCadastroSelector(BuildContext context) {
    return EscolhaCadastroProduto(
      web: true,
      selecionado: _jornadaIniciada ? _tipoCadastro : null,
      escolher: _selecionarTipoCadastro,
      listar: () async => await _produtoService.catalogo('rascunhos') as List,
      abrir: _abrirRascunhos,
    );
  }

  Widget _buildTipoCadastroCompacto(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colorScheme = theme.colorScheme;
    final WebThemeTokens tokens = WebThemeTokens.of(context);
    final String nivelSelecionado = _rotuloTipoCadastroSelecionado;
    final String rotuloTipo = _t(
      'produto.journey.modeLabel',
      'Tipo de cadastro',
    );
    final String alterar = context.t('produto.journey.changeMode');

    return Semantics(
      key: const ValueKey<String>('produto-tipo-cadastro-compacto-web'),
      button: true,
      label: '$rotuloTipo: $nivelSelecionado. $alterar',
      child: Material(
        color: colorScheme.surface,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          onTap: _abrirSeletorTipoCadastro,
          borderRadius: BorderRadius.circular(18),
          hoverColor: tokens.info.withValues(alpha: 0.04),
          child: Container(
            constraints: const BoxConstraints(minHeight: 66),
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 11),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: colorScheme.outlineVariant),
            ),
            child: Row(
              children: <Widget>[
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(
                    color: tokens.info.withValues(alpha: 0.10),
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: Icon(
                    _cadastroCompleto
                        ? Icons.fact_check_outlined
                        : Icons.bolt_outlined,
                    color: tokens.info,
                    size: 21,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        rotuloTipo,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.labelSmall?.copyWith(
                          color: tokens.secondaryText,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        nivelSelecionado,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleSmall?.copyWith(
                          color: tokens.primaryText,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                Text(
                  alterar,
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: tokens.info,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(width: 4),
                Icon(Icons.expand_more_rounded, color: tokens.info, size: 21),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTipoCadastroControl(BuildContext context) {
    final bool exibirSeletorCompleto =
        !_jornadaIniciada || _seletorTipoCadastroExpandido;

    return AnimatedSwitcher(
      duration: _duracaoMovimento(const Duration(milliseconds: 240)),
      switchInCurve: Curves.easeOutCubic,
      switchOutCurve: Curves.easeInCubic,
      transitionBuilder: (Widget child, Animation<double> animation) {
        return FadeTransition(
          opacity: animation,
          child: SizeTransition(
            sizeFactor: animation,
            axisAlignment: -1,
            child: child,
          ),
        );
      },
      child:
          exibirSeletorCompleto
              ? KeyedSubtree(
                key: const ValueKey<String>(
                  'produto-tipo-cadastro-expandido-web',
                ),
                child: _buildTipoCadastroSelector(context),
              )
              : _buildTipoCadastroCompacto(context),
    );
  }

  Widget _buildJourneyProgress(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colorScheme = theme.colorScheme;
    final WebThemeTokens tokens = WebThemeTokens.of(context);
    final bool dark = theme.brightness == Brightness.dark;
    final List<String> rotulos = _rotulosEtapas;
    final QualidadeCadastroProduto qualidade = _qualidadeCadastro;
    final List<MelhoriaQualidadeCadastroProduto> melhorias = qualidade.melhorias
        .take(2)
        .toList(growable: false);
    final LocaleSettingsProvider locale =
        context.watch<LocaleSettingsProvider>();
    final Color progressBackground =
        dark
            ? Color.alphaBlend(
              tokens.info.withValues(alpha: 0.06),
              tokens.surface,
            )
            : colorScheme.surface;
    final Color progressBorder =
        dark
            ? Color.alphaBlend(
              tokens.info.withValues(alpha: 0.12),
              tokens.cardBorder,
            )
            : colorScheme.outlineVariant;
    final Color progressShadow =
        dark
            ? const Color(0xFF020617).withValues(alpha: 0.16)
            : Colors.black.withValues(alpha: 0.03);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: progressBackground,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: progressBorder),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: progressShadow,
            blurRadius: dark ? 22 : 14,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: LayoutBuilder(
        builder: (BuildContext context, BoxConstraints constraints) {
          final bool compacto = constraints.maxWidth < 700;
          final Widget qualidadeWidget = Semantics(
            container: true,
            label:
                '${context.t('produto.quality.title')}: '
                '${locale.formatPercent(qualidade.percentual)}. '
                '${_rotuloNivelQualidade(qualidade.nivel)}',
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                TweenAnimationBuilder<double>(
                  tween: Tween<double>(end: qualidade.percentual / 100),
                  duration: const Duration(milliseconds: 320),
                  curve: Curves.easeOutCubic,
                  builder: (BuildContext context, double value, Widget? child) {
                    return SizedBox(
                      width: 58,
                      height: 58,
                      child: Stack(
                        alignment: Alignment.center,
                        children: <Widget>[
                          SizedBox.expand(
                            child: CircularProgressIndicator(
                              value: value,
                              strokeWidth: 6,
                              strokeCap: StrokeCap.round,
                              color: tokens.info,
                              backgroundColor: tokens.cardBorder,
                            ),
                          ),
                          Text(
                            locale.formatPercent(value * 100),
                            style: theme.textTheme.labelLarge?.copyWith(
                              color: tokens.primaryText,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
                const SizedBox(width: 14),
                Flexible(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Text(
                        context.t('produto.quality.title'),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.titleSmall?.copyWith(
                          color: tokens.primaryText,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        _rotuloNivelQualidade(qualidade.nivel),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: tokens.info,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          );
          final Widget melhoriasWidget =
              melhorias.isEmpty
                  ? Text(
                    context.t('produto.quality.completeMessage'),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: tokens.secondaryText,
                      fontWeight: FontWeight.w600,
                    ),
                  )
                  : Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: melhorias
                        .map((melhoria) {
                          return Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 7,
                            ),
                            decoration: BoxDecoration(
                              color: tokens.surfaceMuted,
                              borderRadius: BorderRadius.circular(999),
                              border: Border.all(color: tokens.cardBorder),
                            ),
                            child: Text(
                              '${_rotuloMelhoria(melhoria.criterio)} '
                              '+${locale.formatPercent(melhoria.pontos)}',
                              style: theme.textTheme.labelMedium?.copyWith(
                                color: tokens.primaryText,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          );
                        })
                        .toList(growable: false),
                  );
          final Widget etapasWidget =
              compacto
                  ? Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        '${_t('produto.journey.step', 'Etapa')} ${_etapaAtual + 1} '
                        '${_t('produto.journey.of', 'de')} $_totalEtapas · ${rotulos[_etapaAtual]}',
                        style: theme.textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: 10),
                      LinearProgressIndicator(
                        value: (_etapaAtual + 1) / _totalEtapas,
                        minHeight: 6,
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ],
                  )
                  : Row(
                    children: List<Widget>.generate(rotulos.length, (
                      int index,
                    ) {
                      final bool ativa = index == _etapaAtual;
                      final bool concluida = index < _etapaAtual;
                      return Expanded(
                        child: Row(
                          children: <Widget>[
                            AnimatedContainer(
                              duration: const Duration(milliseconds: 180),
                              width: 30,
                              height: 30,
                              alignment: Alignment.center,
                              decoration: BoxDecoration(
                                color:
                                    ativa || concluida
                                        ? colorScheme.primary
                                        : colorScheme.surfaceContainerHighest,
                                shape: BoxShape.circle,
                              ),
                              child:
                                  concluida
                                      ? Icon(
                                        Icons.check_rounded,
                                        size: 17,
                                        color: colorScheme.onPrimary,
                                      )
                                      : Text(
                                        '${index + 1}',
                                        style: theme.textTheme.labelMedium
                                            ?.copyWith(
                                              color:
                                                  ativa
                                                      ? colorScheme.onPrimary
                                                      : colorScheme
                                                          .onSurfaceVariant,
                                              fontWeight: FontWeight.w900,
                                            ),
                                      ),
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                rotulos[index],
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.labelLarge?.copyWith(
                                  color:
                                      ativa
                                          ? colorScheme.onSurface
                                          : colorScheme.onSurfaceVariant,
                                  fontWeight:
                                      ativa ? FontWeight.w900 : FontWeight.w600,
                                ),
                              ),
                            ),
                            if (index < rotulos.length - 1)
                              Container(
                                width: 22,
                                height: 1,
                                color: colorScheme.outlineVariant,
                              ),
                          ],
                        ),
                      );
                    }),
                  );

          if (compacto) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                qualidadeWidget,
                const SizedBox(height: 12),
                melhoriasWidget,
                const SizedBox(height: 14),
                Divider(height: 1, color: colorScheme.outlineVariant),
                const SizedBox(height: 14),
                etapasWidget,
              ],
            );
          }

          return Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  SizedBox(width: 280, child: qualidadeWidget),
                  const SizedBox(width: 20),
                  Expanded(child: melhoriasWidget),
                ],
              ),
              const SizedBox(height: 14),
              Divider(height: 1, color: colorScheme.outlineVariant),
              const SizedBox(height: 14),
              etapasWidget,
            ],
          );
        },
      ),
    );
  }

  Widget _buildDetalhesComplementares(
    BuildContext context, {
    required bool telaGrande,
    required bool telaMedia,
  }) {
    return _buildSectionCard(
      context: context,
      title: _t('produto.journey.detailsTitle', 'Detalhes complementares'),
      subtitle: _t(
        'produto.journey.detailsSubtitle',
        'Informações opcionais para busca, catálogo e organização.',
      ),
      icon: Icons.notes_outlined,
      child: Wrap(
        spacing: 16,
        runSpacing: 16,
        children: <Widget>[
          SizedBox(
            width: double.infinity,
            child: _buildTextField(
              context: context,
              controller: _descricaoController,
              label: _t('produto.fields.description', 'Descrição'),
              maxLines: 3,
            ),
          ),
          SizedBox(
            width: telaGrande ? 260 : (telaMedia ? 240 : double.infinity),
            child: _buildTextField(
              context: context,
              controller: _marcaController,
              label: _t('produto.fields.brand', 'Marca'),
            ),
          ),
          SizedBox(
            width: telaGrande ? 300 : (telaMedia ? 280 : double.infinity),
            child: _buildTextField(
              context: context,
              controller: _fabricanteController,
              label: _t('produto.fields.manufacturer', 'Fabricante'),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Future<CatalogoUnidades> buscarCatalogo() => widget.carregarCatalogoUnidades?.call() ?? super.buscarCatalogo();
  bool _focarUnidade = false;
  bool _mostrarErroUnidade = false;

  String? get _unidadeOriginal => _isModoEdicao
      ? widget.produtoParaEdicao?.regrasOperacionais?.unidadeMedida ?? 'UN'
      : null;

  @override
  void catalogoAlterado(CatalogoUnidades novo) {
    final codigo = _unidadeMedidaController.text.trim();
    if (codigo.isNotEmpty && !novo.permite(codigo, original: _unidadeOriginal)) {
      _unidadeMedidaController.clear();
      _mostrarErroUnidade = true;
    }
  }

  bool _validarUnidade() {
    final valido = !erroUnidades &&
        catalogo?.permite(_unidadeMedidaController.text.trim(), original: _unidadeOriginal) == true;
    if (valido) return true;
    setState(() {
      _etapaAtual = 0;
      _mostrarErroUnidade = true;
      _focarUnidade = true;
    });
    return false;
  }

  Widget _campoUnidadeObrigatorio() => Builder(
    builder: (campo) {
      if (_focarUnidade) {
        _focarUnidade = false;
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (campo.mounted) Scrollable.ensureVisible(campo, alignment: 0.5);
        });
      }
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          _seletorUnidade(),
          if (_mostrarErroUnidade && !erroUnidades && catalogo != null)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                context.t('units.required'),
                style: TextStyle(color: Theme.of(context).colorScheme.error),
              ),
            ),
        ],
      );
    },
  );

  Widget _seletorUnidade() {
    final c = catalogo;
    if (c == null || erroUnidades)
      return UnidadesStatus(erro: erroUnidades, recarregar: carregarUnidades);
    final idioma = Localizations.localeOf(context).languageCode;
    final codigoAtual = _unidadeMedidaController.text.trim();
    final atual = c.buscar(codigoAtual);
    final editavel =
        atual ??
        (_isModoEdicao && codigoAtual.isNotEmpty
            ? Unidade.legada(codigoAtual, _categoriaUnidadeMedida)
            : null);
    final opcoes = {
      for (final u in c.disponiveis) u.label(idioma): u,
    };
    final adicionar = context.t('units.add');
    final editar = context.t('units.edit');
    final gerenciar = context.t('units.manage');
    final itens = [
      ...opcoes.keys,
      if (c.podeEditar) adicionar,
      if (c.podeEditar && editavel != null) editar,
      if (c.podeConfigurar) gerenciar,
    ];
    if (itens.isEmpty && codigoAtual.isEmpty) {
      return Text(context.t('units.none'));
    }
    final valor = atual?.label(idioma) ?? _unidadeMedidaController.text;
    Future<void> selecionar(String escolha) async {
      if (escolha == gerenciar) {
        await showSixWebDialog<void>(
          context: context,
          builder:
              (dialogContext) => AlertDialog(
                title: SixWebAlertTitle(child: Text(gerenciar)),
                content: const SizedBox(
                  width: 520,
                  child: SingleChildScrollView(child: CatalogoUnidadesWeb()),
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(dialogContext),
                    child: Text(
                      MaterialLocalizations.of(dialogContext).closeButtonLabel,
                    ),
                  ),
                ],
              ),
        );
        if (mounted) await carregarUnidades();
        return;
      }
      if (escolha == adicionar || escolha == editar) {
        await editarOpcao(
          unidade: escolha == editar ? editavel : null,
          mobile: false,
        );
        return;
      }
      final u = opcoes[escolha];
      if (u != null && mounted && u.ativa) {
        setState(() {
          _mostrarErroUnidade = false;
          _categoriaUnidadeMedida = u.categoria;
          _unidadeMedidaController.text = u.codigo;
        });
      }
    }

    return SixWebSelectField(
      label: "${context.t('units.title')} *",
      value: valor.isEmpty ? context.t('units.choose') : valor,
      items: itens,
      enabled: itens.isNotEmpty,
      icon: Icons.straighten,
      onSelected: selecionar,
    );
  }

  Widget _buildRegrasOperacionais(
    BuildContext context, {
    required bool telaGrande,
    required bool telaMedia,
  }) {
    return _buildSectionCard(
      context: context,
      title: _t('produto.journey.operationalRulesTitle', 'Regras operacionais'),
      subtitle: _t(
        'produto.journey.operationalRulesSubtitle',
        'Defina como este item será medido, vendido e controlado.',
      ),
      icon: Icons.tune_outlined,
      child: Column(
        children: <Widget>[
          Wrap(
            spacing: 16,
            runSpacing: 16,
            children: <Widget>[
              SizedBox(
                width: telaGrande ? 230 : (telaMedia ? 230 : double.infinity),
                child: _buildTextField(
                  context: context,
                  controller: _quantidadeMinimaVendaController,
                  label: _t(
                    'produto.fields.minimumSaleQuantity',
                    'Quantidade mínima',
                  ),
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 16,
            runSpacing: 16,
            children: <Widget>[
          if (!_servicoAtual)
              SizedBox(
                width: telaGrande ? 320 : double.infinity,
                child: _buildSwitchTile(
                  context: context,
                  title: _t('produto.fields.trackStock', 'Controlar estoque'),
                  subtitle: _t(
                    'produto.fields.trackStockHelp',
                    'Movimenta saldo nas entradas e vendas.',
                  ),
                  value: _controlaEstoque,
                  onChanged:
                      (bool value) => setState(() => _controlaEstoque = value),
                ),
              ),
              SizedBox(
                width: telaGrande ? 320 : double.infinity,
                child: _buildSwitchTile(
                  context: context,
                  title: _t(
                    'produto.fields.allowFractionalSale',
                    'Permitir venda fracionada',
                  ),
                  subtitle: _t(
                    'produto.fields.allowFractionalSaleHelp',
                    'Aceita quantidades decimais para peso, área ou volume.',
                  ),
                  value: _permiteVendaFracionada,
                  onChanged:
                      (bool value) =>
                          setState(() => _permiteVendaFracionada = value),
                ),
              ),
          if (!_servicoAtual)
              SizedBox(
                width: telaGrande ? 320 : double.infinity,
                child: _buildSwitchTile(
                  context: context,
                  title: _t(
                    'produto.fields.allowNegativeStock',
                    'Permitir estoque negativo',
                  ),
                  subtitle: _t(
                    'produto.fields.allowNegativeStockHelp',
                    'Mantém a venda disponível mesmo sem saldo suficiente.',
                  ),
                  value: _permiteEstoqueNegativo,
                  onChanged:
                      (bool value) =>
                          setState(() => _permiteEstoqueNegativo = value),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildDadosFiscais(
    BuildContext context, {
    required bool telaGrande,
    required bool telaMedia,
  }) {
    final double largura =
        telaGrande ? 240 : (telaMedia ? 220 : double.infinity);
    Widget campo(TextEditingController controller, String label) {
      return SizedBox(
        width: largura,
        child: _buildTextField(
          context: context,
          controller: controller,
          label: label,
        ),
      );
    }

    return _buildSectionCard(
      context: context,
      title: _t('produto.journey.fiscalTitle', 'Dados fiscais e contábeis'),
      subtitle: _t(
        'produto.journey.fiscalSubtitle',
        'Preencha somente o que sua operação ou contador exigir.',
      ),
      icon: Icons.receipt_long_outlined,
      child: Wrap(
        spacing: 16,
        runSpacing: 16,
        children: <Widget>[
          campo(_ncmController, _t('produto.fields.ncm', 'NCM')),
          campo(_cestController, _t('produto.fields.cest', 'CEST')),
          campo(_cfopController, _t('produto.fields.cfop', 'CFOP')),
          campo(
            _origemMercadoriaController,
            _t('produto.fields.goodsOrigin', 'Origem da mercadoria'),
          ),
          campo(_cstIcmsController, _t('produto.fields.cstIcms', 'CST ICMS')),
          campo(_csosnController, _t('produto.fields.csosn', 'CSOSN')),
          campo(_cstPisController, _t('produto.fields.cstPis', 'CST PIS')),
          campo(
            _cstCofinsController,
            _t('produto.fields.cstCofins', 'CST COFINS'),
          ),
        ],
      ),
    );
  }

  Future<void> _avancarEtapa() async {
    if (!(_formKey.currentState?.validate() ?? false)) {
      if (_cadastroCompleto && (_etapaAtual == 2 || _etapaAtual == 3)) {
        final chave = _etapaAtual == 2 ? 'produto.journey.operationalRulesTitle' : 'produto.journey.fiscalTitle';
        if (_abertos.add(chave)) {
          setState(() => _revisaoErro++);
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) _formKey.currentState?.validate();
          });
        }
      }
      return;
    }
    if (_etapaAtual == 0 && !_validarUnidade()) return;
    if (_etapaAtual == 0) {
      if (!_servicoAtual && !await validarAntesDeAvancar()) return;
      if (!mounted || !await _verificarSku()) return;
    }
    if (!mounted) return;
    FocusScope.of(context).unfocus();
    if (_etapaAtual < _totalEtapas - 1) {
      setState(() {
        _jornadaIniciada = true;
        _seletorTipoCadastroExpandido = false;
        _etapaAtual = _revisando ? _totalEtapas - 1 : _etapaAtual + 1;
        _revisando = false;
      });
    }
  }

  void _voltarEtapa() {
    FocusScope.of(context).unfocus();
    if (!_progressivo && _etapaAtual > 0) {
      setState(() => _etapaAtual--);
    } else {
      _sair();
    }
  }

  Future<void> _duplicarProdutoSeletivo() async {
    if (_ocupadoNaSaida || !_isModoEdicao) return;
    final acesso = context.read<ColaboradorAutorizacoesProvider?>();
    if (acesso != null && !acesso.podeCadastrarTipo(_tipoSelecionado)) return;
    final copia = await escolherCopiaProduto(context, _recarregado ?? widget.produtoParaEdicao!,
      fiscal: context.read<LocaleSettingsProvider>().countryCode.toUpperCase() == 'BR');
    if (!mounted || copia == null) return;
    await showSubPainelCadastroProduto(context, _rotulo('duplicate'), produtoParaEdicao: copia, tipoInicial: copia.tipoProduto);
  }

  int _secaoProduto = 0;
  final List<GlobalKey> _ancorasProduto =
      List<GlobalKey>.generate(7, (_) => GlobalKey());

  List<String> get _secoesProduto => [
    for (final chave in const [
      'identification', 'commercial', 'photos', 'stock',
      'details', 'fiscal', 'settings',
    ])
      context.t('produto.sections.$chave'),
  ];

  String? _situacaoSecaoProduto(int indice) {
    String t(String chave) => context.t('produto.sections.$chave');
    switch (indice) {
      case 0:
        return _nomeProdutoController.text.trim().isEmpty ? null : t('nameEntered');
      case 1:
        return _precoVendaController.text.trim().isEmpty ? t('priceMissing') : null;
      case 2:
        final count = _imagemSlots.where((slot) => slot.image != null).length;
        return count == 0 ? null : t('photoCount').replaceAll('{count}', '$count');
      case 3:
        return _controlaEstoque ? null : t('stockDisabled');
      case 4:
        return [_descricaoController, _marcaController, _fabricanteController,
          ..._extras.values].any((c) => c.text.trim().isNotEmpty)
            ? t('dataEntered') : null;
      case 5:
        return [_ncmController, _cestController, _cfopController,
          _origemMercadoriaController, _cstIcmsController,
          _csosnController, _cstPisController, _cstCofinsController]
          .any((c) => c.text.trim().isNotEmpty) ? t('dataEntered') : null;
      case 6:
        return t(_herdar ? 'inherited' : 'custom');
      default:
        return null;
    }
  }

  Widget _secaoAncorada(int indice, List<Widget> children) => Column(
    key: _ancorasProduto[indice],
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Semantics(header: true, child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Text(_secoesProduto[indice],
          style: Theme.of(context).textTheme.titleMedium),
      )),
      ...children,
    ],
  );

  void _irParaSecao(int indice) {
    if (_ocupadoNaSaida || indice < 0 || indice >= _ancorasProduto.length) return;
    final destino = _ancorasProduto[indice].currentContext;
    if (destino == null) return;
    FocusScope.of(context).unfocus();
    setState(() => _secaoProduto = indice);
    Scrollable.ensureVisible(destino, alignment: 0.04,
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero : const Duration(milliseconds: 250));
  }

  bool _menuProdutoRecolhido = false;
  bool _menuProdutoModificado = false;
  final _preferenciaCadastroWeb = ListagemProdutosWeb(cadastro: true);

  Future<void> _restaurarMenuProduto() async {
    try {
      await _preferenciaCadastroWeb.restore((dados) {
        final recolhido = dados['menuRecolhido'];
        if (mounted && !_menuProdutoModificado && recolhido is bool) {
          setState(() => _menuProdutoRecolhido = recolhido);
        }
      });
    } catch (_) {
      // A preferência é opcional; o cadastro continua disponível.
    }
  }

  void _alternarMenuProduto() {
    setState(() {
      _menuProdutoModificado = true;
      _menuProdutoRecolhido = !_menuProdutoRecolhido;
    });
    _preferenciaCadastroWeb.save({'menuRecolhido': _menuProdutoRecolhido})
        .catchError((Object _) {});
  }

  Widget _navegacaoProdutoWeb(bool lateral) {
    final titulo = context.t('produto.sections.title');
    if (!lateral) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
        child: SixWebSelectField(
          label: titulo,
          value: '$_secaoProduto',
          items: [for (var i = 0; i < _secoesProduto.length; i++) '$i'],
          itemLabel: (value) => _secoesProduto[int.parse(value)],
          displayValue: _secoesProduto[_secaoProduto],
          enabled: !_ocupadoNaSaida,
          onSelected: (value) => _irParaSecao(int.parse(value)),
        ),
      );
    }
    const icones = [Icons.badge_outlined, Icons.payments_outlined,
      Icons.photo_library_outlined, Icons.inventory_2_outlined,
      Icons.tune, Icons.receipt_long_outlined, Icons.settings_outlined];
    return SizedBox(
      width: _menuProdutoRecolhido ? 62 : 210,
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            IconButton(
              tooltip: titulo,
              onPressed: _alternarMenuProduto,
              icon: Icon(_menuProdutoRecolhido
                  ? Icons.chevron_right : Icons.chevron_left),
            ),
            for (var i = 0; i < _secoesProduto.length; i++)
              if (_menuProdutoRecolhido)
                IconButton(
                  tooltip: _secoesProduto[i],
                  isSelected: _secaoProduto == i,
                  onPressed: _ocupadoNaSaida ? null : () => _irParaSecao(i),
                  icon: Icon(icones[i]),
                  selectedIcon: Icon(icones[i], color: WebThemeTokens.of(context).info),
                )
              else
                ListTile(
                  dense: true,
                  leading: Icon(icones[i]),
                  title: Text(_secoesProduto[i]),
                  subtitle: _situacaoSecaoProduto(i) == null ? null : Text(_situacaoSecaoProduto(i)!),
                  selected: _secaoProduto == i,
                  enabled: !_ocupadoNaSaida,
                  onTap: () => _irParaSecao(i),
                ),
          ],
        ),
      ),
    );
  }

  Widget _buildActionsBar(BuildContext context) {
    final WebThemeTokens tokens = WebThemeTokens.of(context);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: tokens.cardBackground,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: tokens.cardBorder),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: tokens.workspaceBackground.withValues(alpha: 0.10),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Wrap(
        alignment: WrapAlignment.spaceBetween,
        runAlignment: WrapAlignment.center,
        crossAxisAlignment: WrapCrossAlignment.center,
        spacing: 16,
        runSpacing: 16,
        children: <Widget>[
          if (!_progressivo) Text(
            '${_t('produto.journey.step', 'Etapa')} ${_etapaAtual + 1} '
            '${_t('produto.journey.of', 'de')} $_totalEtapas · ${_rotulosEtapas[_etapaAtual]}',
            style: TextStyle(
              color: tokens.primaryText,
              fontWeight: FontWeight.w700,
              fontSize: 14,
            ),
          ),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: <Widget>[
              if (_progressivo && _isModoEdicao)
                TextButton.icon(onPressed: _ocupadoNaSaida ? null : _desfazer,
                  icon: const Icon(Icons.undo), label: Text(_rotulo('desfazer'))),
              if (_progressivo && !_isModoEdicao && widget.onCriado == null)
                OutlinedButton(onPressed: _ocupadoNaSaida ? null : () => _salvarProduto(fechar: true),
                  child: Text(_rotulo('fecharCadastro'))),
              OutlinedButton(
                onPressed: _isLoading ? null : _voltarEtapa,
                child: Text(
                  _progressivo || _etapaAtual == 0
                      ? _t('common.cancel', 'Cancelar')
                      : _t('common.back', 'Voltar'),
                ),
              ),
              if (!_isModoEdicao)
                OutlinedButton.icon(
                  onPressed: _ocupadoNaSaida ? null : () => _sair(direto: true),
                  icon: const Icon(Icons.save_outlined, size: 18),
                  label: Text(_rotulo('draft')),
                ),
              FilledButton.icon(
                onPressed:
                    _isLoading || _lendoFoto
                        ? null
                        : (_progressivo || _etapaAtual == _totalEtapas - 1
                            ? _salvarProduto
                            : _avancarEtapa),
                icon:
                    _isLoading
                        ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                        : Icon(
                          _progressivo || _etapaAtual == _totalEtapas - 1
                              ? Icons.save_outlined
                              : Icons.arrow_forward_rounded,
                        ),
                label: Text(
                  _isLoading
                      ? (_isModoEdicao
                          ? _t(
                            'produto.web.savingUpdate',
                            'Salvando alteração...',
                          )
                          : _t('produto.web.saving', 'Salvando...'))
                      : (!_progressivo && _etapaAtual < _totalEtapas - 1
                          ? _t('common.continue', 'Continuar')
                          : (_isModoEdicao
                              ? _t('produto.web.saveUpdate', 'Salvar alteração')
                              : _t(
                                'produto.web.saveProduct',
                                'Salvar produto',
                              ))),
                ),
                style: FilledButton.styleFrom(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 22,
                    vertical: 16,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    registrarAcessoVisivel(context, _isModoEdicao ? null : _tipoSelecionado == 'SERVICO' ? PermissaoColaborador.servicos : PermissaoColaborador.produtos);
    return PopScope(
      canPop: _saiu,
      onPopInvokedWithResult: (didPop, result) { if (!didPop) _sair(); },
      child: LayoutBuilder(
      builder: (context, constraints) {
        final WebThemeTokens tokens = WebThemeTokens.of(context);
        if (!_jornadaIniciada) {
          return SizedBox(
            width: 820,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                _buildHeader(context),
                Flexible(
                  child: SingleChildScrollView(
                    padding: EdgeInsets.all(constraints.maxWidth < 600 ? 16 : 28),
                    child: _buildTipoCadastroControl(context),
                  ),
                ),
              ],
            ),
          );
        }
        final bool telaGrande = constraints.maxWidth >= 1080;
        final bool telaMedia = constraints.maxWidth >= 760;

        final Widget dadosPrincipais = _buildSectionCard(
          context: context,
          title: _t('produto.web.mainDataTitle', 'Dados principais'),
          subtitle: _t(
            'produto.web.mainDataSubtitle',
            'Identificação comercial e classificação do item.',
          ),
          icon: Icons.badge_outlined,
          child: Wrap(
            spacing: 16,
            runSpacing: 16,
            children: <Widget>[
              SizedBox(
                width: telaGrande ? 390 : (telaMedia ? 320 : double.infinity),
                child: _buildTextField(
                  context: context,
                  controller: _nomeProdutoController,
                  label: _servicoAtual ? _rotulo('serviceName') : _t('produto.web.productNameLabel', 'Nome do produto'),
                  hintText: _t(
                    'produto.web.productNameHint',
                    'Descreva seu produto aqui',
                  ),
                  requiredField: true,
                ),
              ),
          SizedBox(width: 300, child: _campoSku()),
          if (!_servicoAtual)
              SizedBox(
                width: telaGrande ? 220 : (telaMedia ? 220 : double.infinity),
                child: _buildTextField(
                  context: context,
                  controller: _codigoBarrasController,
                  codigoProduto: true,
                  label: _rotulo('gtin'),
                  hintText: '7891234567895',
                ),
              ),
          if (!_servicoAtual && campoCodigo.text.isNotEmpty && !gtinValido(campoCodigo.text.trim()) && _codigoInternoController.text.isEmpty) _moverCodigo(),
          if (_nomeIgual != null) ConsultaNomesCatalogo(itens: _nomeIgual!),
              _buildTipoDropdown(
                context,
                telaGrande ? 190 : (telaMedia ? 180 : double.infinity),
              ),
              _buildCategoriaDropdown(
                context,
                telaGrande ? 280 : (telaMedia ? 260 : double.infinity),
              ),
              SizedBox(width: telaGrande ? 280 : (telaMedia ? 240 : double.infinity),child: _campoUnidadeObrigatorio()),
          if (!_servicoAtual)
              SizedBox(
                width: telaGrande ? 180 : (telaMedia ? 160 : double.infinity),
                child: _buildTextField(
                  context: context,
                  controller: _modeloProdutoController,
                  label: _t('produto.web.modelLabel', 'Modelo'),
                  hintText: ProdutoCadastroFormUtils.modeloPadrao,
                ),
              ),
              SizedBox(
                width: telaGrande ? 250 : (telaMedia ? 240 : double.infinity),
                child: _buildTextField(
                  context: context,
                  controller: _grupoProdutoController,
                  label: _t('produto.web.groupLabel', 'Grupo'),
                  hintText: _t('produto.web.groupHint', 'Ex.: Acessórios'),
                ),
              ),
            ],
          ),
        );


        late final Widget conteudoEtapa;
        if (_progressivo) {
          conteudoEtapa = Column(crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              _secaoAncorada(0, [_estadoDoRascunho(), dadosPrincipais,
                if (_pode('CUSTO_VER')) ProdutoMarkup(custo: _valorCustoController,
                  venda: _precoVendaController, formato: _numberFormat()),
                OutlinedButton.icon(onPressed: () => _irParaSecao(2),
                  icon: const Icon(Icons.photo_library_outlined),
                  label: Text(context.t('produto.sections.photos'))),
                _estruturaProduto(),
                if (_isModoEdicao && (context.watch<ColaboradorAutorizacoesProvider?>()?.podeCadastrarTipo(_tipoSelecionado) ?? true))
                  OutlinedButton.icon(onPressed: _ocupadoNaSaida ? null : _duplicarProdutoSeletivo,
                    icon: const Icon(Icons.content_copy), label: Text(context.t('produto.sections.duplicate'))),
              ]),
              _secaoAncorada(1, [_comercialCatalogo(incluirEstoque: false),
                  if (_isModoEdicao) OutlinedButton.icon(
                    onPressed: _ocupadoNaSaida ? null : () => mostrarHistoricoComercialProduto(context,
                      carregar: () => _produtoService.catalogo('historico/${widget.produtoParaEdicao!.id}',
                        consulta: const {'comercial': 'true'}),
                      verCusto: _pode('CUSTO_VER')),
                    icon: const Icon(Icons.history),
                    label: Text(context.t('produto.sections.history'))),
                ]),
              _secaoAncorada(2, [
                _buildFotoCard(context),
                ValueListenableBuilder(valueListenable: _nomeProdutoController,
                  builder: (_, __, ___) => _camposMinimosParaSugestao
                      ? _buildSugestoesImagemCard(context) : const SizedBox.shrink()),
              ]),
              _secaoAncorada(3, [
                if (!_controlaEstoque) Text(context.t('produto.sections.stockDisabled')),
                _estoqueCatalogo(), _saldoAtual(),
              ]),
              _secaoAncorada(4, [
                if (_kit.simples) _variacoes(),
                if (!_servicoAtual) _compatibilidade(),
                ExpansionTile(title: Text(_rotulo('maisDetalhes')),
                  initiallyExpanded: _obrigatorios.contains('exigirMarca') ||
                      _situacaoSecaoProduto(4) != null,
                  children: [
                    _buildDetalhesComplementares(context, telaGrande: telaGrande, telaMedia: telaMedia),
                    _fichaDaCategoria(),
                    Wrap(spacing: 16, children: [
                      for (final k in _extras.keys) SizedBox(width: 310, child: _lista(k)),
                    ]),
                  ]),
              ]),
              _secaoAncorada(5, [
                if (context.watch<LocaleSettingsProvider>().countryCode.toUpperCase() == 'BR' ||
                    _situacaoSecaoProduto(5) != null)
                  _expansivel('produto.journey.fiscalTitle',
                    _buildDadosFiscais(context, telaGrande: telaGrande, telaMedia: telaMedia))
                else Text(context.t('produto.sections.fiscalNotApplicable')),
              ]),
              _secaoAncorada(6, [
                _regrasDoItem(_expansivel('produto.journey.operationalRulesTitle',
                    _buildRegrasOperacionais(context, telaGrande: telaGrande, telaMedia: telaMedia))),
                _buildResumoCard(context),
                _revisaoAlteracoesProduto(),
              ]),
            ]);
        } else if (_etapaAtual == 0) {
          conteudoEtapa = Column(
            children: <Widget>[
                if (telaGrande)
                  Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Expanded(flex: 4, child: _buildFotoCard(context)), const SizedBox(width: 16),
                    Expanded(flex: 7, child: dadosPrincipais),
                  ])
                else ...[_buildFotoCard(context), dadosPrincipais],
                ValueListenableBuilder<TextEditingValue>(valueListenable:_nomeProdutoController,
              builder:(_,__,___)=>_camposMinimosParaSugestao?_buildSugestoesImagemCard(context):const SizedBox.shrink()),
              if (_cadastroCompleto) ...<Widget>[
                const SizedBox(height: 20),
                _buildDetalhesComplementares(
                  context,
                  telaGrande: telaGrande,
                  telaMedia: telaMedia,
                ),
              ],
            ],
          );
        } else if (_etapaAtual == 1) {
            conteudoEtapa = _comercialCatalogo();
        } else if (_cadastroCompleto && _etapaAtual == 2) {
            conteudoEtapa = _regrasDoItem(_expansivel('produto.journey.operationalRulesTitle',
                _buildRegrasOperacionais(context,telaGrande:telaGrande,telaMedia:telaMedia)));
          } else if (_cadastroCompleto && _etapaAtual == 3) {
            conteudoEtapa = _expansivel('produto.journey.fiscalTitle',
                _buildDadosFiscais(context,telaGrande:telaGrande,telaMedia:telaMedia));
        } else {
          final Widget imagens = Column(
            children: <Widget>[
                _revisarEtapas(),
              _buildFotoCard(context),
              const SizedBox(height: 20),
              _buildSugestoesImagemCard(context),
            ],
          );
          conteudoEtapa =
              telaGrande
                  ? Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Expanded(flex: 7, child: imagens),
                      const SizedBox(width: 24),
                      Expanded(flex: 4, child: _buildResumoCard(context)),
                    ],
                  )
                  : Column(
                    children: <Widget>[
                      _buildResumoCard(context),
                      const SizedBox(height: 20),
                      imagens,
                    ],
                  );
        }

        return Form(
          key: _formKey,
          onChanged: () { if(!_alterado) setState(()=>_alterado=true); },
          child: Column(
            children: <Widget>[
              _buildHeader(context),
              if (_progressivo && !telaGrande) _navegacaoProdutoWeb(false),
              Expanded(
                child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  if (_progressivo && telaGrande) AnimatedBuilder(
                    animation: _qualidadeListenable,
                    builder: (_, __) => _navegacaoProdutoWeb(true),
                  ),
                  Expanded(child: SingleChildScrollView(
                  padding: const EdgeInsets.all(24),
                  child: Center(
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 1320),
                      child: Column(
                        children: <Widget>[
                      if (!_progressivo && _jornadaIniciada)
                          AnimatedBuilder(
                            animation: _qualidadeListenable,
                            builder:
                                (BuildContext context, Widget? child) =>
                                    _buildJourneyProgress(context),
                          ),
                          const SizedBox(height: 20),
                          if (!_progressivo) _buildTipoCadastroControl(context)
                          else if (!_isModoEdicao && !_alterado)
                            Align(alignment: Alignment.centerRight, child: TextButton.icon(
                              onPressed: _recuperar, icon: const Icon(Icons.history),
                              label: Text(_rotulo('drafts')))),
                          const SizedBox(height: 20),
                      if (_jornadaIniciada)
                          AnimatedSwitcher(
                            duration: const Duration(milliseconds: 220),
                            child: KeyedSubtree(
                              key: ValueKey<String>(
                                _progressivo ? 'secoes-produto' : '$_tipoCadastro-$_etapaAtual',
                              ),
                              child: conteudoEtapa,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                )),
                ]),
              ),
              if (_jornadaIniciada)
              Container(
                padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
                color: tokens.surfaceMuted,
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 1320),
                    child: _buildActionsBar(context),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    ));
  }
}

class _SixWebDropdownOption {
  const _SixWebDropdownOption({
    required this.value,
    required this.label,
    required this.icon,
  });

  final String value;
  final String label;
  final IconData icon;
}

class _SixWebDropdownField extends StatefulWidget {
  const _SixWebDropdownField({
    required this.label,
    required this.value,
    required this.options,
    required this.icon,
    required this.onSelected,
    this.enabled = true,
    this.placeholder,
    this.errorText,
    this.tooltip,
    this.showPlaceholder = false,
  });

  final String label;
  final String value;
  final List<_SixWebDropdownOption> options;
  final IconData icon;
  final ValueChanged<String> onSelected;
  final bool enabled;
  final String? placeholder;
  final String? errorText;
  final String? tooltip;
  final bool showPlaceholder;

  @override
  State<_SixWebDropdownField> createState() => _SixWebDropdownFieldState();
}

class _SixWebDropdownFieldState extends State<_SixWebDropdownField> {
  bool _open = false;
  bool _hover = false;

  _SixWebDropdownOption? get _selectedOption {
    for (final _SixWebDropdownOption option in widget.options) {
      if (option.value == widget.value) {
        return option;
      }
    }
    return null;
  }

  String get _displayLabel {
    if (widget.showPlaceholder && widget.placeholder != null) {
      return widget.placeholder!;
    }

    final _SixWebDropdownOption? selectedOption = _selectedOption;
    if (selectedOption != null) {
      return selectedOption.label;
    }

    if (widget.placeholder != null) {
      return widget.placeholder!;
    }

    return widget.options.isEmpty ? '' : widget.options.first.label;
  }

  String get _effectiveValue {
    final _SixWebDropdownOption? selectedOption = _selectedOption;
    if (selectedOption != null) {
      return selectedOption.value;
    }

    return widget.options.isEmpty ? widget.value : widget.options.first.value;
  }

  Future<void> _showMenu() async {
    if (!widget.enabled || widget.options.isEmpty) {
      return;
    }

    setState(() => _open = true);

    final RenderBox box = context.findRenderObject()! as RenderBox;
    final RenderBox overlay =
        Overlay.of(context).context.findRenderObject()! as RenderBox;
    final Offset position = box.localToGlobal(Offset.zero, ancestor: overlay);
    final ThemeData theme = Theme.of(context);
    final WebThemeTokens tokens = WebThemeTokens.of(context);
    final bool dark = theme.brightness == Brightness.dark;
    final String effectiveValue = _effectiveValue;

    final String? selected = await showMenu<String>(
      context: context,
      position: RelativeRect.fromRect(
        Rect.fromLTWH(
          position.dx,
          position.dy + box.size.height + 8,
          box.size.width,
          box.size.height,
        ),
        Offset.zero & overlay.size,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: tokens.cardBorder),
      ),
      elevation: 12,
      color: dark ? tokens.surfaceElevated : tokens.menuBackground,
      constraints: BoxConstraints(
        minWidth: box.size.width,
        maxWidth: box.size.width,
        maxHeight: 360,
      ),
      items:
          widget.options
              .map(
                (_SixWebDropdownOption option) => PopupMenuItem<String>(
                  value: option.value,
                  height: 44,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 6,
                    vertical: 2,
                  ),
                  child: _SixWebDropdownMenuItem(
                    option: option,
                    selected: option.value == effectiveValue,
                    tokens: tokens,
                  ),
                ),
              )
              .toList(),
    );

    if (!mounted) {
      return;
    }

    setState(() => _open = false);
    if (selected != null && selected != widget.value) {
      widget.onSelected(selected);
    }
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final WebThemeTokens tokens = WebThemeTokens.of(context);
    final bool dark = theme.brightness == Brightness.dark;
    final bool active = widget.enabled && (_open || _hover);
    final bool hasError =
        widget.errorText != null && widget.errorText!.trim().isNotEmpty;
    final Color borderColor =
        hasError
            ? tokens.danger
            : active
            ? tokens.selectedBorder
            : tokens.cardBorder;
    final Color backgroundColor =
        widget.enabled
            ? (active
                ? (dark ? tokens.surfaceElevated : tokens.surfaceMuted)
                : tokens.inputBackground)
            : tokens.disabledBackground.withValues(alpha: dark ? 0.72 : 0.55);
    final Color labelColor =
        widget.enabled ? tokens.secondaryText : tokens.disabledForeground;
    final Color valueColor =
        widget.enabled
            ? (widget.showPlaceholder
                ? tokens.secondaryText
                : tokens.primaryText)
            : tokens.disabledForeground;
    final Color accentColor =
        widget.enabled
            ? (active ? tokens.info : tokens.secondaryText)
            : tokens.disabledForeground;

    return Semantics(
      button: true,
      enabled: widget.enabled,
      label: '${widget.label}: $_displayLabel',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Tooltip(
            message: widget.tooltip ?? widget.label,
            waitDuration: const Duration(milliseconds: 450),
            child: MouseRegion(
              cursor:
                  widget.enabled
                      ? SystemMouseCursors.click
                      : SystemMouseCursors.basic,
              onEnter: (_) => setState(() => _hover = true),
              onExit: (_) => setState(() => _hover = false),
              child: Material(
                color: Colors.transparent,
                borderRadius: BorderRadius.circular(16),
                child: InkWell(
                  borderRadius: BorderRadius.circular(16),
                  onTap: widget.enabled ? _showMenu : null,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    curve: Curves.easeOutCubic,
                    height: 58,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: backgroundColor,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: borderColor),
                      boxShadow:
                          active
                              ? <BoxShadow>[
                                BoxShadow(
                                  color: tokens.info.withValues(
                                    alpha: dark ? 0.14 : 0.10,
                                  ),
                                  blurRadius: dark ? 20 : 16,
                                  offset: const Offset(0, 8),
                                ),
                              ]
                              : null,
                    ),
                    child: Row(
                      children: <Widget>[
                        Icon(widget.icon, size: 20, color: accentColor),
                        const SizedBox(width: 10),
                        Expanded(
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Text(
                                widget.label,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: labelColor,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                _displayLabel,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  color: valueColor,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        AnimatedRotation(
                          turns: _open ? 0.5 : 0,
                          duration: const Duration(milliseconds: 180),
                          curve: Curves.easeOutCubic,
                          child: Icon(
                            Icons.keyboard_arrow_down_rounded,
                            color: accentColor,
                            size: 20,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          if (hasError) ...<Widget>[
            const SizedBox(height: 6),
            Padding(
              padding: const EdgeInsets.only(left: 12),
              child: Text(
                widget.errorText!,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: tokens.danger,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _SixWebDropdownMenuItem extends StatelessWidget {
  const _SixWebDropdownMenuItem({
    required this.option,
    required this.selected,
    required this.tokens,
  });

  final _SixWebDropdownOption option;
  final bool selected;
  final WebThemeTokens tokens;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
      decoration: BoxDecoration(
        color: selected ? tokens.selectedBackground : Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: selected ? tokens.selectedBorder : Colors.transparent,
        ),
      ),
      child: Row(
        children: <Widget>[
          Icon(
            selected ? Icons.check_circle_rounded : option.icon,
            color: selected ? tokens.info : tokens.mutedText,
            size: 18,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              option.label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: tokens.primaryText,
                fontWeight: selected ? FontWeight.w800 : FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
