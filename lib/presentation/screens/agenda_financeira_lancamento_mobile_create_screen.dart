import 'package:sixpos/core/utils/limite_entrada.dart';
import 'package:sixpos/presentation/components/nomes_lancamento.dart';
import 'package:sixpos/presentation/components/nomes_atuais.dart';
import 'compra_cartao_mobile_screen.dart';
import 'package:sixpos/data/models/fatura_cartao_model.dart';
import 'package:sixpos/presentation/components/mobile/agenda_financeira_lancamento_card_mobile.dart';
import 'package:sixpos/presentation/components/agenda_financeira_status_labels.dart';
import 'package:sixpos/data/models/competencia_financeira.dart';
import 'package:sixpos/presentation/components/competencia_mes_ano_picker.dart';
import 'package:sixpos/data/models/agenda_financeira_origem.dart';
import 'package:sixpos/data/models/agenda_imposto_renda.dart';
import 'package:sixpos/presentation/components/mobile/agenda_imposto_renda_mobile_fields.dart';
import 'package:sixpos/providers/locale_settings_provider.dart';
import 'package:provider/provider.dart';
import 'package:sixpos/presentation/components/mobile/agenda_pagamento_mobile_fields.dart';
import 'package:sixpos/l10n/six_i18n.dart';
import 'package:sixpos/presentation/components/mobile/conta_financeira_mobile_field.dart';
import 'package:sixpos/data/models/agenda_financeira_recorrencia.dart';
import 'package:sixpos/presentation/components/agenda_recorrencia_labels.dart';
import 'package:sixpos/presentation/components/mobile/agenda_centro_custo_mobile_field.dart';
import 'package:sixpos/presentation/components/mobile/agenda_recorrencia_mobile_fields.dart';
import 'package:flutter/material.dart';
import 'package:sixpos/core/services/agenda_financeira_lancamento_service.dart';
import 'package:sixpos/data/models/agenda_financeira_lancamento_model.dart';
import 'package:sixpos/data/models/caixa_models.dart';
import 'package:sixpos/data/services/caixa/caixa_api_client.dart';
import 'package:sixpos/design_system/themes/six_mobile_palette.dart';
import 'package:sixpos/presentation/components/date_selector_mobile_bottom_sheet.dart';
import 'package:sixpos/presentation/components/mobile/six_mobile_page_shell.dart';

class AgendaFinanceiraLancamentoMobileCreateScreen extends StatefulWidget {
  const AgendaFinanceiraLancamentoMobileCreateScreen({
    super.key,
    this.service,
    this.caixaApiClient,
    this.tipoInicial,
    this.lancamentoInicial,
  });

  final AgendaFinanceiraLancamentoService? service;
  final CaixaApiClient? caixaApiClient;
  final String? tipoInicial;
  final Map<String, dynamic>? lancamentoInicial;

  @override
  State<AgendaFinanceiraLancamentoMobileCreateScreen> createState() =>
      _AgendaFinanceiraLancamentoMobileCreateScreenState();
}

class _AgendaFinanceiraLancamentoMobileCreateScreenState
    extends State<AgendaFinanceiraLancamentoMobileCreateScreen> with NomesAtuais<AgendaFinanceiraLancamentoMobileCreateScreen> {
  String get _origemNomes => widget.lancamentoInicial?['idOrigemParaConsulta']?.toString() ?? '';
  final _nomes = NomesLancamento();
  void _registrarNomes() =>
      _nomes.registrar(_contatoController.text, _responsavelController.text);

  @override
  Future<void> atualizarNomes(CadastroAlterado tipo) async {
    final id = _origemNomes;
    if (id.isEmpty) return;
    final detalhe = await _service.buscarDetalheLancamento(id);
    if (!mounted || id != _origemNomes) return;
    _nomes.atualizar(detalhe,
      idContato: _idContato,
      contato: _contatoController,
      responsavel: _responsavelController,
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
  static Color get _softBlueColor => SixMobilePalette.softAccentSurface;

  final String _uuidCriacao = 'mobile-${DateTime.now().microsecondsSinceEpoch}';
  final AgendaFinanceiraRecorrencia _recorrencia =
      AgendaFinanceiraRecorrencia();

  AgendaImpostoRenda _ir = AgendaImpostoRenda();

  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late AgendaFinanceiraLancamentoService _service =
      widget.service ?? AgendaFinanceiraLancamentoService();
  late CaixaApiClient _caixaApiClient =
      widget.caixaApiClient ??
      HttpCaixaApiClient(espacoFinanceiro: () => _service.espacoFinanceiro);

  final TextEditingController _descricaoController = TextEditingController();
  final TextEditingController _contatoController = TextEditingController();
  String? _contaFinanceiraId;
  String? _idContato;
  final TextEditingController _categoriaController = TextEditingController();
  final TextEditingController _responsavelController = TextEditingController();
  final TextEditingController _valorController = TextEditingController();
  final TextEditingController _observacoesController = TextEditingController();
  final TextEditingController _referenciaController = TextEditingController();
  final TextEditingController _documentoFiscalController =
      TextEditingController();
  final TextEditingController _centroCustoController = TextEditingController();

  static const List<String> _tipos = <String>['Pagar', 'Receber'];

  String _tipoSelecionado = 'Pagar';
  String _statusSelecionado = 'Pendente';
  String _codigoTipoRecebimentoSelecionado = '';
  String? _centroCustoId;
  final String _empresa = 'Empresa';
  List<String> _formasPagamento = <String>[];
  final Map<String, String> _codigoTipoPorDescricaoFormaPagamento =
      <String, String>{};
  final Map<String, String> _descricaoPorCodigoTipoFormaPagamento =
      <String, String>{};

  late

  DateTime _dataOperacao = _inicioHoje();
  late
  DateTime _dataVencimento = _inicioHoje();
  late
  DateTime _dataCompetencia = CompetenciaFinanceira.normalizar(
    context.read<LocaleSettingsProvider>().calendarNow,);

  DateTime? _dataPrevisaoPagamento;
  bool _registrarPagamento = false;
  late
  DateTime _dataPagamentoRealizado = DateUtils.dateOnly(
    context.read<LocaleSettingsProvider>().calendarNow,);

  bool _pagamentoDireto = false;
  int _etapa = 0;
  bool _salvando = false;
  bool _carregandoTiposRecebimento = false;

  @override
  void initState() {
    super.initState();
    if (_tipos.contains(widget.tipoInicial))
      _tipoSelecionado = widget.tipoInicial!;
    final copia = widget.lancamentoInicial;
    if (copia != null) {
      _tipoSelecionado = copia['tipo']?.toString().toUpperCase() == 'RECEBER' ? 'Receber' : 'Pagar';
      _descricaoController.text = copia['descricao']?.toString() ?? '';
      _contatoController.text = copia['contato']?.toString() ?? '';
      _idContato = copia['idContato']?.toString();
      _categoriaController.text = copia['categoria']?.toString() ?? '';
      _centroCustoController.text = copia['centroDeCusto']?.toString() ?? '';
      _centroCustoId = copia['centroCustoId']?.toString();
      _contaFinanceiraId = copia['contaFinanceiraId']?.toString();
      _responsavelController.text = copia['responsavel']?.toString() ?? '';
      _registrarNomes();
      _observacoesController.text = copia['observacoes']?.toString() ?? '';
      _valorController.text = context.read<LocaleSettingsProvider>().formatDecimal(
        num.parse('${copia['valorOriginal']}'));
      _codigoTipoRecebimentoSelecionado = copia['codigoTipoRecebimento']?.toString() ?? '';
      _pagamentoDireto = true;
      _etapa = 2;
    }
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _carregarTiposRecebimentoAtivos();
    });
  }

  @override
  void dispose() {
    _descricaoController.dispose();
    _contatoController.dispose();
    _categoriaController.dispose();
    _responsavelController.dispose();
    _valorController.dispose();
    _observacoesController.dispose();
    _referenciaController.dispose();
    _documentoFiscalController.dispose();
    _centroCustoController.dispose();
    super.dispose();
  } DateTime _inicioHoje() {
    final DateTime now = context.read<LocaleSettingsProvider>().calendarNow;
    return DateTime(now.year, now.month, now.day);
  }

  @override
  Widget build(BuildContext context) {
    return SixMobilePageShell(
      title: context.t(widget.lancamentoInicial == null ? 'agenda.form.create' : 'agenda.duplicate.action'),
      backgroundColor: _backgroundColor,
      primaryColor: _primaryColor,
      secondaryColor: _secondaryColor,
      accentColor: _accentColor,
      enableAnimatedBackground: false,
      toolbarHeight: 48,
      initialContentSpacing: 4,
      scrollEffectOffset: 24,
      scrolledSurfaceOpacity: 0.66,
      leading: IconButton(
        tooltip: context.t('interface.voltar', fallback: 'Voltar'),
        icon: Icon(Icons.arrow_back_rounded),
        onPressed: (_salvando || _ir.carregando)
            ? null
            : () {
                if (_etapa > 0) {
                  setState(() => _etapa--);
                } else {
                  Navigator.of(context).maybePop();
                }
              },
      ),
      bottomNavigationBar: _buildBottomBar(),
      bodyBuilder: _buildContent,
    );
  }

  Widget _buildContent(
    BuildContext context,
    ScrollController scrollController,
    double topInset,
  ) {
    return SafeArea(
      top: false,
      child: Form(
        key: _formKey,
        child: ListView(
          controller: scrollController,
          physics: AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.fromLTRB(16, topInset + 10, 16, 112),
          children: <Widget>[
            Text(
              context
                  .t('agenda.journey.step')
                  .replaceAll('{step}', '${_etapa + 1}'),
              style: TextStyle(
                color: _titleTextColor,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 12),
            TweenAnimationBuilder<double>(
              tween: Tween(end: (_etapa + 1) / 4),
              duration: const Duration(milliseconds: 300),
              builder: (_, value, __) => LinearProgressIndicator(
                value: value,
                minHeight: 6,
                borderRadius: BorderRadius.circular(8),
                color: _tipoSelecionado == 'Receber'
                    ? AgendaFinanceiraLancamentoCardMobile.corNatureza(
                        context,
                        true,
                      )
                    : SixMobilePalette.error,
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                for (final step in [
                  'type',
                  'space',
                  'details',
                  'recurrence',
                ].asMap().entries)
                  Expanded(
                    child: Text(
                      context.t('agenda.journey.${step.value}'),
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        color: step.key == _etapa
                            ? _titleTextColor
                            : _mutedTextColor,
                        fontSize: 11,
                        fontWeight: step.key == _etapa
                            ? FontWeight.w800
                            : FontWeight.w400,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 24),
            if (_etapa == 0) ...[
              Text(
                context.t('agenda.journey.typeTitle'),
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 16),
              for (final tipo in _tipos)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Card(
                    color: _surfaceColor,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(18),
                      side: BorderSide(
                        color: tipo == 'Receber'
                            ? AgendaFinanceiraLancamentoCardMobile.corNatureza(
                                context,
                                true,
                              )
                            : SixMobilePalette.error,
                        width: _tipoSelecionado == tipo ? 2 : 0.5,
                      ),
                    ),
                    child: RadioListTile<String>(
                      value: tipo,
                      groupValue: _tipoSelecionado,
                      activeColor: tipo == 'Receber'
                          ? AgendaFinanceiraLancamentoCardMobile.corNatureza(
                              context,
                              true,
                            )
                          : SixMobilePalette.error,
                      title: Text(
                        context.t(
                          tipo == 'Receber'
                              ? 'agenda.form.receivable'
                              : 'agenda.form.payable',
                        ),
                      ),
                      subtitle: Text(
                        context.t(
                          tipo == 'Receber'
                              ? 'agenda.journey.receiveHint'
                              : 'agenda.journey.payHint',
                        ),
                      ),
                      onChanged: (value) => setState(() {
                        _tipoSelecionado = value!;
                        _alinharCamposComTipo();
                      }),
                    ),
                  ),
                ),
            ],
            if (_etapa == 1) ...[
              Text(
                context.t('agenda.journey.spaceTitle'),
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 16),
              for (final espaco in ['PESSOAL', 'EMPRESA'])
                Card(
                  color: _surfaceColor,
                  child: RadioListTile<String>(
                    value: espaco,
                    groupValue: _service.espacoFinanceiro,
                    title: Text(context.t('space.$espaco')),
                    onChanged: _carregandoTiposRecebimento
                        ? null
                        : (value) => _selecionarEspaco(value!),
                  ),
                ),
            ],
            if (_etapa == 2 && _tipoSelecionado == 'Pagar' && !_pagamentoDireto) ...[
              Text(context.t('agenda.journey.paymentTitle'), style: Theme.of(context).textTheme.titleLarge,),
              const SizedBox(height: 16),
              Card(child: ListTile(leading: const Icon(Icons.account_balance_outlined), title: Text(context.t('invoices.directPayment')), subtitle: Text(context.t('agenda.journey.directPaymentHint')), onTap: () => setState(() => _pagamentoDireto = true),),),
              Card(child: ListTile(leading: const Icon(Icons.credit_card_outlined), title: Text(context.t('agenda.journey.creditCard')), subtitle: Text(context.t('agenda.journey.creditCardHint')), onTap: _abrirCompraCartao,),),
            ],
            if (_etapa == 2 && (_tipoSelecionado != 'Pagar' || _pagamentoDireto)) ...[
              if (_tipoSelecionado == 'Pagar') TextButton.icon(onPressed: () => setState(() => _pagamentoDireto = false), icon: const Icon(Icons.swap_horiz), label: Text(context.t('invoices.paymentDestination')),),
              if (widget.lancamentoInicial != null) Padding(padding: const EdgeInsets.only(bottom: 14), child: Text(context.t('agenda.duplicate.hint'))),
              _buildMainSection(),
              const SizedBox(height: 14),
              _buildValueSection(),
              const SizedBox(height: 14),
              _buildDateSection(),
              const SizedBox(height: 14),
              _buildContactSection(),
              const SizedBox(height: 14),
              _buildExtraSection(),
            ],
            if (_etapa == 3) ...[
              _buildHeaderCard(),
              const SizedBox(height: 14),
              AgendaRecorrenciaMobileFields(
                config: _recorrencia,
                vencimento: _dataVencimento,
                enabled: !_salvando,
                onChanged: () => setState(() {}),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildHeaderCard() {
    return Container(
      padding: EdgeInsets.all(16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: LinearGradient(
          colors: <Color>[_primaryColor, _secondaryColor],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: SixMobilePalette.heroShadow,
            blurRadius: 18,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        children: <Widget>[
          Container(
            width: 46,
            height: 46,
            decoration: BoxDecoration(
              color: Color(0x1AFFFFFF),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Color(0x33FFFFFF)),
            ),
            child: Icon(
              Icons.add_card_rounded,
              color: SixMobilePalette.onPrimary,
            ),
          ),
          SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  context.t('interface.novoLancamentoFinanceiro', fallback: 'Novo lançamento financeiro'),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: SixMobilePalette.onPrimary,
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  context.t('interface.cadastreUmaPrevisaoAPagarOuReceberNaAgenda', fallback: 'Cadastre uma previsão a pagar ou receber na agenda.'),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: SixMobilePalette.heroSupportingText,
                    height: 1.25,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMainSection() {
    return _buildSection(
      title: 'Dados principais',
      subtitle: 'Informações usadas nos filtros e na lista da agenda.',
      icon: Icons.receipt_long_outlined,
      children: <Widget>[
        _textField(
          limite: 255,
          controller: _descricaoController,
          label: 'Descrição',
          icon: Icons.notes_outlined,
          validator: (String? value) =>
              (value ?? '').trim().isEmpty ? 'Informe a descrição.' : null,
        ),
        SizedBox(height: 12),
        _selectorTile(
          label: context.t('agenda.form.situation'),
          value: AgendaFinanceiraStatusLabels.rotulo(
            context,
            _statusSelecionado,
          ),
          icon: Icons.flag_outlined,
          onTap: () => _selecionarValor(
            titulo: context.t('agenda.form.situation'),
            opcoes: _statusParaTipo()
                .map((s) => AgendaFinanceiraStatusLabels.rotulo(context, s),)
                .toList(),
            selecionado: AgendaFinanceiraStatusLabels.rotulo(
              context,
              _statusSelecionado,
            ),
            onSelected: (String value) => _statusSelecionado =
                AgendaFinanceiraStatusLabels.codigoDaEscolha(context, value,),
          ),
        ),
      ],
    );
  }

  Widget _buildValueSection() {
    return _buildSection(
      title: 'Valores e pagamento',
      subtitle: 'Defina o valor previsto e a forma de pagamento esperada.',
      icon: Icons.account_balance_wallet_outlined,
      children: <Widget>[
        _textField(
          limite: LimiteEntrada.valor,
          controller: _valorController,
          label: 'Valor total',
          icon: Icons.attach_money_rounded,
          keyboardType: TextInputType.numberWithOptions(decimal: true),
          validator: (String? value) =>
              _toDouble(value) <= 0 ? 'Informe um valor maior que zero.' : null,
        ),
        SizedBox(height: 12),
        _selectorTile(
          label: _carregandoTiposRecebimento
              ? 'Carregando formas...'
              : 'Forma prevista de pagamento',
          value: _formaPagamentoSelecionadaLabel(),
          icon: Icons.payments_outlined,
          onTap: _carregandoTiposRecebimento || _formasPagamento.isEmpty
              ? null
              : () => _selecionarValor(
                  titulo: 'Forma prevista de pagamento',
                  opcoes: _formasPagamento,
                  selecionado: _formaPagamentoSelecionadaLabel(),
                  onSelected: (String value) {
                    _codigoTipoRecebimentoSelecionado =
                        _codigoTipoPorDescricaoFormaPagamento[value] ??
                        _codigoTipoRecebimentoSelecionado;
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildDateSection() {
    return _buildSection(
      title: 'Datas',
      subtitle: 'Organize operação, competência e vencimento.',
      icon: Icons.calendar_month_outlined,
      children: <Widget>[
        _selectorTile(
          label: context.t('agenda.form.due'),
          value: _formatarDataBr(_dataVencimento),
          icon: Icons.event_available_outlined,
          onTap: () => _selecionarData(
            titulo: context.t('agenda.form.due'),
            atual: _dataVencimento,
            onSelected: (DateTime value) => _dataVencimento = value,
          ),
        ),
        SizedBox(height: 12),
        Row(
          children: <Widget>[
            Expanded(
              child: _selectorTile(
                label: 'Competência',
                value: CompetenciaFinanceira.formatar(_dataCompetencia),
                icon: Icons.event_note_outlined,
                onTap: () => _selecionarCompetencia(),
              ),
            ),
            SizedBox(width: 10),
            Expanded(
              child: _selectorTile(
                label: 'Operação',
                value: _formatarDataBr(_dataOperacao),
                icon: Icons.today_outlined,
                onTap: () => _selecionarData(
                  titulo: 'Data da operação',
                  atual: _dataOperacao,
                  onSelected: (DateTime value) => _dataOperacao = value,
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        AgendaImpostoRendaMobileFields(
          draft: _ir,
          enabled: !_salvando,
          onChanged: () => setState(() {}),
        ),
        const SizedBox(height: 16),
        _buildPagamentoFields(),
      ],
    );
  }

  Widget _buildContactSection() {
    return _buildSection(
      title: 'Contato e classificação',
      subtitle: 'Identifique o cliente, fornecedor e agrupamento financeiro.',
      icon: Icons.person_outline,
      children: <Widget>[
        _textField(
          limite: 255,
          controller: _contatoController,
          onChanged: (_) => _idContato = null,
          label: _tipoSelecionado == 'Receber' ? 'Cliente' : 'Fornecedor',
          icon: Icons.person_outline,
        ),
        SizedBox(height: 12),
        _textField(
          limite: 255,
          controller: _responsavelController,
          label: 'Responsável',
          icon: Icons.badge_outlined,
        ),
        SizedBox(height: 12),
        ContaFinanceiraMobileField(
          espaco: _service.espacoFinanceiro,
          value: _contaFinanceiraId,
          enabled: !_salvando,
          onChanged: (id) => setState(() => _contaFinanceiraId = id),
        ),
        OutlinedButton.icon(
          onPressed: () async {
            final nome = await selecionarContaMobile(
              context,
              _service.espacoFinanceiro,
              grupo: 'CATEGORIAS',
            );
            if (nome != null && mounted)
              setState(() => _categoriaController.text = nome);
          },
          icon: const Icon(Icons.category_outlined),
          label: Text(
            _categoriaController.text.isEmpty
                ? context.t('space.CATEGORIAS')
                : _categoriaController.text,
          ),
        ),
        AgendaCentroCustoMobileField(
          key: ValueKey(_service.espacoFinanceiro),
          service: _service,
          initialId: _centroCustoId,
          initialName: _centroCustoController.text,
          enabled: !_salvando,
          onChanged: (centro) {
            setState(() {
              _centroCustoId = centro?.id;
              _centroCustoController.text = centro?.nome ?? '';
            });
          },
        ),
      ],
    );
  }

  Widget _buildExtraSection() {
    return _buildSection(
      title: 'Informações adicionais',
      subtitle: 'Campos opcionais para conciliação e observações.',
      icon: Icons.more_horiz_outlined,
      children: <Widget>[
        _textField(
          limite: 120,
          controller: _referenciaController,
          label: 'Referência',
          icon: Icons.tag_outlined,
        ),
        SizedBox(height: 12),
        _textField(
          limite: 120,
          controller: _documentoFiscalController,
          label: 'Documento fiscal',
          icon: Icons.description_outlined,
        ),
        SizedBox(height: 12),
        _textField(
          limite: LimiteEntrada.observacao,
          controller: _observacoesController,
          label: 'Observações',
          icon: Icons.notes_outlined,
          minLines: 3,
          maxLines: 5,
        ),
      ],
    );
  }

  Widget _buildSection({
    required String title,
    required String subtitle,
    required IconData icon,
    required List<Widget> children,
  }) {
    return Container(
      padding: EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _surfaceColor,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: _borderColor),
        boxShadow: <BoxShadow>[
          BoxShadow(
            color: SixMobilePalette.navigationShadow.withValues(alpha: 0.70),
            blurRadius: 14,
            offset: Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: _softBlueColor,
                  borderRadius: BorderRadius.circular(13),
                ),
                child: Icon(icon, color: _accentColor, size: 19),
              ),
              SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: _titleTextColor,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    SizedBox(height: 3),
                    Text(
                      subtitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: _mutedTextColor,
                        fontSize: 12,
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          SizedBox(height: 14),
          ...children,
        ],
      ),
    );
  }

  Widget _textField({
    required int limite,
    required TextEditingController controller,
    required String label,
    required IconData icon,
    TextInputType? keyboardType,
    String? Function(String?)? validator,
    ValueChanged<String>? onChanged,
    int minLines = 1,
    int maxLines = 1,
  }) {
    return TextFormField(
      inputFormatters: [LimiteEntrada(limite)],
      controller: controller,
      keyboardType: keyboardType,
      validator: validator,
      onChanged: onChanged,
      minLines: minLines,
      maxLines: maxLines,
      enabled: !_salvando,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, size: 20),
        filled: true,
        fillColor: SixMobilePalette.softNeutralSurface,
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide(color: _borderColor),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide(color: _borderColor),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(18),
          borderSide: BorderSide(color: _accentColor, width: 1.4),
        ),
      ),
    );
  }

  Widget _selectorTile({
    required String label,
    required String value,
    required IconData icon,
    required VoidCallback? onTap,
  }) {
    return InkWell(
      onTap: _salvando ? null : onTap,
      borderRadius: BorderRadius.circular(18),
      child: Container(
        padding: EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        decoration: BoxDecoration(
          color: SixMobilePalette.softNeutralSurface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: _borderColor),
        ),
        child: Row(
          children: <Widget>[
            Icon(icon, color: _accentColor, size: 20),
            SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: _mutedTextColor,
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  SizedBox(height: 4),
                  Text(
                    value,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: _titleTextColor,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ],
              ),
            ),
            Icon(Icons.keyboard_arrow_down_rounded, color: _mutedTextColor),
          ],
        ),
      ),
    );
  }

  Future<void> _abrirCompraCartao() async {
    final fatura = await Navigator.of(context).push<FaturaCartao>(MaterialPageRoute<FaturaCartao>(
      builder: (_) => CompraCartaoMobileScreen(espaco: _service.espacoFinanceiro),),);
    if (mounted && fatura != null) Navigator.of(context).pop(<String, dynamic>{
      'espacoFinanceiro': _service.espacoFinanceiro, 'faturaCartaoId': fatura.id,
    });
  }

  Widget _buildBottomBar() {
    return SafeArea(
      top: false,
      child: Container(
        padding: EdgeInsets.fromLTRB(16, 10, 16, 16),
        decoration: BoxDecoration(
          color: _surfaceColor,
          boxShadow: <BoxShadow>[
            BoxShadow(
              color: SixMobilePalette.navigationShadow,
              blurRadius: 18,
              offset: Offset(0, -6),
            ),
          ],
        ),
        child: Row(
          children: <Widget>[
            Expanded(
              child: OutlinedButton.icon(
                onPressed: (_salvando || _ir.carregando)
                    ? null
                    : () {
                        if (_etapa > 0) {
                          setState(() => _etapa--);
                        } else {
                          Navigator.of(context).pop();
                        }
                      },
                icon: Icon(Icons.close_rounded),
                label: Text(
                  _etapa == 0
                      ? context.t('common.cancel', fallback: 'Cancelar')
                      : context.t('agenda.journey.back'),
                ),
              ),
            ),
            SizedBox(width: 10),
            Expanded(
              flex: 2,
              child: FilledButton.icon(
                style: FilledButton.styleFrom(
                  backgroundColor:
                      AgendaFinanceiraLancamentoCardMobile.corNatureza(
                        context,
                        _tipoSelecionado == 'Receber',
                      ),
                  foregroundColor:
                      Theme.of(context).brightness == Brightness.dark
                      ? const Color(0xFF07111F)
                      : Colors.white,
                ),
                onPressed:
                    (_salvando ||
                        (_etapa == 2 && _tipoSelecionado == 'Pagar' && !_pagamentoDireto) ||
                        _ir.carregando ||
                        (_etapa == 3 && _carregandoTiposRecebimento))
                    ? null
                    : () {
                        if (_etapa == 3) {
                          _salvar();
                          return;
                        }
                        if (_etapa == 2 &&
                            !(_formKey.currentState?.validate() ?? false))
                          return;
                        setState(() => _etapa++);
                      },
                icon: _salvando
                    ? SizedBox(
                        width: 18,
                        height: 18,
                        child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: SixMobilePalette.onPrimary,
                        ),
                      )
                    : Icon(Icons.check_rounded),
                label: Text(
                  context.t(
                    _etapa < 3
                        ? 'agenda.journey.continue'
                        : _salvando
                        ? 'agenda.form.saving'
                        : _registrarPagamento
                        ? (_tipoSelecionado == 'Receber'
                              ? 'agenda.form.saveReceive'
                              : 'agenda.form.saveContinue')
                        : 'agenda.form.save',
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _selecionarValor({
    required String titulo,
    required List<String> opcoes,
    required String selecionado,
    required ValueChanged<String> onSelected,
  }) async {
    final String? result = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      barrierColor: Color(0x66000000),
      builder: (BuildContext context) => _AgendaMobileOptionSheet(
        title: titulo,
        values: opcoes,
        selected: selecionado,
      ),
    );
    if (result == null || !mounted) return;
    setState(() => onSelected(result));
  }

  Future<void> _selecionarCompetencia() async {
    final selecionada = await selecionarCompetenciaMesAno(
      context,
      competencia: _dataCompetencia,
      mobile: true,
    );
    if (selecionada == null || !mounted) return;
    setState(
      () => _dataCompetencia = CompetenciaFinanceira.normalizar(selecionada),
    );
  }

  Future<void> _selecionarData({
    required String titulo,
    required DateTime atual,
    required ValueChanged<DateTime> onSelected,
  }) async {
    final DateTime firstDate = DateTime(2020);
    final DateTime lastDate = _inicioHoje().add(Duration(days: 3650));
    final DateTime initial = atual.isBefore(firstDate)
        ? firstDate
        : (atual.isAfter(lastDate) ? lastDate : atual);
    final DateTime? selected = await showModalBottomSheet<DateTime>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      barrierColor: Color(0x66000000),
      builder: (BuildContext context) {
        return DateSelectorMobileBottomSheet(
          title: titulo,
          initialDate: initial,
          firstDate: firstDate,
          lastDate: lastDate,
          applyButtonLabel: 'Aplicar data',
        );
      },
    );
    if (selected == null || !mounted) return;
    setState(() => onSelected(_normalizarData(selected)));
  }

  Future<void> _selecionarEspaco(String espaco) async {
    if (_salvando || _service.espacoFinanceiro == espaco) return;
    setState(() {
      _service = _service.paraEspaco(espaco);
      _contaFinanceiraId = null;
      _centroCustoId = null;
      _centroCustoController.clear();
      _categoriaController.clear();
      _contatoController.clear();
      _idContato = null;
      _responsavelController.clear();
      _formasPagamento = [];
      _codigoTipoRecebimentoSelecionado = '';
      _codigoTipoPorDescricaoFormaPagamento.clear();
      _descricaoPorCodigoTipoFormaPagamento.clear();
      _caixaApiClient = HttpCaixaApiClient(
        espacoFinanceiro: () => _service.espacoFinanceiro,
      );
    });
    await _carregarTiposRecebimentoAtivos();
  }

  Future<void> _carregarTiposRecebimentoAtivos() async {
    final espaco = _service.espacoFinanceiro;
    setState(() => _carregandoTiposRecebimento = true);
    try {
      final InformacoesBasicasCaixaResponse informacoes = await _caixaApiClient
          .getInformacoesBasicasDoCaixa();
      if (!mounted || espaco != _service.espacoFinanceiro) return;
      final List<String> formas = _montarFormasPagamentoAtivas(
        informacoes.tiposRecebimento,
      );
      if (!mounted || formas.isEmpty) return;
      setState(() {
        _formasPagamento = formas;
        if (!_descricaoPorCodigoTipoFormaPagamento.containsKey(
          _codigoTipoRecebimentoSelecionado,
        )) {
          _codigoTipoRecebimentoSelecionado =
              _codigoTipoPorDescricaoFormaPagamento[_formasPagamento.first] ??
              '';
        }
      });
    } catch (_) {
      // Sem fallback local: as formas de recebimento devem vir do backend.
    } finally {
      if (mounted && espaco == _service.espacoFinanceiro)
        setState(() => _carregandoTiposRecebimento = false);
    }
  }

  List<String> _montarFormasPagamentoAtivas(List<TiposRecebimento> tipos) {
    final List<TiposRecebimento> ativos =
        tipos.where((TiposRecebimento tipo) => tipo.ativo).toList()..sort(
          (TiposRecebimento a, TiposRecebimento b) =>
              a.ordemExibicao.compareTo(b.ordemExibicao),
        );
    final List<String> descricoes = <String>[];
    final Map<String, String> codigosPorDescricao = <String, String>{};
    final Map<String, String> descricoesPorCodigo = <String, String>{};
    for (final TiposRecebimento tipo in ativos) {
      final String codigo = tipo.codigoTipo.trim().toLowerCase();
      if (!_codigoTipoValido(codigo)) continue;
      final String descricao = tipo.descricaoExibicao.trim().isNotEmpty
          ? tipo.descricaoExibicao.trim()
          : codigo;
      if (descricao.trim().isEmpty || descricoes.contains(descricao)) continue;
      descricoes.add(descricao);
      codigosPorDescricao[descricao] = codigo;
      descricoesPorCodigo[codigo] = descricao;
    }
    if (descricoes.isNotEmpty) {
      _codigoTipoPorDescricaoFormaPagamento
        ..clear()
        ..addAll(codigosPorDescricao);
      _descricaoPorCodigoTipoFormaPagamento
        ..clear()
        ..addAll(descricoesPorCodigo);
    }
    return descricoes;
  }

  bool _codigoTipoValido(String codigo) {
    return RegExp(r'^tipo(10|[1-9])$').hasMatch(codigo.trim().toLowerCase());
  }

  Widget _buildPagamentoFields() => AgendaPagamentoMobileFields(
    receber: _tipoSelecionado == 'Receber',
    previsao: _dataPrevisaoPagamento,
    registrarPagamento: _registrarPagamento,
    dataEfetiva: _dataPagamentoRealizado,
    recorrente: _recorrencia.ativa,
    enabled: !_salvando,
    onPrevisaoChanged: (value) =>
        setState(() => _dataPrevisaoPagamento = value),
    onRegistrarChanged: (value) => setState(() => _registrarPagamento = value),
    onDataEfetivaChanged: (value) =>
        setState(() => _dataPagamentoRealizado = value),
  );

  Future<void> _salvar() async {
    if (_ir.carregando) return;
    final FormState? formState = _formKey.currentState;
    if (formState == null || !formState.validate()) return;

    final double valorTotal = _toDouble(_valorController.text);
    if (valorTotal <= 0) {
      _mostrarSnack('Informe um valor maior que zero.');
      return;
    }
    if (_codigoTipoRecebimentoSelecionado.trim().isEmpty) {
      _mostrarSnack('Carregue e selecione uma forma de pagamento.');
      return;
    }

    final erroRecorrencia = _recorrencia.validar(_dataVencimento);
    if (erroRecorrencia != null ||
        (_recorrencia.ativa &&
            !['Pendente', 'Previsto'].contains(_statusSelecionado))) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            recorrenciaLabel(context, erroRecorrencia ?? 'pendingError'),
          ),
        ),
      );
      return;
    }

    final LancamentoAgendaFinanceiraRequest request = _buildRequest(valorTotal);
    setState(() => _salvando = true);
    try {
      final LancamentoAgendaFinanceiraResponse response = await _service
          .cadastrarLancamento(request);
      if (!mounted) return;
      _mostrarSnack('Lançamento salvo com sucesso.');
      final String idRetorno = response.id.isEmpty && !_registrarPagamento
          ? request.uuidOperacaoApp
          : response.id;
      Navigator.of(context).pop({
        ...request.toAgendaItem(idFallback: idRetorno),
        'espacoFinanceiro': _service.espacoFinanceiro,
        'registrarPagamento': _registrarPagamento,
        'dataLiquidacaoSolicitada': _dataPagamentoRealizado.toIso8601String(),
      });
    } on AgendaFinanceiraLancamentoApiException catch (e) {
      if (!mounted) return;
      _mostrarSnack(
        recorrenciaLabel(context, e.codigoRecorrencia ?? 'saveError'),
      );
    } catch (_) {
      if (!mounted) return;
      _mostrarSnack('Não foi possível salvar o lançamento.');
    } finally {
      if (mounted) setState(() => _salvando = false);
    }
  }

  LancamentoAgendaFinanceiraRequest _buildRequest(double valorTotal) {
    final bool isReceber = _tipoSelecionado == 'Receber';
    final String tipoOperacao = isReceber ? 'RECEBER' : 'PAGAR';
    final String origem = AgendaFinanceiraOrigem.manual(tipoOperacao);
    final String formaPagamento = _formaPagamentoParaBackend();
    final String contatoNome = _contatoController.text.trim();
    final String statusBackend = _statusParaBackend(_statusSelecionado);
    final bool statusQuitada = _statusEstaQuitada(statusBackend);
    final String uuid = _uuidCriacao;

    final Map<String, dynamic> payload = <String, dynamic>{
      'agendaFinanceira': <String, dynamic>{
        'tipoFiltro': tipoOperacao,
        'statusFiltro': statusBackend,
        'origemFiltro': origem,
        'empresaFiltro': _empresa,
        'formaPrevistaPagamento': formaPagamento,
        ..._ir.toPayload(),
        'atualizarPrevisaoPagamento': true,
        'dataPrevisaoPagamento': _dataPrevisaoPagamento
            ?.toIso8601String()
            .split('T')
            .first,
      },
      'contato': <String, dynamic>{'nome': contatoNome},
      'origem': 'mobile',
    };

    return LancamentoAgendaFinanceiraRequest(
      uuidOperacaoApp: uuid,
      descricao: _descricaoController.text.trim(),
      tipoOperacao: tipoOperacao,
      statusOperacao: statusBackend,
      dataOperacao: _dataOperacao,
      dataVencimento: _dataVencimento,
      dataCompetencia: _dataCompetencia,
      dataQuitacao: statusQuitada ? context.read<LocaleSettingsProvider>().calendarNow : null,
      statusQuitada: statusQuitada,
      operacaoFinalizadaProntaCaixa: statusQuitada,
      clientePediuParaApagar: false,
      origem: origem,
      formaPagamento: formaPagamento,
      empresa: _empresa,
      categoria: _categoriaController.text.trim(),
      contaFinanceiraId: _contaFinanceiraId,
      idColaborador: 'mobile-user',
      nomeColaborador: _responsavelController.text.trim(),
      idCliente: isReceber ? _idContato : null,
      nomeCliente: isReceber && contatoNome.isNotEmpty ? contatoNome : null,
      idFornecedor: isReceber ? null : _idContato,
      nomeFornecedor: !isReceber && contatoNome.isNotEmpty ? contatoNome : null,
      referenciaExterna: _referenciaController.text.trim().isEmpty
          ? null
          : _referenciaController.text.trim(),
      documentoFiscal: _documentoFiscalController.text.trim().isEmpty
          ? null
          : _documentoFiscalController.text.trim(),
      centroDeCusto: _centroCustoController.text.trim().isEmpty
          ? null
          : _centroCustoController.text.trim(),
      centroCustoId: _centroCustoId,
      valorTotalProdutos: 0,
      valorTotalServicos: 0,
      valorTotalOperacao: valorTotal,
      observacoes: _observacoesController.text.trim().isEmpty
          ? null
          : _observacoesController.text.trim(),
      configuracaoRecorrencia: _recorrencia,
      payloadOriginalJson: payload,
    );
  }

  List<String> _statusParaTipo() => <String>['Previsto', 'Pendente'];

  void _alinharCamposComTipo() {
    final List<String> statusPermitidos = _statusParaTipo();
    if (!statusPermitidos.contains(_statusSelecionado)) {
      _statusSelecionado = 'Pendente';
    }
  }

  String _formaPagamentoParaBackend() {
    return _codigoTipoRecebimentoSelecionado.trim().toLowerCase();
  }

  String _formaPagamentoSelecionadaLabel() {
    if (_codigoTipoRecebimentoSelecionado.trim().isEmpty) {
      return _carregandoTiposRecebimento
          ? 'Carregando...'
          : 'Selecione uma forma';
    }
    return _descricaoPorCodigoTipoFormaPagamento[_codigoTipoRecebimentoSelecionado
            .trim()
            .toLowerCase()] ??
        _codigoTipoRecebimentoSelecionado;
  }

  String _statusParaBackend(String status) {
    switch (status) {
      case 'Pago':
        return 'PAGO';
      case 'Recebido':
        return 'RECEBIDO';
      case 'Previsto':
        return 'PREVISTO';
      default:
        return 'PENDENTE';
    }
  }

  bool _statusEstaQuitada(String status) {
    return status == 'PAGO' || status == 'RECEBIDO';
  }

  DateTime _normalizarData(DateTime data) =>
      DateTime(data.year, data.month, data.day);

  String _formatarDataBr(DateTime data) =>
      context.read<LocaleSettingsProvider>().formatDate(data);

  double _toDouble(dynamic value) =>
      context.read<LocaleSettingsProvider>().tryParseAmount(value?.toString() ?? '') ?? 0;

  void _mostrarSnack(String mensagem) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(mensagem), behavior: SnackBarBehavior.floating),
    );
  }
}

class _AgendaMobileOptionSheet extends StatelessWidget {
  const _AgendaMobileOptionSheet({
    required this.title,
    required this.values,
    required this.selected,
  });

  final String title;
  final List<String> values;
  final String selected;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: EdgeInsets.fromLTRB(
        16,
        16,
        16,
        MediaQuery.of(context).viewInsets.bottom + 18,
      ),
      decoration: BoxDecoration(
        color: SixMobilePalette.background,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: SafeArea(
        top: false,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Center(
              child: Container(
                width: 42,
                height: 4,
                decoration: BoxDecoration(
                  color: SixMobilePalette.activeBorder,
                  borderRadius: BorderRadius.circular(999),
                ),
              ),
            ),
            SizedBox(height: 18),
            Text(
              title,
              style: TextStyle(
                color: SixMobilePalette.titleText,
                fontSize: 18,
                fontWeight: FontWeight.w900,
              ),
            ),
            SizedBox(height: 6),
            Text(
              context.t('interface.toqueEmUmaOpcaoParaAplicar', fallback: 'Toque em uma opção para aplicar.'),
              style: TextStyle(color: SixMobilePalette.mutedText, fontSize: 13),
            ),
            SizedBox(height: 14),
            Flexible(
              child: ListView.separated(
                shrinkWrap: true,
                itemCount: values.length,
                separatorBuilder: (_, __) => SizedBox(height: 8),
                itemBuilder: (BuildContext context, int index) {
                  final String value = values[index];
                  final bool isSelected = value == selected;
                  return InkWell(
                    borderRadius: BorderRadius.circular(18),
                    onTap: () => Navigator.of(context).pop(value),
                    child: Container(
                      padding: EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 13,
                      ),
                      decoration: BoxDecoration(
                        color: isSelected
                            ? SixMobilePalette.primary
                            : SixMobilePalette.surface,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                          color: isSelected
                              ? SixMobilePalette.primary
                              : SixMobilePalette.border,
                        ),
                      ),
                      child: Row(
                        children: <Widget>[
                          Icon(
                            isSelected
                                ? Icons.check_circle_rounded
                                : Icons.circle_outlined,
                            color: isSelected
                                ? SixMobilePalette.onPrimary
                                : SixMobilePalette.accent,
                            size: 19,
                          ),
                          SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              value,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: isSelected
                                    ? SixMobilePalette.onPrimary
                                    : SixMobilePalette.titleText,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
