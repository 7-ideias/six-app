import 'package:sixpos/core/utils/revisao_cadastro_produto.dart';
import 'package:sixpos/presentation/components/entrega_digital_produto.dart';
import 'package:sixpos/presentation/screens/stock_movement_mobile_sheet.dart';
import 'package:sixpos/data/models/stock_movement_model.dart';
import 'package:sixpos/core/utils/composicao_produto.dart';
import 'package:sixpos/presentation/components/gestao_catalogo_six.dart' show confirmarCatalogo;
import 'package:sixpos/presentation/components/modelo_compativel.dart';
import 'package:sixpos/core/utils/grade_produto.dart';
import 'package:sixpos/presentation/components/ajuste_foto_produto.dart';
import 'package:sixpos/core/utils/limite_entrada.dart';
import 'package:sixpos/presentation/components/saida_cadastro_produto.dart';
import 'package:sixpos/core/utils/entrada_produto.dart';
import 'package:sixpos/core/utils/entrada_pessoa.dart';
import 'package:sixpos/presentation/components/six_cached_network_image.dart';
import 'package:sixpos/design_system/themes/six_mobile_color_scheme.dart';
import 'package:sixpos/presentation/components/catalog_dialog.dart';
import 'package:sixpos/presentation/components/concorrencia_catalogo.dart';
import 'package:sixpos/presentation/components/leitor_catalogo.dart';
import 'package:sixpos/core/services/http_client_factory.dart';
import 'package:sixpos/data/models/imagem_sugestao_model.dart';
import 'package:sixpos/data/services/imagem_sugestao/imagem_sugestao_api_client.dart';
import 'package:sixpos/presentation/components/imagem_sugestoes_section.dart';
import 'package:sixpos/presentation/components/modo_catalogo.dart';
import 'package:sixpos/core/utils/catalogo_comercial.dart';
import 'package:sixpos/presentation/components/rascunhos_produto_dialog.dart';
import 'package:sixpos/presentation/components/validacao_codigo_produto.dart';
import 'package:sixpos/presentation/components/produto_markup.dart';
import 'package:sixpos/presentation/components/historico_comercial_produto.dart';
import 'package:sixpos/presentation/components/duplicar_produto_seletivo.dart';
import 'package:sixpos/core/utils/codigo_produto.dart';
import 'package:sixpos/presentation/components/nova_categoria_produto_dialog.dart';
import 'package:sixpos/presentation/components/novo_acesso.dart';
import 'package:sixpos/presentation/screens/preferencias_sub_pedidos_catalogos_sub_07_unidades_medida_mobile_screen.dart';
import 'package:sixpos/presentation/components/mobile/six_mobile_selection_sheet.dart';
import 'package:sixpos/presentation/components/unidades_status.dart';
import 'package:sixpos/presentation/components/unidade_selecao_state.dart';
import 'package:sixpos/data/services/unidades/catalogo_unidades.dart';
import 'package:sixpos/providers/colaborador_autorizacoes_provider.dart';
import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:provider/provider.dart';
import 'package:sixpos/core/services/produto_service.dart';
import 'package:sixpos/core/utils/produto_cadastro_form_utils.dart';
import 'package:sixpos/data/models/categoria_catalogo_model.dart';
import 'package:sixpos/data/models/produto_imagem_model.dart';
import 'package:sixpos/data/models/produto_model.dart';
import 'package:sixpos/data/services/categoria_catalogo/categoria_catalogo_api_client.dart';
import 'package:sixpos/design_system/themes/six_mobile_palette.dart';
import 'package:sixpos/l10n/six_i18n.dart';
import 'package:sixpos/presentation/components/mobile/six_mobile_page_shell.dart';
import 'package:sixpos/presentation/components/mobile_motion.dart';
import 'package:sixpos/presentation/components/six_top_notice.dart';
import 'package:sixpos/presentation/screens/categorias_produtos_servicos_mobile_screen.dart';
import 'package:sixpos/providers/locale_settings_provider.dart';

class CadastroProdutoMobileScreen extends StatefulWidget {
  const CadastroProdutoMobileScreen({
    super.key,
    this.produtoParaEdicao,
    this.onCriado,
    this.tipoInicial = ProdutoCadastroFormUtils.tipoProduto,
    this.produtoService,
    this.categoriaApiClient,
    this.carregarCatalogoUnidades,
  });

  final ValueChanged<ProdutoModel>? onCriado;
  final ProdutoModel? produtoParaEdicao;
  final String tipoInicial;
  final ProdutoService? produtoService;
  final CategoriaCatalogoApiClient? categoriaApiClient;
  final Future<CatalogoUnidades> Function()? carregarCatalogoUnidades;

  @override
  State<CadastroProdutoMobileScreen> createState() =>
      _CadastroProdutoMobileScreenState();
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

class _CadastroProdutoMobileScreenState
    extends State<CadastroProdutoMobileScreen>
    with UnidadeSelecaoState<CadastroProdutoMobileScreen>, ValidacaoCodigoProduto<CadastroProdutoMobileScreen> {
  @override
  TextEditingController get campoCodigo => _codigoController;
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
    await showDialog<void>(
      context: context,
      barrierDismissible: false,
      barrierLabel: context.t('productCode.correct'),
      builder: (dialog) => catalogDialog(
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

  static Color get _backgroundColor => SixMobilePalette.background;
  static Color get _primaryColor => SixMobilePalette.primary;
  static Color get _secondaryColor => SixMobilePalette.secondary;
  static Color get _accentColor => SixMobilePalette.accent;
  static Color get _surfaceColor => SixMobilePalette.surface;
  static Color get _mutedTextColor => SixMobilePalette.mutedText;
  static Color get _titleTextColor => SixMobilePalette.titleText;
  static Color get _borderColor => SixMobilePalette.border;
  static Color get _softAccentColor => SixMobilePalette.softAccentSurface;
  static Color get _softNeutralColor => SixMobilePalette.softNeutralSurface;

  static const int _maxImageSlots = 5;

  final _formKey = GlobalKey<FormState>();
  late final ProdutoService _produtoService =
      widget.produtoService ?? ProdutoService();
  late final CategoriaCatalogoApiClient _categoriaApiClient =
      widget.categoriaApiClient ?? HttpCategoriaCatalogoApiClient();
  final ImagePicker _imagePicker = ImagePicker();
  final ScrollController _slotsScrollController = ScrollController();
  late final Listenable _qualidadeListenable;

  final _nomeController = TextEditingController();
  final _codigoController = TextEditingController();
  final _modeloController = TextEditingController(
    text: ProdutoCadastroFormUtils.modeloPadrao,
  );
  final _grupoController = TextEditingController();
  final _precoVendaController = TextEditingController();
  final _tempoGarantiaController = TextEditingController();
  final _estoqueMaxController = TextEditingController();
  final _estoqueMinController = TextEditingController();
  final _valorComissaoController = TextEditingController();
  final _quantidadeEntradaController = TextEditingController();
  final _valorCustoController = TextEditingController();
  final _descricaoController = TextEditingController();
  final _codigoInternoController = TextEditingController();
  final _marcaController = TextEditingController();
  final _fabricanteController = TextEditingController();
  final _unidadeMedidaController = TextEditingController();
  final _quantidadeMinimaVendaController = TextEditingController();
  final _ncmController = TextEditingController();
  final _cestController = TextEditingController();
  final _cfopController = TextEditingController();
  final _origemMercadoriaController = TextEditingController();
  final _cstIcmsController = TextEditingController();
  final _csosnController = TextEditingController();
  final _cstPisController = TextEditingController();
  final _cstCofinsController = TextEditingController();

  late String _tipoSelecionado;
  String? _produtoEmEdicaoId;
  List<CategoriaCatalogoModel> _categoriasCatalogo = <CategoriaCatalogoModel>[];
  bool _carregandoCategorias = false;
  String? _erroCategorias;
  String? _categoriaSelecionadaId;
  String? _categoriaSelecionadaNome;

  bool _ativo = true;
  bool _favorito = false;
  bool _disponivelParaCatalogo = false;
  bool _podeAlterarValorNaHora = false;
  bool _produtoTemComissaoEspecial = false;
  bool _isLoading = false;
  bool _slotsHintPlayed = false;
  String _tipoCadastro = 'RESUMIDO';
  int _etapaAtual = 0;
  bool _jornadaIniciada = false;
  bool _seletorTipoCadastroExpandido = true;
  String _categoriaUnidadeMedida = 'UNIDADE';
  bool _controlaEstoque = true;
  bool _permiteVendaFracionada = false;
  bool _permiteEstoqueNegativo = false;

  final List<_ProdutoImagemSlot> _imagemSlots =
      List<_ProdutoImagemSlot>.generate(
        _maxImageSlots,
        (_) => _ProdutoImagemSlot(),
        growable: false,
      );

  int _slotSelecionadoIndex = 0;

  bool get _isModoEdicao => widget.produtoParaEdicao?.id != null;

  String _t(String key, String fallback) => context.t(key, fallback: fallback);

  ProdutoCadastroNumberFormat _numberFormat() {
    final localeSettings = context.read<LocaleSettingsProvider>();
    return ProdutoCadastroNumberFormat(
      decimalSeparator: localeSettings.decimalSeparator,
      thousandSeparator: localeSettings.thousandSeparator,
    );
  }

  String _decimalInputHint({int decimalPlaces = 2}) {
    final decimalSeparator = context
        .read<LocaleSettingsProvider>()
        .decimalSeparator;
    return '0$decimalSeparator${'0' * decimalPlaces}';
  }

  String _tipoLabel(String tipo) {
    return _normalizarTipo(tipo) == ProdutoCadastroFormUtils.tipoServico
        ? _t('produto.mobile.typeService', 'Serviço')
        : _t('produto.mobile.typeProduct', 'Produto');
  }

  String _categoriaDisplayName(CategoriaCatalogoModel categoria) {
    final caminho = categoria.caminho(_categoriasCatalogo);
    if (categoria.ativo) return caminho;
    return '$caminho (${_t('common.inactive', 'Inativa')})';
  }

  _ProdutoImagemSlot get _slotSelecionado =>
      _imagemSlots[_slotSelecionadoIndex];

  int get _totalImagensSelecionadas =>
      _imagemSlots.where((slot) => slot.image != null).length;

  List<ProdutoImagemModel> get _imagensParaEnvio => _imagemSlots
      .map((slot) => slot.image)
      .whereType<ProdutoImagemModel>()
      .take(_maxImageSlots)
      .toList(growable: false);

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
    final ok=await showStockMovementMobileSheet(context:context, type:tipo, produtoService:_produtoService, produto:produto);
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
        if (!_isModoEdicao) SixMobileSelectionField(label:_rotulo('deliveryMode'),value:_rotulo(_kit.entrega),
          icon:Icons.key_outlined,onTap:()async{
            final v=await showSixMobileSelectionSheet<String>(context:context,
              title:_rotulo('deliveryMode'),emptyTitle:_rotulo('deliveryMode'),
              selectedValue:_kit.entrega,options:[for(final e in formas.entries)
                SixMobileSelectionOption(value:e.value,title:e.key)]);
            if (mounted && v!=null) selecionar(v);
          })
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
    return Padding(padding: const EdgeInsets.symmetric(vertical:12),child:Column(
      crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (!_isModoEdicao) SixMobileSelectionField(label: _rotulo('productStructure'), value: _rotulo(_kit.tipo),
          icon: Icons.category_outlined, onTap: () async {
            if (_isLoading) return;
            final v = await showSixMobileSelectionSheet<String>(context: context,
              title: _rotulo('productStructure'), emptyTitle: _rotulo('productStructure'),
              selectedValue: _kit.tipo, options: [for (final t in tipos.entries)
                SixMobileSelectionOption(value:t.value, title:t.key)]);
            if (mounted && v != null) selecionar(v);
          })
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
            SizedBox(width:double.infinity,child:Text(_kit.nomes[id]??id)),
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
    return SizedBox(width: double.infinity, child: TextFormField(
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
          _catalogCard(child: Column(key: ValueKey(linha.chave), children: [
            CheckboxListTile(
              title: Text(linha.titulo),
              secondary: linha.produtoId == null ? null : const Icon(Icons.check_circle_outline),
              value: linha.selecionada,
              onChanged: _isLoading || linha.produtoId != null ? null :
                  (v) => setState(() => linha.selecionada = v == true),
            ),
            ExpansionTile(title: Text(_rotulo('sku')), subtitle: Text(linha.campos['sku'] ?? _rotulo('autoSku')),
              children: [
              _campoGrade(linha, 'sku'), _campoGrade(linha, 'gtin'),
              _campoGrade(linha, 'price'),
              if (_custoEditavel) _campoGrade(linha, 'cost'),
              if (_saldoVariacao) _campoGrade(linha, 'qty'),
              SizedBox(width:double.infinity,child:TextFormField(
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
          ])),
      ],
    );
    return _catalogCard(child: conteudo);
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
    onChanged: (_) => setState(() => _sugestoes = []),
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
        if (opcoes.isNotEmpty) SixMobileSelectionField(
            label: _rotulo('compativeis'), value: nomes, icon: Icons.devices_outlined,
            onTap: () async {
              if (_ocupadoNaSaida) return;
              final ids = await showSixMobileMultiSelectionSheet<String>(
                context: context, title: _rotulo('compativeis'),
                selectedValues: _modelos.keys.toSet(), allLabel: _rotulo('semModelos'),
                emptyTitle: _rotulo('empty'), searchHint: context.t('common.search'),
                options: [for (final m in opcoes.values) SixMobileSelectionOption(
                  value: m.id, title: m.nome, subtitle: _rotulo(m.global ? 'global' : 'local'))],
              );
              if (mounted && ids != null) _selecionarModelos(ids);
            },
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
        SizedBox(width: double.infinity, child: TextFormField(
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
      final nome = _nomeController.text.trim();
      if (_focoNome.hasFocus || nome.isEmpty) {
        if (mounted && _nomeIgual != null) setState(() => _nomeIgual = null);
        return;
      }
      final tipo = _tipoSelecionado;
      try {
        final itens = await _produtoService.catalogo('nomes', consulta: {'nome': nome, 'tipo': tipo}) as List;
        if (!mounted || tipo != _tipoSelecionado || _focoNome.hasFocus || nome != _nomeController.text.trim()) return;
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
            (chave == 'max' && n < (_numero(_estoqueMinController) ?? 0))) return _rotulo('invalid');
        return null;
      });
  }

  Future<bool> _confirmarFoto(String url) async=>await showDialog<bool>(context:context,
    builder:(ctx)=>catalogDialog(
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
      _catalogCard(child: ListTile(
          leading: Icon(switch (etapa) {
            0 => Icons.inventory_2_outlined,
            1 => Icons.sell_outlined,
            2 => Icons.tune,
            _ => Icons.receipt_long_outlined,
          }, color: context.sixMobileColors.primary),
        title: Text(_rotulosEtapas[etapa]),
        subtitle: etapa == 0 ? Text(_nomeController.text) : etapa == 1 ? Text(_precoVendaController.text.isEmpty ? _rotulo('noPrice') : _precoVendaController.text) : null,
        trailing: IconButton(tooltip: _rotulo('edit'), icon: const Icon(Icons.edit_outlined),
            onPressed: () => setState(() { _revisando = true; _etapaAtual = etapa; })),
      )),
  ]);

  Widget _catalogCard({required Widget child}) {
    final colors = context.sixMobileColors;
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      color: colors.surface,
      elevation: 0,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: colors.border),
      ),
      child: child,
    );
  }

  final _abertos = <String>{};
  int _revisaoErro = 0;
  Widget _expansivel(String chave, Widget conteudo) => _catalogCard(child: ExpansionTile(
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
    return await showDialog<bool>(context: context, builder: (ctx) => catalogDialog(
        icon: const Icon(Icons.pause_circle_outline),
      title: Text(_rotulo('inactivate')), content: Text(numeroCatalogo(saldo, _numberFormat())),
      actions: [
        TextButton(onPressed: () => Navigator.pop(ctx, false), child: Text(_rotulo('cancel'))),
        FilledButton(onPressed: () => Navigator.pop(ctx, true), child: Text(_rotulo('applyStatus'))),
      ])) ?? false;
  }

  Map<String, TextEditingController> get _campos => {
    'nome': _nomeController, 'codigo': campoCodigo, 'sku': _codigoInternoController,
    'modelo': _modeloController, 'grupo': _grupoController, 'garantia': _tempoGarantiaController,
    'unidade': _unidadeMedidaController, 'min': _estoqueMinController, 'max': _estoqueMaxController,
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
        _nomeController.text.trim().isEmpty || (_rascunho == null && !_temMudancas) ||
        EntradaProduto.excesso(_campos, servico: _servicoAtual) != null) return;
    final assinatura = _estadoRascunho();
    if (assinatura == _ultimoRascunho) return;
    setState(() => _salvandoRascunho = true);
    try {
      await _guardar(_nomeController.text.trim(), automatico: true);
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
    if (!automatico && _nomeController.text.trim() != nome) _nomeController.text = nome;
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
          web: false,
          nome: _nomeController.text,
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
      final acao = await showDialog<String>(context: context, barrierDismissible: false,
          builder: (ctx) => catalogDialog(scrollable: true, icon: const Icon(Icons.check_circle_outline),
            title: Text(_rotulo('saved')), content: Text(produto.nomeProduto), actions: [
              TextButton(onPressed: () => Navigator.pop(ctx,'again'), child: Text(_rotulo('again'))),
              TextButton(onPressed: () => Navigator.pop(ctx,'view'), child: Text(_rotulo('view'))),
              FilledButton(onPressed: () => Navigator.pop(ctx,'done'), child: Text(_rotulo('done'))),
            ]));
      if (!mounted) return;
      if (acao == 'view') {
        await showDialog<void>(context: context, builder: (ctx) => catalogDialog(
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
        _buildSectionCard(
          title: _rotulo('stock'), subtitle: _rotulo('reference'), icon: Icons.inventory_2_outlined,
          child: Column(children: [
            if (!_isModoEdicao && _pode('ESTOQUE_INICIAL')) ...[
              SwitchListTile.adaptive(contentPadding: EdgeInsets.zero, value: _entrada,
                  title: Text(_rotulo('initial')), onChanged: (v) => setState(() { _alterado=true;_entrada = v; })),
              if (_entrada) _valor(_quantidadeEntradaController,'qty',dinheiro: false),
            ],
            if (_limites) Wrap(spacing: 14, runSpacing: 14, children: [
              SizedBox(width: double.infinity, child: _valor(_estoqueMinController,'min',dinheiro: false)),
              SizedBox(width: double.infinity, child: _valor(_estoqueMaxController,'max',dinheiro: false)),
            ]),
          ])),
      ],
  ]);

  Widget _comercialCatalogo({bool incluirEstoque = true}) {
    final ver = _pode('CUSTO_VER');
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      _buildSectionCard(
        title: _rotulo('pricing'), subtitle: _rotulo('commercial'), icon: Icons.sell_outlined,
        child: Wrap(runSpacing: 14, spacing: 14, crossAxisAlignment: WrapCrossAlignment.center, children: [
          SizedBox(width: double.infinity, child: _valor(_precoVendaController, _servicoAtual ? 'servicePrice' : 'price')),
          if (ver) SizedBox(width: double.infinity, child: _valor(_valorCustoController,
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
      _buildSectionCard(
        title: _rotulo('availability'), subtitle: _tipoLabel(_tipoSelecionado), icon: Icons.visibility_outlined,
        child: Column(children: [
          SwitchListTile.adaptive(value: _ativo, title: Text(_rotulo(_servicoAtual ? 'enabledService' : 'enabled')),
              onChanged: (v) => setState(() { _alterado=true;_ativo = v; })),
          SwitchListTile.adaptive(value: _podeAlterarValorNaHora, title: Text(_rotulo('changeAtSale')),
              onChanged: (v) => setState(() => _podeAlterarValorNaHora = v)),
          _buildTextField( controller: _tempoGarantiaController, label: _rotulo('warranty')),
        ])),
    ]);
  }

  @override
  void initState() {
    super.initState();
    _qualidadeListenable = Listenable.merge(<Listenable>[
      _nomeController,
      _codigoController,
      _grupoController,
      _precoVendaController,
      _estoqueMinController,
      _estoqueMaxController,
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
    _tipoSelecionado = _normalizarTipo(widget.tipoInicial);
    final acesso = context.read<ColaboradorAutorizacoesProvider?>();
    if (!_isModoEdicao &&
        acesso != null &&
        !acesso.podeCadastrarTipo(_tipoSelecionado)) {
      if (acesso.podeCadastrarServico) _tipoSelecionado = 'SERVICO';
      if (acesso.podeCadastrarProduto) _tipoSelecionado = 'PRODUTO';
    }
    _preencherCamposSeModoEdicao();
    _nomeController.addListener((){if(mounted)setState(()=>_sugestoes=[]);});
    _iniciarCatalogo();
    _marcarInicio();
    _timerRascunho = Timer.periodic(const Duration(seconds: 15), (_) => _autoGuardar());
    carregarUnidades();
    _carregarCategoriasCatalogo();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _playSlotsHint();
    });
  }

  @override
  void dispose() {
    _timerRascunho?.cancel();
    _conteudoDigital.dispose();
    _focoSku.dispose();
    _focoNome.dispose();
    _slotsScrollController.dispose();
    _nomeController.dispose();
    _codigoController.dispose();
    _modeloController.dispose();
    _grupoController.dispose();
    _precoVendaController.dispose();
    _estoqueMinController.dispose();
    _estoqueMaxController.dispose();
    _tempoGarantiaController.dispose();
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

  String _normalizarTipo(String value) {
    return ProdutoCadastroFormUtils.normalizarTipo(value);
  }

  void _preencherCamposSeModoEdicao() {
    final produto = _recarregado ?? widget.produtoParaEdicao;
    if (produto == null) {
      return;
    }

    _produtoEmEdicaoId = _isModoEdicao ? produto.id : null;
    _ativo = produto.ativo;
    _favorito = produto.favorito;
    _disponivelParaCatalogo = produto.disponivelParaCatalogo;
    _tipoCadastro = produto.tipoCadastro.toUpperCase() == 'COMPLETO'
        ? 'COMPLETO'
        : 'RESUMIDO';
    _codigoController.text = produto.codigoDeBarras;
    _nomeController.text = produto.nomeProduto;
    _tipoSelecionado = _normalizarTipo(produto.tipoProduto);
    _categoriaSelecionadaId = produto.objCategoria?.idCategoria;
    _categoriaSelecionadaNome = produto.objCategoria?.nomeCategoria;
    _modeloController.text = produto.modeloProduto.trim().isEmpty
        ? ProdutoCadastroFormUtils.modeloPadrao
        : produto.modeloProduto;
    _grupoController.text = produto.objAgrupamento?.grupoDoProduto ?? '';
    _estoqueMinController.text = numeroCatalogo(produto.limiteMinimo, _numberFormat());
    _estoqueMaxController.text = numeroCatalogo(produto.limiteMaximo, _numberFormat());
    _precoVendaController.text = produto.precoPendente ? '' : numeroCatalogo(produto.precoVenda, _numberFormat(), moeda: true);
    _valorComissaoController.text = numeroCatalogo(produto.objComissao.valorFixoDeComissaoParaEsseProduto, _numberFormat(), moeda: true);
    _produtoTemComissaoEspecial =
        produto.objComissao.produtoTemComissaoEspecial;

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

    final imagens = produto.imagens ?? <ProdutoImagemModel>[];
    for (int i = 0; i < imagens.length && i < _imagemSlots.length; i++) {
      _imagemSlots[i].image = imagens[i];
    }
  }

  Future<void> _carregarCategoriasCatalogo() async {
    setState(() {
      _carregandoCategorias = true;
      _erroCategorias = null;
    });

    try {
      final CategoriaCatalogoListResponse response = await _categoriaApiClient
          .listarCategorias();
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
            '${_t('produto.mobile.categoryLoadHttpError', 'Erro ao carregar categorias')} '
            '(HTTP ${error.statusCode}).';
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _carregandoCategorias = false;
        _erroCategorias = _t(
          'produto.mobile.categoryLoadError',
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

  bool _categoriaCompativelComTipoAtual(CategoriaCatalogoModel categoria) {
    return ProdutoCadastroFormUtils.categoriaCompativelComTipo(
      categoria,
      _tipoSelecionado,
    );
  }

  void _validarCategoriaSelecionadaComTipoAtual() {
    final String? id = _categoriaSelecionadaId;
    if (id == null || id.trim().isEmpty) return;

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

  List<CategoriaCatalogoModel> get _categoriasCompativeis {
    return _categoriasCatalogo
        .where(
          (CategoriaCatalogoModel categoria) =>
              categoria.ativo || (_isModoEdicao && categoria.id == _categoriaSelecionadaId),
        )
        .where(_categoriaCompativelComTipoAtual)
        .toList(growable: false);
  }

  Future<void> _criarCategoriaNaEdicao() async {
    if (_isLoading || _carregandoCategorias) return;
    final categoria = await showDialog<CategoriaCatalogoModel>(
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
  }

  Future<void> _abrirGestaoCategorias() async {
    final bool? alterouCategorias = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => CategoriasProdutosServicosMobileScreen(),
      ),
    );

    if (alterouCategorias == true && mounted) {
      await _carregarCategoriasCatalogo();
    }
  }

  Future<void> _playSlotsHint() async {
    if (_slotsHintPlayed || !mounted || !_slotsScrollController.hasClients) {
      return;
    }

    final MediaQueryData? mediaQuery = MediaQuery.maybeOf(context);
    if (mediaQuery?.disableAnimations == true ||
        mediaQuery?.accessibleNavigation == true) {
      return;
    }

    final maxScroll = _slotsScrollController.position.maxScrollExtent;
    if (maxScroll <= 0) {
      return;
    }

    _slotsHintPlayed = true;
    final hintOffset = math.min(42.0, maxScroll);

    await _slotsScrollController.animateTo(
      hintOffset,
      duration: Duration(milliseconds: 330),
      curve: Curves.easeOutCubic,
    );

    if (!mounted || !_slotsScrollController.hasClients) {
      return;
    }

    await _slotsScrollController.animateTo(
      0,
      duration: Duration(milliseconds: 360),
      curve: Curves.easeOutCubic,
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
        nomeProduto: _nomeController.text,
        tipoProduto: _tipoSelecionado,
        categoriaSelecionadaId: _categoriaSelecionadaId,
        categoriaSelecionadaNome: _categoriaSelecionadaNome,
        categoriaSelecionada: _categoriaSelecionadaEncontrada,
        grupoProduto: _grupoController.text,
        tempoGarantia: _tempoGarantiaController.text,
        podeAlterarValorNaHora: _podeAlterarValorNaHora,
        modeloProduto: _modeloController.text,
        estoqueMaximo: _estoqueMaxController.text,
        estoqueMinimo: _estoqueMinController.text,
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
        usarPrecoVendaComoValorEntradaQuandoVazio: true,
      ),
    );
  }

  Future<void> _salvar({bool fechar = false}) async {
    if (_ocupadoNaSaida) return;
    if (!_validarTamanhos()) return;
    if (!_servicoAtual && !_kit.valido(_numberFormat())) {
      if (_progressivo) _irParaSecao(0);
      _notificar('kitComponentRequired');
      return;
    }
    if (_nomeController.text.trim().isEmpty ||
        (!_servicoAtual && campoCodigo.text.trim().isNotEmpty && campoCodigo.text.trim()!=codigoOriginal && !gtinValido(campoCodigo.text.trim()))) {
      setState(()=>_etapaAtual=0);
      if (_progressivo) _irParaSecao(0);
      _notificar('invalid');return;
    }
    if(!_servicoAtual && _controlaEstoque){
      final min=_numero(_estoqueMinController);
      final max=_numero(_estoqueMaxController);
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

    FocusScope.of(context).unfocus();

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
      final duplicar=await showDialog<bool>(context:context,builder:(ctx)=>catalogDialog(
        icon: const Icon(Icons.content_copy),
        title:Text(_rotulo('blockedType')),actions:[
          TextButton(onPressed:()=>Navigator.pop(ctx),child:Text(_rotulo('cancel'))),
          FilledButton(onPressed:()=>Navigator.pop(ctx,true),child:Text(_rotulo('duplicate')))]));
      if(duplicar==true&&mounted){
        final p=_montarProduto();
        final copia=ProdutoModel.fromJson({...p.toJson(),'id':null,'objEntradaSaidaProduto':[],
          'codigoDeBarras':'','detalhes':{...?p.detalhes?.toJson(),'codigoInterno':'','codigos':[]},'imagens':[]});
        final salvo=await Navigator.of(context).push<bool>(MaterialPageRoute(builder:(_)=>CadastroProdutoMobileScreen(produtoParaEdicao:copia,tipoInicial:p.tipoProduto)));
        if(salvo==true&&mounted){_saiu=true;Navigator.pop(context,true);}
      }
    } on ConflitoVersao {
      if(!mounted || !_isModoEdicao) return;
      try {
        final escolha=await compararCatalogo(context,_produtoService,_recarregado??widget.produtoParaEdicao!,_montarProduto(),false);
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

      final mensagem = e.toString().replaceFirst('Exception: ', '');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _isModoEdicao
                ? '${_t('produto.mobile.updateError', 'Erro ao atualizar produto')}: $mensagem'
                : '${_t('produto.mobile.createError', 'Erro ao cadastrar produto')}: $mensagem',
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  void _alternarFavorito() {
    if (_isLoading) return;

    setState(() {
      _favorito = !_favorito;
    });

    SixTopNotice.show(
      context,
      message: _favorito
          ? _t('produto.favorite.enabledFeedback', 'Favorito ativado')
          : _t('produto.favorite.disabledFeedback', 'Favorito desativado'),
      icon: _favorito ? Icons.favorite_rounded : Icons.favorite_border_rounded,
    );
  }

  void _alternarDisponivelParaCatalogo() {
    if (_isLoading) return;

    setState(() {
      _disponivelParaCatalogo = !_disponivelParaCatalogo;
    });

    SixTopNotice.show(
      context,
      message: _disponivelParaCatalogo
          ? _t(
              'produto.catalog.enabledFeedback',
              'Disponível para catálogo ativado',
            )
          : _t(
              'produto.catalog.disabledFeedback',
              'Disponível para catálogo desativado',
            ),
      icon: _disponivelParaCatalogo
          ? Icons.storefront_rounded
          : Icons.storefront_outlined,
    );
  }

  Widget _buildHeaderAction({
    required bool active,
    required VoidCallback onPressed,
    required String tooltip,
    required IconData icon,
  }) {
    return Semantics(
      button: true,
      label: tooltip,
      child: Tooltip(
        message: tooltip,
        child: IconButton.filledTonal(
          onPressed: onPressed,
          icon: Icon(icon, size: 20),
          style: IconButton.styleFrom(
            backgroundColor: active
                ? SixMobilePalette.onPrimary.withValues(alpha: 0.20)
                : SixMobilePalette.onPrimary.withValues(alpha: 0.08),
            foregroundColor: active
                ? SixMobilePalette.onPrimary
                : SixMobilePalette.heroSupportingText,
          ),
        ),
      ),
    );
  }

  Future<void> _selecionarImagem(ImageSource source, int slotIndex) async {
    if (_isLoading || slotIndex < 0 || slotIndex >= _maxImageSlots) {
      return;
    }

    setState(() {
      _imagemSlots[slotIndex].isLoading = true;
    });

    try {
      final XFile? arquivo = await _imagePicker.pickImage(
        source: source,

      );

      if (arquivo == null) {
        if (!mounted) return;
        setState(() {
          _imagemSlots[slotIndex].isLoading = false;
        });
        return;
      }

      final imagem = await prepararFotoProduto(arquivo);
      if (!mounted) return;
      final bytes = base64Decode(imagem.imagemBase64!);
      setState(() {
        _slotSelecionadoIndex = slotIndex;
        final slot = _imagemSlots[slotIndex];
        _alterado=true;
        slot.previewBytes = bytes;
        slot.image = imagem;
        slot.isLoading = false;
      });
    } catch (_) {
      if (!mounted) return;

      setState(() {
        _imagemSlots[slotIndex].isLoading = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            _t(
              'produto.mobile.imageLoadError',
              'Não foi possível carregar a imagem.',
            ),
          ),
          behavior: SnackBarBehavior.floating,
        ),
      );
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
    });
  }

  void _abrirOpcoesImagem() {
    if (_ocupadoNaSaida) return;
    if (_slotSelecionado.image == null) { _adicionarFotos(); return; }
    final slot = _slotSelecionado;

    showModalBottomSheet<void>(
      context: context,
      showDragHandle: false,
      backgroundColor: Colors.transparent,
      barrierColor: Color(0x47000000),
      useSafeArea: true,
      builder: (BuildContext context) {
        return _MobileBottomSheetFrame(
          child: Semantics(
            container: true,
            label: _t('produto.mobile.imageSheetTitle', 'Imagem do produto'),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const _MobileSheetHandle(),
                SizedBox(height: 16),
                Text(
                  _t('produto.mobile.imageSheetTitle', 'Imagem do produto'),
                  style: TextStyle(
                    color: _titleTextColor,
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                SizedBox(height: 12),
                _ImageActionTile(
                  icon: Icons.photo_camera_outlined,
                  title: _t('produto.mobile.changeImage', 'Trocar'),
                  subtitle: _t(
                    'produto.mobile.takePhotoSubtitle',
                    'Usar a câmera do dispositivo.',
                  ),
                  onTap: () {
                    Navigator.of(context).pop();
                    _selecionarImagem(
                      ImageSource.camera,
                      _slotSelecionadoIndex,
                    );
                  },
                ),
                SizedBox(height: 10),
                _ImageActionTile(
                  icon: Icons.upload_file_outlined,
                  title: _t('produto.web.changeImage', 'Trocar imagem'),
                  subtitle: _t(
                    'produto.mobile.uploadFromGallerySubtitle',
                    'Escolher uma imagem salva no aparelho.',
                  ),
                  onTap: () {
                    Navigator.of(context).pop();
                    _selecionarImagem(
                      ImageSource.gallery,
                      _slotSelecionadoIndex,
                    );
                  },
                ),
                if (slot.image != null) ...[
                  SizedBox(height: 10),
                  _ImageActionTile(
                    icon: Icons.delete_outline,
                    title: _t('produto.mobile.removeImage', 'Remover imagem'),
                    subtitle: context.t('produto.catalogo.removeHint'),
                    isDanger: true,
                    onTap: () {
                      Navigator.of(context).pop();
                      _removerImagemDoSlot(_slotSelecionadoIndex);
                    },
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  InputDecoration _inputDecoration(
    String label, {
    String? hintText,
    Widget? suffixIcon,
  }) {
    return InputDecoration(
      labelText: label,
      hintText: hintText,
      suffixIcon: suffixIcon,
      filled: true,
      fillColor: _surfaceColor,
      hintStyle: TextStyle(color: _mutedTextColor),
      labelStyle: TextStyle(color: _mutedTextColor),
      floatingLabelStyle: TextStyle(
        color: _accentColor,
        fontWeight: FontWeight.w800,
      ),
      contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 15),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: _borderColor),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: _accentColor, width: 1.4),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: SixMobilePalette.errorBorder),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: SixMobilePalette.error, width: 1.4),
      ),
    );
  }

  Widget _buildTextField({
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
      cursorColor: _accentColor,
      style: TextStyle(
        color: _titleTextColor,
        fontSize: 14.5,
        fontWeight: FontWeight.w600,
      ),
      focusNode: codigoProduto ? focoCodigo : controller == _nomeController ? _focoNome : null,
      onChanged: codigoProduto ? (s) { codigoAlterado(s); setState(() {}); } : null,
      decoration: _inputDecoration(label, hintText: hintText)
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

  Widget _buildTipoField() {
    return _MobileSelectorField(
      label: _t('produto.mobile.typeLabel', 'Tipo'),
      value: _tipoLabel(_tipoSelecionado),
      icon:
          _tipoSelecionado == ProdutoCadastroFormUtils.tipoServico
              ? Icons.design_services_outlined
              : Icons.inventory_2_outlined,
      enabled:
          !_isLoading &&
          (_isModoEdicao ||
              (context
                      .watch<ColaboradorAutorizacoesProvider?>()
                      ?.podeCadastrarTipo(
                        _tipoSelecionado == 'SERVICO' ? 'PRODUTO' : 'SERVICO',
                      ) ??
                  true)),
      onTap: _abrirSeletorTipo,
    );
  }

  Future<void> _abrirSeletorTipo() async {
    if (_isLoading) return;

    final String? selected = await showModalBottomSheet<String>(
      context: context,
      showDragHandle: false,
      backgroundColor: Colors.transparent,
      barrierColor: Color(0x47000000),
      useSafeArea: true,
      builder: (BuildContext context) {
        return _MobileBottomSheetFrame(
          child: _TipoProdutoSelectorSheet(
            title: _t('produto.mobile.typeSheetTitle', 'Tipo do cadastro'),
            subtitle: _t(
              'produto.mobile.typeSheetSubtitle',
              'Escolha se este cadastro será vendido como produto ou serviço.',
            ),
            selectedType: _tipoSelecionado,
            productLabel: _t('produto.mobile.typeProduct', 'Produto'),
            productSubtitle: _t(
              'produto.mobile.typeProductSubtitle',
              'Item com estoque, custo e quantidade.',
            ),
            serviceLabel: _t('produto.mobile.typeService', 'Serviço'),
            serviceSubtitle: _t(
              'produto.mobile.typeServiceSubtitle',
              'Atendimento, mão de obra ou serviço sem estoque físico.',
            ),
          ),
        );
      },
    );

    if (!mounted || selected == null || selected == _tipoSelecionado) {
      return;
    }

    setState(() {
      _tipoSelecionado = selected;
      _validarCategoriaSelecionadaComTipoAtual();
    });
  }

  Widget _buildCategoriaField() {
    final List<CategoriaCatalogoModel> categorias = _categoriasCompativeis;
    final bool categoriaSelecionadaExiste = categorias.any(
      (CategoriaCatalogoModel categoria) =>
          categoria.id == _categoriaSelecionadaId,
    );
    final CategoriaCatalogoModel? categoriaSelecionada =
        categoriaSelecionadaExiste ? _categoriaSelecionadaEncontrada : null;
    final String? categoriaLabel = categoriaSelecionada != null
        ? _categoriaDisplayName(categoriaSelecionada)
        : _categoriaSelecionadaNome?.trim();
    final String value = categoriaLabel != null && categoriaLabel.isNotEmpty
        ? categoriaLabel
        : _t('produto.mobile.categoryNone', 'Sem categoria');

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        _MobileSelectorField(
          label: _t('produto.mobile.categoryLabel', 'Categoria'),
          value: value,
          icon: Icons.category_outlined,
          enabled: !_isLoading && !_carregandoCategorias,
          loading: _carregandoCategorias,
          onTap: _abrirSeletorCategoria,
        ),
        if (_carregandoCategorias)
          Padding(
            padding: EdgeInsets.only(top: 8),
            child: Row(
              children: <Widget>[
                SizedBox(
                  height: 14,
                  width: 14,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    color: _accentColor,
                  ),
                ),
                SizedBox(width: 8),
                Expanded(
                  child: Text(
                    _t(
                      'produto.mobile.loadingCategories',
                      'Buscando categorias...',
                    ),
                    style: TextStyle(color: _mutedTextColor, fontSize: 12),
                  ),
                ),
              ],
            ),
          ),
        if (_erroCategorias != null && !_carregandoCategorias)
          Padding(
            padding: EdgeInsets.only(top: 8),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: <Widget>[
                Text(
                  _erroCategorias!,
                  style: TextStyle(
                    color: SixMobilePalette.error,
                    fontWeight: FontWeight.w700,
                    fontSize: 12,
                  ),
                ),
                OutlinedButton.icon(
                  onPressed: _isLoading ? null : _carregarCategoriasCatalogo,
                  icon: Icon(Icons.refresh_rounded, size: 18),
                  label: Text(_t('common.tryAgain', 'Tentar novamente')),
                ),
              ],
            ),
          ),
        if (!_carregandoCategorias &&
            _erroCategorias == null &&
            categorias.isEmpty)
          Padding(
            padding: EdgeInsets.only(top: 8),
            child: Wrap(
              spacing: 8,
              runSpacing: 8,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: <Widget>[
                Text(
                  _t(
                    'produto.mobile.noCategoriesForType',
                    'Nenhuma categoria disponível para este tipo.',
                  ),
                  style: TextStyle(color: _mutedTextColor, fontSize: 12),
                ),
                TextButton.icon(
                  onPressed: _isLoading ? null : _abrirGestaoCategorias,
                  icon: Icon(Icons.category_outlined, size: 18),
                  label: Text(
                    _t(
                      'produto.mobile.manageCategories',
                      'Gerenciar categorias',
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  Future<void> _abrirSeletorCategoria() async {
    if (_isLoading || _carregandoCategorias) return;

    final _CategoriaSelectionResult?
    result = await showModalBottomSheet<_CategoriaSelectionResult>(
      context: context,
      isScrollControlled: true,
      showDragHandle: false,
      backgroundColor: Colors.transparent,
      barrierColor: Color(0x47000000),
      useSafeArea: true,
      builder: (BuildContext sheetContext) {
        return DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.72,
          minChildSize: 0.46,
          maxChildSize: 0.9,
          builder: (BuildContext context, ScrollController scrollController) {
            return _MobileBottomSheetFrame(
              padding: EdgeInsets.fromLTRB(16, 12, 16, 16),
              child: _CategoriaSelectorSheet(
              permitirCriacao: _pode('CATEGORIA_CRIAR'),
                title: _t(
                  'produto.mobile.categorySheetTitle',
                  'Selecionar categoria',
                ),
                subtitle: _t(
                  'produto.mobile.categorySheetSubtitle',
                  'A lista mostra apenas categorias compatíveis com o tipo atual.',
                ),
                searchHint: _t(
                  'produto.mobile.categorySearchHint',
                  'Buscar categoria',
                ),
                noCategoryLabel: _t(
                  'produto.mobile.categoryNone',
                  'Sem categoria',
                ),
                noCategorySubtitle: _t(
                  'produto.mobile.categoryNoneSubtitle',
                  'Salvar este cadastro sem vínculo de categoria.',
                ),
                selectedLabel: _t('common.selected', 'Selecionado'),
                inactiveLabel: _t('common.inactive', 'Inativa'),
                emptyTitle: _t(
                  'produto.mobile.categoryEmptySearchTitle',
                  'Nenhuma categoria encontrada',
                ),
                emptySubtitle: _t(
                  'produto.mobile.categoryEmptySearchSubtitle',
                  'Ajuste a busca ou gerencie as categorias do catálogo.',
                ),
                manageLabel: _t(
                  'produto.mobile.manageCategories',
                  'Gerenciar categorias',
                ),
                categories: _categoriasCompativeis,
                selectedCategoryId: _categoriaSelecionadaId,
                scrollController: scrollController,
                onManageCategories: () {
                  Navigator.of(sheetContext).pop();
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    if (mounted) {
                      _abrirGestaoCategorias();
                    }
                  });
                },
              ),
            );
          },
        );
      },
    );

    if (!mounted || result == null) return;
    if (result.criar) {
      await _criarCategoriaNaEdicao();
      return;
    }

    setState(() {
      _categoriaSelecionadaId = result.id;
      final CategoriaCatalogoModel? categoria = _categoriaSelecionadaEncontrada;
      _categoriaSelecionadaNome = categoria?.nome;
    });
  }

  Widget _buildFieldPair({required Widget first, required Widget second}) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        if (constraints.maxWidth < 360) {
          return Column(
            children: <Widget>[first, SizedBox(height: 12), second],
          );
        }

        return Row(
          children: <Widget>[
            Expanded(child: first),
            SizedBox(width: 12),
            Expanded(child: second),
          ],
        );
      },
    );
  }

  Widget _buildStaggeredEntry({
    required Duration delay,
    required Widget child,
  }) {
    final MediaQueryData? mediaQuery = MediaQuery.maybeOf(context);
    if (mediaQuery?.disableAnimations == true ||
        mediaQuery?.accessibleNavigation == true) {
      return child;
    }

    return SixStaggeredEntry(delay: delay, child: child);
  }

  Widget _buildSectionCard({
    required String title,
    required String subtitle,
    required IconData icon,
    required Widget child,
  }) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: _surfaceColor,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: _borderColor),
        boxShadow: [
          BoxShadow(
            color: SixMobilePalette.navigationShadow,
            blurRadius: 16,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: _softAccentColor,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(icon, color: _accentColor, size: 22),
              ),
              SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: _titleTextColor,
                        fontSize: 17,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    SizedBox(height: 3),
                    Text(
                      subtitle,
                      maxLines: 3,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: _mutedTextColor,
                        fontSize: 12,
                        height: 1.3,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          SizedBox(height: 16),
          child,
        ],
      ),
    );
  }

  Widget _buildFotoCard() {
    final slot = _slotSelecionado;

    return _buildSectionCard(
      title: _t('produto.mobile.photosTitle', 'Fotos do produto'),
      subtitle: _t(
        'produto.mobile.photosSubtitle',
        'Use câmera ou upload. O backend receberá até 5 imagens.',
      ),
      icon: Icons.photo_camera_back_outlined,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _SmallInfoPill(
                icon: Icons.collections_outlined,
                label:
                    '$_totalImagensSelecionadas / $_maxImageSlots '
                    '${_t('produto.mobile.imagesCountSuffix', 'imagens')}',
              ),
              SizedBox(width: 8),
              _SmallInfoPill(
                icon: Icons.ads_click_outlined,
                label:
                    '${context.t('produto.catalogo.photo')} '
                    '${_slotSelecionadoIndex + 1}',
              ),
            ],
          ),
          SizedBox(height: 12),
          _buildImagemAtiva(slot),
          if(_slotSelecionadoIndex>0 && slot.image!=null)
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
          SizedBox(height: 12),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              FilledButton.icon(onPressed: _ocupadoNaSaida || _livre < 0 ? null : _adicionarFotos,
                icon: const Icon(Icons.add_photo_alternate_outlined), label: Text(context.t('produto.catalogo.addPhoto'))),
              OutlinedButton.icon(onPressed: _ocupadoNaSaida || _livre < 0 ? null :
                () => _selecionarImagem(ImageSource.camera, _livre),
                icon: const Icon(Icons.photo_camera_outlined), label: Text(_t('produto.mobile.takePhoto', 'Tirar foto'))),
              if (slot.image != null)
                OutlinedButton.icon(onPressed: _ocupadoNaSaida ? null :
                  () => _selecionarImagem(ImageSource.gallery, _slotSelecionadoIndex),
                  icon: const Icon(Icons.swap_horiz), label: Text(_t('produto.mobile.changeImage', 'Trocar'))),
              if (slot.image != null)
                TextButton.icon(
                  onPressed: _isLoading || slot.isLoading
                      ? null
                      : () => _removerImagemDoSlot(_slotSelecionadoIndex),
                  icon: Icon(Icons.delete_outline),
                  label: Text(_t('produto.mobile.remove', 'Remover')),
                ),
            ],
          ),
          SizedBox(height: 14),
          SizedBox(
            height: 92,
            child: ListView.separated(
              controller: _slotsScrollController,
              scrollDirection: Axis.horizontal,
              itemCount: _maxImageSlots,
              separatorBuilder: (_, __) => SizedBox(width: 10),
              itemBuilder: (context, index) => _buildMiniaturaSlot(index),
            ),
          ),
        ],
      ),
    );
  }

  List<ImagemSugestao> _sugestoes = [];
  bool _buscandoArte=false;
  Future<void> _buscarArte() async {
    final nome=_nomeController.text.trim();
    if(nome.isEmpty||_buscandoArte)return;
    final termo = _buscaFoto.text.trim();
    final client=createHttpClient();
    setState(()=>_buscandoArte=true);
    try{
      final r=await HttpImagemSugestaoApiClient().buscarSugestoes(ImagemSugestaoRequest(
        titulo:termo.isEmpty ? nome : termo,descricao:_modeloController.text.trim(),categoria:_categoriaSelecionadaNome??_grupoController.text.trim(),
        tipo:_servicoAtual?'servico':'produto',quantidade:6),httpClient:client);
      if(mounted && nome==_nomeController.text.trim() && termo==_buscaFoto.text.trim())setState(()=>_sugestoes=r.imagens);
    }catch(_){if(mounted)_notificar('retry');}
    finally{client.close();if(mounted)setState(()=>_buscandoArte=false);}
  }

  Widget _sugestoesCard()=>ImagemSugestoesSection(
    isLoading:_buscandoArte,hasSearched:_sugestoes.isNotEmpty,
    canGenerate:!_isLoading&&_nomeController.text.trim().isNotEmpty,
    sugestoes:_sugestoes,errorMessage:null,usedSuggestionIds:_imagemSlots.map((s)=>s.image?.sugestaoId).whereType<int>().toSet(),
    onGerarSugestoes:_buscarArte,onSelecionarSugestao:(s)async{
      if(!await _confirmarFoto(s.urlAlta)||!mounted||_ocupadoNaSaida)return;
      final i=_imagemSlots.indexWhere((slot)=>slot.image==null);
      if(i<0){_notificar('invalid');return;}
      setState((){
        _slotSelecionadoIndex=i;
        _alterado=true;
        _imagemSlots[i].reset();
        _imagemSlots[i].image=ProdutoImagemModel(origem:'SUGESTAO',nomeArquivo:_nomeController.text,
          url:s.urlAlta,urlMiniatura:s.urlMiniatura,sugestaoId:s.id);
      });
    });

  Widget _buildImagemAtiva(_ProdutoImagemSlot slot) {
    final bool hasImage = slot.image != null;

    return Semantics(
      button: true,
      label: _t('produto.mobile.imageSlotAction', 'Alterar imagem do produto'),
      child: InkWell(
        onTap: _isLoading ? null : _abrirOpcoesImagem,
        borderRadius: BorderRadius.circular(20),
        child: Container(
          height: 210,
          width: double.infinity,
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: _softAccentColor,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: hasImage ? _accentColor : _borderColor,
              width: hasImage ? 1.4 : 1,
            ),
          ),
          child: Stack(
            children: [
              Positioned.fill(
                child: hasImage
                    ? _buildImageContent(slot, fit: BoxFit.cover)
                    : _buildImagePlaceholder(),
              ),
              if (slot.isLoading)
                Positioned.fill(
                  child: Container(
                    color: Colors.black.withValues(alpha: 0.28),
                    child: Center(
                      child: CircularProgressIndicator(strokeWidth: 2),
                    ),
                  ),
                ),
              if (hasImage)
                Positioned(
                  left: 10,
                  bottom: 10,
                  child: Container(
                    padding: EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.56),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      slot.image?.origem == 'UPLOAD'
                          ? _t('produto.mobile.imageUploadTag', 'Upload mobile')
                          : _t('produto.mobile.imageSavedTag', 'Imagem salva'),
                      style: TextStyle(
                        color: SixMobilePalette.onPrimary,
                        fontSize: 11,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ),
              Positioned(
                right: 10,
                bottom: 10,
                child: CircleAvatar(
                  radius: 18,
                  backgroundColor: Colors.black.withValues(alpha: 0.56),
                  child: Icon(
                    Icons.more_horiz,
                    color: SixMobilePalette.onPrimary,
                    size: 20,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildImagePlaceholder() {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Icon(Icons.add_photo_alternate_outlined, size: 42, color: _accentColor),
        SizedBox(height: 10),
        Text(
          context.t('produto.catalogo.empty'),
          textAlign: TextAlign.center,
          style: TextStyle(color: _titleTextColor, fontWeight: FontWeight.w900),
        ),
        SizedBox(height: 4),
        Text(
          _t(
            'produto.mobile.emptyImageSlotSubtitle',
            'Toque para tirar foto ou fazer upload',
          ),
          textAlign: TextAlign.center,
          style: TextStyle(color: _mutedTextColor, fontSize: 12),
        ),
      ],
    );
  }

  Widget _buildMiniaturaSlot(int index) {
    final slot = _imagemSlots[index];
    final bool selected = index == _slotSelecionadoIndex;
    final bool hasImage = slot.image != null;

    return Semantics(
      button: true,
      selected: selected,
      label:
          '${context.t('produto.catalogo.photo')} ${index + 1}'
          '${hasImage ? ', ${_t('produto.mobile.withImage', 'com imagem')}' : ''}',
      child: InkWell(
        onTap: () => setState(() => _slotSelecionadoIndex = index),
        borderRadius: BorderRadius.circular(16),
        child: AnimatedContainer(
          duration: Duration(milliseconds: 180),
          curve: Curves.easeOutCubic,
          width: 82,
          padding: EdgeInsets.all(6),
          decoration: BoxDecoration(
            color: selected ? _softAccentColor : _surfaceColor,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: selected ? _accentColor : _borderColor,
              width: selected ? 1.6 : 1,
            ),
          ),
          child: Column(
            children: [
              Expanded(
                child: Container(
                  clipBehavior: Clip.antiAlias,
                  decoration: BoxDecoration(
                    color: _softNeutralColor,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: slot.isLoading
                      ? Center(
                          child: SizedBox(
                            height: 18,
                            width: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: _accentColor,
                            ),
                          ),
                        )
                      : hasImage
                      ? _buildImageContent(slot, fit: BoxFit.cover)
                      : Center(
                          child: Icon(
                            Icons.add_photo_alternate_outlined,
                            color: _mutedTextColor,
                            size: 20,
                          ),
                        ),
                ),
              ),
              SizedBox(height: 5),
              Text(
                '${index + 1}',
                style: TextStyle(
                  color: selected ? _accentColor : _mutedTextColor,
                  fontSize: 11,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildImageContent(_ProdutoImagemSlot slot, {required BoxFit fit}) {
    final bytes =
        slot.previewBytes ??
        _decodeBase64Image(slot.image?.imagemBase64) ??
        _decodeDataUrl(slot.image?.url);

    if (bytes != null) {
      return Image.memory(bytes, fit: fit, width: double.infinity);
    }

    final url = slot.image?.url;
    if (url != null && url.trim().isNotEmpty) {
      return Image.network(
        url,
        fit: fit,
        width: double.infinity,
        loadingBuilder: (context, child, loadingProgress) {
          if (loadingProgress == null) {
            return child;
          }
          return Center(child: CircularProgressIndicator(strokeWidth: 2));
        },
        errorBuilder: (_, __, ___) {
          return Center(child: Icon(Icons.broken_image_outlined));
        },
      );
    }

    return Center(child: Icon(Icons.broken_image_outlined));
  }

  Uint8List? _decodeDataUrl(String? value) {
    if (value == null || !value.startsWith('data:image')) {
      return null;
    }

    return _decodeBase64Image(value);
  }

  Uint8List? _decodeBase64Image(String? value) {
    if (value == null || value.trim().isEmpty) {
      return null;
    }

    try {
      final payload = value.contains(',') ? value.split(',').last : value;
      return base64Decode(payload);
    } catch (_) {
      return null;
    }
  }

  Widget _buildDadosPrincipaisCard() {
    return _buildSectionCard(
      title: _t('produto.mobile.mainDataTitle', 'Dados principais'),
      subtitle: _t(
        'produto.mobile.mainDataSubtitle',
        'Identificação comercial e classificação.',
      ),
      icon: Icons.badge_outlined,
      child: Column(
        children: [
          _buildTextField(
            controller: _nomeController,
            label: _servicoAtual ? _rotulo('serviceName') : _t('produto.mobile.productNameLabel', 'Nome do produto'),
            hintText: _t(
              'produto.mobile.productNameHint',
              'Ex.: Tela iPhone 13',
            ),
            requiredField: true,
          ),
          SizedBox(height: 12),
          _campoSku(), const SizedBox(height: 12),
          if (!_servicoAtual)
          _buildTextField(
            controller: _codigoController,
            codigoProduto: true,
            label: _rotulo('gtin'),
            hintText: '7891234567895',
          ),
          if (!_servicoAtual) TextButton.icon(icon:const Icon(Icons.qr_code_scanner),label:Text(_rotulo('scan')),
            onPressed:()async{
              final codigo=await Navigator.of(context).push<String>(MaterialPageRoute(builder:(_)=>const LeitorCatalogo()));
              if(!mounted||codigo==null)return;
              final tamanho = EntradaProduto.codigo.contar(codigo);
              if (tamanho > EntradaProduto.codigo.limite) {
                EntradaProduto.codigo.avisar(context, tamanho);
                return;
              }
              setState((){campoCodigo.text=codigo;_alterado=true;});
              codigoAlterado(codigo);
            }),
          if (!_servicoAtual && campoCodigo.text.isNotEmpty && !gtinValido(campoCodigo.text.trim()) && _codigoInternoController.text.isEmpty) _moverCodigo(),
          if (_nomeIgual != null) ConsultaNomesCatalogo(itens: _nomeIgual!),
          SizedBox(height: 12),
          _buildTipoField(),
          SizedBox(height: 12),
          _buildCategoriaField(),
          const SizedBox(height:12),
          _campoUnidadeObrigatorio(),
          SizedBox(height: 12),
          if (!_servicoAtual)
          _buildTextField(
            controller: _modeloController,
            label: _t('produto.mobile.modelLabel', 'Modelo'),
            hintText: ProdutoCadastroFormUtils.modeloPadrao,
          ),
          SizedBox(height: 12),
          _buildTextField(
            controller: _grupoController,
            label: _t('produto.mobile.groupLabel', 'Grupo'),
            hintText: _t(
              'produto.mobile.groupHint',
              'Ex.: Peças, acessórios, mão de obra',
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
        _estoqueMinController.text.trim().isNotEmpty ||
        _estoqueMaxController.text.trim().isNotEmpty;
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
        nomeInformado: _nomeController.text.trim().isNotEmpty,
        precoInformado:
            ProdutoCadastroFormUtils.parseDecimal(
              _precoVendaController.text,
              numberFormat: _numberFormat(),
            ) >
            0,
        categoriaInformada: _categoriaSelecionadaId?.trim().isNotEmpty == true,
        identificadorInformado:
            _codigoController.text.trim().isNotEmpty ||
            _codigoInternoController.text.trim().isNotEmpty,
        organizacaoInformada: _grupoController.text.trim().isNotEmpty,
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

  List<String> get _rotulosEtapas => _cadastroCompleto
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

  String get _rotuloTipoCadastroSelecionado => _cadastroCompleto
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

  Widget _buildTipoCadastroSelector({double? alturaDisponivelMobile}) {
    return EscolhaCadastroProduto(
      web: false,
      alturaDisponivelMobile: alturaDisponivelMobile,
      selecionado: _jornadaIniciada ? _tipoCadastro : null,
      escolher: _selecionarTipoCadastro,
      listar: () async => await _produtoService.catalogo('rascunhos') as List,
      abrir: _abrirRascunhos,
    );
  }

  Widget _buildTipoCadastroCompacto() {
    final String nivelSelecionado = _rotuloTipoCadastroSelecionado;
    final String rotuloTipo = _t(
      'produto.journey.modeLabel',
      'Tipo de cadastro',
    );
    final String alterar = context.t('produto.journey.changeMode');

    return Semantics(
      key: const ValueKey<String>('produto-tipo-cadastro-compacto-mobile'),
      button: true,
      label: '$rotuloTipo: $nivelSelecionado. $alterar',
      child: Material(
        color: _surfaceColor,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          onTap: _abrirSeletorTipoCadastro,
          borderRadius: BorderRadius.circular(18),
          child: Container(
            constraints: const BoxConstraints(minHeight: 64),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 11),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: _borderColor),
            ),
            child: Row(
              children: <Widget>[
                Container(
                  width: 38,
                  height: 38,
                  decoration: BoxDecoration(
                    color: _softAccentColor,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    _cadastroCompleto
                        ? Icons.fact_check_outlined
                        : Icons.bolt_outlined,
                    color: _accentColor,
                    size: 20,
                  ),
                ),
                const SizedBox(width: 11),
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        rotuloTipo,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: _mutedTextColor,
                          fontSize: 11,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        nivelSelecionado,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: _titleTextColor,
                          fontSize: 14,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Text(
                  alterar,
                  style: TextStyle(
                    color: _accentColor,
                    fontSize: 12,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(width: 2),
                Icon(Icons.expand_more_rounded, color: _accentColor, size: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTipoCadastroControl() {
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
      child: exibirSeletorCompleto
          ? KeyedSubtree(
              key: const ValueKey<String>(
                'produto-tipo-cadastro-expandido-mobile',
              ),
              child: _buildTipoCadastroSelector(),
            )
          : _buildTipoCadastroCompacto(),
    );
  }

  Widget _buildJourneyProgress() {
    final List<String> rotulos = _rotulosEtapas;
    final QualidadeCadastroProduto qualidade = _qualidadeCadastro;
    final List<MelhoriaQualidadeCadastroProduto> melhorias = qualidade.melhorias
        .take(2)
        .toList(growable: false);
    final LocaleSettingsProvider locale = context
        .watch<LocaleSettingsProvider>();
    final String percentual = locale.formatPercent(qualidade.percentual);
    return Semantics(
      container: true,
      label:
          '${context.t('produto.quality.title')}: '
          '$percentual. ${_rotuloNivelQualidade(qualidade.nivel)}. '
          '${_t('produto.journey.step', 'Etapa')} ${_etapaAtual + 1} '
          '${_t('produto.journey.of', 'de')} $_totalEtapas',
      child: Container(
        padding: EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: _surfaceColor,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: _borderColor),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: <Widget>[
                TweenAnimationBuilder<double>(
                  tween: Tween<double>(end: qualidade.percentual / 100),
                  duration: Duration(milliseconds: 320),
                  curve: Curves.easeOutCubic,
                  builder: (BuildContext context, double value, Widget? child) {
                    return SizedBox(
                      width: 62,
                      height: 62,
                      child: Stack(
                        alignment: Alignment.center,
                        children: <Widget>[
                          SizedBox.expand(
                            child: CircularProgressIndicator(
                              value: value,
                              strokeWidth: 6,
                              strokeCap: StrokeCap.round,
                              color: _accentColor,
                              backgroundColor: SixMobilePalette.activeBorder,
                            ),
                          ),
                          Text(
                            locale.formatPercent(value * 100),
                            style: TextStyle(
                              color: _titleTextColor,
                              fontSize: 14,
                              fontWeight: FontWeight.w900,
                            ),
                          ),
                        ],
                      ),
                    );
                  },
                ),
                SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        context.t('produto.quality.title'),
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: _titleTextColor,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      SizedBox(height: 5),
                      Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: 9,
                          vertical: 4,
                        ),
                        decoration: BoxDecoration(
                          color: _softAccentColor,
                          borderRadius: BorderRadius.circular(999),
                        ),
                        child: Text(
                          _rotuloNivelQualidade(qualidade.nivel),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: _accentColor,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w800,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            if (melhorias.isNotEmpty) ...<Widget>[
              SizedBox(height: 12),
              Text(
                context.t('produto.quality.nextActions'),
                style: TextStyle(
                  color: _mutedTextColor,
                  fontSize: 12,
                  height: 1.35,
                ),
              ),
              SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: melhorias
                    .map((melhoria) {
                      return Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: 10,
                          vertical: 7,
                        ),
                        decoration: BoxDecoration(
                          color: _softNeutralColor,
                          borderRadius: BorderRadius.circular(999),
                          border: Border.all(color: _borderColor),
                        ),
                        child: Text(
                          '${_rotuloMelhoria(melhoria.criterio)} '
                          '+${locale.formatPercent(melhoria.pontos)}',
                          style: TextStyle(
                            color: _titleTextColor,
                            fontSize: 11.5,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      );
                    })
                    .toList(growable: false),
              ),
            ] else ...<Widget>[
              SizedBox(height: 10),
              Text(
                context.t('produto.quality.completeMessage'),
                style: TextStyle(
                  color: _mutedTextColor,
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
            SizedBox(height: 14),
            Divider(height: 1, color: _borderColor),
            SizedBox(height: 14),
            Text(
              '${_t('produto.journey.step', 'Etapa')} ${_etapaAtual + 1} '
              '${_t('produto.journey.of', 'de')} $_totalEtapas · ${rotulos[_etapaAtual]}',
              style: TextStyle(
                color: _titleTextColor,
                fontWeight: FontWeight.w900,
              ),
            ),
            SizedBox(height: 10),
            Row(
              children: List<Widget>.generate(rotulos.length, (int index) {
                final bool concluida = index < _etapaAtual;
                final bool atual = index == _etapaAtual;
                return Expanded(
                  child: AnimatedContainer(
                    duration: Duration(milliseconds: 180),
                    height: 5,
                    margin: EdgeInsets.only(
                      right: index == rotulos.length - 1 ? 0 : 6,
                    ),
                    decoration: BoxDecoration(
                      color: concluida || atual
                          ? _accentColor
                          : SixMobilePalette.activeBorder,
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                );
              }),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDetalhesComplementaresCard() {
    return _buildSectionCard(
      title: _t('produto.journey.detailsTitle', 'Detalhes complementares'),
      subtitle: _t(
        'produto.journey.detailsSubtitle',
        'Informações opcionais para busca, catálogo e organização.',
      ),
      icon: Icons.notes_outlined,
      child: Column(
        children: <Widget>[
          _buildTextField(
            controller: _descricaoController,
            label: _t('produto.fields.description', 'Descrição'),
            hintText: _t(
              'produto.fields.descriptionHint',
              'Características ou observações do item',
            ),
            maxLines: 3,
          ),
          SizedBox(height: 12),
          _buildFieldPair(
            first: _buildTextField(
              controller: _marcaController,
              label: _t('produto.fields.brand', 'Marca'),
            ),
            second: _buildTextField(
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
        await Navigator.of(context).push<void>(
          MaterialPageRoute(builder: (_) => const UnidadesMedidaMobileScreen()),
        );
        if (mounted) await carregarUnidades();
        return;
      }
      if (escolha == adicionar || escolha == editar) {
        await editarOpcao(
          unidade: escolha == editar ? editavel : null,
          mobile: true,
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

    return SixMobileSelectionField(
      label: "${context.t('units.title')} *",
      value: valor.isEmpty ? context.t('units.choose') : valor,
      icon: Icons.straighten,
      onTap: () async {
        final escolha = await showSixMobileSelectionSheet<String>(
          context: context,
          title: context.t('units.title'),
          selectedValue: valor,
          emptyTitle: context.t('units.title'),
          options:
              itens
                  .map((v) => SixMobileSelectionOption(value: v, title: v))
                  .toList(),
        );
        if (escolha != null && mounted) await selecionar(escolha);
      },
    );
  }

  Widget _buildRegrasOperacionaisCard() {
    return _buildSectionCard(
      title: _t('produto.journey.operationalRulesTitle', 'Regras operacionais'),
      subtitle: _t(
        'produto.journey.operationalRulesSubtitle',
        'Defina como este item será medido, vendido e controlado.',
      ),
      icon: Icons.tune_outlined,
      child: Column(
        children: <Widget>[
          _buildTextField(
              controller: _quantidadeMinimaVendaController,
              label: _t(
                'produto.fields.minimumSaleQuantity',
                'Quantidade mínima',
              ),
              keyboardType: TextInputType.numberWithOptions(decimal: true),
          ),
          SizedBox(height: 12),
          if (!_servicoAtual)
          _SwitchCard(
            title: _t('produto.fields.trackStock', 'Controlar estoque'),
            subtitle: _t(
              'produto.fields.trackStockHelp',
              'Movimenta saldo nas entradas e vendas.',
            ),
            value: _controlaEstoque,
            onChanged: _isLoading
                ? null
                : (bool value) => setState(() => _controlaEstoque = value),
          ),
          SizedBox(height: 10),
          _SwitchCard(
            title: _t(
              'produto.fields.allowFractionalSale',
              'Permitir venda fracionada',
            ),
            subtitle: _t(
              'produto.fields.allowFractionalSaleHelp',
              'Aceita quantidades decimais, como peso, área ou volume.',
            ),
            value: _permiteVendaFracionada,
            onChanged: _isLoading
                ? null
                : (bool value) =>
                      setState(() => _permiteVendaFracionada = value),
          ),
          SizedBox(height: 10),
          if (!_servicoAtual)
          _SwitchCard(
            title: _t(
              'produto.fields.allowNegativeStock',
              'Permitir estoque negativo',
            ),
            subtitle: _t(
              'produto.fields.allowNegativeStockHelp',
              'Mantém a venda disponível mesmo sem saldo suficiente.',
            ),
            value: _permiteEstoqueNegativo,
            onChanged: _isLoading
                ? null
                : (bool value) =>
                      setState(() => _permiteEstoqueNegativo = value),
          ),
        ],
      ),
    );
  }

  Widget _buildDadosFiscaisCard() {
    return _buildSectionCard(
      title: _t('produto.journey.fiscalTitle', 'Dados fiscais e contábeis'),
      subtitle: _t(
        'produto.journey.fiscalSubtitle',
        'Preencha somente o que sua operação ou contador exigir.',
      ),
      icon: Icons.receipt_long_outlined,
      child: Column(
        children: <Widget>[
          _buildFieldPair(
            first: _buildTextField(
              controller: _ncmController,
              label: _t('produto.fields.ncm', 'NCM'),
            ),
            second: _buildTextField(
              controller: _cestController,
              label: _t('produto.fields.cest', 'CEST'),
            ),
          ),
          SizedBox(height: 12),
          _buildFieldPair(
            first: _buildTextField(
              controller: _cfopController,
              label: _t('produto.fields.cfop', 'CFOP'),
            ),
            second: _buildTextField(
              controller: _origemMercadoriaController,
              label: _t('produto.fields.goodsOrigin', 'Origem da mercadoria'),
            ),
          ),
          SizedBox(height: 12),
          _buildFieldPair(
            first: _buildTextField(
              controller: _cstIcmsController,
              label: _t('produto.fields.cstIcms', 'CST ICMS'),
            ),
            second: _buildTextField(
              controller: _csosnController,
              label: _t('produto.fields.csosn', 'CSOSN'),
            ),
          ),
          SizedBox(height: 12),
          _buildFieldPair(
            first: _buildTextField(
              controller: _cstPisController,
              label: _t('produto.fields.cstPis', 'CST PIS'),
            ),
            second: _buildTextField(
              controller: _cstCofinsController,
              label: _t('produto.fields.cstCofins', 'CST COFINS'),
            ),
          ),
        ],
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

  Widget _buildReviewCard() {
    final LocaleSettingsProvider locale = context
        .watch<LocaleSettingsProvider>();
    final double preco = ProdutoCadastroFormUtils.parseDecimal(
      _precoVendaController.text,
      numberFormat: _numberFormat(),
    );
    return _buildSectionCard(
      title: _t('produto.journey.reviewTitle', 'Revise antes de concluir'),
      subtitle: _t(
        'produto.journey.reviewSubtitle',
        'Você ainda poderá editar o produto depois do cadastro.',
      ),
      icon: Icons.checklist_rtl_outlined,
      child: Column(
        children: <Widget>[
          _ProdutoReviewRowMobile(
            label: _t('produto.mobile.productNameLabel', 'Nome do produto'),
            value: _nomeController.text.trim().isEmpty
                ? _t('common.notInformed', 'Não informado')
                : _nomeController.text.trim(),
          ),
          _ProdutoReviewRowMobile(
            label: _t('produto.mobile.salePriceLabel', 'Preço de venda'),
            value: _precoVendaController.text.trim().isEmpty
                  ? _t('common.notInformed', 'Não informado')
                  : locale.formatCurrency(preco),
          ),
          _ProdutoReviewRowMobile(
            label: _t('produto.fields.unitCode', 'Unidade de medida'),
            value: catalogo?.buscar(_unidadeMedidaController.text)?.label(Localizations.localeOf(context).languageCode) ?? _unidadeMedidaController.text,
          ),
          _ProdutoReviewRowMobile(
            label: _t('produto.journey.modeLabel', 'Tipo de cadastro'),
            value: _cadastroCompleto
                ? _t('produto.journey.completeTitle', 'Cadastro completo')
                : _t('produto.journey.summaryTitle', 'Cadastro resumido'),
            isLast: true,
          ),
        ],
      ),
    );
  }

  Future<void> _duplicarProdutoSeletivo() async {
    if (_ocupadoNaSaida || !_isModoEdicao) return;
    final acesso = context.read<ColaboradorAutorizacoesProvider?>();
    if (acesso != null && !acesso.podeCadastrarTipo(_tipoSelecionado)) return;
    final copia = await escolherCopiaProduto(context, _recarregado ?? widget.produtoParaEdicao!,
      fiscal: context.read<LocaleSettingsProvider>().countryCode.toUpperCase() == 'BR');
    if (!mounted || copia == null) return;
    await Navigator.of(context).push<bool>(MaterialPageRoute(builder: (_) => CadastroProdutoMobileScreen(produtoParaEdicao: copia, tipoInicial: copia.tipoProduto)));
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
        return _nomeController.text.trim().isEmpty ? null : t('nameEntered');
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

  Future<void> _abrirSecoesProduto() async {
    final selecionada = await showSixMobileSelectionSheet<int>(
      context: context,
      title: context.t('produto.sections.title'),
      emptyTitle: context.t('produto.sections.title'),
      selectedValue: _secaoProduto,
      options: [
        for (var i = 0; i < _secoesProduto.length; i++)
          SixMobileSelectionOption(value: i, title: _secoesProduto[i],
            subtitle: _situacaoSecaoProduto(i)),
      ],
    );
    if (!mounted || selecionada == null) return;
    _irParaSecao(selecionada);
  }

  Widget _navegacaoProdutoMobile() => Row(children: [
    IconButton(
      tooltip: MaterialLocalizations.of(context).previousPageTooltip,
      onPressed: _ocupadoNaSaida || _secaoProduto == 0
          ? null : () => _irParaSecao(_secaoProduto - 1),
      icon: const Icon(Icons.chevron_left),
    ),
    Expanded(child: OutlinedButton.icon(
      onPressed: _ocupadoNaSaida ? null : _abrirSecoesProduto,
      icon: const Icon(Icons.list_rounded),
      label: Text(context.t('produto.sections.title'),
        overflow: TextOverflow.ellipsis),
    )),
    IconButton(
      tooltip: MaterialLocalizations.of(context).nextPageTooltip,
      onPressed: _ocupadoNaSaida || _secaoProduto == 6
          ? null : () => _irParaSecao(_secaoProduto + 1),
      icon: const Icon(Icons.chevron_right),
    ),
  ]);

  List<Widget> _conteudoDaEtapa() {
    if (_progressivo) {
      return [
        if (!_isModoEdicao && !_alterado) TextButton.icon(onPressed: _recuperar,
          icon: const Icon(Icons.history), label: Text(_rotulo('drafts'))),
        _secaoAncorada(0, [_estadoDoRascunho(), _buildDadosPrincipaisCard(),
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
          _buildFotoCard(),
          ValueListenableBuilder(valueListenable: _nomeController,
            builder: (_, nome, __) => nome.text.trim().isEmpty
                ? const SizedBox.shrink()
                : Column(children: [_refinarFotos(), _sugestoesCard()])),
        ]),
        _secaoAncorada(3, [
                if (!_controlaEstoque) Text(context.t('produto.sections.stockDisabled')),
                _estoqueCatalogo(), _saldoAtual(),
              ]),
        _secaoAncorada(4, [
          if (_kit.simples) _variacoes(),
          if (!_servicoAtual) _compatibilidade(),
          _catalogCard(child: ExpansionTile(title: Text(_rotulo('maisDetalhes')),
            initiallyExpanded: _obrigatorios.contains('exigirMarca') ||
                _situacaoSecaoProduto(4) != null,
            children: [_buildDetalhesComplementaresCard(), _fichaDaCategoria(),
              for (final k in _extras.keys) _lista(k)])),
        ]),
        _secaoAncorada(5, [
          if (context.watch<LocaleSettingsProvider>().countryCode.toUpperCase() == 'BR' ||
                    _situacaoSecaoProduto(5) != null)
                  _expansivel('produto.journey.fiscalTitle', _buildDadosFiscaisCard())
                else Text(context.t('produto.sections.fiscalNotApplicable')),
        ]),
        _secaoAncorada(6, [
          _regrasDoItem(_expansivel('produto.journey.operationalRulesTitle',
              _buildRegrasOperacionaisCard())),
          _buildReviewCard(),
          _revisaoAlteracoesProduto(),
        ]),
      ];
    }
    if (_etapaAtual == 0) {
      return <Widget>[
        _buildFotoCard(), const SizedBox(height: 16),
        _buildDadosPrincipaisCard(),
        if(_nomeController.text.trim().isNotEmpty)_sugestoesCard(),
        if (_cadastroCompleto) ...<Widget>[
          SizedBox(height: 16),
          _buildDetalhesComplementaresCard(),
        ],
      ];
    }
    if (_etapaAtual == 1) {
      return [_comercialCatalogo()];
    }
    if (_cadastroCompleto && _etapaAtual == 2) {
      return [_regrasDoItem(_expansivel('produto.journey.operationalRulesTitle', _buildRegrasOperacionaisCard()))];
    }
    if (_cadastroCompleto && _etapaAtual == 3) {
      return [_expansivel('produto.journey.fiscalTitle', _buildDadosFiscaisCard())];
    }
    return [_revisarEtapas(), _buildReviewCard(), const SizedBox(height: 16), _buildFotoCard(),if(_nomeController.text.trim().isNotEmpty)_sugestoesCard()];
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

  @override
  Widget build(BuildContext context) {
    registrarAcessoVisivel(context, _isModoEdicao ? null : _tipoSelecionado == 'SERVICO' ? PermissaoColaborador.servicos : PermissaoColaborador.produtos);
    return PopScope(
      canPop: _saiu,
      onPopInvokedWithResult: (didPop, result) { if (!didPop) _sair(); },
      child: SixMobilePageShell(
      leading: BackButton(onPressed: () => _sair(), color: _titleTextColor),
      title: _isModoEdicao
          ? _t('produto.mobile.editProductTitle', 'Editar produto')
          : context.t('produto.journey.create'),
      backgroundColor: _backgroundColor,
      primaryColor: _primaryColor,
      secondaryColor: _secondaryColor,
      accentColor: _accentColor,
      enableAnimatedBackground: false,
      toolbarHeight: 48,
      initialContentSpacing: 4,
      scrollEffectOffset: 24,
      scrolledSurfaceOpacity: 0.66,
      actions: <Widget>[
        _buildHeaderAction(
          active: _favorito,
          onPressed: _alternarFavorito,
          tooltip: _favorito
              ? _t('produto.favorite.removeTooltip', 'Remover dos favoritos')
              : _t('produto.favorite.addTooltip', 'Marcar como favorito'),
          icon: _favorito
              ? Icons.favorite_rounded
              : Icons.favorite_border_rounded,
        ),
        _buildHeaderAction(
          active: _disponivelParaCatalogo,
          onPressed: _alternarDisponivelParaCatalogo,
          tooltip: _disponivelParaCatalogo
              ? _t(
                  'produto.catalog.disableTooltip',
                  'Retirar da disponibilidade para catálogo',
                )
              : _t(
                  'produto.catalog.enableTooltip',
                  'Disponibilizar para catálogo',
                ),
          icon: _disponivelParaCatalogo
              ? Icons.storefront_rounded
              : Icons.storefront_outlined,
        ),
      ],
      bodyBuilder:
          (
            BuildContext context,
            ScrollController scrollController,
            double topInset,
          ) {
            if (!_jornadaIniciada) {
              return SafeArea(
                top: false,
                child: LayoutBuilder(builder: (context, viewport) {
                  final margem = EdgeInsets.fromLTRB(16, topInset + 16, 16, 16);
                  final altura = math.max(0.0, viewport.maxHeight - margem.vertical);
                  return SingleChildScrollView(
                    controller: scrollController,
                    padding: margem,
                    child: _buildStaggeredEntry(
                      delay: const Duration(milliseconds: 110),
                      child: KeyedSubtree(
                        key: const ValueKey('produto-tipo-cadastro-expandido-mobile'),
                        child: _buildTipoCadastroSelector(alturaDisponivelMobile: altura),
                      ),
                    ),
                  );
                }),
              );
            }
            return SafeArea(
              top: false,
              child: Form(
                key: _formKey,
          onChanged: () { if(!_alterado) setState(()=>_alterado=true); },
                child: ListView(
                  controller: scrollController,
                  physics: AlwaysScrollableScrollPhysics(),
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  padding: EdgeInsets.fromLTRB(16, topInset + 8, 16, 112),
                  children: [
                      if (!_progressivo && _jornadaIniciada)
                    _buildStaggeredEntry(
                      delay: Duration(milliseconds: 60),
                      child: AnimatedBuilder(
                        animation: _qualidadeListenable,
                        builder: (BuildContext context, Widget? child) =>
                            _buildJourneyProgress(),
                      ),
                    ),
                    SizedBox(height: 16),
                    if (!_progressivo) _buildStaggeredEntry(
                      delay: Duration(milliseconds: 110),
                      child: _buildTipoCadastroControl(),
                    ),
                    SizedBox(height: 16),
                      if (_jornadaIniciada)
                    AnimatedSwitcher(
                      duration: Duration(milliseconds: 220),
                      child: Column(
                        key: ValueKey<String>(_progressivo ? 'secoes-produto' : '$_tipoCadastro-$_etapaAtual'),
                        children: _conteudoDaEtapa(),
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
      bottomNavigationBar: _jornadaIniciada ? _buildBottomActionBar() : null,
    ));
  }

  Widget _buildBottomActionBar() {
    final teclado = MediaQuery.viewInsetsOf(context).bottom > 0;
    return SafeArea(
      top: false,
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 16, vertical: teclado ? 2 : 10),
        decoration: BoxDecoration(
          color: _surfaceColor,
          border: Border(top: BorderSide(color: _borderColor)),
          boxShadow: [
            BoxShadow(
              color: SixMobilePalette.navigationShadow,
              blurRadius: 18,
              offset: Offset(0, -8),
            ),
          ],
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (_progressivo && !teclado) _navegacaoProdutoMobile(),
            if (!_isModoEdicao) ...[
              OutlinedButton.icon(
                style: OutlinedButton.styleFrom(
                  visualDensity: teclado ? VisualDensity.compact : VisualDensity.standard,
                  minimumSize: Size(0, teclado ? 36 : 44),
                ),
                onPressed: _ocupadoNaSaida ? null : () => _sair(direto: true),
                icon: const Icon(Icons.save_outlined, size: 18),
                label: Text(_rotulo('draft'), textAlign: TextAlign.center),
              ),
              SizedBox(height: teclado ? 0 : 8),
            ],
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: _isLoading ? null : _voltarEtapa,
                    child: Text(
                      _progressivo || _etapaAtual == 0
                          ? _t('common.cancel', 'Cancelar')
                          : _t('common.back', 'Voltar'),
                    ),
                  ),
                ),
                if (_progressivo && _isModoEdicao)
                  IconButton(tooltip: _rotulo('desfazer'), icon: const Icon(Icons.undo),
                    onPressed: _ocupadoNaSaida ? null : _desfazer)
                else if (_progressivo && widget.onCriado == null)
                  IconButton(tooltip: _rotulo('fecharCadastro'), icon: const Icon(Icons.save_alt),
                    onPressed: _ocupadoNaSaida ? null : () => _salvar(fechar: true)),
                SizedBox(width: 12),
                Expanded(
                  flex: 2,
                  child: FilledButton.icon(
                    onPressed: _isLoading
                        ? null
                        : (_progressivo || _etapaAtual == _totalEtapas - 1
                              ? _salvar
                              : _avancarEtapa),
                    icon: _isLoading
                        ? SizedBox(
                            height: 18,
                            width: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: SixMobilePalette.onPrimary,
                            ),
                          )
                        : Icon(
                            _progressivo || _etapaAtual == _totalEtapas - 1
                                ? Icons.save_outlined
                                : Icons.arrow_forward_rounded,
                          ),
                    label: Text(
                      _isLoading
                          ? _t('common.saving', 'Salvando...')
                          : (!_progressivo && _etapaAtual < _totalEtapas - 1
                                ? _t('common.continue', 'Continuar')
                                : (_isModoEdicao
                                      ? _t(
                                          'produto.mobile.saveEdit',
                                          'Salvar edição',
                                        )
                                      : _t(
                                          'produto.mobile.saveProduct',
                                          'Salvar produto',
                                        ))),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _ProdutoReviewRowMobile extends StatelessWidget {
  const _ProdutoReviewRowMobile({
    required this.label,
    required this.value,
    this.isLast = false,
  });

  final String label;
  final String value;
  final bool isLast;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.symmetric(vertical: 11),
      decoration: BoxDecoration(
        border: isLast
            ? null
            : Border(bottom: BorderSide(color: SixMobilePalette.border)),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                color: SixMobilePalette.mutedText,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          SizedBox(width: 12),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.right,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: SixMobilePalette.titleText,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CategoriaSelectionResult {
  const _CategoriaSelectionResult(this.id) : criar = false;
  const _CategoriaSelectionResult.nova() : criar = true, id = null;

  final bool criar;

  final String? id;
}

class _MobileBottomSheetFrame extends StatelessWidget {
  const _MobileBottomSheetFrame({
    required this.child,
    this.padding = const EdgeInsets.fromLTRB(16, 12, 16, 16),
  });

  final Widget child;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Container(
        margin: EdgeInsets.fromLTRB(12, 0, 12, 12),
        padding: padding,
        decoration: BoxDecoration(
          color: SixMobilePalette.surface,
          borderRadius: BorderRadius.circular(28),
          boxShadow: <BoxShadow>[
            BoxShadow(
              color: SixMobilePalette.heroShadow,
              blurRadius: 28,
              offset: Offset(0, 12),
            ),
          ],
        ),
        child: child,
      ),
    );
  }
}

class _MobileSheetHandle extends StatelessWidget {
  const _MobileSheetHandle();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        width: 42,
        height: 4,
        decoration: BoxDecoration(
          color: SixMobilePalette.activeBorder,
          borderRadius: BorderRadius.circular(999),
        ),
      ),
    );
  }
}

class _MobileSelectorField extends StatelessWidget {
  const _MobileSelectorField({
    required this.label,
    required this.value,
    required this.icon,
    required this.onTap,
    this.enabled = true,
    this.loading = false,
  });

  final String label;
  final String value;
  final IconData icon;
  final VoidCallback onTap;
  final bool enabled;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final bool effectiveEnabled = enabled && !loading;

    return Semantics(
      button: true,
      enabled: effectiveEnabled,
      label: '$label. $value',
      child: Material(
        color: SixMobilePalette.surface,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          onTap: effectiveEnabled ? onTap : null,
          borderRadius: BorderRadius.circular(16),
          child: Container(
            constraints: BoxConstraints(minHeight: 58),
            padding: EdgeInsets.fromLTRB(14, 10, 12, 10),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: effectiveEnabled
                    ? SixMobilePalette.border
                    : SixMobilePalette.activeBorder,
              ),
            ),
            child: Row(
              children: <Widget>[
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: SixMobilePalette.softAccentSurface,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(icon, color: SixMobilePalette.accent, size: 19),
                ),
                SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: SixMobilePalette.mutedText,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      SizedBox(height: 3),
                      Text(
                        value,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: effectiveEnabled
                              ? SixMobilePalette.titleText
                              : SixMobilePalette.mutedText,
                          fontSize: 15,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                    ],
                  ),
                ),
                SizedBox(width: 8),
                if (loading)
                  SizedBox(
                    width: 18,
                    height: 18,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: SixMobilePalette.accent,
                    ),
                  )
                else
                  Icon(
                    Icons.keyboard_arrow_down_rounded,
                    color: effectiveEnabled
                        ? SixMobilePalette.accent
                        : SixMobilePalette.mutedText,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _TipoProdutoSelectorSheet extends StatelessWidget {
  const _TipoProdutoSelectorSheet({
    required this.title,
    required this.subtitle,
    required this.selectedType,
    required this.productLabel,
    required this.productSubtitle,
    required this.serviceLabel,
    required this.serviceSubtitle,
  });

  final String title;
  final String subtitle;
  final String selectedType;
  final String productLabel;
  final String productSubtitle;
  final String serviceLabel;
  final String serviceSubtitle;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      container: true,
      label: title,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const _MobileSheetHandle(),
          SizedBox(height: 16),
          _SheetTitleBlock(
            icon: Icons.tune_rounded,
            title: title,
            subtitle: subtitle,
          ),
          SizedBox(height: 16),
          _SelectionOptionTile(
            icon: Icons.inventory_2_outlined,
            title: productLabel,
            subtitle: productSubtitle,
            selected: selectedType == ProdutoCadastroFormUtils.tipoProduto,
            onTap: () =>
                Navigator.of(context).pop(ProdutoCadastroFormUtils.tipoProduto),
          ),
          SizedBox(height: 10),
          _SelectionOptionTile(
            icon: Icons.design_services_outlined,
            title: serviceLabel,
            subtitle: serviceSubtitle,
            selected: selectedType == ProdutoCadastroFormUtils.tipoServico,
            onTap: () =>
                Navigator.of(context).pop(ProdutoCadastroFormUtils.tipoServico),
          ),
        ],
      ),
    );
  }
}

class _CategoriaSelectorSheet extends StatefulWidget {
  final bool permitirCriacao;

  const _CategoriaSelectorSheet({
    required this.permitirCriacao,
    required this.title,
    required this.subtitle,
    required this.searchHint,
    required this.noCategoryLabel,
    required this.noCategorySubtitle,
    required this.selectedLabel,
    required this.inactiveLabel,
    required this.emptyTitle,
    required this.emptySubtitle,
    required this.manageLabel,
    required this.categories,
    required this.selectedCategoryId,
    required this.scrollController,
    required this.onManageCategories,
  });

  final String title;
  final String subtitle;
  final String searchHint;
  final String noCategoryLabel;
  final String noCategorySubtitle;
  final String selectedLabel;
  final String inactiveLabel;
  final String emptyTitle;
  final String emptySubtitle;
  final String manageLabel;
  final List<CategoriaCatalogoModel> categories;
  final String? selectedCategoryId;
  final ScrollController scrollController;
  final VoidCallback onManageCategories;

  @override
  State<_CategoriaSelectorSheet> createState() =>
      _CategoriaSelectorSheetState();
}

class _CategoriaSelectorSheetState extends State<_CategoriaSelectorSheet> {
  final TextEditingController _searchController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<CategoriaCatalogoModel> get _filteredCategories {
    final String normalizedQuery = _normalize(_query);
    if (normalizedQuery.isEmpty) return widget.categories;

    return widget.categories
        .where((CategoriaCatalogoModel categoria) {
          return _normalize(
            '${categoria.caminho(widget.categories)} ${categoria.descricao}',
          ).contains(normalizedQuery);
        })
        .toList(growable: false);
  }

  String _normalize(String value) => value.trim().toLowerCase();

  @override
  Widget build(BuildContext context) {
    final List<CategoriaCatalogoModel> filtered = _filteredCategories;

    return Semantics(
      container: true,
      label: widget.title,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const _MobileSheetHandle(),
          SizedBox(height: 16),
          _SheetTitleBlock(
            icon: Icons.category_outlined,
            title: widget.title,
            subtitle: widget.subtitle,
          ),
          SizedBox(height: 14),
          TextField(
            inputFormatters: [const LimiteEntrada(LimiteEntrada.busca)],
            controller: _searchController,
            onChanged: (String value) => setState(() => _query = value),
            textInputAction: TextInputAction.search,
            cursorColor: SixMobilePalette.accent,
            style: TextStyle(
              color: SixMobilePalette.titleText,
              fontSize: 14.5,
              fontWeight: FontWeight.w600,
            ),
            decoration: InputDecoration(
              hintText: widget.searchHint,
              prefixIcon: Icon(
                Icons.search_rounded,
                color: SixMobilePalette.accent,
              ),
              suffixIcon: _query.isEmpty
                  ? null
                  : IconButton(
                      tooltip: widget.searchHint,
                      onPressed: () {
                        _searchController.clear();
                        setState(() => _query = '');
                      },
                      icon: Icon(Icons.close_rounded),
                    ),
              filled: true,
              fillColor: SixMobilePalette.softNeutralSurface,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide.none,
              ),
              contentPadding: EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 14,
              ),
            ),
          ),
          SizedBox(height: 12),
          Expanded(
            child: ListView(
              controller: widget.scrollController,
              children: <Widget>[
                if (widget.permitirCriacao)
                  ListTile(
                    leading: const Icon(Icons.add_rounded),
                    title: Text(context.t('catalogCategories.newCategory')),
                    onTap: () => Navigator.of(context).pop(const _CategoriaSelectionResult.nova()),
                  ),
                _SelectionOptionTile(
                  icon: Icons.not_interested_rounded,
                  title: widget.noCategoryLabel,
                  subtitle: widget.noCategorySubtitle,
                  selected: widget.selectedCategoryId == null,
                  trailingLabel: widget.selectedCategoryId == null
                      ? widget.selectedLabel
                      : null,
                  onTap: () => Navigator.of(
                    context,
                  ).pop(const _CategoriaSelectionResult(null)),
                ),
                SizedBox(height: 10),
                ...filtered.map((CategoriaCatalogoModel categoria) {
                  final bool selected =
                      categoria.id == widget.selectedCategoryId;
                  final String subtitle = categoria.descricao.trim().isNotEmpty
                      ? categoria.descricao
                      : (categoria.ativo ? '' : widget.inactiveLabel);

                  return Padding(
                    padding: EdgeInsets.only(bottom: 10),
                    child: _SelectionOptionTile(
                      icon: Icons.sell_outlined,
                      title: categoria.ativo
                          ? categoria.caminho(widget.categories)
                          : '${categoria.nome} (${widget.inactiveLabel})',
                      subtitle: subtitle,
                      selected: selected,
                      trailingLabel: selected ? widget.selectedLabel : null,
                      onTap: () => Navigator.of(
                        context,
                      ).pop(_CategoriaSelectionResult(categoria.id)),
                    ),
                  );
                }),
                if (filtered.isEmpty) ...<Widget>[
                  SizedBox(height: 8),
                  _SelectorEmptyState(
                    title: widget.emptyTitle,
                    subtitle: widget.emptySubtitle,
                  ),
                ],
              ],
            ),
          ),
          SizedBox(height: 8),
          SizedBox(
            width: double.infinity,
            child: OutlinedButton.icon(
              onPressed: widget.onManageCategories,
              icon: Icon(Icons.category_outlined),
              label: Text(
                widget.manageLabel,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SheetTitleBlock extends StatelessWidget {
  const _SheetTitleBlock({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        Container(
          width: 38,
          height: 38,
          decoration: BoxDecoration(
            color: SixMobilePalette.softAccentSurface,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Icon(icon, color: SixMobilePalette.accent, size: 20),
        ),
        SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                title,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: SixMobilePalette.titleText,
                  fontSize: 17,
                  fontWeight: FontWeight.w900,
                ),
              ),
              SizedBox(height: 2),
              Text(
                subtitle,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: SixMobilePalette.mutedText,
                  fontSize: 12,
                  height: 1.3,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

class _SelectionOptionTile extends StatelessWidget {
  const _SelectionOptionTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.onTap,
    this.trailingLabel,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final bool selected;
  final VoidCallback onTap;
  final String? trailingLabel;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      selected: selected,
      label: trailingLabel == null ? title : '$title, $trailingLabel',
      child: Material(
        color: selected
            ? SixMobilePalette.softAccentSurface
            : SixMobilePalette.surface,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(18),
          child: Container(
            padding: EdgeInsets.all(14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: selected
                    ? SixMobilePalette.highlightedBorder
                    : SixMobilePalette.border,
                width: selected ? 1.3 : 1,
              ),
            ),
            child: Row(
              children: <Widget>[
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: SixMobilePalette.surface,
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: SixMobilePalette.activeBorder),
                  ),
                  child: Icon(icon, color: SixMobilePalette.accent, size: 21),
                ),
                SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        title,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: SixMobilePalette.titleText,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      if (subtitle.isNotEmpty) ...<Widget>[
                        SizedBox(height: 3),
                        Text(
                          subtitle,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: SixMobilePalette.mutedText,
                            fontSize: 12,
                            height: 1.3,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                SizedBox(width: 8),
                if (trailingLabel != null)
                  Container(
                    padding: EdgeInsets.symmetric(horizontal: 9, vertical: 5),
                    decoration: BoxDecoration(
                      color: SixMobilePalette.accent.withValues(alpha: 0.12),
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      trailingLabel!,
                      style: TextStyle(
                        color: SixMobilePalette.accent,
                        fontSize: 11,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  )
                else
                  Icon(
                    selected
                        ? Icons.check_circle_rounded
                        : Icons.chevron_right_rounded,
                    color: selected
                        ? SixMobilePalette.accent
                        : SixMobilePalette.mutedText,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SelectorEmptyState extends StatelessWidget {
  const _SelectorEmptyState({required this.title, required this.subtitle});

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: SixMobilePalette.softNeutralSurface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: SixMobilePalette.border),
      ),
      child: Column(
        children: <Widget>[
          Icon(
            Icons.search_off_rounded,
            color: SixMobilePalette.mutedText,
            size: 28,
          ),
          SizedBox(height: 8),
          Text(
            title,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: SixMobilePalette.titleText,
              fontWeight: FontWeight.w900,
            ),
          ),
          SizedBox(height: 4),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: SixMobilePalette.mutedText,
              fontSize: 12,
              height: 1.3,
            ),
          ),
        ],
      ),
    );
  }
}

class _SmallInfoPill extends StatelessWidget {
  const _SmallInfoPill({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Flexible(
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 10, vertical: 7),
        decoration: BoxDecoration(
          color: SixMobilePalette.softAccentSurface,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 14, color: SixMobilePalette.accent),
            SizedBox(width: 6),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: SixMobilePalette.accent,
                  fontSize: 11,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ImageActionTile extends StatelessWidget {
  const _ImageActionTile({
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.isDanger = false,
  });

  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final bool isDanger;

  @override
  Widget build(BuildContext context) {
    final foreground = isDanger
        ? SixMobilePalette.error
        : SixMobilePalette.accent;
    final background = isDanger
        ? (Theme.of(context).brightness == Brightness.dark
              ? const Color(0xFF450A0A)
              : const Color(0xFFFEF2F2))
        : SixMobilePalette.softAccentSurface;

    return Semantics(
      button: true,
      label: title,
      child: Material(
        color: SixMobilePalette.surface,
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(18),
          child: Container(
            padding: EdgeInsets.all(14),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: SixMobilePalette.border),
            ),
            child: Row(
              children: [
                Container(
                  width: 42,
                  height: 42,
                  decoration: BoxDecoration(
                    color: background,
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(icon, color: foreground),
                ),
                SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: isDanger
                              ? SixMobilePalette.error
                              : SixMobilePalette.titleText,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      SizedBox(height: 3),
                      Text(
                        subtitle,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: SixMobilePalette.mutedText,
                          fontSize: 12,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(Icons.chevron_right_rounded, color: foreground),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SwitchCard extends StatelessWidget {
  const _SwitchCard({
    required this.title,
    required this.subtitle,
    required this.value,
    required this.onChanged,
  });

  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool>? onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.fromLTRB(14, 12, 10, 12),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: SixMobilePalette.border),
      ),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: SixMobilePalette.titleText,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                SizedBox(height: 3),
                Text(
                  subtitle,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: SixMobilePalette.mutedText,
                    fontSize: 12,
                    height: 1.3,
                  ),
                ),
              ],
            ),
          ),
          Switch(
            value: value,
            activeThumbColor: SixMobilePalette.accent,
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }
}
