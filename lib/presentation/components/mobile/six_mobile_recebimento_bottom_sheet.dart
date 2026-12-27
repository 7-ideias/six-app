import 'package:sixpos/core/utils/limite_entrada.dart';
import '../../coordinators/fluxo_recebimento.dart';
import 'package:sixpos/data/models/agenda_financeira_baixa_model.dart';
import 'package:sixpos/core/services/agenda_financeira_lancamento_service.dart';
import 'agenda_centro_custo_mobile_field.dart';
import 'conta_financeira_mobile_field.dart';
import 'package:sixpos/core/services/configuracao_financeira_service.dart';
import 'package:flutter/material.dart';
import 'destinos_recebimento_mobile.dart';
import 'package:provider/provider.dart';

import '../../../data/models/caixa_models.dart';
import '../../../data/models/recebimento_forma_input.dart';
import '../../../data/services/caixa/caixa_api_client.dart';
import '../../../design_system/themes/six_mobile_color_scheme.dart';
import '../../../l10n/six_i18n.dart';
import '../../../providers/locale_settings_provider.dart';
import '../mobile_motion.dart';

enum SixMobileRecebimentoTipo { total, parcial }

class SixMobileRecebimentoResultado {
  const SixMobileRecebimentoResultado({
    required this.tipo,
    required this.valor,
    required this.codigoTipoRecebimento,
    required this.descricaoTipoRecebimento,
    required this.formaPagamentoBackend,
    required this.recebimentos,
    this.observacao,
    this.desconto = 0,
    this.acrescimo = 0,
    this.dataLiquidacao,
    this.classificacao,
  });

  final SixMobileRecebimentoTipo tipo;
  final double valor;
  final String codigoTipoRecebimento;
  final String descricaoTipoRecebimento;
  final String formaPagamentoBackend;
  final List<RecebimentoFormaInput> recebimentos;
  final String? observacao;
  final double desconto, acrescimo;
  final DateTime? dataLiquidacao;
  final AgendaClassificacaoBaixa? classificacao;

  bool get total => tipo == SixMobileRecebimentoTipo.total;
  bool get parcial => tipo == SixMobileRecebimentoTipo.parcial;
}

class SixMobileTipoRecebimentoOpcao {
  const SixMobileTipoRecebimentoOpcao({
    required this.codigoTipo,
    required this.descricao,
    required this.formaPagamentoBackend,
    required this.icon,
  });

  final String codigoTipo;
  final String descricao;
  final String formaPagamentoBackend;
  final IconData icon;
}

class SixMobileRecebimentoBottomSheet extends StatefulWidget {
  const SixMobileRecebimentoBottomSheet({
    super.key,
    required this.titulo,
    required this.descricao,
    required this.valorAberto,
    this.valorOriginal,
    this.valorJaRecebido,
    this.contato,
    this.permitirParcial = true,
    this.pagamento = false,
    this.destinosFinanceiros = false,
    this.exigirConta = false,
    this.espacoFinanceiro = 'EMPRESA',
    this.contaFinanceiraInicial,
    this.contaService,
    this.tipoInicial,
    this.observacaoInicial,
    this.codigoTipoInicial,
    this.idUnicoDaOperacao,
    this.dataOperacao,
    this.caixaApiClient,
    this.dadosBaixa,
    this.agendaService,
    this.onConfirm,
    this.fecharAoFalhar = false,
  });

  final String titulo;
  final String descricao;
  final double valorAberto;
  final double? valorOriginal;
  final double? valorJaRecebido;
  final String? contato;
  final bool permitirParcial;
  final bool pagamento;
  final bool destinosFinanceiros;
  final bool exigirConta;
  final String espacoFinanceiro;
  final String? contaFinanceiraInicial;
  final ConfiguracaoFinanceiraService? contaService;
  final SixMobileRecebimentoTipo? tipoInicial;
  final String? observacaoInicial;
  final String? codigoTipoInicial;
  final String? idUnicoDaOperacao;
  final DateTime? dataOperacao;
  final CaixaApiClient? caixaApiClient;
  final AgendaBaixaDados? dadosBaixa;
  final AgendaFinanceiraLancamentoService? agendaService;
  final bool fecharAoFalhar;
  final Future<void> Function(SixMobileRecebimentoResultado)? onConfirm;

  static Future<SixMobileRecebimentoResultado?> show(
    BuildContext context, {
    required String titulo,
    required String descricao,
    required double valorAberto,
    double? valorOriginal,
    double? valorJaRecebido,
    String? contato,
    bool permitirParcial = true,
    bool pagamento = false,
    bool destinosFinanceiros = false,
    bool exigirConta = false,
    String espacoFinanceiro = 'EMPRESA',
    String? contaFinanceiraInicial,
    ConfiguracaoFinanceiraService? contaService,
    SixMobileRecebimentoTipo? tipoInicial,
    String? observacaoInicial,
    String? codigoTipoInicial,
    String? idUnicoDaOperacao,
    DateTime? dataOperacao,
    CaixaApiClient? caixaApiClient,
    AgendaBaixaDados? dadosBaixa,
    AgendaFinanceiraLancamentoService? agendaService,
    Future<void> Function(SixMobileRecebimentoResultado)? onConfirm,
    bool fecharAoFalhar = false,
  }) {
    return showModalBottomSheet<SixMobileRecebimentoResultado>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      isDismissible: onConfirm == null,
      enableDrag: onConfirm == null,
      backgroundColor: Colors.transparent,
      barrierColor: Colors.black.withValues(
        alpha: Theme.of(context).brightness == Brightness.dark ? 0.62 : 0.44,
      ),
      builder: (_) => SixMobileRecebimentoBottomSheet(
        titulo: titulo,
        descricao: descricao,
        valorAberto: valorAberto,
        valorOriginal: valorOriginal,
        valorJaRecebido: valorJaRecebido,
        contato: contato,
        permitirParcial: permitirParcial,
        pagamento: pagamento,
        destinosFinanceiros: destinosFinanceiros,
        exigirConta: exigirConta,
        espacoFinanceiro: espacoFinanceiro,
        contaFinanceiraInicial: contaFinanceiraInicial,
        contaService: contaService,
        tipoInicial: tipoInicial,
        observacaoInicial: observacaoInicial,
        codigoTipoInicial: codigoTipoInicial,
        idUnicoDaOperacao: idUnicoDaOperacao,
        dataOperacao: dataOperacao,
        caixaApiClient: caixaApiClient,
        dadosBaixa: dadosBaixa,
        agendaService: agendaService,
        onConfirm: onConfirm,
        fecharAoFalhar: fecharAoFalhar,
      ),
    );
  }

  @override
  State<SixMobileRecebimentoBottomSheet> createState() =>
      _SixMobileRecebimentoBottomSheetState();
}

class _SixMobileRecebimentoBottomSheetState
    extends State<SixMobileRecebimentoBottomSheet> {
  static const Duration _numberMotionDuration = Duration(milliseconds: 680);
  static const Duration _revealDuration = Duration(milliseconds: 320);
  static const Color _totalColor = Color(0xFF22C55E);
  static const Color _partialColor = Color(0xFFF59E0B);

  late final CaixaApiClient _caixaApiClient;
  final ScrollController _scrollController = ScrollController();
  final GlobalKey _confirmActionKey = GlobalKey();
  final TextEditingController _observacaoController = TextEditingController();
  final List<_RecebimentoFormaDraft> _formas = <_RecebimentoFormaDraft>[];

  final _desconto = TextEditingController();
  final _acrescimo = TextEditingController();
  late final _contato = TextEditingController(
    text: widget.dadosBaixa?.contato ?? '',
  );
  late final _notaLancamento = TextEditingController(
    text: widget.dadosBaixa?.observacoes ?? '',
  );
  late String _categoria = widget.dadosBaixa?.categoria ?? '';
  late String? _centroId = widget.dadosBaixa?.centroCustoId;
  late DateTime _dataLiquidacao =
      widget.dadosBaixa?.dataInicial ?? DateUtils.dateOnly(context.read<LocaleSettingsProvider>().calendarNow);
  bool _salvando = false;
  late double _saldoRevisado = widget.valorAberto;
  double get _totalAjustado =>
      (_saldoRevisado * 100 -
              _parseValor(_desconto.text) * 100 +
              _parseValor(_acrescimo.text) * 100)
          .round() /
      100;
  bool _carregandoTipos = true;
  String? _erroValor;
  String? _contaFinanceiraId;

  bool _formaExigeConta(_RecebimentoFormaDraft forma) =>
      widget.exigirConta &&
      (widget.pagamento ||
          forma.opcao.codigoTipo.trim().toLowerCase() != 'tipo1');

  bool get _exigeContaSelecionada => _formas.any(_formaExigeConta);
  SixMobileRecebimentoTipo? _tipo;
  List<SixMobileTipoRecebimentoOpcao> _opcoes = _opcoesFallback;

  SixMobileColorScheme get _colors => context.sixMobileColors;
  Color get _accent => _colors.accent;
  Color get _muted => _colors.mutedText;
  Color get _title => _colors.titleText;
  Color get _received => _colors.error;

  static const List<SixMobileTipoRecebimentoOpcao> _opcoesFallback =
      <SixMobileTipoRecebimentoOpcao>[
        SixMobileTipoRecebimentoOpcao(
          codigoTipo: 'tipo1',
          descricao: 'Dinheiro',
          formaPagamentoBackend: 'DINHEIRO',
          icon: Icons.payments_outlined,
        ),
        SixMobileTipoRecebimentoOpcao(
          codigoTipo: 'tipo2',
          descricao: 'Pix',
          formaPagamentoBackend: 'PIX',
          icon: Icons.qr_code_2_outlined,
        ),
        SixMobileTipoRecebimentoOpcao(
          codigoTipo: 'tipo3',
          descricao: 'Cartão de crédito',
          formaPagamentoBackend: 'CARTAO_CREDITO',
          icon: Icons.credit_card_outlined,
        ),
        SixMobileTipoRecebimentoOpcao(
          codigoTipo: 'tipo4',
          descricao: 'Cartão de débito',
          formaPagamentoBackend: 'CARTAO_DEBITO',
          icon: Icons.point_of_sale_outlined,
        ),
        SixMobileTipoRecebimentoOpcao(
          codigoTipo: 'tipo5',
          descricao: 'Boleto',
          formaPagamentoBackend: 'BOLETO',
          icon: Icons.receipt_long_outlined,
        ),
        SixMobileTipoRecebimentoOpcao(
          codigoTipo: 'tipo7',
          descricao: 'Débito automático',
          formaPagamentoBackend: 'DEBITO_AUTOMATICO',
          icon: Icons.event_repeat_outlined,
        ),
      ];

  @override
  void initState() {
    super.initState();
    _contaFinanceiraId = widget.contaFinanceiraInicial;
    _tipo = widget.permitirParcial
        ? widget.tipoInicial
        : SixMobileRecebimentoTipo.total;
    _caixaApiClient = widget.caixaApiClient ?? HttpCaixaApiClient();
    _observacaoController.text = widget.observacaoInicial ?? '';
    if (_tipo != null) {
      _formas.add(_novaFormaInicial(_tipo!));
      _registrarListenersDeFoco();
    }
    _carregarTipos();
  }

  @override
  void dispose() {
    for (final _RecebimentoFormaDraft forma in _formas) {
      forma.focusNode.dispose();
      forma.controller.dispose();
    }
    _scrollController.dispose();
    _observacaoController.dispose();
    _desconto.dispose();
    _acrescimo.dispose();
    _contato.dispose();
    _notaLancamento.dispose();
    super.dispose();
  }

  Future<void> _carregarTipos() async {
    try {
      final InformacoesBasicasCaixaResponse informacoes = await _caixaApiClient
          .getInformacoesBasicasDoCaixa();
      final List<SixMobileTipoRecebimentoOpcao> opcoes = _montarOpcoes(
        informacoes.tiposRecebimento,
      );
      if (!mounted) return;
      setState(() {
        if (opcoes.isNotEmpty) _opcoes = opcoes;
        _sincronizarOpcoesDasFormas();
        _carregandoTipos = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _sincronizarOpcoesDasFormas();
        _carregandoTipos = false;
      });
    }
  }

  List<SixMobileTipoRecebimentoOpcao> _montarOpcoes(
    List<TiposRecebimento> tipos,
  ) {
    final List<TiposRecebimento> ativos =
        tipos
            .where((TiposRecebimento tipo) => tipo.ativo)
            .where(
              (TiposRecebimento tipo) =>
                  tipo.naturezaRecebimento.trim().toUpperCase() != 'FUTURO',
            )
            .toList()
          ..sort(
            (TiposRecebimento a, TiposRecebimento b) =>
                a.ordemExibicao.compareTo(b.ordemExibicao),
          );

    final List<SixMobileTipoRecebimentoOpcao> opcoes =
        <SixMobileTipoRecebimentoOpcao>[];
    for (final TiposRecebimento tipo in ativos) {
      final String codigo = tipo.codigoTipo.trim().toLowerCase();
      final String? backend = _formaPagamentoBackendPorCodigo(codigo);
      if (backend == null) continue;
      final String descricao = tipo.descricaoExibicao.trim().isNotEmpty
          ? tipo.descricaoExibicao.trim()
          : _descricaoPadraoPorBackend(backend);
      if (descricao.isEmpty ||
          opcoes.any((opcao) => opcao.codigoTipo == codigo)) {
        continue;
      }
      opcoes.add(
        SixMobileTipoRecebimentoOpcao(
          codigoTipo: codigo,
          descricao: descricao,
          formaPagamentoBackend: backend,
          icon: _iconePorBackend(backend),
        ),
      );
    }
    return opcoes;
  }

  SixMobileTipoRecebimentoOpcao _resolverInicial(
    List<SixMobileTipoRecebimentoOpcao> opcoes,
  ) {
    final String inicial = widget.codigoTipoInicial?.trim().toLowerCase() ?? '';
    if (inicial.isNotEmpty) {
      for (final SixMobileTipoRecebimentoOpcao opcao in opcoes) {
        if (opcao.codigoTipo == inicial) return opcao;
      }
    }
    return opcoes.isEmpty ? _opcoesFallback.first : opcoes.first;
  }

  void _sincronizarOpcoesDasFormas() {
    for (final _RecebimentoFormaDraft forma in _formas) {
      forma.opcao = _opcaoPorCodigo(forma.opcao.codigoTipo);
    }
  }

  SixMobileTipoRecebimentoOpcao _opcaoPorCodigo(String codigoTipo) {
    final String codigo = codigoTipo.trim().toLowerCase();
    for (final SixMobileTipoRecebimentoOpcao opcao in _opcoes) {
      if (opcao.codigoTipo == codigo) return opcao;
    }
    return _resolverInicial(_opcoes);
  }

  void _alterarTipo(SixMobileRecebimentoTipo tipo) {
    if (_tipo == tipo) return;
    setState(() {
      _tipo = tipo;
      _erroValor = null;
      if (_formas.isEmpty) {
        _formas.add(_novaFormaInicial(tipo));
        _registrarListenersDeFoco();
      } else if (tipo == SixMobileRecebimentoTipo.total &&
          _formas.length == 1) {
        _formas.first.controller.text = _formatarValorDigitavel(_totalAjustado);
      } else if (tipo == SixMobileRecebimentoTipo.parcial &&
          _formas.length == 1 &&
          _parseValor(_formas.first.controller.text) >= _totalAjustado) {
        _formas.first.controller.clear();
      }
    });
  }

  _RecebimentoFormaDraft _novaFormaInicial(SixMobileRecebimentoTipo tipo) {
    return _RecebimentoFormaDraft(
      opcao: _resolverInicial(_opcoes),
      controller: TextEditingController(
        text: tipo == SixMobileRecebimentoTipo.total
            ? _formatarValorDigitavel(_totalAjustado)
            : '',
      ),
      focusNode: FocusNode(),
    );
  }

  void _registrarListenersDeFoco() {
    for (final _RecebimentoFormaDraft forma in _formas) {
      forma.focusNode.removeListener(forma.onFocusChanged);
      forma.onFocusChanged = () {
        if (forma.focusNode.hasFocus) _revelarBotaoReceber();
      };
      forma.focusNode.addListener(forma.onFocusChanged);
    }
  }

  Future<void> _revelarBotaoReceber() async {
    await Future<void>.delayed(const Duration(milliseconds: 180));
    if (!mounted) return;
    final BuildContext? confirmContext = _confirmActionKey.currentContext;
    if (confirmContext != null && confirmContext.mounted) {
      await Scrollable.ensureVisible(
        confirmContext,
        duration: const Duration(milliseconds: 260),
        curve: Curves.easeOutCubic,
        alignment: 0.92,
      );
    }
  }

  Future<void> _confirmar() async {
    if (_salvando) return;
    final region = context.read<LocaleSettingsProvider>();
    if (!region.validAdjustment(_desconto.text) ||
        !region.validAdjustment(_acrescimo.text) ||
        _parseValor(_desconto.text) > _saldoRevisado ||
        _totalAjustado <= 0) {
      setState(() => _erroValor = context.t('agenda.adjustments.invalid'));
      return;
    }
    if (_exigeContaSelecionada &&
        (_contaFinanceiraId?.trim().isEmpty ?? true)) {
      setState(
        () => _erroValor = context.t('agenda.settlement.accountRequired'),
      );
      return;
    }
    final SixMobileRecebimentoTipo? tipo = _tipo;
    if (tipo == null) return;

    final Set<String> codigos = <String>{};
    final List<RecebimentoFormaInput> recebimentos = <RecebimentoFormaInput>[];
    for (final _RecebimentoFormaDraft forma in _formas) {
      if (!codigos.add(forma.opcao.codigoTipo)) {
        setState(
          () => _erroValor = (widget.pagamento
              ? context.t('agenda.settlement.duplicateMethod')
              : context.t(
                  'recebimento.erroFormaDuplicada',
                  fallback:
                      'Cada forma de recebimento pode ser usada apenas uma vez.',
                )),
        );
        return;
      }
      final double valor = _parseValor(forma.controller.text);
      if (valor <= 0) {
        setState(
          () => _erroValor = context.t(
            'recebimento.erroValoresMaioresQueZero',
            fallback: 'Informe valores maiores que zero.',
          ),
        );
        return;
      }
      recebimentos.add(
        RecebimentoFormaInput(
          contaFinanceiraId: _formaExigeConta(forma)
              ? _contaFinanceiraId
              : null,
          codigo: forma.opcao.codigoTipo,
          descricao: forma.opcao.descricao,
          valor: valor,
        ),
      );
    }

    final double valor = recebimentos.fold<double>(
      0,
      (double total, RecebimentoFormaInput forma) => total + forma.valor,
    );
    if (tipo == SixMobileRecebimentoTipo.parcial && valor >= _totalAjustado) {
      setState(
        () => _erroValor = context.t(
          'recebimento.erroParcialMenorQueAberto',
          fallback: 'Para parcial, informe um valor menor que o aberto.',
        ),
      );
      return;
    }
    if (tipo == SixMobileRecebimentoTipo.total &&
        (valor - _totalAjustado).abs() > 0.009) {
      setState(
        () => _erroValor = context.t(
          'recebimento.erroTotalIgualSaldo',
          fallback: 'Para total, o valor precisa quitar o saldo aberto.',
        ),
      );
      return;
    }

    if (widget.destinosFinanceiros) {
      setState(() => _salvando = true);
      try {
        final destinos = await selecionarDestinosMobile(
          context,
          recebimentos,
          service: widget.contaService,
        );
        if (destinos == null || !mounted) return;
        recebimentos.clear();
        recebimentos.addAll(destinos);
      } finally {
        if (mounted) setState(() => _salvando = false);
      }
    }
    final _RecebimentoFormaDraft primeiraForma = _formas.first;
    final resultado = SixMobileRecebimentoResultado(
      desconto: _parseValor(_desconto.text),
      acrescimo: _parseValor(_acrescimo.text),
      dataLiquidacao: widget.dadosBaixa == null ? null : _dataLiquidacao,
      classificacao: _classificacaoAlterada(),
      tipo: tipo,
      valor: valor,
      codigoTipoRecebimento: primeiraForma.opcao.codigoTipo,
      descricaoTipoRecebimento: primeiraForma.opcao.descricao,
      formaPagamentoBackend: primeiraForma.opcao.formaPagamentoBackend,
      recebimentos: recebimentos,
      observacao: _observacaoController.text.trim().isEmpty
          ? null
          : _observacaoController.text.trim(),
    );
    if (widget.onConfirm != null) {
      setState(() {
        _salvando = true;
        _erroValor = null;
      });
      try {
        await widget.onConfirm!(resultado);
       } on RevisarRecebimento catch(e) {
        if(!mounted)return;
        if(e.fechar){Navigator.of(context).pop();return;}
        _saldoRevisado=e.saldo??_saldoRevisado;
        setState((){_salvando=false;_erroValor=context.t('receiptFlow.review');});
        return;
      } catch (_) {
        if (mounted && widget.fecharAoFalhar) {
          Navigator.of(context).pop();
          return;
        }
        if (mounted)
          setState(() {
            _salvando = false;
            _erroValor = context.t('agenda.settlementEdit.saveError');
          });
        return;
      }
    }
    if (mounted) Navigator.of(context).pop(resultado);
  }

  AgendaClassificacaoBaixa? _classificacaoAlterada() {
    final dados = widget.dadosBaixa;
    if (dados == null) return null;
    final patch = AgendaClassificacaoBaixa(
      categoria: _categoria != dados.categoria ? _categoria : null,
      alterarCentroCusto: _centroId != dados.centroCustoId,
      centroCustoId: _centroId,
      nomeContato:
          dados.contatoEditavel && _contato.text.trim() != dados.contato
          ? _contato.text.trim()
          : null,
      observacoesLancamento: _notaLancamento.text.trim() != dados.observacoes
          ? _notaLancamento.text.trim()
          : null,
    );
    return patch.toJson().isEmpty ? null : patch;
  }

  void _ajustarTotal() {
    setState(() {
      _erroValor = null;
      if (_tipo == SixMobileRecebimentoTipo.total &&
          _formas.length == 1 &&
          _totalAjustado > 0) {
        _formas.first.controller.text = _formatarValorDigitavel(_totalAjustado);
      }
    });
  }

  Widget _dadosAgenda() {
    final dados = widget.dadosBaixa!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        OutlinedButton.icon(
          icon: const Icon(Icons.calendar_today_outlined),
          label: Text(
            '${context.t('agenda.settlementEdit.date')}: ${MaterialLocalizations.of(context).formatShortDate(_dataLiquidacao)}',
          ),
          onPressed: () async {
            final data = await showDatePicker(
              context: context,
              initialDate: _dataLiquidacao,
              firstDate: DateTime(2000),
              lastDate: DateTime(2100),
            );
            if (data != null && mounted) setState(() => _dataLiquidacao = data);
          },
        ),
        const SizedBox(height: 12),
        Text(
          context.t('agenda.adjustments.title'),
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: TextField(
                inputFormatters: [const LimiteEntrada(LimiteEntrada.valor)],
                key: const ValueKey('agenda-discount'),
                controller: _desconto,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                onChanged: (_) => _ajustarTotal(),
                decoration: InputDecoration(
                  labelText: context.t('agenda.adjustments.discount'),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: TextField(
                inputFormatters: [const LimiteEntrada(LimiteEntrada.valor)],
                key: const ValueKey('agenda-surcharge'),
                controller: _acrescimo,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                onChanged: (_) => _ajustarTotal(),
                decoration: InputDecoration(
                  labelText: context.t('agenda.adjustments.surcharge'),
                ),
              ),
            ),
          ],
        ),
        const SizedBox(height: 12),
        Text(
          '${context.t('agenda.adjustments.adjusted')}: ${_formatarMoeda(_totalAjustado)}',
        ),
        ExpansionTile(
          title: Text(context.t('agenda.settlementEdit.classification')),
          initiallyExpanded: true,
          tilePadding: EdgeInsets.zero,
          children: [
            OutlinedButton.icon(
              icon: const Icon(Icons.category_outlined),
              label: Text(
                _categoria.isEmpty
                    ? context.t('agenda.settlementEdit.noCategory')
                    : _categoria,
              ),
              onPressed: () async {
                final categoria = await selecionarContaMobile(
                  context,
                  widget.espacoFinanceiro,
                  grupo: 'CATEGORIAS',
                  permitirLimpar: true,
                );
                if (categoria != null && mounted)
                  setState(() => _categoria = categoria);
              },
            ),
            AgendaCentroCustoMobileField(
              service: widget.agendaService,
              initialId: _centroId,
              initialName: dados.centroCustoNome,
              onChanged: (centro) => setState(() => _centroId = centro?.id),
            ),
            TextField(
              inputFormatters: [const LimiteEntrada(255)],
              controller: _contato,
              readOnly: !dados.contatoEditavel,
              decoration: InputDecoration(
                labelText: context.t(
                  widget.pagamento
                      ? 'agenda.settlementEdit.supplier'
                      : 'agenda.settlementEdit.customer',
                ),
                helperText: dados.contatoEditavel
                    ? null
                    : context.t('agenda.settlementEdit.originContact'),
              ),
            ),
            Text(
              context.t('agenda.settlementEdit.onlyOccurrence'),
              style: TextStyle(color: _muted, fontSize: 12),
            ),
          ],
        ),
        ExpansionTile(
          title: Text(context.t('agenda.settlementEdit.moreInfo')),
          tilePadding: EdgeInsets.zero,
          children: [
            Text(
              '${context.t('agenda.settlementEdit.original')}: ${_formatarMoeda(dados.valorOriginal)}',
            ),
            if (dados.vencimento != null)
              Text(
                '${context.t('agenda.settlementEdit.due')}: ${MaterialLocalizations.of(context).formatShortDate(dados.vencimento!)}',
              ),
            if (dados.competencia != null)
              Text(
                '${context.t('agenda.settlementEdit.competence')}: ${MaterialLocalizations.of(context).formatMonthYear(dados.competencia!)}',
              ),
            TextField(
              maxLength: LimiteEntrada.observacao,
              maxLengthEnforcement: LimiteEntrada.controlePorFormatador,
              inputFormatters: [const LimiteEntrada(LimiteEntrada.observacao)],
              controller: _notaLancamento,
              maxLines: 3,
              decoration: InputDecoration(
                labelText: context.t('agenda.settlementEdit.launchNote'),
              ),
            ),
          ],
        ),
        const SizedBox(height: 14),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final SixMobileColorScheme colors = _colors;
    final EdgeInsets viewInsets = MediaQuery.of(context).viewInsets;
    final Color? stateColor = _tipo == SixMobileRecebimentoTipo.total
        ? _totalColor
        : _tipo == SixMobileRecebimentoTipo.parcial
        ? _partialColor
        : null;

    return PopScope(
      canPop: !_salvando,
      child: AbsorbPointer(
        absorbing: _salvando,
        child: SafeArea(
          top: false,
          child: Padding(
            padding: EdgeInsets.only(bottom: viewInsets.bottom),
            child: AnimatedContainer(
              duration: _revealDuration,
              curve: Curves.easeOutCubic,
              constraints: BoxConstraints(
                maxHeight: MediaQuery.of(context).size.height * 0.90,
              ),
              padding: const EdgeInsets.fromLTRB(18, 12, 18, 18),
              decoration: BoxDecoration(
                color: colors.surface,
                borderRadius: const BorderRadius.vertical(
                  top: Radius.circular(28),
                ),
                gradient: stateColor == null
                    ? null
                    : LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.bottomCenter,
                        colors: <Color>[
                          Color.alphaBlend(
                            stateColor.withValues(alpha: 0.08),
                            colors.surface,
                          ),
                          colors.surface,
                          colors.surface,
                        ],
                        stops: const <double>[0, 0.24, 0.58],
                      ),
                border: Border(
                  top: BorderSide(
                    color: stateColor?.withValues(alpha: 0.35) ?? colors.border,
                  ),
                ),
              ),
              child: SingleChildScrollView(
                controller: _scrollController,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    Center(
                      child: Container(
                        width: 46,
                        height: 5,
                        margin: const EdgeInsets.only(bottom: 16),
                        decoration: BoxDecoration(
                          color: colors.border,
                          borderRadius: BorderRadius.circular(999),
                        ),
                      ),
                    ),
                    if (widget.onConfirm != null)
                      Align(
                        alignment: Alignment.centerRight,
                        child: IconButton(
                          tooltip: context.t(
                            "common.cancel",
                            fallback: "Cancelar",
                          ),
                          onPressed: _salvando
                              ? null
                              : () => Navigator.of(context).pop(),
                          icon: const Icon(Icons.close),
                        ),
                      ),
                    _header(theme),
                    const SizedBox(height: 16),
                    _resumoValor(),
                    const SizedBox(height: 16),
                    _decisionTitle(),
                    const SizedBox(height: 10),
                    _tipoSelector(),
                    AnimatedSize(
                      duration: _revealDuration,
                      curve: Curves.easeOutCubic,
                      alignment: Alignment.topCenter,
                      child: _tipo == null
                          ? const SizedBox.shrink()
                          : Column(
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: <Widget>[
                                const SizedBox(height: 16),
                                if (_exigeContaSelecionada) ...[
                                  ContaFinanceiraMobileField(
                                    key: const ValueKey('settlement-account'),
                                    espaco: widget.espacoFinanceiro,
                                    service: widget.contaService,
                                    value: _contaFinanceiraId,
                                    label: context.t(
                                      widget.pagamento
                                          ? 'agenda.settlement.sourceAccount'
                                          : 'agenda.settlement.destinationAccount',
                                    ),
                                    onChanged: (value) => setState(() {
                                      _contaFinanceiraId = value;
                                      _erroValor = null;
                                    }),
                                  ),
                                  const SizedBox(height: 14),
                                ],
                                if (widget.dadosBaixa != null) _dadosAgenda(),
                                _formasRecebimentoSection(),
                                const SizedBox(height: 14),
                                TextField(
                                  maxLength: LimiteEntrada.observacao,
                                  maxLengthEnforcement: LimiteEntrada.controlePorFormatador,
                                  inputFormatters: [const LimiteEntrada(LimiteEntrada.observacao)],
                                  controller: _observacaoController,
                                  minLines: 2,
                                  maxLines: 3,
                                  decoration: InputDecoration(
                                    labelText: context.t(
                                      widget.dadosBaixa != null
                                          ? 'agenda.settlementEdit.note'
                                          : 'recebimento.observacao',
                                      fallback: 'Observação',
                                    ),
                                    border: OutlineInputBorder(
                                      borderRadius: BorderRadius.circular(16),
                                    ),
                                  ),
                                ),
                                const SizedBox(height: 18),
                                KeyedSubtree(
                                  key: _confirmActionKey,
                                  child: FilledButton.icon(
                                    onPressed: _carregandoTipos || _salvando
                                        ? null
                                        : _confirmar,
                                    icon: _salvando
                                        ? const SizedBox(
                                            width: 20,
                                            height: 20,
                                            child: CircularProgressIndicator(
                                              strokeWidth: 2,
                                            ),
                                          )
                                        : const Icon(
                                            Icons.check_circle_outline,
                                          ),
                                    label: Text(
                                      _tipo == SixMobileRecebimentoTipo.total
                                          ? (widget.pagamento
                                                ? context.t(
                                                    'agenda.settlement.payTotal',
                                                  )
                                                : context.t(
                                                    'recebimento.receberTotal',
                                                    fallback: 'Receber total',
                                                  ))
                                          : (widget.pagamento
                                                ? context.t(
                                                    'agenda.settlement.payPartial',
                                                  )
                                                : context.t(
                                                    'recebimento.receberParcial',
                                                    fallback: 'Receber parcial',
                                                  )),
                                    ),
                                    style: FilledButton.styleFrom(
                                      minimumSize: const Size.fromHeight(50),
                                      backgroundColor: stateColor,
                                      foregroundColor: Colors.white,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(18,),
                                      ),
                                    ),
                                  ),
                                ),
                              ],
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

  Widget _header(ThemeData theme) {
    final _DescricaoMetadata metadata = _descricaoMetadata;
    final String? contato = widget.contato?.trim();

    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        _modalIcon(Icons.payments_outlined),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                widget.titulo,
                style: theme.textTheme.titleLarge?.copyWith(
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                metadata.descricaoLimpa,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: _muted,
                  fontWeight: FontWeight.w700,
                ),
              ),
              if (contato != null && contato.isNotEmpty) ...<Widget>[
                const SizedBox(height: 4),
                Text(
                  contato,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: _muted,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ],
              if (metadata.data != null ||
                  metadata.idOperacao != null) ...<Widget>[
                const SizedBox(height: 8),
                _metadataRow(metadata),
              ],
            ],
          ),
        ),
      ],
    );
  }

  Widget _metadataRow(_DescricaoMetadata metadata) {
    final DateTime? data = metadata.data;
    final String? id = metadata.idOperacao;
    final LocaleSettingsProvider formatter = context
        .read<LocaleSettingsProvider>();
    final String? dataFormatada = data == null
        ? null
        : '${formatter.formatDate(data)} • ${formatter.formatTime(data)}';

    return Row(
      children: <Widget>[
        if (dataFormatada != null) ...<Widget>[
          Icon(Icons.schedule_rounded, size: 15, color: _muted),
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              dataFormatada,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: _muted,
                fontSize: 12,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
        if (dataFormatada != null && id != null) const SizedBox(width: 12),
        if (id != null) ...<Widget>[
          Icon(Icons.tag_rounded, size: 15, color: _accent),
          const SizedBox(width: 4),
          Flexible(
            child: Text(
              _idOperacaoAmigavel(id),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: _accent,
                fontSize: 12,
                fontWeight: FontWeight.w900,
              ),
            ),
          ),
        ],
      ],
    );
  }

  _DescricaoMetadata get _descricaoMetadata {
    String descricao = widget.descricao.trim();
    DateTime? data = widget.dataOperacao;
    String? id = widget.idUnicoDaOperacao?.trim();

    final RegExp isoPattern = RegExp(
      r'\b\d{4}-\d{2}-\d{2}T\d{2}:\d{2}:\d{2}(?:\.\d+)?(?:Z|[+-]\d{2}:?\d{2})?\b',
    );
    final RegExpMatch? isoMatch = isoPattern.firstMatch(descricao);
    if (data == null && isoMatch != null) {
      data = DateTime.tryParse(isoMatch.group(0)!);
    }
    if (isoMatch != null) {
      descricao = descricao.replaceFirst(isoMatch.group(0)!, '').trim();
    }

    if (id == null || id.isEmpty) {
      final RegExp idNamedPattern = RegExp(
        r'(?:idUnicoDaOperacao|idOperacao|opera[cç][aã]o)\s*[:=#-]?\s*([A-Za-z0-9_-]{5,})',
        caseSensitive: false,
      );
      final RegExpMatch? idNamedMatch = idNamedPattern.firstMatch(descricao);
      if (idNamedMatch != null) {
        id = idNamedMatch.group(1)?.trim();
        descricao = descricao.replaceFirst(idNamedMatch.group(0)!, '').trim();
      }
    }

    descricao = descricao
        .replaceAll(RegExp(r'\s{2,}'), ' ')
        .replaceAll(RegExp(r'[•|\-]\s*$'), '')
        .trim();

    return _DescricaoMetadata(
      descricaoLimpa: descricao.isEmpty ? widget.descricao.trim() : descricao,
      data: data,
      idOperacao: id == null || id.isEmpty ? null : id,
    );
  }

  String _idOperacaoAmigavel(String id) {
    final String limpo = id.trim();
    if (limpo.length <= 12) return '#$limpo';
    return '#${limpo.substring(0, 8)}…';
  }

  Widget _decisionTitle() {
    return Text(
      (widget.pagamento
          ? context.t('agenda.settlement.choosePayment')
          : context.t(
              'recebimento.escolhaTipo',
              fallback: 'Como deseja receber esta venda?',
            )),
      style: TextStyle(
        color: _title,
        fontSize: 14,
        fontWeight: FontWeight.w900,
      ),
    );
  }

  Widget _modalIcon(IconData icon) {
    return Container(
      width: 46,
      height: 46,
      decoration: BoxDecoration(
        color: _accent.withValues(alpha: 0.10),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Icon(icon, color: _accent),
    );
  }

  Widget _resumoValor() {
    final double valorOriginal = _valorOriginalResumo;
    final double valorRecebidoNegativo = _valorJaRecebidoNegativoResumo;
    final double valorAberto = _valorSeguro(_saldoRevisado);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: _accent.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: _accent.withValues(alpha: 0.16)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Text(
            (widget.pagamento
                ? context.t('agenda.settlement.values')
                : context.t(
                    'recebimento.valoresTitulo',
                    fallback: 'Valores do recebimento',
                  )),
            style: TextStyle(color: _title, fontWeight: FontWeight.w900),
          ),
          const SizedBox(height: 10),
          _valorResumoItem(
            label: context.t(
              'recebimento.valorOriginal',
              fallback: 'Valor original',
            ),
            value: valorOriginal,
            color: _accent,
            icon: Icons.receipt_long_outlined,
            delay: Duration.zero,
            animationKey: 'original',
          ),
          const SizedBox(height: 6),
          Divider(height: 1, color: _accent.withValues(alpha: 0.10)),
          const SizedBox(height: 6),
          _valorResumoItem(
            label: (widget.pagamento
                ? context.t('agenda.settlement.alreadyPaid')
                : context.t(
                    'recebimento.valorJaRecebido',
                    fallback: 'Valor já recebido',
                  )),
            value: valorRecebidoNegativo,
            color: _received,
            icon: Icons.remove_circle_outline_rounded,
            delay: const Duration(milliseconds: 70),
            animationKey: 'recebido',
          ),
          const SizedBox(height: 6),
          Divider(height: 1, color: _accent.withValues(alpha: 0.10)),
          const SizedBox(height: 6),
          _valorResumoItem(
            label: context.t(
              'recebimento.valorEmAberto',
              fallback: 'Valor em aberto',
            ),
            value: valorAberto,
            color: _title,
            icon: Icons.account_balance_wallet_outlined,
            delay: const Duration(milliseconds: 140),
            animationKey: 'aberto',
          ),
        ],
      ),
    );
  }

  Widget _valorResumoItem({
    required String label,
    required double value,
    required Color color,
    required IconData icon,
    required Duration delay,
    required String animationKey,
  }) {
    return SixStaggeredEntry(
      delay: delay,
      duration: const Duration(milliseconds: 320),
      beginOffset: const Offset(0, 0.05),
      child: Row(
        children: <Widget>[
          Icon(icon, color: color, size: 18),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: _muted,
                fontSize: 12,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          const SizedBox(width: 10),
          Flexible(
            child: Align(
              alignment: Alignment.centerRight,
              child: _valorMonetarioAnimado(
                value: value,
                color: color,
                animationKey: animationKey,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _valorMonetarioAnimado({
    required double value,
    required Color color,
    required String animationKey,
  }) {
    final bool reduceMotion =
        MediaQuery.disableAnimationsOf(context) ||
        MediaQuery.accessibleNavigationOf(context);

    return TweenAnimationBuilder<double>(
      key: ValueKey<String>('$animationKey-${value.toStringAsFixed(2)}'),
      tween: Tween<double>(begin: 0, end: value),
      duration: reduceMotion ? Duration.zero : _numberMotionDuration,
      curve: Curves.easeOutCubic,
      builder: (BuildContext context, double animatedValue, Widget? child) {
        return FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerRight,
          child: Text(
            _formatarMoeda(animatedValue),
            maxLines: 1,
            style: TextStyle(
              color: color,
              fontWeight: FontWeight.w900,
              fontSize: 17,
            ),
          ),
        );
      },
    );
  }

  Widget _tipoSelector() {
    return Row(
      children: <Widget>[
        Expanded(
          child: _tipoPill(
            label: context.t('recebimento.total', fallback: 'Total'),
            icon: Icons.done_all_rounded,
            tipo: SixMobileRecebimentoTipo.total,
            selectedColor: _totalColor,
          ),
        ),
        if (widget.permitirParcial) ...<Widget>[
          const SizedBox(width: 10),
          Expanded(
            child: _tipoPill(
              label: context.t('recebimento.parcial', fallback: 'Parcial'),
              icon: Icons.call_split_rounded,
              tipo: SixMobileRecebimentoTipo.parcial,
              selectedColor: _partialColor,
            ),
          ),
        ],
      ],
    );
  }

  Widget _tipoPill({
    required String label,
    required IconData icon,
    required SixMobileRecebimentoTipo tipo,
    required Color selectedColor,
  }) {
    final bool selecionado = _tipo == tipo;
    final SixMobileColorScheme colors = _colors;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      constraints: const BoxConstraints(minHeight: 48),
      decoration: BoxDecoration(
        color: selecionado
            ? selectedColor.withValues(alpha: 0.16)
            : colors.surfaceElevated,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: selecionado ? selectedColor : colors.border,
          width: selecionado ? 1.4 : 1,
        ),
        boxShadow: selecionado
            ? <BoxShadow>[
                BoxShadow(
                  color: selectedColor.withValues(alpha: 0.10),
                  blurRadius: 18,
                  spreadRadius: 1,
                ),
              ]
            : null,
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(999),
        onTap: () => _alterarTipo(tipo),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            Icon(
              icon,
              size: 18,
              color: selecionado ? selectedColor : colors.accent,
            ),
            const SizedBox(width: 8),
            Flexible(
              child: Text(
                label,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: selecionado ? selectedColor : colors.titleText,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _formasRecebimentoSection() {
    final SixMobileColorScheme colors = _colors;

    if (_carregandoTipos) {
      return Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: colors.softSurface,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: colors.border),
        ),
        child: Row(
          children: <Widget>[
            const SizedBox(
              width: 18,
              height: 18,
              child: CircularProgressIndicator(strokeWidth: 2),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                (widget.pagamento
                    ? context.t('agenda.settlement.loadingMethods')
                    : context.t(
                        'recebimento.carregandoTipos',
                        fallback: 'Carregando tipos de recebimento...',
                      )),
                style: TextStyle(
                  color: colors.titleText,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        ),
      );
    }

    final double totalInformado = _formas.fold<double>(
      0,
      (double total, _RecebimentoFormaDraft forma) =>
          total + _parseValor(forma.controller.text),
    );
    final double restante = _totalAjustado - totalInformado;
    final bool podeAdicionar = _formas.length < _opcoes.length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          children: <Widget>[
            Expanded(
              child: Text(
                (widget.pagamento
                    ? context.t('agenda.settlement.methods')
                    : context.t(
                        'recebimento.formasRecebimento',
                        fallback: 'Formas de recebimento',
                      )),
                style: TextStyle(
                  color: colors.titleText,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ),
            Text(
              '${context.t(restante < -0.009 ? 'agenda.settlementEdit.excess' : 'recebimento.restante', fallback: 'Restante')} ${_formatarMoeda(restante.abs())}',
              style: TextStyle(
                color: colors.mutedText,
                fontSize: 12,
                fontWeight: FontWeight.w800,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        ..._formas.asMap().entries.map(
          (entry) => Padding(
            padding: EdgeInsets.only(
              bottom: entry.key == _formas.length - 1 ? 0 : 12,
            ),
            child: _formaRecebimentoCard(entry.key, entry.value),
          ),
        ),
        if (_erroValor != null) ...<Widget>[
          const SizedBox(height: 8),
          Text(
            _erroValor!,
            style: TextStyle(
              color: colors.error,
              fontSize: 12,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
        const SizedBox(height: 10),
        OutlinedButton.icon(
          onPressed: podeAdicionar ? _adicionarForma : null,
          icon: const Icon(Icons.add_rounded),
          label: Text(
            context.t(
              'recebimento.adicionarForma',
              fallback: 'Adicionar forma',
            ),
          ),
          style: OutlinedButton.styleFrom(
            minimumSize: const Size.fromHeight(42),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
          ),
        ),
      ],
    );
  }

  Widget _formaRecebimentoCard(int index, _RecebimentoFormaDraft forma) {
    final SixMobileColorScheme colors = _colors;
    final Set<String> usadosEmOutrasFormas = _formas
        .where((item) => !identical(item, forma))
        .map((item) => item.opcao.codigoTipo)
        .toSet();
    final List<SixMobileTipoRecebimentoOpcao> opcoesDisponiveis = _opcoes
        .where(
          (opcao) =>
              forma.opcao.codigoTipo == opcao.codigoTipo ||
              !usadosEmOutrasFormas.contains(opcao.codigoTipo),
        )
        .toList(growable: false);

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: colors.softSurface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: colors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: TextField(
                  inputFormatters: [const LimiteEntrada(LimiteEntrada.valor)],
                  controller: forma.controller,
                  focusNode: forma.focusNode,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  onTap: _revelarBotaoReceber,
                  onChanged: (_) => setState(() => _erroValor = null),
                  decoration: InputDecoration(
                    labelText:
                        '${context.t('recebimento.valorForma', fallback: 'Valor da forma')} ${index + 1}',
                    filled: true,
                    fillColor: colors.surface,
                    prefixText: context.read<LocaleSettingsProvider>().currencyPrefix,
                  suffixText: context.read<LocaleSettingsProvider>().currencySuffix,
                    prefixStyle: TextStyle(
                      color: colors.titleText,
                      fontWeight: FontWeight.w800,
                    ),
                    suffixIcon: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        IconButton(
                          tooltip: context.t(
                            'common.complete',
                            fallback: 'Completar',
                          ),
                          icon: const Icon(Icons.vertical_align_top_rounded),
                          onPressed: () => _completarValorDaForma(index),
                        ),
                        if (forma.controller.text.trim().isNotEmpty)
                          IconButton(
                            tooltip: context.t(
                              'common.clear',
                              fallback: 'Limpar',
                            ),
                            icon: const Icon(Icons.close_rounded),
                            onPressed: () {
                              setState(() {
                                forma.controller.clear();
                                _erroValor = null;
                              });
                            },
                          ),
                      ],
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                  ),
                ),
              ),
              if (_formas.length > 1) ...<Widget>[
                const SizedBox(width: 8),
                IconButton.outlined(
                  onPressed: () => _removerForma(index),
                  icon: const Icon(Icons.delete_outline_rounded),
                  tooltip: context.t(
                    'recebimento.removerForma',
                    fallback: 'Remover forma',
                  ),
                ),
              ],
            ],
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: opcoesDisponiveis
                .map(
                  (opcao) => _tipoRecebimentoPill(
                    opcao: opcao,
                    selecionado: forma.opcao.codigoTipo == opcao.codigoTipo,
                    onTap: () {
                      setState(() {
                        forma.opcao = opcao;
                        _erroValor = null;
                      });
                    },
                  ),
                )
                .toList(growable: false),
          ),
        ],
      ),
    );
  }

  Widget _tipoRecebimentoPill({
    required SixMobileTipoRecebimentoOpcao opcao,
    required bool selecionado,
    required VoidCallback onTap,
  }) {
    final SixMobileColorScheme colors = _colors;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      constraints: const BoxConstraints(minHeight: 38),
      decoration: BoxDecoration(
        color: selecionado ? colors.accent : colors.surfaceElevated,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: selecionado ? colors.accent : colors.border),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(999),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Icon(
                opcao.icon,
                size: 16,
                color: selecionado ? colors.onAccent : colors.accent,
              ),
              const SizedBox(width: 7),
              Flexible(
                child: Text(
                  opcao.descricao,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: selecionado ? colors.onAccent : colors.titleText,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _adicionarForma() {
    final Set<String> usados = _formas
        .map((forma) => forma.opcao.codigoTipo)
        .toSet();
    SixMobileTipoRecebimentoOpcao? novaOpcao;
    for (final SixMobileTipoRecebimentoOpcao opcao in _opcoes) {
      if (!usados.contains(opcao.codigoTipo)) {
        novaOpcao = opcao;
        break;
      }
    }
    if (novaOpcao == null) return;

    setState(() {
      final double totalAtual = _formas.fold<double>(
        0,
        (double total, _RecebimentoFormaDraft forma) =>
            total + _parseValor(forma.controller.text),
      );
      final double restante = _totalAjustado - totalAtual;
      _formas.add(
        _RecebimentoFormaDraft(
          opcao: novaOpcao!,
          controller: TextEditingController(
            text: _tipo == SixMobileRecebimentoTipo.total && restante > 0
                ? _formatarValorDigitavel(restante)
                : '',
          ),
          focusNode: FocusNode(),
        ),
      );
      _registrarListenersDeFoco();
      _erroValor = null;
    });
  }

  void _removerForma(int index) {
    setState(() {
      final _RecebimentoFormaDraft forma = _formas.removeAt(index);
      forma.focusNode.dispose();
      forma.controller.dispose();
      _erroValor = null;
    });
  }

  void _completarValorDaForma(int index) {
    if (index < 0 || index >= _formas.length) return;
    final double totalOutrasFormas = _formas.asMap().entries.fold<double>(0, (
      double total,
      MapEntry<int, _RecebimentoFormaDraft> entry,
    ) {
      if (entry.key == index) return total;
      return total + _parseValor(entry.value.controller.text);
    });
    final double restante = (_totalAjustado - totalOutrasFormas)
        .clamp(0, _totalAjustado > 0 ? _totalAjustado : 0)
        .toDouble();

    setState(() {
      _formas[index].controller.text = _formatarValorDigitavel(restante);
      _formas[index].controller.selection = TextSelection.collapsed(
        offset: _formas[index].controller.text.length,
      );
      _erroValor = null;
    });
    _revelarBotaoReceber();
  }

  double get _valorOriginalResumo {
    final double? informado = widget.valorOriginal;
    if (informado != null && informado.isFinite && informado > 0) {
      return informado;
    }
    return _valorSeguro(_saldoRevisado) + _valorJaRecebidoResumo;
  }

  double get _valorJaRecebidoResumo {
    final double? informado = widget.valorJaRecebido;
    if (informado != null && informado.isFinite) {
      return informado < 0 ? -informado : informado;
    }
    final double? original = widget.valorOriginal;
    if (original == null || !original.isFinite) return 0;
    final double recebido = original - _valorSeguro(_saldoRevisado);
    return recebido > 0 ? recebido : 0;
  }

  double get _valorJaRecebidoNegativoResumo {
    final double recebido = _valorJaRecebidoResumo;
    return recebido > 0 ? -recebido : 0;
  }

  double _valorSeguro(double valor) => valor.isFinite ? valor : 0;

  String _formatarMoeda(double valor) =>
      context.read<LocaleSettingsProvider>().formatCurrency(valor);

  String _formatarValorDigitavel(double valor) {
    final LocaleSettingsProvider formatter = context
        .read<LocaleSettingsProvider>();
    return formatter.formatCurrency(
      valor,
      showCurrencySymbol: false,
      showCurrencyCode: false,
    );
  }

  double _parseValor(String value) =>
      context.read<LocaleSettingsProvider>().tryParseAmount(value) ?? 0;

  String? _formaPagamentoBackendPorCodigo(String codigoTipo) {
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
      case 'tipo7':
        return 'DEBITO_AUTOMATICO';
      default:
        return null;
    }
  }

  String _descricaoPadraoPorBackend(String backend) {
    switch (backend) {
      case 'DINHEIRO':
        return 'Dinheiro';
      case 'PIX':
        return 'Pix';
      case 'CARTAO_CREDITO':
        return 'Cartão de crédito';
      case 'CARTAO_DEBITO':
        return 'Cartão de débito';
      case 'BOLETO':
        return 'Boleto';
      case 'DEBITO_AUTOMATICO':
        return 'Débito automático';
      default:
        return backend;
    }
  }

  IconData _iconePorBackend(String backend) {
    switch (backend) {
      case 'DINHEIRO':
        return Icons.payments_outlined;
      case 'PIX':
        return Icons.qr_code_2_outlined;
      case 'CARTAO_CREDITO':
        return Icons.credit_card_outlined;
      case 'CARTAO_DEBITO':
        return Icons.point_of_sale_outlined;
      case 'BOLETO':
        return Icons.receipt_long_outlined;
      case 'DEBITO_AUTOMATICO':
        return Icons.event_repeat_outlined;
      default:
        return Icons.payments_outlined;
    }
  }
}

class _DescricaoMetadata {
  const _DescricaoMetadata({
    required this.descricaoLimpa,
    this.data,
    this.idOperacao,
  });

  final String descricaoLimpa;
  final DateTime? data;
  final String? idOperacao;
}

class _RecebimentoFormaDraft {
  _RecebimentoFormaDraft({
    required this.opcao,
    required this.controller,
    required this.focusNode,
  });

  SixMobileTipoRecebimentoOpcao opcao;
  final TextEditingController controller;
  final FocusNode focusNode;
  VoidCallback onFocusChanged = _noop;

  static void _noop() {}
}
