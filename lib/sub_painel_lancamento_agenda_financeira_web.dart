import 'package:sixpos/core/utils/limite_entrada.dart';
import 'package:sixpos/presentation/components/nomes_lancamento.dart';
import 'package:sixpos/presentation/components/nomes_atuais.dart';
import 'package:sixpos/presentation/components/web/six_web_modal_header.dart';
import 'package:sixpos/presentation/components/web/six_web_modal_route.dart';
import 'package:sixpos/presentation/components/web/compra_cartao_web_editor.dart';
import 'package:sixpos/data/services/cartoes/cartao_credito_api_client.dart';
import 'package:sixpos/data/models/competencia_financeira.dart';
import 'package:sixpos/presentation/components/competencia_mes_ano_picker.dart';
import 'package:sixpos/data/models/agenda_financeira_origem.dart';
import 'package:sixpos/data/models/agenda_imposto_renda.dart';
import 'package:sixpos/presentation/components/web/agenda_imposto_renda_web_fields.dart';
import 'package:sixpos/presentation/components/web/conta_financeira_web_field.dart';
import 'package:provider/provider.dart';
import 'package:sixpos/providers/locale_settings_provider.dart';
import 'package:sixpos/data/models/agenda_financeira_recorrencia.dart';
import 'package:sixpos/presentation/components/agenda_recorrencia_labels.dart';
import 'package:sixpos/presentation/components/agenda_recorrencia_confirmacao.dart';
import 'package:sixpos/presentation/components/agenda_recorrencia_web_fields.dart';
import 'package:sixpos/presentation/components/web/agenda_centro_custo_web_field.dart';
import 'package:sixpos/presentation/components/web/six_web_animated_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:sixpos/core/services/agenda_financeira_lancamento_service.dart';
import 'package:sixpos/data/models/agenda_financeira_lancamento_model.dart';
import 'package:sixpos/data/models/caixa_models.dart';
import 'package:sixpos/data/services/caixa/caixa_api_client.dart';
import 'package:sixpos/l10n/six_i18n.dart';
import 'package:sixpos/presentation/theme/web_theme_tokens.dart';

class SubPainelLancamentoAgendaFinanceiraWeb extends StatelessWidget {
  const SubPainelLancamentoAgendaFinanceiraWeb({
    super.key,
    required this.body,
    required this.textoDaAppBar,
    this.maxWidth,
    this.compact = false,
  });

  final Widget body;
  final String textoDaAppBar;
  final double? maxWidth;
  final bool compact;

  void _fecharSubPainel(BuildContext context) {
    final NavigatorState navigator = Navigator.of(context);
    if (navigator.canPop()) {
      navigator.maybePop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final WebThemeTokens tokens = WebThemeTokens.of(context);
    final ThemeData theme = WebThemeTokens.applyTo(Theme.of(context), palette: tokens);
    return Theme(
      data: theme,
      child: CallbackShortcuts(
        bindings: <ShortcutActivator, VoidCallback>{
          const SingleActivator(LogicalKeyboardKey.escape): () =>
              _fecharSubPainel(context),
        },
        child: Focus(
          autofocus: true,
          child: Center(
            child: Semantics(
              namesRoute: true,
              label: textoDaAppBar,
              child: AnimatedContainer(
                duration: MediaQuery.of(context).disableAnimations
                    ? Duration.zero : const Duration(milliseconds: 600),
                curve: Curves.easeInOutCubic,
                width: (MediaQuery.of(context).size.width * 0.97)
                    .clamp(0.0, maxWidth ?? double.infinity)
                    .toDouble(),
                height: compact
                    ? (MediaQuery.of(context).size.height * 0.96).clamp(0.0,
                        MediaQuery.of(context).size.width < 640 ? 720.0 : 540.0,)
                    : MediaQuery.of(context).size.height * 0.96,
                child: Container(
                  decoration: BoxDecoration(
                    color: tokens.surfaceElevated,
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: tokens.cardBorder),
                    boxShadow: <BoxShadow>[
                      BoxShadow(
                        color: theme.colorScheme.shadow.withValues(alpha: 0.18),
                        blurRadius: 34,
                        offset: const Offset(0, 18),
                      ),
                    ],
                  ),
                  clipBehavior: Clip.antiAlias,
                  child: Scaffold(
                    backgroundColor: tokens.workspaceBackground,
                    appBar: AppBar(
                      automaticallyImplyLeading: false,
                      centerTitle: false,
                      titleSpacing: 24,
                      title: Text(
                        textoDaAppBar,
                        style: TextStyle(
                          color: tokens.primaryText,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      backgroundColor: tokens.surfaceMuted,
                      foregroundColor: tokens.primaryText,
                      surfaceTintColor: Colors.transparent,
                      elevation: 0,
                      shape: Border(bottom: BorderSide(color: tokens.cardBorder)),
                      actions: <Widget>[
                        IconButton(
                          icon: const Icon(Icons.close_rounded),
                          onPressed: () => _fecharSubPainel(context),
                          tooltip: context.t('common.close', fallback: 'Fechar'),
                        ),
                        const SizedBox(width: 8),
                      ],
                    ),
                    body: body,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

Future<Map<String, dynamic>?> showSubPainelLancamentoAgendaFinanceiraWeb(
  BuildContext context, {
  required String empresaSelecionada,
  required List<String> empresas,
  bool modoEdicao = false,
  Map<String, dynamic>? lancamentoInicial,
  AgendaFinanceiraLancamentoService? service,
}) {
  bool compact = !modoEdicao;
  return showSixWebAnimatedDialog<Map<String, dynamic>>(
    context: context,
    barrierDismissible: modoEdicao,
    barrierLabel: context.t(
      'agenda.launch.dialogBarrier',
      fallback: modoEdicao
          ? 'Editar lançamento financeiro'
          : 'Novo lançamento financeiro',
    ),
    overlayColor: const Color(0xC20B1324),
    overlayBlurSigma: 12,
    transitionDuration: const Duration(milliseconds: 320),
    padding: const EdgeInsets.all(12),
    builder: (BuildContext dialogContext) {
      return StatefulBuilder(builder: (context, setDialogState) =>
        NotificationListener<_JourneyLayoutNotification>(
          onNotification: (notification) {
            if (compact != notification.compact) {
              setDialogState(() => compact = notification.compact);
            }
            return true;
          },
          child: SubPainelLancamentoAgendaFinanceiraWeb(
        compact: compact,
        maxWidth: modoEdicao ? null : 1120,
        textoDaAppBar: modoEdicao
            ? context.t('agenda.form.edit')
            : context.t(lancamentoInicial != null ? 'agenda.duplicate.action' : 'agenda.form.create'),
        body: _LancamentoAgendaFinanceiraWebBody(
          service: service,
          empresaSelecionada: empresaSelecionada,
          empresas: empresas,
          modoEdicao: modoEdicao,
          lancamentoInicial: lancamentoInicial,
        ),
      ),),);
    },
  );
}

class _JourneyLayoutNotification extends Notification {
  _JourneyLayoutNotification(this.compact);
  final bool compact;
}

class _LancamentoAgendaFinanceiraWebBody extends StatefulWidget {
  const _LancamentoAgendaFinanceiraWebBody({
    this.service,
    required this.empresaSelecionada,
    required this.empresas,
    required this.modoEdicao,
    this.lancamentoInicial,
  });

  final AgendaFinanceiraLancamentoService? service;
  final String empresaSelecionada;
  final List<String> empresas;
  final bool modoEdicao;
  final Map<String, dynamic>? lancamentoInicial;

  @override
  State<_LancamentoAgendaFinanceiraWebBody> createState() =>
      _LancamentoAgendaFinanceiraWebBodyState();
}

class _LancamentoAgendaFinanceiraWebBodyState
    extends State<_LancamentoAgendaFinanceiraWebBody> with NomesAtuais<_LancamentoAgendaFinanceiraWebBody> {
  String get _origemNomes => widget.modoEdicao ? _idLancamentoEdicao ?? '' : widget.lancamentoInicial?['idOrigemParaConsulta']?.toString() ?? '';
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
      idContato: _idContatoController.text,
      contato: _contatoController,
      responsavel: _responsavelController,
    );
  }

  final String _uuidCriacao = 'web-${DateTime.now().microsecondsSinceEpoch}';
  AgendaFinanceiraRecorrencia _recorrencia = AgendaFinanceiraRecorrencia();

  AgendaImpostoRenda _ir = AgendaImpostoRenda();

  bool _pagamentoEscolhido=false;
  bool get _aguardandoPagamento => !widget.modoEdicao&&_tipoSelecionado=='Pagar'&&!_pagamentoEscolhido;
  bool _noCartao=false,_cartaoVisitado=false,_cartaoPendente=false,_cartaoDisponivel=false;
  bool get _compraCartao => !widget.modoEdicao&&_tipoSelecionado=='Pagar'&&_noCartao;
  final _compraKey=GlobalKey<CompraCartaoWebEditorState>();
  CartaoCreditoApiClient? _cartaoClient;
  Widget _paymentDestination() => Padding(
    padding: const EdgeInsets.only(bottom: 20),
    child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      if (!_aguardandoPagamento) ...[
        Text(context.t('invoices.paymentDestination'),
            style: Theme.of(context).textTheme.titleMedium,),
        const SizedBox(height: 12),
      ],
      _choiceGrid([
        for (final card in [false, true])
          _choice(
            id: card ? 'credit-card' : 'direct-payment',
            icon: card ? Icons.credit_card_outlined : Icons.account_balance_outlined,
            title: card ? _journey('creditCard') : context.t('invoices.directPayment'),
            description: _journey(card ? 'creditCardHint' : 'directPaymentHint',),
            selected: _pagamentoEscolhido && _noCartao == card,
            onTap: () {
              if (_cartaoPendente) return;
              setState(() {
                _pagamentoEscolhido = true;
                _noCartao = card;
                _alterado = true;
                if (card) {
                  _cartaoVisitado = true;
                  _cartaoClient ??= CartaoCreditoApiClient(espaco: _service.espacoFinanceiro,);
                  _compraKey.currentState?.syncCategory();
                }
              });
            },
          ),
      ]),
    ],),
  );
  String? _erroJornada;
  int _etapa = 0;
  bool _tipoEscolhido = false;
  bool _espacoEscolhido = false;
  bool _alterado = false;
  bool _confirmandoSaida = false;
  bool _detalhesVisitados = false;
  final ScrollController _journeyScroll = ScrollController();
  final GlobalKey<FormState> _recorrenciaFormKey = GlobalKey<FormState>();

  String _journey(String key) => context.t('agenda.journey.$key');
  String get _empresaExibicao =>
      _empresaSelecionada == 'Empresa' || _empresaSelecionada.trim().isEmpty
      ? _journey('currentCompany')
      : _empresaSelecionada;

  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late AgendaFinanceiraLancamentoService _service =
      widget.service ?? AgendaFinanceiraLancamentoService();
  late final CaixaApiClient _caixaApiClient = HttpCaixaApiClient(
    espacoFinanceiro: () => _service.espacoFinanceiro,
  );

  final TextEditingController _descricaoController = TextEditingController();
  final TextEditingController _contatoController = TextEditingController();
  final TextEditingController _idContatoController = TextEditingController();
  String? _contaFinanceiraId;
  final TextEditingController _categoriaController = TextEditingController();
  final TextEditingController _valorController = TextEditingController();
  final TextEditingController _valorConfirmadoController =
      TextEditingController(text: '0,00');
  final TextEditingController _responsavelController = TextEditingController();
  final TextEditingController _observacoesController = TextEditingController();
  final TextEditingController _referenciaController = TextEditingController();
  final TextEditingController _documentoFiscalController =
      TextEditingController();
  final TextEditingController _centroCustoController = TextEditingController();
  final TextEditingController _dataOperacaoController = TextEditingController();
  final TextEditingController _dataVencimentoController =
      TextEditingController();
  final TextEditingController _dataCompetenciaController =
      TextEditingController();

  final _dataPrevisaoController = TextEditingController();
  DateTime? _dataPrevisaoPagamento;
  DateTime? _dataCriacao;
  DateTime? _dataQuitacao;
  bool _registrarPagamento = false;
  late
  DateTime _dataPagamentoRealizado =
      context.read<LocaleSettingsProvider>().calendarNow;
  final _dataPagamentoController = TextEditingController();
  bool _isLoading = false;
  bool _statusQuitada = false;
  bool _bloquearTipoStatusPorConfirmacao = false;
  String? _idLancamentoEdicao;
  String? _uuidOperacaoAppEdicao;
  String? _centroCustoId;

  String _tipoSelecionado = 'Pagar';
  String _statusSelecionado = 'Pendente';
  String _origemPersistida = '';
  String _empresaSelecionada = '';
  String _formaPagamentoSelecionada = 'Pix';

  late

  DateTime _dataOperacao =
      context.read<LocaleSettingsProvider>().calendarNow;
  late
  DateTime _dataVencimento =
      context.read<LocaleSettingsProvider>().calendarNow;
  late
  DateTime _dataCompetencia = CompetenciaFinanceira.normalizar(
    context.read<LocaleSettingsProvider>().calendarNow,);

  static const List<String> _status = <String>['Previsto', 'Pendente'];
  static const List<String> _formasPagamentoPadrao = <String>[
    'Pix',
    'Boleto',
    'Transferência',
    'Cartão de crédito',
    'Cartão de débito',
    'Débito automático',
    'Dinheiro',
  ];

  final Map<String, String> _backendPorDescricaoFormaPagamento =
      <String, String>{
        'Pix': 'PIX',
        'Boleto': 'BOLETO',
        'Transferência': 'TRANSFERENCIA',
        'Cartão de crédito': 'CARTAO_CREDITO',
        'Cartão Crédito': 'CARTAO_CREDITO',
        'Cartão de débito': 'CARTAO_DEBITO',
        'Cartão Débito': 'CARTAO_DEBITO',
        'Débito automático': 'DEBITO_AUTOMATICO',
        'Dinheiro': 'DINHEIRO',
      };

  List<String> _formasPagamento = List<String>.from(_formasPagamentoPadrao);
  bool _carregandoTiposRecebimento = false;

  bool get _bloquearTipoStatus =>
      widget.modoEdicao && _bloquearTipoStatusPorConfirmacao;

  bool get _somenteCadastro =>
      widget.modoEdicao &&
      AgendaFinanceiraLancamentoDetalhe.fromJson(
        widget.lancamentoInicial ?? {},
      ).somenteCadastro;

  Future<void> _salvarCadastro() async {
    setState(() => _isLoading = true);
    try {
      await _service.editarCadastroLancamento(
        _idLancamentoEdicao!,
        AgendaFinanceiraEdicaoCadastroRequest(
          descricao: _descricaoController.text.trim(),
          categoria: _categoriaController.text.trim(),
          alterarCentroCusto:
              _centroCustoId != widget.lancamentoInicial?['centroCustoId'] ||
              _centroCustoController.text !=
                  (widget.lancamentoInicial?['centroDeCusto']?.toString() ??
                      ''),
          centroCustoId: _centroCustoId,
          nomeContato: _idContatoController.text.trim().isEmpty
              ? _contatoController.text.trim()
              : null,
          nomeColaborador: _responsavelController.text.trim(),
          referenciaExterna: _referenciaController.text.trim(),
          documentoFiscal: _documentoFiscalController.text.trim(),
          observacoes: _observacoesController.text.trim(),
          impostoRenda: _ir.toPayload(),
        ),
      );
      if (!mounted) return;
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(context.t('agenda.edit.saved'))));
      Navigator.of(context).pop({'id': _idLancamentoEdicao});
    } catch (error) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            context.t(
              'agenda.edit.${error is AgendaFinanceiraLancamentoApiException ? error.codigoEdicao ?? 'error' : 'error'}',
            ),
          ),
        ),
      );
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  @override
  void initState() {
    super.initState();
    final List<String> empresas = widget.empresas.isEmpty
        ? <String>['Empresa']
        : widget.empresas;
    _empresaSelecionada = empresas.contains(widget.empresaSelecionada)
        ? widget.empresaSelecionada
        : empresas.first;

    if (widget.lancamentoInicial != null) {
      _preencherCamposEdicao(widget.lancamentoInicial!);
      if (!widget.modoEdicao) {
        _tipoEscolhido = true;
        _espacoEscolhido = true;
        _pagamentoEscolhido = true;
        _etapa = 2;
        _detalhesVisitados = true;
        _alterado = true;
      }
    }

    _sincronizarTextosData();
    if (!widget.modoEdicao)
      _valorConfirmadoController.text = _formatarValorParaCampo(0);
    _valorController.addListener(_atualizarResumo);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _carregarTiposRecebimentoAtivos();
    });
  }

  void _atualizarResumo() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _journeyScroll.dispose();
    _valorController.removeListener(_atualizarResumo);
    _dataPrevisaoController.dispose();
    _dataPagamentoController.dispose();
    _descricaoController.dispose();
    _contatoController.dispose();
    _idContatoController.dispose();
    _cartaoClient?.dispose();
    _categoriaController.dispose();
    _valorController.dispose();
    _valorConfirmadoController.dispose();
    _responsavelController.dispose();
    _observacoesController.dispose();
    _referenciaController.dispose();
    _documentoFiscalController.dispose();
    _centroCustoController.dispose();
    _dataOperacaoController.dispose();
    _dataVencimentoController.dispose();
    _dataCompetenciaController.dispose();
    super.dispose();
  }

  void _preencherCamposEdicao(Map<String, dynamic> item) {
    _ir = AgendaImpostoRenda.fromJson(item);
    _recorrencia = AgendaFinanceiraRecorrencia.fromJson(item);
    _idLancamentoEdicao = item['id']?.toString();
    _uuidOperacaoAppEdicao =
        item['uuidOperacaoApp']?.toString() ?? item['id']?.toString();

    final String tipoItem = item['tipo']?.toString().toLowerCase() ?? '';
    if (tipoItem == 'receber') {
      _tipoSelecionado = 'Receber';
    } else if (tipoItem == 'pagar') {
      _tipoSelecionado = 'Pagar';
    }

    final codigoStatus = LancamentoAgendaFinanceiraRequest.normalizarStatus(
      item['status']?.toString() ?? 'PENDENTE',
    );
    final String status = switch (codigoStatus) {
      'PREVISTO' => 'Previsto',
      'PENDENTE' => 'Pendente',
      'PAGO' => 'Pago',
      'RECEBIDO' => 'Recebido',
      'PARCIAL' => 'Parcial',
      'CANCELADO' => 'Cancelado',
      _ => item['status']?.toString() ?? '',
    };
    _statusSelecionado = status;

    final double valorConfirmado = _toDoubleDynamic(item['valorConfirmado']);
    final double valorRestante = _toDoubleDynamic(item['valorRestante']);
    final String statusNormalizado = _normalizarSemAcento(status).toUpperCase();
    _statusQuitada =
        statusNormalizado == 'PAGO' ||
        statusNormalizado == 'RECEBIDO' ||
        (valorConfirmado > 0 && valorRestante <= 0);
    if (valorConfirmado > 0 && _status.contains(_statusSelecionado)) {
      _statusSelecionado = valorRestante > 0
          ? 'Parcial'
          : (_tipoSelecionado == 'Receber' ? 'Recebido' : 'Pago');
    }
    _bloquearTipoStatusPorConfirmacao =
        _statusQuitada || valorConfirmado > 0 || !_status.contains(status);

    final origemRaw = item['origem'];
    _origemPersistida =
        (origemRaw is Map
                ? origemRaw['tipo']?.toString()
                : origemRaw?.toString())
            ?.trim() ??
        '';

    final String formaPagamento = item['formaPagamento']?.toString() ?? '';
    if (formaPagamento.trim().isNotEmpty) {
      _formaPagamentoSelecionada = _formaPagamentoLabel(formaPagamento);
      if (!_formasPagamento.contains(_formaPagamentoSelecionada)) {
        _formasPagamento = <String>[
          _formaPagamentoSelecionada,
          ..._formasPagamento,
        ];
      }
    }

    final String empresa = item['empresa']?.toString() ?? '';
    if (widget.empresas.contains(empresa)) _empresaSelecionada = empresa;

    final dynamic valorOriginal =
        item['valorOriginal'] ??
        item['valorTotalOperacao'] ??
        item['valorTotal'] ??
        item['valor'];
    _descricaoController.text = item['descricao']?.toString() ?? '';
    _contatoController.text = item['contato']?.toString() ?? '';
    _idContatoController.text = item['idContato']?.toString() ?? '';
    _contaFinanceiraId = item['contaFinanceiraId']?.toString();
    _categoriaController.text = item['categoria']?.toString() ?? '';
    _valorController.text = _formatarValorParaCampo(valorOriginal);
    _valorConfirmadoController.text = _formatarValorParaCampo(valorConfirmado);
    _responsavelController.text = item['responsavel']?.toString() ?? '';
    _registrarNomes();
    _observacoesController.text = item['observacoes']?.toString() ?? '';
    _referenciaController.text = item['referenciaExterna']?.toString() ?? '';
    _documentoFiscalController.text = item['documentoFiscal']?.toString() ?? '';
    _centroCustoController.text = item['centroDeCusto']?.toString() ?? '';
    _centroCustoId = item['centroCustoId']?.toString();

    _dataCriacao = DateTime.tryParse(item['dataCriacao']?.toString() ?? '');
    _dataQuitacao = DateTime.tryParse(item['dataLiquidacao']?.toString() ?? '');
    _dataPrevisaoPagamento = DateTime.tryParse(
      item['dataPrevisaoPagamento']?.toString() ?? '',
    );
    _dataVencimento = _parseData(item['vencimento'], fallback: _dataVencimento);
    _dataOperacao = _parseData(item['dataOperacao'], fallback: _dataVencimento);
    _dataCompetencia = _parseData(
      item['dataCompetencia'],
      fallback: _dataVencimento,
    );
  }

  Future<void> _selecionarEspaco(String espaco) async {
    if (_isLoading || widget.modoEdicao || _service.espacoFinanceiro == espaco)
      return;
    setState(() {
      _cartaoClient?.dispose();_cartaoClient=null;_cartaoVisitado=false;_cartaoDisponivel=false;_noCartao=false;_pagamentoEscolhido=false;
      _service = _service.paraEspaco(espaco);
      _contaFinanceiraId = null;
      _centroCustoId = null;
      _centroCustoController.clear();
      _categoriaController.clear();
      _contatoController.clear();
      _responsavelController.clear();
      _idContatoController.clear();
      _formasPagamento = List<String>.from(_formasPagamentoPadrao);
      _formaPagamentoSelecionada = _formasPagamento.first;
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
        if (!_formasPagamento.contains(_formaPagamentoSelecionada)) {
          _formaPagamentoSelecionada = _formasPagamento.first;
        }
      });
    } catch (_) {
      // Mantém os valores padrão para não impedir o lançamento caso o endpoint falhe.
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
    final Map<String, String> backendAtualizado = Map<String, String>.from(
      _backendPorDescricaoFormaPagamento,
    );

    for (final TiposRecebimento tipo in ativos) {
      final String backend =
          _backendFormaPagamentoPorCodigoTipo(tipo.codigoTipo) ??
          _backendFormaPagamentoPorDescricao(tipo.descricaoExibicao);
      final String descricao = tipo.descricaoExibicao.trim().isNotEmpty
          ? tipo.descricaoExibicao.trim()
          : _formaPagamentoLabel(backend);

      if (descricao.trim().isEmpty || descricoes.contains(descricao)) continue;
      descricoes.add(descricao);
      backendAtualizado[descricao] = backend;
    }

    if (descricoes.isNotEmpty) {
      _backendPorDescricaoFormaPagamento
        ..clear()
        ..addAll(backendAtualizado);
    }

    return descricoes;
  }

  String? _backendFormaPagamentoPorCodigoTipo(String codigoTipo) {
    switch (codigoTipo.trim().toLowerCase()) {
      case 'tipo1':
        return 'DINHEIRO';
      case 'tipo2':
        return 'PIX';
      case 'tipo3':
        return 'CARTAO_CREDITO';
      case 'tipo4':
        return 'CARTAO_DEBITO';
      case 'tipo5':
        return 'BOLETO';
      case 'tipo6':
        return 'TRANSFERENCIA';
      case 'tipo7':
        return 'DEBITO_AUTOMATICO';
      default:
        return null;
    }
  }

  String _backendFormaPagamentoPorDescricao(String descricao) {
    final String normalizado = _normalizarSemAcento(descricao).toUpperCase();
    if (normalizado.contains('PIX')) return 'PIX';
    if (normalizado.contains('BOLETO')) return 'BOLETO';
    if (normalizado.contains('CREDITO')) return 'CARTAO_CREDITO';
    if (normalizado.contains('DEBITO AUTOMATICO')) return 'DEBITO_AUTOMATICO';
    if (normalizado.contains('DEBITO')) return 'CARTAO_DEBITO';
    if (normalizado.contains('TRANSFER')) return 'TRANSFERENCIA';
    if (normalizado.contains('DINHEIRO')) return 'DINHEIRO';
    return normalizado.replaceAll(RegExp(r'[^A-Z0-9]+'), '_');
  }

  String _formaPagamentoLabel(String value) {
    switch (value.trim().toUpperCase()) {
      case 'PIX':
        return 'Pix';
      case 'BOLETO':
        return 'Boleto';
      case 'TRANSFERENCIA':
        return 'Transferência';
      case 'CARTAO_CREDITO':
        return 'Cartão de crédito';
      case 'CARTAO_DEBITO':
        return 'Cartão de débito';
      case 'DEBITO_AUTOMATICO':
        return 'Débito automático';
      case 'DINHEIRO':
        return 'Dinheiro';
      default:
        return value.trim().isEmpty ? 'Pix' : value;
    }
  }

  String _normalizarSemAcento(String value) {
    return value
        .toLowerCase()
        .replaceAll('á', 'a')
        .replaceAll('à', 'a')
        .replaceAll('â', 'a')
        .replaceAll('ã', 'a')
        .replaceAll('é', 'e')
        .replaceAll('ê', 'e')
        .replaceAll('í', 'i')
        .replaceAll('ó', 'o')
        .replaceAll('ô', 'o')
        .replaceAll('õ', 'o')
        .replaceAll('ú', 'u')
        .replaceAll('ç', 'c');
  }

  String _formatarValorParaCampo(dynamic valor) {
    final numero = valor is num
        ? valor
        : double.tryParse(valor?.toString() ?? '') ?? 0;
    return context.read<LocaleSettingsProvider>().formatDecimal(numero);
  }

  double _toDouble(String text) =>
      context.read<LocaleSettingsProvider>().tryParseAmount(text) ?? 0;

  double _toDoubleDynamic(dynamic value) {
    if (value is num) return value.toDouble();
    return double.tryParse(value?.toString() ?? '') ?? 0;
  }

  DateTime _normalizarData(DateTime data) =>
      DateTime(data.year, data.month, data.day);

  DateTime _parseData(dynamic value, {required DateTime fallback}) {
    if (value == null) return fallback;
    if (value is DateTime) return _normalizarData(value);
    final String texto = value.toString().trim();
    if (texto.isEmpty) return fallback;
    if (texto.contains('/')) {
      final List<String> partes = texto.split('/');
      if (partes.length == 3) {
        final int? dia = int.tryParse(partes[0]);
        final int? mes = int.tryParse(partes[1]);
        final int? ano = int.tryParse(partes[2]);
        if (dia != null && mes != null && ano != null) {
          return DateTime(ano, mes, dia);
        }
      }
    }
    final DateTime? data = DateTime.tryParse(texto);
    return data == null ? fallback : _normalizarData(data);
  }

  void _sincronizarTextosData() {
    _dataPagamentoController.text = _formatarDataBr(_dataPagamentoRealizado);
    _dataPrevisaoController.text = _dataPrevisaoPagamento == null
        ? ''
        : _formatarDataBr(_dataPrevisaoPagamento!);
    _dataOperacaoController.text = _formatarDataBr(_dataOperacao);
    _dataVencimentoController.text = _formatarDataBr(_dataVencimento);
    _dataCompetenciaController.text = CompetenciaFinanceira.formatar(
      _dataCompetencia,
    );
  }

  String _formatarDataBr(DateTime data) =>
      context.read<LocaleSettingsProvider>().formatDate(data);

  void _aplicarTipoSelecionado(String tipo) {
    if (_bloquearTipoStatus) return;
    _tipoSelecionado = tipo;
    if (tipo == 'Receber' && _statusSelecionado == 'Pago') {
      _statusSelecionado = 'Recebido';
    } else if (tipo == 'Pagar' && _statusSelecionado == 'Recebido') {
      _statusSelecionado = 'Pago';
    }
  }

  String _statusPadraoPorTipo() {
    if (_statusQuitada) {
      return _tipoSelecionado == 'Receber' ? 'Recebido' : 'Pago';
    }
    return _statusSelecionado;
  }

  String _tipoOperacaoParaBackend() => _tipoSelecionado.toUpperCase();

  String _formaPagamentoParaBackend() {
    return _backendPorDescricaoFormaPagamento[_formaPagamentoSelecionada] ??
        _backendFormaPagamentoPorDescricao(_formaPagamentoSelecionada);
  }

  LancamentoAgendaFinanceiraRequest _buildRequest() {
    final double valorTotal = _toDouble(_valorController.text);
    final String idLocal = _uuidOperacaoAppEdicao ?? _uuidCriacao;
    final String tipoOperacao = _tipoOperacaoParaBackend();
    final String origem = widget.modoEdicao
        ? AgendaFinanceiraOrigem.preservada(_origemPersistida, _tipoSelecionado,)
        : AgendaFinanceiraOrigem.manual(_tipoSelecionado);
    final String formaPagamento = _formaPagamentoParaBackend();
    final String contatoIdDigitado = _idContatoController.text.trim();
    final String contatoNome = _contatoController.text.trim();
    final bool isReceber = _tipoSelecionado == 'Receber';

    final Map<String, dynamic> payload = <String, dynamic>{
      'agendaFinanceira': <String, dynamic>{
        'tipoFiltro': tipoOperacao,
        'statusFiltro': _statusPadraoPorTipo(),
        'origemFiltro': origem,
        'empresaFiltro': _empresaSelecionada,
        'formaPrevistaPagamento': formaPagamento,
        ..._ir.toPayload(),
        'atualizarPrevisaoPagamento': true,
        'dataPrevisaoPagamento': _dataPrevisaoPagamento
            ?.toIso8601String()
            .split('T')
            .first,
      },
      'contato': <String, dynamic>{
        'id': contatoIdDigitado,
        'nome': contatoNome,
      },
    };

    return LancamentoAgendaFinanceiraRequest(
      uuidOperacaoApp: idLocal,
      descricao: _descricaoController.text.trim(),
      tipoOperacao: tipoOperacao,
      statusOperacao: _statusPadraoPorTipo(),
      dataOperacao: _dataOperacao,
      dataVencimento: _dataVencimento,
      dataCompetencia: _dataCompetencia,
      dataQuitacao: _statusQuitada ? _dataQuitacao : null,
      statusQuitada: _statusQuitada,
      operacaoFinalizadaProntaCaixa: _statusQuitada,
      clientePediuParaApagar: false,
      origem: origem,
      formaPagamento: formaPagamento,
      empresa: _empresaSelecionada,
      categoria: _categoriaController.text.trim(),
      contaFinanceiraId: _contaFinanceiraId,
      idColaborador: 'web-user',
      nomeColaborador: _responsavelController.text.trim(),
      idCliente: isReceber && contatoIdDigitado.isNotEmpty
          ? contatoIdDigitado
          : null,
      nomeCliente: isReceber && contatoNome.isNotEmpty ? contatoNome : null,
      idFornecedor: !isReceber && contatoIdDigitado.isNotEmpty
          ? contatoIdDigitado
          : null,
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

  Future<void> _salvar() async {
    if (_isLoading || _ir.carregando) return;
    if(_compraCartao){await _compraKey.currentState?.submit();return;}
    if (!widget.modoEdicao) setState(() => _erroJornada = null);
    if (!_formKey.currentState!.validate()) {
      if (!widget.modoEdicao) _irParaEtapa(2);
      return;
    }
    if (_somenteCadastro) {
      await _salvarCadastro();
      return;
    }
    if (!widget.modoEdicao &&
        _recorrencia.ativa &&
        !(_recorrenciaFormKey.currentState?.validate() ?? false))
      return;
    if (_toDouble(_valorController.text) <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.t('interface.informeUmValorMaiorQueZero', fallback: 'Informe um valor maior que zero.'))),
      );
      return;
    }

    final erroRecorrencia = _recorrencia.validar(_dataVencimento);
    if (erroRecorrencia != null ||
        (_recorrencia.ativa &&
            !['Pendente', 'Previsto'].contains(_statusSelecionado))) {
      if (!widget.modoEdicao) {
        setState(
          () => _erroJornada = recorrenciaLabel(
            context,
            erroRecorrencia ?? 'pendingError',
          ),
        );
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            recorrenciaLabel(context, erroRecorrencia ?? 'pendingError'),
          ),
        ),
      );
      return;
    }

    if (widget.modoEdicao && _recorrencia.serieId != null) {
      final confirmado = await confirmarImpactoRecorrencia(
        context,
        mobile: false,
        recorrencia: _recorrencia,
        descricao: _descricaoController.text,
        valorFormatado: _valorController.text,
        vencimentoFormatado:
            '${_dataVencimento.day}/${_dataVencimento.month}/${_dataVencimento.year}',
        cancelar: false,
      );
      if (confirmado == null || !mounted) return;
    }

    final LancamentoAgendaFinanceiraRequest request = _buildRequest();
    setState(() => _isLoading = true);
    late final String idGerado;

    try {
      final LancamentoAgendaFinanceiraResponse response = widget.modoEdicao
          ? await _service.editarLancamento(
              _idLancamentoEdicao ?? request.uuidOperacaoApp,
              request,
              escopo: _recorrencia.escopo,
            )
          : await _service.cadastrarLancamento(request);
      idGerado = response.id;
    } catch (error) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      if (!widget.modoEdicao) {
        setState(
          () => _erroJornada = recorrenciaLabel(
            context,
            error is AgendaFinanceiraLancamentoApiException
                ? error.codigoRecorrencia ?? 'saveError'
                : 'saveError',
          ),
        );
        return;
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            error is AgendaFinanceiraLancamentoApiException &&
                    error.codigoEdicao != null
                ? context.t('agenda.edit.${error.codigoEdicao}')
                : recorrenciaLabel(
                    context,
                    error is AgendaFinanceiraLancamentoApiException
                        ? error.codigoRecorrencia ?? 'saveError'
                        : 'saveError',
                  ),
          ),
        ),
      );
      return;
    }

    if (!mounted) return;
    setState(() => _isLoading = false);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          (widget.modoEdicao
              ? 'Lançamento atualizado com sucesso.'
              : 'Lançamento salvo com sucesso.'),
        ),
      ),
    );
    Navigator.of(context).pop({
      ...request.toAgendaItem(idFallback: idGerado),
      'espacoFinanceiro': _service.espacoFinanceiro,
      'registrarPagamento': _registrarPagamento,
      'dataLiquidacaoSolicitada': _dataPagamentoRealizado.toIso8601String(),
    });
  }

  Future<void> _confirmarExcluirLancamento() async {
    final String? id = _idLancamentoEdicao;
    if (_recorrencia.serieId != null && id != null && id.trim().isNotEmpty) {
      final confirmado = await confirmarImpactoRecorrencia(
        context,
        mobile: false,
        recorrencia: _recorrencia,
        descricao: _descricaoController.text,
        valorFormatado: _valorController.text,
        vencimentoFormatado:
            '${_dataVencimento.day}/${_dataVencimento.month}/${_dataVencimento.year}',
        cancelar: true,
        permitirTrocarEscopo: true,
      );
      if (confirmado == null || !mounted) return;
      setState(() => _isLoading = true);
      try {
        final response = await _service.cancelarRecorrencia(
          id,
          escopo: confirmado.escopo,
          motivo: confirmado.motivo,
        );
        if (!mounted) return;
        Navigator.of(context).pop(<String, dynamic>{
          'id': response.id.isEmpty ? id : response.id,
          'deleted': true,
          'status': 'CANCELADO',
        });
      } on AgendaFinanceiraLancamentoApiException catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(
                recorrenciaLabel(context, e.codigoRecorrencia ?? 'saveError'),
              ),
            ),
          );
        }
      } finally {
        if (mounted) setState(() => _isLoading = false);
      }
      return;
    }
    if (!widget.modoEdicao || id == null || id.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            context.t('interface.lancamentoAindaNaoPossuiIdentificadorParaExclusao', fallback: 'Lançamento ainda não possui identificador para exclusão.'),
          ),
        ),
      );
      return;
    }

    final bool confirmado =
        await showSixWebDialog<bool>(
          context: context,
          barrierDismissible: false,
          builder: (BuildContext dialogContext) {
            final WebThemeTokens tokens = WebThemeTokens.of(dialogContext);
            return AlertDialog(
              backgroundColor: tokens.surfaceElevated,
              surfaceTintColor: Colors.transparent,
              title: SixWebAlertTitle(
                onClose: () => Navigator.of(dialogContext).pop(false),
                child: Text(context.t('interface.excluirLancamento', fallback: 'Excluir lançamento?')),
              ),
              content: Text(
                '${recorrenciaLabel(context, 'deleteConfirm')}\n${recorrenciaLabel(context, _recorrencia.escopo)}',
              ),
              actions: <Widget>[
                TextButton(
                  onPressed: () => Navigator.of(dialogContext).pop(false),
                  child: Text(context.t('interface.cancelar', fallback: 'Cancelar')),
                ),
                FilledButton.icon(
                  onPressed: () => Navigator.of(dialogContext).pop(true),
                  icon: const Icon(Icons.delete_forever_outlined),
                  label: Text(context.t('interface.excluirApagar', fallback: 'Excluir/apagar')),
                  style: FilledButton.styleFrom(
                    backgroundColor: tokens.danger,
                    foregroundColor: Theme.of(
                      dialogContext
                    ).colorScheme.onError,
                  ),
                ),
              ],
            );
          },
        ) ??
        false;

    if (confirmado) await _excluirLancamento(id);
  }

  Future<void> _excluirLancamento(String idLancamento) async {
    setState(() => _isLoading = true);
    try {
      final LancamentoAgendaFinanceiraResponse response = await _service
          .excluirLancamento(idLancamento, escopo: _recorrencia.escopo);
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.t('interface.lancamentoExcluidoDefinitivamente', fallback: 'Lançamento excluído definitivamente.'))),
      );
      Navigator.of(context).pop(<String, dynamic>{
        'id': response.id.isEmpty ? idLancamento : response.id,
        'deleted': true,
        'status': response.status,
      });
    } on AgendaFinanceiraLancamentoApiException catch (e) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Erro ao excluir lançamento: ${e.statusCode}')),
      );
    } catch (_) {
      if (!mounted) return;
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(context.t('interface.naoFoiPossivelExcluirOLancamentoAgora', fallback: 'Não foi possível excluir o lançamento agora.')),
        ),
      );
    }
  }

  InputDecoration _inputDecoration(
    String label, {
    String? hintText,
    IconData? icon,
    Widget? suffixIcon,
  }) {
    final WebThemeTokens tokens = WebThemeTokens.of(context);
    return InputDecoration(
      labelText: label,
      floatingLabelBehavior: FloatingLabelBehavior.always,
      hintText: hintText,
      prefixIcon: icon == null
          ? null
          : Icon(icon, size: 18, color: tokens.secondaryText),
      suffixIcon: suffixIcon,
      filled: true,
      fillColor: tokens.inputBackground,
      labelStyle: TextStyle(color: tokens.secondaryText),
      hintStyle: TextStyle(color: tokens.mutedText),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(
          color: tokens.secondaryText.withValues(alpha: 0.22),
        ),
      ),
      disabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: tokens.disabledBackground),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(10),
        borderSide: BorderSide(color: tokens.selectedBorder, width: 1.4),
      ),
    );
  }

  Widget _buildTextField({
    required int limite,
    required TextEditingController controller,
    required String label,
    String? hintText,
    TextInputType keyboardType = TextInputType.text,
    bool requiredField = false,
    int maxLines = 1,
    bool enabled = true,
    IconData? icon,
  }) {
    return TextFormField(
      inputFormatters: [LimiteEntrada(limite)],
      controller: controller,
      onChanged: !widget.modoEdicao && widget.lancamentoInicial != null && controller == _contatoController
          ? (_) => _idContatoController.clear() : null,
      keyboardType: keyboardType,
      maxLines: maxLines,
      enabled: enabled,
      decoration: _inputDecoration(label, hintText: hintText, icon: icon),
      validator: !widget.modoEdicao && controller == _valorController
          ? (value) =>
                _toDouble(value ?? '') <= 0 || !_toDouble(value ?? '').isFinite
                ? _journey('invalidAmount')
                : null
          : requiredField
          ? (String? value) => value == null || value.trim().isEmpty
                ? context.t('agenda.form.required')
                : null
          : null,
    );
  }

  Widget _buildDateField({
    required String label,
    required TextEditingController controller,
    required DateTime initialDate,
    required ValueChanged<DateTime> onChanged,
    bool requiredField = false,
    bool enabled = true,
    bool clearable = false,
    DateTime? lastDate,
    IconData icon = Icons.event_outlined,
  }) {
    return TextFormField(
      controller: controller,
      readOnly: true,
      enabled: enabled,
      decoration: _inputDecoration(
        label,
        icon: icon,
        suffixIcon: clearable && controller.text.isNotEmpty
            ? IconButton(
                tooltip: context.t('agenda.form.clearForecast'),
                icon: const Icon(Icons.close, size: 18),
                onPressed: () => setState(() {
                  _dataPrevisaoPagamento = null;
                  _sincronizarTextosData();
                }),
              )
            : const Icon(Icons.keyboard_arrow_down_rounded),
      ),
      validator: requiredField
          ? (String? v) => v == null || v.trim().isEmpty
                ? context.t('agenda.form.required')
                : null
          : null,
      onTap: !enabled
          ? null
          : () async {
              final DateTime? selecionada = await showDatePicker(
                builder: sixWebModalBackdrop,
                context: context,
                initialDate: initialDate,
                firstDate: DateTime(2000),
                lastDate: lastDate ?? DateTime(2100),
              );
              if (!mounted || selecionada == null) return;
              onChanged(_normalizarData(selecionada));
              _sincronizarTextosData();
              setState(() {});
            },
    );
  }

  Widget _buildCompetenciaField() {
    return TextFormField(
      controller: _dataCompetenciaController,
      readOnly: true,
      decoration: _inputDecoration(
        _label('competence'),
        icon: Icons.event_note_outlined,
        suffixIcon: const Icon(Icons.keyboard_arrow_down_rounded),
      ),
      onTap: () async {
        final selecionada = await selecionarCompetenciaMesAno(
          context,
          competencia: _dataCompetencia,
          mobile: false,
        );
        if (!mounted || selecionada == null) return;
        setState(() {
          _dataCompetencia = CompetenciaFinanceira.normalizar(selecionada);
          _sincronizarTextosData();
        });
      },
    );
  }

  Widget _buildDropdownField({
    required String label,
    required String value,
    required List<String> items,
    required ValueChanged<String?> onChanged,
    bool enabled = true,
    IconData icon = Icons.tune_rounded,
    Widget? trailing,
  }) {
    final List<String> safeItems = items.isEmpty ? <String>['Pix'] : items;
    final String safeValue = safeItems.contains(value)
        ? value
        : safeItems.first;
    return _SixWebSelectField(
      label: label,
      value: safeValue,
      items: safeItems,
      icon: icon,
      enabled: enabled,
      trailing: trailing,
      onChanged: onChanged,
    );
  }

  String _label(String key) => context.t('agenda.form.$key');

  String get _situacaoLabel => _label(switch (_statusSelecionado) {
    'Pendente' => 'open',
    'Previsto' => 'planned',
    'Parcial' => 'partial',
    'Pago' => 'paid',
    'Recebido' => 'received',
    'Cancelado' => 'cancelled',
    _ => 'open',
  });

  int get _diasAtraso {
    if (_statusQuitada || _statusSelecionado == 'Cancelado') return 0;
    final now = context.read<LocaleSettingsProvider>().calendarNow;
    final hoje = DateTime.utc(now.year, now.month, now.day);
    final vencimento = DateTime.utc(
      _dataVencimento.year,
      _dataVencimento.month,
      _dataVencimento.day,
    );
    return hoje.difference(vencimento).inDays.clamp(0, 100000);
  }

  Widget _animateDetailBlock({required Widget child}) {
    if (MediaQuery.of(context).disableAnimations) return child;
    return AnimatedSize(duration: const Duration(milliseconds: 450),
        curve: Curves.easeInOutCubic, alignment: Alignment.topCenter, child: child,);
  }

  final Map<String, bool> _openSections = {'main': true};

  void _openDetailSection(String section) {
    if (section != 'main' &&
        (_descricaoController.text.trim().isEmpty ||
         !_toDouble(_valorController.text).isFinite ||
         _toDouble(_valorController.text) <= 0)) {
      setState(() => _openSections['main'] = true);
      _formKey.currentState?.validate();
      return;
    }
    setState(() => _openSections[section] = true);
  }

  Widget _section(String title, List<Widget> children) {
    if (widget.modoEdicao) {
      return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(_label(title), style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),),
        const SizedBox(height: 20),
        ...children,
      ],);
    }
    final tokens = WebThemeTokens.of(context);
    final open = _openSections[title] ?? false;
    final index = ['main', 'dates', 'classification'].indexOf(title);
    final next = title == 'main' ? 'dates' : 'classification';
    return Container(
      decoration: BoxDecoration(
        color: tokens.cardBackground,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: open ? tokens.info.withValues(alpha: .5) : tokens.cardBorder,),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Semantics(expanded: open, child: InkWell(
          key: ValueKey('detail-section-$title'),
          onTap: () {
            if (open) { setState(() => _openSections[title] = false); }
            else { _openDetailSection(title); }
          },
          child: Padding(padding: const EdgeInsets.all(20), child: Row(children: [
            CircleAvatar(radius: 16, backgroundColor: tokens.info.withValues(alpha: .12),
                child: Text('${index + 1}', style: TextStyle(color: tokens.info, fontSize: 14),),),
            const SizedBox(width: 12),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(_label(title), style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: tokens.primaryText,),),
              const SizedBox(height: 4),
              Text(_journey('blockHint.$title'), style: TextStyle(fontSize: 12, color: tokens.secondaryText,),),
            ],),),
            Icon(open ? Icons.expand_less : Icons.expand_more, color: tokens.secondaryText,),
          ],),
        ),
            ),),
        _animateDetailBlock(
          child: Offstage(offstage: !open, child: ExcludeFocus(excluding: !open,
            child: Padding(padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                ...children,
                if (title != 'classification') ...[
                  const SizedBox(height: 20),
                  Align(alignment: Alignment.centerRight, child: TextButton.icon(
                    onPressed: () => _openDetailSection(next),
                    icon: const Icon(Icons.arrow_downward_rounded, size: 16,),
                    label: Text(_journey('blockNext.$title')),
                  ),),
                ],
              ],),
            ),
          ),),
        ),
      ],),
    );
  }

  Widget _fields(List<Widget> fields, {int columns = 2}) => LayoutBuilder(
    builder: (context, constraints) {
      final count = constraints.maxWidth < 560 ? 1 : columns;
      final width = (constraints.maxWidth - 16 * (count - 1)) / count;
      return Wrap(
        spacing: 16,
        runSpacing: 20,
        children: [
          for (final field in fields) SizedBox(width: width, child: field),
        ],
      );
    },
  );

  Widget _helper(String key) => Padding(
    padding: const EdgeInsets.only(top: 8),
    child: Text(
      _label(key),
      style: TextStyle(
        fontSize: 12,
        color: WebThemeTokens.of(context).secondaryText,
      ),
    ),
  );

  Widget _notice(String text, {bool warning = false}) {
    final tokens = WebThemeTokens.of(context);
    final color = warning ? tokens.warning : tokens.secondaryText;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Icon(
          warning ? Icons.error_outline : Icons.info_outline,
          color: color,
          size: 18,
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Text(text, style: TextStyle(color: color, fontSize: 13)),
        ),
      ],
    );
  }

  Widget _panel(Widget child) {
    final tokens = WebThemeTokens.of(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: tokens.cardBackground,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: tokens.secondaryText.withValues(alpha: 0.18)),
      ),
      child: child,
    );
  }

  Widget _summary() {
    final regional = context.watch<LocaleSettingsProvider>();
    final tokens = WebThemeTokens.of(context);
    Widget row(String key, String value) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 11),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(
            child: Text(
              _label(key),
              style: TextStyle(color: tokens.secondaryText, fontSize: 13),
            ),
          ),
          const SizedBox(width: 12),
          Flexible(
            child: Text(
              value,
              textAlign: TextAlign.end,
              style: const TextStyle(fontWeight: FontWeight.w600),
            ),
          ),
        ],
      ),
    );
    return _panel(
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            _label('summary'),
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
          ),
          if (!widget.modoEdicao) ...[
            const SizedBox(height: 12),
            Text(
              _descricaoController.text,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
            const SizedBox(height: 6),
            Text(
              _service.espacoFinanceiro == 'PESSOAL'
                  ? context.t('space.PESSOAL')
                  : '${context.t('space.EMPRESA')} · $_empresaExibicao',
            ),
          ],
          const SizedBox(height: 24),
          Text(
            _label(_tipoSelecionado == 'Receber' ? 'receivable' : 'payable'),
            style: TextStyle(color: tokens.secondaryText),
          ),
          const SizedBox(height: 6),
          Text(
            regional.formatCurrency(_toDouble(_valorController.text)),
            style: const TextStyle(fontSize: 30, fontWeight: FontWeight.w700),
          ),
          if (!widget.modoEdicao && _recorrencia.ativa)
            Text(
              _journey('perOccurrence'),
              style: TextStyle(color: tokens.secondaryText),
            ),
          const SizedBox(height: 16),
          const Divider(),
          row('situation', _situacaoLabel),
          row('due', regional.formatDate(_dataVencimento)),
          row(
            _tipoSelecionado == 'Receber' ? 'forecastReceive' : 'forecastPay',
            _dataPrevisaoPagamento == null
                ? _label('notSet')
                : regional.formatDate(_dataPrevisaoPagamento!),
          ),
          row(
            _tipoSelecionado == 'Receber' ? 'receivedValue' : 'paidValue',
            regional.formatCurrency(_toDouble(_valorConfirmadoController.text)),
          ),
          if (_diasAtraso > 0)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: _notice(
                _label(
                  _diasAtraso == 1 ? 'overdueOne' : 'overdue',
                ).replaceAll('{days}', '$_diasAtraso'),
                warning: true,
              ),
            ),
          const Divider(),
          row(
            'registered',
            _dataCriacao == null
                ? (widget.modoEdicao ? _label('notSet') : _label('onSave'))
                : regional.formatDate(_dataCriacao!),
          ),
          _helper('registeredHint'),
          const SizedBox(height: 20),
          _notice(_label('settlementHint')),
        ],
      ),
    );
  }

  Widget _formContent() {
    final tokens = WebThemeTokens.of(context);
    final receber = _tipoSelecionado == 'Receber';
    Widget separator() => widget.modoEdicao
        ? const Padding(padding: EdgeInsets.symmetric(vertical: 22), child: Divider(height: 1),)
        : const SizedBox(height: 16);
    final content = Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _section('main', [
            _fields([
              if (widget.modoEdicao)
                SegmentedButton<String>(
                  showSelectedIcon: false,
                  segments: [
                    ButtonSegment(
                      value: 'Pagar',
                      label: Text(_label('payable'))
                    ),
                    ButtonSegment(
                      value: 'Receber',
                      label: Text(_label('receivable')),
                    ),
                  ],
                  selected: {_tipoSelecionado},
                  onSelectionChanged: (_bloquearTipoStatus || widget.modoEdicao)
                      ? null
                      : (value) => setState(
                          () => _aplicarTipoSelecionado(value.first),
                        ),
                  style: SegmentedButton.styleFrom(
                    padding: const EdgeInsets.symmetric(vertical: 18),
                  ),
                ),
              _buildTextField(
                limite: 255,
                controller: _descricaoController,
                label: _label('description'),
                requiredField: true,
              ),
            ]),
            const SizedBox(height: 22),
            _fields([
              _buildTextField(
                limite: LimiteEntrada.valor,
                controller: _valorController,
                label: _label('amount'),
                requiredField: true,
                enabled: !_bloquearTipoStatus && !_somenteCadastro,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
              ),
              DropdownButtonFormField<String>(
                initialValue: _statusSelecionado,
                isExpanded: true,
                decoration: _inputDecoration(_label('situation')),
                items: [
                  for (final status
                      in (_status.contains(_statusSelecionado)
                          ? _status
                          : [_statusSelecionado]))
                    DropdownMenuItem(
                      value: status,
                      child: Text(
                        status == 'Pendente'
                            ? _label('open')
                            : status == 'Previsto'
                            ? _label('planned')
                            : _situacaoLabel,
                      ),
                    ),
                ],
                onChanged: _bloquearTipoStatus
                    ? null
                    : (value) => setState(() => _statusSelecionado = value!),
              ),
              if (!_somenteCadastro) _buildCompetenciaField(),
            ], columns: 3),
            if (!_somenteCadastro) _helper('competenceHint'),
            if (_bloquearTipoStatus)
              Padding(
                padding: const EdgeInsets.only(top: 16),
                child: _notice(context.t('agenda.edit.protected')),
              ),
          ]),
          if (!_somenteCadastro) ...[
            separator(),
            _section('dates', [
              _fields([
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildDateField(
                      label: _label('due'),
                      controller: _dataVencimentoController,
                      initialDate: _dataVencimento,
                      requiredField: true,
                      onChanged: (date) => _dataVencimento = date,
                    ),
                    _helper('dueHint'),
                  ],
                ),
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildDateField(
                      label: _label(
                        receber ? 'forecastReceive' : 'forecastPay'
                      ),
                      controller: _dataPrevisaoController,
                      initialDate: _dataPrevisaoPagamento ??
                        context.read<LocaleSettingsProvider>().calendarNow,
                      clearable: true,
                      onChanged: (date) => _dataPrevisaoPagamento = date,
                    ),
                    _helper(
                      receber ? 'forecastReceiveHint' : 'forecastPayHint'
                    ),
                  ],
                ),
              ]),
              Padding(
                padding: const EdgeInsets.only(top: 14),
                child: _notice(
                  _label('forecastHint'),
                  warning: _diasAtraso > 0
                ),
              ),
              if (!_bloquearTipoStatus) ...[
                const SizedBox(height: 14),
                CheckboxListTile(
                  contentPadding: EdgeInsets.zero,
                  controlAffinity: ListTileControlAffinity.leading,
                  value: _registrarPagamento,
                  title: Text(
                    _label(receber ? 'alreadyReceived' : 'alreadyPaid'),
                  ),
                  subtitle: Text(
                    _label('settleAfterSave'),
                    style: TextStyle(fontSize: 12, color: tokens.secondaryText),
                  ),
                  onChanged: (value) =>
                      setState(() => _registrarPagamento = value ?? false),
                ),
                if (_registrarPagamento) ...[
                  const SizedBox(height: 16),
                  _buildDateField(
                    label: _label('actualDate'),
                    controller: _dataPagamentoController,
                    initialDate: _dataPagamentoRealizado,
                    lastDate: context.read<LocaleSettingsProvider>().calendarNow,
                    onChanged: (date) => _dataPagamentoRealizado = date,
                  ),
                ],
              ],
            ]),
          ],
          separator(),
          if (widget.modoEdicao) ...[
            AgendaImpostoRendaWebFields(
              draft: _ir,
              enabled: !_isLoading,
              onChanged: () => setState(() {}),
            ),
            const SizedBox(height: 16),
          ],
          _section('classification', [
            _fields([
              _buildTextField(
                limite: 255,
                controller: _contatoController,
                label: _label(receber ? 'customer' : 'supplier'),
                enabled:
                    !_somenteCadastro ||
                    _idContatoController.text.trim().isEmpty,
              ),
              TextFormField(
                key: const ValueKey('agenda-category-field'),
                controller: _categoriaController,
                readOnly: true,
                enabled: !_isLoading,
                decoration: InputDecoration(
                  labelText: _label('category'),
                  hintText: context.t('agenda.category.choose'),
                  prefixIcon: const Icon(Icons.category_outlined),
                  suffixIcon: const Icon(Icons.expand_more_rounded),
                ),
                onTap: () async {
                  final nome = await selecionarContaWeb(
                    context,
                    _service.espacoFinanceiro,
                    grupo: 'CATEGORIAS',
                    permitirLimpar: true,
                  );
                  if (nome != null && mounted) {
                    setState(() {
                      _categoriaController.text = nome;
                      _alterado = true;
                    });
                  }
                },
              ),
              if (widget.modoEdicao)
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(context.t('space.formSpace')),
                    const SizedBox(height: 8),
                    SegmentedButton<String>(
                      key: const ValueKey('lancamento-espaco'),
                      segments: [
                        for (final espaco in ['EMPRESA', 'PESSOAL'])
                          ButtonSegment(
                            value: espaco,
                            label: Text(context.t('space.' + espaco)),
                          ),
                      ],
                      selected: {_service.espacoFinanceiro},
                      onSelectionChanged: _isLoading || widget.modoEdicao
                          ? null
                          : (values) => _selecionarEspaco(values.single),
                    ),
                    if (widget.modoEdicao) Text(context.t('space.editLocked')),
                  ],
                ),
              if (!_somenteCadastro)
                ContaFinanceiraWebField(
                  espaco: _service.espacoFinanceiro,
                  value: _contaFinanceiraId,
                  onChanged: (id) => setState(() => _contaFinanceiraId = id),
                ),
              AgendaCentroCustoWebField(
                key: ValueKey(_service.espacoFinanceiro),
                service: _service,
                initialId: _centroCustoId,
                initialName: _centroCustoController.text,
                enabled: !_isLoading,
                onChanged: (centro) => setState(() {
                  _centroCustoId = centro?.id;
                  _centroCustoController.text = centro?.nome ?? '';
                }),
              ),
              if (!_somenteCadastro)
                _buildDropdownField(
                  label: _label('paymentMethod'),
                  value: _formaPagamentoSelecionada,
                  items: _formasPagamento,
                  enabled: !_carregandoTiposRecebimento,
                  onChanged: (value) =>
                      setState(() => _formaPagamentoSelecionada = value!),
                ),
            ]),
          ]),
          if (widget.modoEdicao) ...[
            const SizedBox(height: 20),
            _buildTextField(
              limite: 255,
              controller: _responsavelController,
              label: _label('responsible'),
              requiredField: false,
            ),
            const SizedBox(height: 20),
            if (!_somenteCadastro)
              AgendaRecorrenciaWebFields(
                compact: true,
                config: _recorrencia,
                vencimento: _dataVencimento,
                enabled: !_isLoading,
                onChanged: () => setState(() {}),
              ),
            if (_somenteCadastro && _recorrencia.ativa)
              _notice(context.t('agenda.edit.onlyOccurrence')),
            if (!_somenteCadastro &&
                _recorrencia.ativa &&
                _dataPrevisaoPagamento != null)
              _helper('forecastRecurrenceHint'),
          ],
          const SizedBox(height: 16),
          ExpansionTile(
            tilePadding: EdgeInsets.zero,
            title: Text(
              _label('additional'),
              style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600),
            ),
            childrenPadding: const EdgeInsets.only(top: 12, bottom: 20),
            maintainState: true,
            children: [
              if (!widget.modoEdicao) ...[
                AgendaImpostoRendaWebFields(
                  draft: _ir,
                  enabled: !_isLoading,
                  onChanged: () => setState(() => _alterado = true),
                ),
                const SizedBox(height: 16),
                _buildTextField(
                  limite: 255,
                  controller: _responsavelController,
                  label: _label('responsible'),
                ),
                const SizedBox(height: 16),
              ],
              _fields([
                if (widget.modoEdicao &&
                    !_somenteCadastro &&
                    _service.espacoFinanceiro == 'EMPRESA')
                  _buildDropdownField(
                    label: _label('company'),
                    value: _empresaSelecionada,
                    items: widget.empresas.isEmpty
                        ? ['Empresa']
                        : widget.empresas,
                    onChanged: (value) =>
                        setState(() => _empresaSelecionada = value!),
                  ),
                if (!_somenteCadastro)
                  _buildDateField(
                    label: _label('transactionDate'),
                    controller: _dataOperacaoController,
                    initialDate: _dataOperacao,
                    onChanged: (date) => _dataOperacao = date,
                  ),

                _buildTextField(
                  limite: 120,
                  controller: _documentoFiscalController,
                  label: _label('document'),
                ),
                _buildTextField(
                  limite: 120,
                  controller: _referenciaController,
                  label: _label('reference'),
                ),
                _buildTextField(
                  limite: 120,
                  controller: _idContatoController,
                  label: _label(receber ? 'customerId' : 'supplierId'),
                ),
              ]),
              _helper('transactionHint'),
            ],
          ),
          const SizedBox(height: 8),
          _buildTextField(
            limite: LimiteEntrada.observacao,
            controller: _observacoesController,
            label: _label('notes'),
            maxLines: 2,
          ),
        ],
      );
    return widget.modoEdicao ? _panel(content) : content;
  }

  void _irParaEtapa(int etapa) {
    if(_cartaoPendente)return;
    FocusScope.of(context).unfocus();
    setState(() {
      _etapa = etapa;
      _erroJornada = null;
      if (etapa == 2) _detalhesVisitados = true;
    });
    if (_journeyScroll.hasClients) _journeyScroll.jumpTo(0);
  }

  void _continuarJornada() {
    if (_isLoading || _ir.carregando) return;
    if (_etapa == 0 && !_tipoEscolhido) return;
    if (_etapa == 1 && !_espacoEscolhido) return;
    if (_etapa == 2) {
      if(_aguardandoPagamento)return;
      if(_compraCartao){
        if(!(_compraKey.currentState?.validate()??false)) {
          setState(() => _erroJornada = context.t('invoices.checkPurchase'));
          return;
        }
      }
      else if(!(_formKey.currentState?.validate()??false)) {
        setState(() { _openSections['main'] = true; _openSections['dates'] = true; });
        return;
      }
    }
    _irParaEtapa(_etapa + 1);
  }

  Future<void> _solicitarSaida() async {
    if (_isLoading || _ir.carregando || _confirmandoSaida) return;
    if (!_alterado) {
      Navigator.of(context).pop();
      return;
    }
    _confirmandoSaida = true;
    final descartar = await showSixWebDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: SixWebAlertTitle(child: Text(_journey('discardTitle'))),
        content: Text(_journey('discardHint')),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: Text(_journey('keepEditing')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: Text(_journey('discard')),
          ),
        ],
      ),
    );
    _confirmandoSaida = false;
    if (descartar == true && mounted) Navigator.of(context).pop();
  }

  // Equalize each desktop pair by its content, including longer translations.
  Widget _choiceGrid(List<Widget> choices) => LayoutBuilder(
    builder: (context, constraints) {
      if (constraints.maxWidth < 640) {
        return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          for (var i = 0; i < choices.length; i++) ...[
            if (i > 0) const SizedBox(height: 12),
            choices[i],
          ],
        ],);
      }
      return IntrinsicHeight(child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var i = 0; i < choices.length; i++) ...[
            if (i > 0) const SizedBox(width: 16),
            Expanded(child: choices[i]),
          ],
        ],
      ),);
    },
  );

  Widget _choice({
    required String id,
    required IconData icon,
    required String title,
    required String description,
    required bool selected,
    required VoidCallback onTap,
    Color? accent,
  }) {
    final tokens = WebThemeTokens.of(context);
    final highlight = accent ?? tokens.info;
    return Semantics(
      selected: selected,
      child: Material(
        color: selected
            ? Color.alphaBlend(highlight.withValues(alpha: .10), tokens.cardBackground,)
            : tokens.cardBackground,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: selected ? highlight : tokens.cardBorder,
              width: selected ? 2 : 1,),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          key: ValueKey('journey-$id'),
          onTap: _isLoading ? null : onTap,
          hoverColor: highlight.withValues(alpha: .06),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: highlight.withValues(alpha: .12),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(icon, size: 28, color: highlight),
              ),
              const SizedBox(width: 16),
              Expanded(child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title, style: TextStyle(fontSize: 19,
                      fontWeight: FontWeight.w800, color: tokens.primaryText,),),
                  const SizedBox(height: 8),
                  Text(description, style: TextStyle(
                      color: tokens.secondaryText, height: 1.5,),),
                ],
              ),),
              const SizedBox(width: 12),
              Icon(selected ? Icons.check_circle_rounded : Icons.radio_button_unchecked,
                  size: 22, color: selected ? highlight : tokens.secondaryText,),
            ],),
          ),
        ),
      ),
    );
  }

  Widget _journeyProgress() {
    final tokens = WebThemeTokens.of(context);
    final labels = ['type', 'context', 'details', _compraCartao ? 'cardReview' : 'recurrence',];
    return Semantics(
      liveRegion: true,
      label: _journey('step').replaceAll('{step}', '${_etapa + 1}'),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
        decoration: BoxDecoration(color: tokens.cardBackground,
            border: Border(bottom: BorderSide(color: tokens.divider)),),
        child: LayoutBuilder(builder: (context, constraints) {
          final narrow = constraints.maxWidth < 640;
          return Row(children: [
            for (var index = 0; index < labels.length; index++) ...[
              if (index > 0) Expanded(child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8),
                child: Divider(color: index <= _etapa ? tokens.info : tokens.divider,),
              ),),
              Flexible(flex: 3, child: Semantics(
                selected: index == _etapa,
                child: InkWell(
                  borderRadius: BorderRadius.circular(24),
                  onTap: index < _etapa && !_isLoading && !_ir.carregando && !_cartaoPendente
                      ? () => _irParaEtapa(index) : null,
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8,),
                    decoration: BoxDecoration(
                      color: index == _etapa ? tokens.info.withValues(alpha: .12) : Colors.transparent,
                      borderRadius: BorderRadius.circular(24),
                    ),
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                      Row(mainAxisSize: MainAxisSize.min, children: [
                        CircleAvatar(radius: 14,
                          backgroundColor: index <= _etapa ? tokens.info : tokens.surfaceMuted,
                          foregroundColor: index <= _etapa ? tokens.workspaceBackground : tokens.secondaryText,
                          child: index < _etapa ? const Icon(Icons.check_rounded, size: 17,)
                              : Text('${index + 1}', style: const TextStyle(fontSize: 13,),),
                        ),
                        if (!narrow) ...[
                          const SizedBox(width: 8),
                          Flexible(child: Text(_journey(labels[index]),
                              style: TextStyle(color: index == _etapa ? tokens.primaryText : tokens.secondaryText,
                                  fontWeight: index == _etapa ? FontWeight.w700 : FontWeight.w400,),),),
                        ],
                      ],),
                      if (narrow) ...[
                        const SizedBox(height: 4),
                        Text(_journey(labels[index]), textAlign: TextAlign.center,
                            style: TextStyle(fontSize: 11, color: tokens.secondaryText,),),
                      ],
                    ],),
                  ),
                ),
              ),),
            ],
          ],);
        },),
      ),
    );
  }

  Widget _journeyActions() {
    final tokens = WebThemeTokens.of(context);
    final blocked = _isLoading || _ir.carregando;
    final canContinue =
        !blocked &&
        (_etapa != 0 || _tipoEscolhido) &&
        (_etapa != 1 || _espacoEscolhido) &&
        (_etapa != 2 || (!_aguardandoPagamento && (!_compraCartao || _cartaoDisponivel)));
    final buttonShape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(12),
    );
    final cancel = TextButton(
      onPressed: blocked ? null : _solicitarSaida,
      style: TextButton.styleFrom(
        foregroundColor: tokens.secondaryText,
        minimumSize: const Size(96, 48),
        shape: buttonShape,
      ),
      child: Text(_label('cancel')),
    );
    final back = OutlinedButton.icon(
      onPressed: blocked || _cartaoPendente ? null : () => _irParaEtapa(_etapa - 1),
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(112, 48),
        shape: buttonShape,
      ),
      icon: const Icon(Icons.arrow_back_rounded, size: 18),
      label: Text(_journey('back')),
    );
    final next = FilledButton.icon(
      key: const ValueKey('journey-next'),
      onPressed: !canContinue
          ? null
          : _etapa < 3
          ? _continuarJornada
          : _salvar,
      style: FilledButton.styleFrom(
        minimumSize: const Size(160, 48),
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
        shape: buttonShape,
      ),
      iconAlignment: IconAlignment.end,
      icon: Icon(
        _etapa < 3 ? Icons.arrow_forward_rounded : Icons.check_rounded,
        size: 18,
      ),
      label: Text(
        _etapa < 3
            ? _journey('continue')
            : _label(
                _isLoading
                    ? 'saving'
                    : _registrarPagamento && !_compraCartao
                    ? (_tipoSelecionado == 'Receber'
                          ? 'saveReceive'
                          : 'saveContinue')
                    : 'save',
              ),
        textAlign: TextAlign.center,
      ),
    );
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
      decoration: BoxDecoration(
        color: tokens.cardBackground,
        border: Border(top: BorderSide(color: tokens.divider)),
      ),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 960),
          child: LayoutBuilder(
            builder: (context, constraints) {
              if (constraints.maxWidth < 560) {
                return Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [cancel, const Spacer(), if (_etapa > 0) back],
                    ),
                    const SizedBox(height: 12),
                    next,
                  ],
                );
              }
              return Row(
                children: [
                  cancel,
                  const Spacer(),
                  if (_etapa > 0) ...[back, const SizedBox(width: 12)],
                  ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 360),
                    child: next,
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  Widget _journeyRecurrence() {
    final regional = context.watch<LocaleSettingsProvider>();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _fields([
          _choice(
            id: 'once',
            icon: Icons.event_outlined,
            title: _journey('once'),
            description: _journey('onceHint'),
            selected: !_recorrencia.ativa,
            onTap: () => setState(() {
              _recorrencia.ativa = false;
              _alterado = true;
            }),
          ),
          _choice(
            id: 'repeat',
            icon: Icons.event_repeat_outlined,
            title: _journey('repeat'),
            description: _journey('repeatHint'),
            selected: _recorrencia.ativa,
            onTap: () => setState(() {
              _recorrencia.ativa = true;
              _alterado = true;
            }),
          ),
        ]),
        if (_recorrencia.ativa) ...[
          const SizedBox(height: 20),
          _panel(
            Form(
              key: _recorrenciaFormKey,
              child: AgendaRecorrenciaWebFields(
                config: _recorrencia,
                vencimento: _dataVencimento,
                enabled: !_isLoading,
                onChanged: () => setState(() => _alterado = true),
              ),
            ),
          ),
          const SizedBox(height: 12),
          _notice(
            '${_journey('firstDue')}: ${regional.formatDate(_dataVencimento)}. ${_journey('perOccurrenceHint')}',
          ),
          if (_dataPrevisaoPagamento != null) _helper('forecastRecurrenceHint'),
        ],
        if (_registrarPagamento) ...[
          const SizedBox(height: 12),
          _notice(_journey('settlementFirst')),
        ],
        const SizedBox(height: 24),
        _summary(),
      ],
    );
  }

  bool? _lastCompact;
  Widget _buildJourney() {
    final compact = _etapa < 2 || (_etapa == 2 && _aguardandoPagamento);
    if (_lastCompact != compact) {
      _lastCompact = compact;
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _JourneyLayoutNotification(compact).dispatch(context);
      });
    }
    final tokens = WebThemeTokens.of(context);
    final titles = [
      'typeTitle',
      'spaceTitle',
      _aguardandoPagamento ? 'paymentTitle' : 'detailsTitle',
      _compraCartao?'cardReviewTitle':'recurrenceTitle',
    ];
    final hints = ['typeHint', 'spaceHint', _aguardandoPagamento ? 'paymentHint' : 'detailsHint', _compraCartao?'cardReviewHint':'recurrenceHint',];
    return PopScope(
      canPop: !_isLoading && !_ir.carregando && !_alterado,
      onPopInvokedWithResult: (didPop, result) {
        if (!didPop) _solicitarSaida();
      },
      child: Column(
        children: [
          _journeyProgress(),
          if (_isLoading) const LinearProgressIndicator(minHeight: 2),
          Expanded(
            child: AbsorbPointer(
              absorbing: _isLoading || _cartaoPendente,
              child: SingleChildScrollView(
                controller: _journeyScroll,
                padding: const EdgeInsets.all(24),
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 960),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Text(
                          _journey(titles[_etapa]),
                          style: TextStyle(
                            fontSize: 26,
                            fontWeight: FontWeight.w800,
                            color: tokens.primaryText,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          !widget.modoEdicao && widget.lancamentoInicial != null
                              ? context.t('agenda.duplicate.hint') : _journey(hints[_etapa]),
                          style: TextStyle(
                            color: tokens.secondaryText,
                            height: 1.5,
                          ),
                        ),
                        if (_etapa > 0) ...[
                          const SizedBox(height: 16),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              Chip(
                                label: Text(
                                  _label(
                                    _tipoSelecionado == 'Receber'
                                        ? 'receivable'
                                        : 'payable',
                                  ),
                                ),
                              ),
                              if (_espacoEscolhido)
                                Chip(
                                  label: Text(
                                    _service.espacoFinanceiro == 'PESSOAL'
                                        ? context.t('space.PESSOAL')
                                        : '${context.t('space.EMPRESA')} · $_empresaExibicao',
                                  ),
                                ),
                            ],
                          ),
                        ],
                        const SizedBox(height: 28),
                        if (_etapa == 0)
                          _choiceGrid([
                            for (final receber in [false, true])
                              _choice(
                                id: receber ? 'receive' : 'pay',
                                accent: receber
                                    ? tokens.financialPositive
                                    : tokens.financialNegative,
                                icon: receber
                                    ? Icons.south_west_rounded
                                    : Icons.north_east_rounded,
                                title: _label(
                                  receber ? 'receivable' : 'payable',
                                ),
                                description: _journey(
                                  receber ? 'receiveHint' : 'payHint',
                                ),
                                selected:
                                    _tipoEscolhido &&
                                    _tipoSelecionado ==
                                        (receber ? 'Receber' : 'Pagar'),
                                onTap: () => setState(() {
                                  _aplicarTipoSelecionado(
                                    receber ? 'Receber' : 'Pagar',
                                  );
                                  _tipoEscolhido = true;
                                  _alterado = true;
                                }),
                              ),
                          ]),
                        if (_etapa == 1) ...[
                          _choiceGrid([
                            for (final pessoal in [true, false])
                              _choice(
                                id: pessoal ? 'personal' : 'company',
                                icon: pessoal
                                    ? Icons.person_outline_rounded
                                    : Icons.business_outlined,
                                title: context.t(
                                  pessoal ? 'space.PESSOAL' : 'space.EMPRESA',
                                ),
                                description: pessoal
                                    ? _journey('personalHint')
                                    : '${_journey('companyHint')}\n$_empresaExibicao',
                                selected:
                                    _espacoEscolhido &&
                                    _service.espacoFinanceiro ==
                                        (pessoal ? 'PESSOAL' : 'EMPRESA'),
                                onTap: () {
                                  _selecionarEspaco(
                                    pessoal ? 'PESSOAL' : 'EMPRESA',
                                  );
                                  setState(() {
                                    _espacoEscolhido = true;
                                    _alterado = true;
                                  });
                                },
                              ),
                          ]),
                          if (_detalhesVisitados) ...[
                            const SizedBox(height: 16),
                            _notice(_journey('spaceResetHint')),
                          ],
                        ],
                        if(_etapa==2&&_tipoSelecionado=='Pagar')_paymentDestination(),
                        if (_detalhesVisitados)
                          Offstage(offstage:_etapa!=2||_compraCartao||_aguardandoPagamento,
                            child:ExcludeFocus(excluding:_etapa!=2||_compraCartao||_aguardandoPagamento,
                              child:Form(key:_formKey,onChanged:()=>_alterado=true,child:_formContent(),),),),
                        if(_cartaoVisitado&&_cartaoClient!=null)
                          Offstage(offstage:_etapa!=2||!_compraCartao,
                            child:ExcludeFocus(excluding:_etapa!=2||!_compraCartao,
                              child:CompraCartaoWebEditor(key:_compraKey,client:_cartaoClient!,embedded:true,
                                descricaoController:_descricaoController,valorController:_valorController,categoriaController:_categoriaController,
                                onAvailabilityChanged:(v){if(mounted&&_cartaoDisponivel!=v)setState(()=>_cartaoDisponivel=v);},
                                onBusy:(v){if(mounted)setState(()=>_isLoading=v);},
                                onLocked:(v){if(mounted)setState(()=>_cartaoPendente=v);},
                                onError:(v){if(mounted)setState(()=>_erroJornada=v);},
                                onSaved:(f)=>Navigator.of(context,).pop(<String,dynamic>{'espacoFinanceiro':_service.espacoFinanceiro,'faturaCartaoId':f.id,}),
                              ),),),
                        if (_etapa == 3) _compraCartao?_panel(_compraKey.currentState?.review()??const SizedBox.shrink(),):_journeyRecurrence(),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          if (_erroJornada != null)
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 8, 24, 8),
              child: Semantics(
                liveRegion: true,
                child: _notice(_erroJornada!, warning: true),
              ),
            ),
          _journeyActions(),
        ],
      ),
    );
  }

  Widget _buildActionsBar() {
    if (!widget.modoEdicao) return _journeyActions();
    final tokens = WebThemeTokens.of(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
      decoration: BoxDecoration(
        color: tokens.cardBackground,
        border: Border(top: BorderSide(color: tokens.divider)),
      ),
      child: Wrap(
        alignment: WrapAlignment.end,
        spacing: 12,
        runSpacing: 8,
        children: [
          if (widget.modoEdicao && !_somenteCadastro)
            TextButton.icon(
              onPressed: (_isLoading || _ir.carregando)
                  ? null
                  : _confirmarExcluirLancamento,
              icon: Icon(
                _recorrencia.serieId != null
                    ? Icons.event_busy_outlined
                    : Icons.delete_outline,
                size: 18,
              ),
              label: Text(
                _recorrencia.serieId != null
                    ? 'Cancelar ocorrência'
                    : _label('delete'),
              ),
              style: TextButton.styleFrom(foregroundColor: tokens.danger),
            ),
          OutlinedButton(
            onPressed: (_isLoading || _ir.carregando)
                ? null
                : () => Navigator.of(context).pop(),
            child: Text(_label('cancel')),
          ),
          FilledButton(
            onPressed: (_isLoading || _ir.carregando) ? null : _salvar,
            child: Text(
              _label(
                _isLoading
                    ? 'saving'
                    : _registrarPagamento && !_compraCartao
                    ? (_tipoSelecionado == 'Receber'
                          ? 'saveReceive'
                          : 'saveContinue')
                    : widget.modoEdicao
                    ? 'update'
                    : 'save',
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (!widget.modoEdicao) return _buildJourney();
    return Form(
      key: _formKey,
      child: Column(
        children: [
          if (_isLoading) const LinearProgressIndicator(minHeight: 2),
          Expanded(
            child: AbsorbPointer(
              absorbing: _isLoading || _cartaoPendente,
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(24),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      _label('subtitle'),
                      style: TextStyle(
                        color: WebThemeTokens.of(context).secondaryText,
                      ),
                    ),
                    const SizedBox(height: 20),
                    LayoutBuilder(
                      builder: (context, constraints) {
                        if (constraints.maxWidth < 1050)
                          return Column(
                            children: [
                              _formContent(),
                              const SizedBox(height: 20),
                              _summary(),
                            ],
                          );
                        return Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(flex: 7, child: _formContent()),
                            const SizedBox(width: 20),
                            Expanded(flex: 3, child: _summary()),
                          ],
                        );
                      },
                    ),
                  ],
                ),
              ),
            ),
          ),
          _buildActionsBar(),
        ],
      ),
    );
  }
}

class _SixWebSelectField extends StatefulWidget {
  const _SixWebSelectField({
    required this.label,
    required this.value,
    required this.items,
    required this.icon,
    required this.onChanged,
    this.enabled = true,
    this.trailing,
  });

  final String label;
  final String value;
  final List<String> items;
  final IconData icon;
  final ValueChanged<String?> onChanged;
  final bool enabled;
  final Widget? trailing;

  @override
  State<_SixWebSelectField> createState() => _SixWebSelectFieldState();
}

class _SixWebSelectFieldState extends State<_SixWebSelectField> {
  bool _open = false;
  bool _hover = false;

  String get _safeValue {
    if (widget.items.contains(widget.value)) {
      return widget.value;
    }
    return widget.items.isEmpty ? '' : widget.items.first;
  }

  Future<void> _showMenu() async {
    if (!widget.enabled || widget.items.isEmpty) {
      return;
    }
    setState(() => _open = true);

    final RenderBox box = context.findRenderObject()! as RenderBox;
    final RenderBox overlay =
        Overlay.of(context).context.findRenderObject()! as RenderBox;
    final Offset position = box.localToGlobal(Offset.zero, ancestor: overlay);
    final WebThemeTokens tokens = WebThemeTokens.of(context);
    final String safeValue = _safeValue;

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
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      elevation: 12,
      color: tokens.menuBackground,
      constraints: BoxConstraints.tightFor(width: box.size.width),
      items: widget.items
          .map(
            (String item) => PopupMenuItem<String>(
              value: item,
              height: 44,
              padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2,),
              child: _SixWebSelectMenuItem(
                label: _agendaOptionLabel(context, item),
                selected: item == safeValue,
              ),
            ),
          )
          .toList(),
    );

    if (!mounted) return;
    setState(() => _open = false);
    if (selected != null && selected != widget.value) {
      widget.onChanged(selected);
    }
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final WebThemeTokens tokens = WebThemeTokens.of(context);
    final bool active = widget.enabled && (_open || _hover);
    final Color borderColor = active
        ? tokens.selectedBorder
        : tokens.secondaryText.withValues(alpha: 0.22);
    final Color backgroundColor = widget.enabled
        ? (active ? tokens.selectedBackground : tokens.inputBackground)
        : tokens.disabledBackground;

    return Semantics(
      button: true,
      enabled: widget.enabled,
      label: '${widget.label}: $_safeValue',
      child: Tooltip(
        message: widget.enabled ? 'Selecionar ${widget.label}' : widget.label,
        waitDuration: const Duration(milliseconds: 450),
        child: MouseRegion(
          cursor: widget.enabled
              ? SystemMouseCursors.click
              : SystemMouseCursors.basic,
          onEnter: (_) => setState(() => _hover = true),
          onExit: (_) => setState(() => _hover = false),
          child: Material(
            color: Colors.transparent,
            borderRadius: BorderRadius.circular(10),
            child: InkWell(
              borderRadius: BorderRadius.circular(10),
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
                  borderRadius: BorderRadius.circular(10),
                  border: Border.all(color: borderColor),
                  boxShadow: active
                      ? <BoxShadow>[
                          BoxShadow(
                            color: tokens.info.withValues(alpha: 0.10),
                            blurRadius: 18,
                            offset: const Offset(0, 8),
                          ),
                        ]
                      : null,
                ),
                child: Row(
                  children: <Widget>[
                    Icon(
                      widget.icon,
                      size: 20,
                      color: widget.enabled
                          ? tokens.secondaryText
                          : tokens.disabledForeground,
                    ),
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
                              color: tokens.secondaryText,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          const SizedBox(height: 2),
                          Text(
                            _agendaOptionLabel(context, _safeValue),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodyMedium?.copyWith(
                              color: widget.enabled
                                  ? tokens.primaryText
                                  : tokens.disabledForeground,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 8),
                    if (widget.trailing != null) ...<Widget>[
                      widget.trailing!,
                      const SizedBox(width: 8),
                    ],
                    AnimatedRotation(
                      turns: _open ? 0.5 : 0,
                      duration: const Duration(milliseconds: 180),
                      curve: Curves.easeOutCubic,
                      child: Icon(
                        Icons.keyboard_arrow_down_rounded,
                        color: active ? tokens.info : tokens.mutedText,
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
    );
  }
}

class _SixWebSelectMenuItem extends StatelessWidget {
  const _SixWebSelectMenuItem({required this.label, required this.selected});

  final String label;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final WebThemeTokens tokens = WebThemeTokens.of(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 9),
      decoration: BoxDecoration(
        color: selected ? tokens.selectedBackground : Colors.transparent,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: <Widget>[
          Icon(
            selected ? Icons.check_circle_rounded : Icons.arrow_right_rounded,
            color: selected ? tokens.info : tokens.mutedText,
            size: 18,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              label,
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

String _agendaOptionLabel(BuildContext context, String value) {
  const keys = <String, String>{
    'Venda': 'sale',
    'Ordem de serviço': 'service',
    'Despesa manual': 'expense',
    'Compra': 'purchase',
    'Parcela': 'installment',
    'Movimentação de caixa': 'cashMovement',
    'Boleto': 'bankSlip',
    'Transferência': 'transfer',
    'Cartão de crédito': 'credit',
    'Cartão de débito': 'debit',
    'Débito automático': 'directDebit',
    'Dinheiro': 'cash',
  };
  final key = keys[value];
  return key == null ? value : context.t('agenda.form.option.$key');
}
