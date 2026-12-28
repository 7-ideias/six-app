import 'package:sixpos/core/services/controle_recebimento.dart';
import 'package:sixpos/core/services/lote_vendas_service.dart';
import 'recebimento_caixa_mobile.dart';
import 'package:sixpos/data/models/plano_recebimento.dart';
import '../valor_recebimento.dart';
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
    this.publicar = false,
    this.troco = 0,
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
  final bool publicar;
  final double troco;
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
    this.comercial = false,
    this.operacao,
    this.lote,
    this.consultarSaldo,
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
  final bool comercial;
  final LoteVendas? lote;
  final Future<double> Function()? consultarSaldo;
  final ContextoRecebimento? operacao;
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
    bool comercial = false,
    LoteVendas? lote,
    Future<double> Function()? consultarSaldo,
    ContextoRecebimento? operacao,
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
    final tela = SixMobileRecebimentoBottomSheet(
      titulo: titulo,
      descricao: descricao,
      valorAberto: valorAberto,
      valorOriginal: valorOriginal,
      valorJaRecebido: valorJaRecebido,
      contato: contato,
      comercial: comercial,
      lote: lote,
      consultarSaldo: consultarSaldo,
      operacao: operacao,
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
    );
    if (comercial)
      return Navigator.of(context).push(
        MaterialPageRoute<SixMobileRecebimentoResultado>(
          fullscreenDialog: true,
          builder: (_) => tela,
        ),
      );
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
      builder: (_) => tela,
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
      widget.dadosBaixa?.dataInicial ??
      DateUtils.dateOnly(context.read<LocaleSettingsProvider>().calendarNow);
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

  bool _formaExigeConta(String codigo) =>
      widget.exigirConta &&
      (widget.pagamento || codigo.trim().toLowerCase() != 'tipo1');

  bool get _exigeContaSelecionada =>
      dividindoAgenda
          ? plano.formas.keys.any(_formaExigeConta)
          : _formas.any((f) => _formaExigeConta(f.opcao.codigoTipo));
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
    if (widget.consultarSaldo != null)
      ControleRecebimento.mudancas.addListener(atualizarSaldo);
    _contaFinanceiraId = widget.contaFinanceiraInicial;
    _tipo =
        widget.permitirParcial
            ? widget.tipoInicial
            : SixMobileRecebimentoTipo.total;
    _caixaApiClient = widget.caixaApiClient ?? HttpCaixaApiClient();
    _observacaoController.text =
        widget.comercial ? '' : widget.observacaoInicial ?? '';
    if (_tipo != null) {
      _formas.add(_novaFormaInicial(_tipo!));
      _registrarListenersDeFoco();
    }
    _carregarTipos();
  }

  @override
  void dispose() {
    ControleRecebimento.mudancas.removeListener(atualizarSaldo);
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
      final InformacoesBasicasCaixaResponse informacoes =
          await _caixaApiClient.getInformacoesBasicasDoCaixa();
      final List<SixMobileTipoRecebimentoOpcao> opcoes = _montarOpcoes(
        informacoes.tiposRecebimento,
      );
      if (!mounted) return;
      setState(() {
        if ((widget.comercial || agendaReceber) && opcoes.isEmpty) {
          _opcoes = [];
          _carregandoTipos = false;
          return;
        }
        if (opcoes.isNotEmpty) _opcoes = opcoes;
        _sincronizarOpcoesDasFormas();
        _carregandoTipos = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() {
        if (widget.comercial || agendaReceber) {
          _opcoes = [];
        } else {
          _sincronizarOpcoesDasFormas();
        }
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
      final String descricao =
          tipo.descricaoExibicao.trim().isNotEmpty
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
      entregueAvulso = null;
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
        text:
            tipo == SixMobileRecebimentoTipo.total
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
    if (dinheiroInsuficiente || (agendaReceber && _opcoes.isEmpty)) return;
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
    final entradas =
        widget.comercial || dividindoAgenda
            ? [
              for (final f in plano.formas.entries)
                (
                  _opcoes.firstWhere((o) => o.codigoTipo == f.key),
                  f.value / 100,
                ),
            ]
            : [
              for (final f in _formas)
                (f.opcao, _parseValor(f.controller.text)),
            ];
    for (final (opcao, valor) in entradas) {
      if (!codigos.add(opcao.codigoTipo)) {
        setState(
          () =>
              _erroValor =
                  (widget.pagamento
                      ? context.t('agenda.settlement.duplicateMethod')
                      : context.t(
                        'recebimento.erroFormaDuplicada',
                        fallback:
                            'Cada forma de recebimento pode ser usada apenas uma vez.',
                      )),
        );
        return;
      }

      if (valor <= 0) {
        setState(
          () =>
              _erroValor = context.t(
                'recebimento.erroValoresMaioresQueZero',
                fallback: 'Informe valores maiores que zero.',
              ),
        );
        return;
      }
      recebimentos.add(
        RecebimentoFormaInput(
          contaFinanceiraId:
              _formaExigeConta(opcao.codigoTipo) ? _contaFinanceiraId : null,
          codigo: opcao.codigoTipo,
          descricao: opcao.descricao,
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
        () =>
            _erroValor = context.t(
              'recebimento.erroParcialMenorQueAberto',
              fallback: 'Para parcial, informe um valor menor que o aberto.',
            ),
      );
      return;
    }
    if (tipo == SixMobileRecebimentoTipo.total &&
        (valor - _totalAjustado).abs() > 0.009) {
      setState(
        () =>
            _erroValor = context.t(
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
    final primeiraForma = entradas.first.$1;
    final resultado = SixMobileRecebimentoResultado(
      desconto: _parseValor(_desconto.text),
      acrescimo: _parseValor(_acrescimo.text),
      dataLiquidacao: widget.dadosBaixa == null ? null : _dataLiquidacao,
      classificacao: _classificacaoAlterada(),
      tipo: tipo,
      valor: valor,
      codigoTipoRecebimento: primeiraForma.codigoTipo,
      descricaoTipoRecebimento: primeiraForma.descricao,
      formaPagamentoBackend: primeiraForma.formaPagamentoBackend,
      recebimentos: recebimentos,
      publicar: widget.comercial && plano.publicar,
      troco:
          (widget.comercial || dividindoAgenda ? plano.troco : trocoAvulso) /
          100,
      observacao:
          _observacaoController.text.trim().isEmpty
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
      } on RevisarRecebimento catch (e) {
        if (!mounted) return;
        if (e.fechar || (lote?.agrupado == true && e.saldo != null)) {
          Navigator.of(context).pop();
          return;
        }
        if (e.saldo != null && (widget.comercial || dividindoAgenda)) {
          plano = PlanoRecebimento((e.saldo! * 100).round());
        }
        _saldoRevisado = e.saldo ?? _saldoRevisado;
        setState(() {
          _salvando = false;
          _erroValor = context.t('receiptFlow.review');
        });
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
      observacoesLancamento:
          _notaLancamento.text.trim() != dados.observacoes
              ? _notaLancamento.text.trim()
              : null,
    );
    return patch.toJson().isEmpty ? null : patch;
  }

  void _ajustarTotal() {
    setState(() {
      atualizarAlvoAgenda();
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
                helperText:
                    dados.contatoEditavel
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

  late PlanoRecebimento plano = PlanoRecebimento(
    (_saldoRevisado * 100).round(),
  );
  bool ocupado = false, expandirNota = false, mostrarDetalhes = false;
  String tr(String k) => context.t('receiptFlow.$k');
  String moeda(int c) => _formatarMoeda(c / 100);
  String nome(String codigo) =>
      _opcoes.firstWhere((o) => o.codigoTipo == codigo).descricao;
  Future<int?> editar(
    String titulo,
    int max, {
    int min = 1,
    int? saldo,
    int? inicial,
  }) {
    final campo = ValorRecebimento(
      titulo,
      max,
      minimo: min,
      saldo: saldo,
      inicial: inicial,
    );
    return showModalBottomSheet<int>(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      builder:
          (c) => SafeArea(
            child: Padding(
              padding: EdgeInsets.only(
                bottom: MediaQuery.viewInsetsOf(c).bottom,
              ),
              child: campo,
            ),
          ),
    );
  }

  Future<void> parcial() async {
    if (!widget.permitirParcial || ocupado) return;
    final v = await editar(tr('part'), plano.saldo, saldo: plano.saldo);
    if (mounted && v != null) setState(() => plano.valor(v));
  }

  Future<void> mudarModo(Set<bool> selecao) async {
    final dividir = selecao.single;
    if (ocupado || dividir == plano.dividido) return;
    if (!dividir && (plano.formas.isNotEmpty || plano.temErro)) {
      final descartar = await showDialog<bool>(
        context: context,
        builder:
            (c) => AlertDialog(
              title: Text(tr('resetSplit')),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(c, false),
                  child: Text(tr('keep')),
                ),
                FilledButton(
                  onPressed: () => Navigator.pop(c, true),
                  child: Text(tr('drop')),
                ),
              ],
            ),
      );
      if (!mounted || descartar != true) return;
    }
    if (agendaReceber && dividir) {
      if (saldoAgenda < 2) return;
      plano = PlanoRecebimento(saldoAgenda);
      if (widget.permitirParcial &&
          _tipo == SixMobileRecebimentoTipo.parcial &&
          _formas.length == 1) {
        final v = _parseValor(_formas.first.controller.text);
        if (v.isFinite &&
            v > 0 &&
            v < saldoAgenda / 100 &&
            (v * 100).round() > 0) {
          plano.valor((v * 100).round());
        }
      }
    }
    setState(() {
      _erroValor = null;
      entregueAvulso = null;
      plano.mudarModo(dividir);
    });
  }

  Future<void> sair() async {
    if (ocupado) return;
    if (lote?.agrupado == true ||
        plano.alterado ||
        _observacaoController.text.trim().isNotEmpty) {
      final descartar = await showDialog<bool>(
        context: context,
        builder:
            (c) => AlertDialog(
              title: Text(tr('discard')),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(c, false),
                  child: Text(tr('keep')),
                ),
                OutlinedButton(
                  onPressed: () => Navigator.pop(c, true),
                  child: Text(tr('drop')),
                ),
              ],
            ),
      );
      if (descartar != true) return;
    }
    if (mounted) Navigator.pop(context);
  }

  bool verificandoSaldo = false;
  bool saldoMudou = false;
  Future<void> atualizarSaldo() async {
    final consulta = widget.consultarSaldo;
    if (!mounted ||
        ocupado ||
        verificandoSaldo ||
        consulta == null ||
        lote?.agrupado == true)
      return;
    verificandoSaldo = true;
    try {
      final saldo = await consulta();
      if (!mounted || ocupado || lote?.agrupado == true || !saldo.isFinite)
        return;
      final atual = (saldo * 100).round();
      if (atual == plano.saldo) return;
      setState(() {
        saldoMudou = true;
        _erroValor = '${tr("balance")} · ${moeda(atual)}';
      });
    } catch (_) {
      // A consulta definitiva é obrigatória antes de enviar, inclusive sem WebSocket.
    } finally {
      verificandoSaldo = false;
    }
  }

  Future<List<Map<String, dynamic>>>? recibos;

  LoteVendas? get lote => widget.lote;
  void selecionarVendas(Set<String> ids) {
    final notas = plano.publicar;
    setState(() {
      lote!.selecionar(ids);
      _saldoRevisado = lote!.saldo / 100;
      plano = PlanoRecebimento(lote!.saldo)..publicar = notas;
    });
  }

  Future<void> selecionarOutras() async {
    final l = lote!;
    final ids = {...l.selecionadas};
    final reg = context.read<LocaleSettingsProvider>();
    String busca = '';
    bool vencidas = false;
    final ok = await showDialog<bool>(
      context: context,
      builder:
          (c) => StatefulBuilder(
            builder: (c, refresh) {
              final agora = reg.calendarNow;
              final hoje = DateTime(agora.year, agora.month, agora.day);
              final visiveis =
                  l.vendas
                      .where(
                        (v) =>
                            (!vencidas ||
                                v.dataVencimento?.isBefore(hoje) == true) &&
                            '${v.codigoOperacao} ${v.descricao}'
                                .toLowerCase()
                                .contains(busca),
                      )
                      .toList();
              final total = l.vendas
                  .where((v) => ids.contains(v.idRecebimento))
                  .fold<int>(0, (a, v) => a + l.aberto(v));
              return AlertDialog(
                insetPadding: const EdgeInsets.all(12),
                title: Text(tr('others')),
                content: SizedBox(
                  width: 660,
                  height: 500,
                  child: Column(
                    children: [
                      TextField(
                        maxLength: 60,
                        decoration: InputDecoration(
                          prefixIcon: const Icon(Icons.search),
                          hintText: tr('search'),
                          counterText: '',
                        ),
                        onChanged:
                            (s) =>
                                refresh(() => busca = s.trim().toLowerCase()),
                      ),
                      Wrap(
                        spacing: 6,
                        children: [
                          FilterChip(
                            label: Text(tr('late')),
                            selected: vencidas,
                            onSelected: (v) => refresh(() => vencidas = v),
                          ),
                          TextButton(
                            onPressed:
                                () => refresh(
                                  () => ids.addAll(
                                    visiveis.map((v) => v.idRecebimento),
                                  ),
                                ),
                            child: Text(tr('selectAll')),
                          ),
                          TextButton(
                            onPressed:
                                () => refresh(() {
                                  ids
                                    ..clear()
                                    ..add(l.inicial.idRecebimento);
                                }),
                            child: Text(tr('reset')),
                          ),
                        ],
                      ),
                      Expanded(
                        child: ListView.builder(
                          itemCount: visiveis.length,
                          itemBuilder: (c, i) {
                            final v = visiveis[i];
                            final d = v.dataVencimento;
                            final dias =
                                d == null
                                    ? 0
                                    : DateTime.utc(
                                          hoje.year,
                                          hoje.month,
                                          hoje.day,
                                        )
                                        .difference(
                                          DateTime.utc(d.year, d.month, d.day),
                                        )
                                        .inDays;
                            return CheckboxListTile(
                              contentPadding: EdgeInsets.zero,
                              value: ids.contains(v.idRecebimento),
                              onChanged:
                                  v.idRecebimento == l.inicial.idRecebimento
                                      ? null
                                      : (b) => refresh(() {
                                        if (b == true) {
                                          ids.add(v.idRecebimento);
                                        } else {
                                          ids.remove(v.idRecebimento);
                                        }
                                      }),
                              title: Text(
                                '${l.rotulo(v)} · ${moeda(l.aberto(v))}',
                              ),
                              subtitle: Text(
                                [
                                  if (d != null) reg.formatDate(d),
                                  if (dias > 0) '${tr("late")} +$dias',
                                  v.descricao,
                                  for (final item in v.itens)
                                    '${item.quantidade} × ${item.nome}',
                                ].join(' · '),
                              ),
                            );
                          },
                        ),
                      ),
                      Text(
                        '${ids.length} · ${moeda(total)}',
                        style: Theme.of(c).textTheme.titleMedium,
                      ),
                    ],
                  ),
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(c),
                    child: Text(tr('cancel')),
                  ),
                  FilledButton(
                    onPressed:
                        ids.length > 100 ? null : () => Navigator.pop(c, true),
                    child: Text(tr('next')),
                  ),
                ],
              );
            },
          ),
    );
    if (mounted && ok == true) selecionarVendas(ids);
  }

  List<Widget> distribuicao(LoteVendas l) {
    final partes = l.distribuir(plano.agora);
    return [
      for (final v in l.itens)
        ListTile(
          contentPadding: EdgeInsets.zero,
          title: Text('${l.rotulo(v)} · ${moeda(l.aberto(v))}'),
          subtitle: Text(
            '${tr("later")} · ${moeda(l.aberto(v) - partes[v.idRecebimento]!)}',
          ),
          leading:
              l.fixadas.containsKey(v.idRecebimento)
                  ? IconButton(
                    tooltip: tr('unlock'),
                    icon: const Icon(Icons.lock_outline),
                    onPressed:
                        () => setState(() => l.fixadas.remove(v.idRecebimento)),
                  )
                  : null,
          trailing: TextButton(
            onPressed: () async {
              final valor = await editar(
                v.codigoOperacao,
                l.aberto(v),
                min: 0,
                inicial: partes[v.idRecebimento],
              );
              if (mounted && valor != null)
                setState(() => l.fixadas[v.idRecebimento] = valor);
            },
            child: Text(moeda(partes[v.idRecebimento]!)),
          ),
        ),
      if (l.diferenca(plano.agora) != 0)
        linha(
          tr(l.diferenca(plano.agora) > 0 ? 'left' : 'over'),
          l.diferenca(plano.agora).abs(),
        ),
      if (l.fixadas.isNotEmpty)
        TextButton(
          onPressed: () => setState(l.fixadas.clear),
          child: Text(tr('auto')),
        ),
    ];
  }

  bool get agendaReceber => !widget.pagamento && widget.dadosBaixa != null;
  bool get dividindoAgenda => agendaReceber && plano.dividido;
  int get saldoAgenda => (_totalAjustado * 100).round();
  bool get divisaoAgendaValida =>
      plano.podeConfirmar(widget.permitirParcial) && plano.saldo == saldoAgenda;
  void atualizarAlvoAgenda() {
    if (!dividindoAgenda) return;
    final saldo = saldoAgenda;
    plano.atualizarSaldoAjustado(
      saldo,
      total: _tipo == SixMobileRecebimentoTipo.total,
    );
  }

  Future<void> receber() async {
    if (ocupado ||
        (dividindoAgenda && !divisaoAgendaValida) ||
        !plano.podeConfirmar(widget.permitirParcial) ||
        (lote?.diferenca(plano.agora) ?? 0) != 0)
      return;
    setState(() {
      ocupado = true;
      _erroValor = null;
    });
    try {
      if (saldoMudou || plano.revisar || lote?.agrupado == true) {
        final confirmou = await showDialog<bool>(
          context: context,
          barrierDismissible: false,
          builder:
              (c) => AlertDialog(
                title: Text(tr('reviewPayment')),
                scrollable: true,
                content: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (widget.contato != null) Text(widget.contato!),
                    if (lote?.agrupado == true)
                      for (final v in lote!.itens)
                        linha(
                          v.codigoOperacao,
                          lote!.distribuir(plano.agora)[v.idRecebimento]!,
                        ),
                    for (final f in plano.formas.entries)
                      linha(nome(f.key), f.value),
                    if (plano.temDinheiro) linha(tr('tendered'), plano.bruto),
                    if (plano.troco > 0) destaque(plano.troco),
                    const Divider(),
                    linha(tr('receive'), plano.agora),
                    if (plano.restante == 0 || plano.troco == 0)
                      linha(
                        tr('later'),
                        dividindoAgenda
                            ? saldoAgenda - plano.agora
                            : plano.restante,
                      ),
                    if (plano.restante > 0 && plano.troco > 0) situacao(),
                    if (plano.publicar) Text(_observacaoController.text),
                    if (plano.dividido) Text(tr('verifySplit')),
                  ],
                ),
                actions: [
                  TextButton(
                    onPressed: () => Navigator.pop(c, false),
                    child: Text(tr(plano.dividido ? 'editSplit' : 'cancel')),
                  ),
                  FilledButton(
                    onPressed: () => Navigator.pop(c, true),
                    child: Text(
                      plano.dividido
                          ? '${tr(plano.restante > 0 ? "confirmPart" : "confirmSum")} ${moeda(plano.agora)}'
                          : tr('confirm'),
                    ),
                  ),
                ],
              ),
        );
        if (!mounted || confirmou != true) return;
      }
      if (!plano.podeConfirmar(widget.permitirParcial)) return;
      if (widget.comercial || dividindoAgenda) {
        _tipo =
            plano.restante == 0
                ? SixMobileRecebimentoTipo.total
                : SixMobileRecebimentoTipo.parcial;
      }
      await _confirmar();
    } finally {
      if (mounted) setState(() => ocupado = false);
    }
  }

  Widget linha(String label, int centavos) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 5),
    child: Row(
      children: [
        Expanded(child: Text(label)),
        const SizedBox(width: 8),
        Expanded(
          child: Text(
            moeda(centavos),
            textAlign: TextAlign.end,
            style: const TextStyle(fontWeight: FontWeight.bold),
          ),
        ),
      ],
    ),
  );
  String get rotuloConferencia {
    if (!plano.podeConfirmar(widget.permitirParcial)) return tr('reviewSplit');
    return '${tr(plano.restante > 0 ? "checkPart" : "checkSum")} · ${moeda(plano.agora)}';
  }

  int? entregueAvulso;
  int get dinheiroAvulso {
    if (widget.comercial || widget.pagamento || dividindoAgenda) return 0;
    for (final forma in _formas) {
      if (forma.opcao.codigoTipo == 'tipo1') {
        final valor = _parseValor(forma.controller.text);
        if (valor.isFinite && valor > 0) return (valor * 100).round();
      }
    }
    return 0;
  }

  int get trocoAvulso =>
      dinheiroAvulso > 0
          ? (entregueAvulso ?? dinheiroAvulso) - dinheiroAvulso
          : 0;
  bool get dinheiroInsuficiente => trocoAvulso < 0;

  List<Widget> campoDinheiro({bool avulso = false}) {
    final digitado = avulso ? entregueAvulso : plano.entregue;
    final valor = digitado ?? (avulso ? dinheiroAvulso : plano.dinheiro);
    void alterar(int? v) => setState(() {
      if (avulso) {
        entregueAvulso = v ?? 0;
      } else {
        plano.informarDinheiro(v);
      }
    });
    return [
      const SizedBox(height: 12),
      Text(tr('tendered'), style: Theme.of(context).textTheme.titleSmall),
      const SizedBox(height: 8),
      CampoDivisao(
        key: ValueKey((plano, avulso)),
        codigo: 'cash',
        nome: tr('tendered'),
        valor: valor,
        alterar: alterar,
        primeiro: !avulso,
        ultimo: true,
      ),
      NotasRecebimento(
        somar: (nota) {
          FocusScope.of(context).unfocus();
          alterar((digitado ?? 0) + nota);
        },
      ),
    ];
  }

  Widget destaque(int troco) =>
      DestaqueRecebimento(texto: tr('changeDue'), valor: moeda(troco));
  Widget situacao() => DestaqueRecebimento(
    pendente: plano.restante > 0,
    texto:
        plano.restante == 0
            ? tr('settled')
            : '${tr("later")} · ${moeda(plano.restante)}',
  );
  Widget resumoDivisao() {
    final erro = plano.temErro || plano.excesso > 0 || plano.dinheiroSemUso;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (!erro && plano.troco > 0) ...[
          if (!dividindoAgenda || MediaQuery.viewInsetsOf(context).bottom == 0)
            destaque(plano.troco),
          if (MediaQuery.viewInsetsOf(context).bottom == 0) ...[
            linha(tr('netCash'), plano.dinheiro),
            for (final f in plano.formas.entries)
              if (f.key != 'tipo1') linha(nome(f.key), f.value),
          ],
        ],
        linha(tr('sumNow'), plano.agora),
        if (erro)
          DestaqueRecebimento(
            erro: true,
            texto:
                plano.temErro
                    ? tr('invalidAmount')
                    : plano.excesso > 0
                    ? '${tr("over")} · ${moeda(plano.excesso)}'
                    : tr('unusedCash'),
          )
        else if (plano.agora > 0)
          situacao(),
        if (!widget.permitirParcial && plano.agora > 0 && plano.restante > 0)
          Text(tr('fullRequired')),
      ],
    );
  }

  Widget resumoComercial() {
    final reg = context.watch<LocaleSettingsProvider>();
    final info = widget.operacao;
    final original =
        lote?.agrupado == true
            ? lote!.itens.fold<int>(
              0,
              (n, v) => n + (v.valorOriginal * 100).round(),
            )
            : ((info?.original ?? widget.valorOriginal ?? widget.valorAberto) *
                    100)
                .round();
    final historico = [...?info?.historico]..sort(
      (a, b) => (b.data?.millisecondsSinceEpoch ?? 0).compareTo(
        a.data?.millisecondsSinceEpoch ?? 0,
      ),
    );
    if (plano.dividido && (historico.isEmpty || lote?.agrupado == true))
      return const SizedBox.shrink();
    final cores = Theme.of(context).colorScheme;
    return Container(
      decoration: BoxDecoration(
        color: cores.surfaceContainerLow,
        borderRadius: BorderRadius.circular(18),
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (!plano.dividido) ...[
            Text(tr('summary'), style: Theme.of(context).textTheme.titleMedium),
            linha(tr('original'), original),
            linha(tr('before'), (original - plano.saldo).clamp(0, original)),
            linha(tr('outstanding'), plano.saldo),
            const Divider(),
            if (!plano.temDinheiro) ...[
              linha(tr('recordTotal'), plano.agora),
              if (plano.valido) situacao(),
            ],
          ],
          if (historico.isNotEmpty && lote?.agrupado != true)
            ExpansionTile(
              tilePadding: EdgeInsets.zero,
              onExpansionChanged: (aberta) {
                if (aberta && lote != null)
                  setState(
                    () =>
                        recibos = LoteVendasService.historico(
                          lote!.inicial.idRecebimento,
                        ),
                  );
              },
              title: Text(tr('history')),
              children: [
                if (recibos != null)
                  FutureBuilder<List<Map<String, dynamic>>>(
                    future: recibos,
                    builder: (c, s) {
                      if (s.hasError) return Text(tr('receiptError'));
                      if (!s.hasData) return const LinearProgressIndicator();
                      return Column(
                        children: [
                          for (final m in s.data!)
                            ListTile(
                              contentPadding: EdgeInsets.zero,
                              title: Text(
                                '${tr("view")} · ${reg.formatCurrency(m["valor"] as num)}',
                              ),
                              subtitle: Text(
                                [
                                  if (DateTime.tryParse(m["criado"].toString())
                                      case final data?)
                                    reg.formatDateTime(data),
                                  m['operador'],
                                  m['sessao'],
                                  m['nota'],
                                  if ((m['troco'] as num) > 0)
                                    '${tr("returned")} · ${reg.formatCurrency(m["troco"] as num)}',
                                ].whereType<String>().join('\n'),
                              ),
                              trailing: const Icon(
                                Icons.picture_as_pdf_outlined,
                              ),
                              onTap:
                                  () => fluxoMobile(context).documento(
                                    () => LoteVendasService.comprovante(
                                      m['chave'].toString(),
                                      venda: lote!.inicial.idRecebimento,
                                    ),
                                  ),
                            ),
                        ],
                      );
                    },
                  ),
                for (final r in historico)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text('${r.forma} · ${reg.formatCurrency(r.valor)}'),
                    subtitle: Text(
                      [
                        if (r.data != null) reg.formatDateTime(r.data!),
                        if (r.operador != null) r.operador!,
                        if (r.nota != null) r.nota!,
                      ].join('\n'),
                    ),
                  ),
              ],
            ),
        ],
      ),
    );
  }

  Widget cabecalhoComercial() {
    final info = widget.operacao;
    final reg = context.watch<LocaleSettingsProvider>();
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            const Icon(Icons.account_balance_wallet_outlined),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                widget.titulo,
                style: Theme.of(context).textTheme.titleLarge,
              ),
            ),
            IconButton(
              onPressed: sair,
              tooltip: tr('cancel'),
              icon: const Icon(Icons.close),
            ),
          ],
        ),
        if (widget.contato?.isNotEmpty == true ||
            info?.numero.isNotEmpty == true ||
            info?.data != null)
          Text(
            [
              if (widget.contato?.isNotEmpty == true) widget.contato!,
              if (info != null && info.numero.isNotEmpty)
                info.numero.startsWith('#') ? info.numero : '#${info.numero}',
              if (info?.data != null) reg.formatDateTime(info!.data!),
            ].join(' · '),
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
          ),
      ],
    );
  }

  List<Widget> formasDoPlano() {
    return [
      if (_opcoes.length > 1 &&
          ((agendaReceber ? saldoAgenda : plano.agora) > 1 || plano.dividido))
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: SegmentedButton<bool>(
            showSelectedIcon: false,
            style: SegmentedButton.styleFrom(
              selectedBackgroundColor: Theme.of(context).colorScheme.primary,
              selectedForegroundColor: Theme.of(context).colorScheme.onPrimary,
              minimumSize: const Size(0, 44),
              padding: const EdgeInsets.symmetric(horizontal: 6),
            ),
            segments: [
              ButtonSegment(
                value: false,
                label: Text(tr('single'), textAlign: TextAlign.center),
              ),
              ButtonSegment(
                value: true,
                label: Text(tr('split'), textAlign: TextAlign.center),
              ),
            ],
            selected: {plano.dividido},
            onSelectionChanged: mudarModo,
          ),
        ),
      if (dividindoAgenda && plano.alvo < plano.saldo)
        TextButton(
          onPressed: () => setState(() => plano.valor(plano.saldo)),
          child: Text('${tr("now")} · ${moeda(plano.alvo)} · ${tr("all")}'),
        ),
      if (plano.dividido)
        for (final o in _opcoes)
          Padding(
            key: ValueKey((plano, o.codigoTipo)),
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: LayoutBuilder(
              builder: (context, box) {
                final codigo = o.codigoTipo;
                final label = Row(
                  children: [
                    Icon(
                      o.icon,
                      size: 20,
                      color: Theme.of(context).colorScheme.primary,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        codigo == 'tipo1' ? tr('tendered') : o.descricao,
                        style: Theme.of(context).textTheme.titleSmall,
                      ),
                    ),
                  ],
                );
                final campo = Semantics(
                  label: o.descricao,
                  child: CampoDivisao(
                    codigo: codigo,
                    nome: o.descricao,
                    valor:
                        codigo == 'tipo1'
                            ? plano.bruto
                            : plano.formas[codigo] ?? 0,
                    primeiro: o == _opcoes.first,
                    ultimo: o == _opcoes.last,
                    alterar: (v) => setState(() => plano.digitar(codigo, v)),
                  ),
                );
                final completar =
                    plano.podeCompletar(codigo)
                        ? ExcludeFocus(
                          child: TextButton(
                            key: ValueKey('restante-$codigo'),
                            style: TextButton.styleFrom(
                              visualDensity: VisualDensity.compact,
                            ),
                            onPressed: () {
                              FocusScope.of(context).unfocus();
                              setState(() => plano.completar(codigo));
                            },
                            child: Text(tr('useBalance')),
                          ),
                        )
                        : null;
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    if (box.maxWidth < 275) ...[
                      label,
                      const SizedBox(height: 6),
                      campo,
                    ] else
                      Row(
                        children: [
                          Expanded(child: label),
                          SizedBox(width: box.maxWidth * .53, child: campo),
                        ],
                      ),
                    if (completar != null) completar,
                  ],
                );
              },
            ),
          ),
      if (!plano.dividido && widget.comercial)
        LayoutBuilder(
          builder:
              (c, box) => Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final o in _opcoes)
                    SizedBox(
                      width:
                          box.maxWidth < 260
                              ? box.maxWidth
                              : (box.maxWidth - 8) / 2,
                      child: OutlinedButton(
                        style: OutlinedButton.styleFrom(
                          minimumSize: const Size(0, 48),
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(12),
                          ),
                          backgroundColor:
                              plano.formas.containsKey(o.codigoTipo)
                                  ? Theme.of(c).colorScheme.primaryContainer
                                  : null,
                          foregroundColor:
                              plano.formas.containsKey(o.codigoTipo)
                                  ? Theme.of(c).colorScheme.onPrimaryContainer
                                  : null,
                        ),
                        onPressed:
                            () => setState(() {
                              if (!plano.dividido && plano.formas.isNotEmpty) {
                                plano.remover(plano.formas.keys.single);
                              }
                              plano.escolher(o.codigoTipo);
                            }),
                        child: Row(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(switch (o.codigoTipo) {
                              'tipo1' => Icons.payments_outlined,
                              'tipo2' => Icons.pix,
                              'tipo3' => Icons.credit_card,
                              'tipo4' => Icons.payment,
                              _ => Icons.account_balance_outlined,
                            }, size: 20),
                            const SizedBox(width: 6),
                            Flexible(child: Text(o.descricao)),
                            if (plano.formas.containsKey(o.codigoTipo)) ...[
                              const SizedBox(width: 5),
                              const Icon(Icons.check_circle, size: 17),
                            ],
                          ],
                        ),
                      ),
                    ),
                ],
              ),
        ),
    ];
  }

  List<Widget> campos() {
    final info = widget.operacao;
    final reg = context.watch<LocaleSettingsProvider>();
    return [
      if (lote != null && lote!.vendas.length > 1)
        Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            TextButton.icon(
              onPressed: selecionarOutras,
              icon: const Icon(Icons.receipt_long),
              label: Text(
                '${tr("others")} · ${lote!.vendas.length - 1} · ${moeda(lote!.vendas.where((v) => v.idRecebimento != lote!.inicial.idRecebimento).fold<int>(0, (s, v) => s + lote!.aberto(v)))}',
              ),
            ),
            if (lote!.vendas.length <= 100)
              TextButton(
                onPressed:
                    () => selecionarVendas(
                      lote!.vendas.map((v) => v.idRecebimento).toSet(),
                    ),
                child: Text(tr('selectAll')),
              ),
          ],
        ),

      const SizedBox(height: 6),
      if (plano.dividido) ...[
        Text(tr(plano.alvo < plano.saldo ? 'now' : 'outstanding')),
        Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 12,
          children: [
            Text(
              moeda(plano.alvo),
              style: Theme.of(context).textTheme.headlineMedium,
            ),
            if (widget.permitirParcial)
              TextButton(
                onPressed:
                    plano.alvo == plano.saldo
                        ? parcial
                        : () => setState(() => plano.valor(plano.saldo)),
                child: Text(tr(plano.alvo == plano.saldo ? 'part' : 'all')),
              ),
          ],
        ),
      ] else ...[
        Text(tr('now'), style: Theme.of(context).textTheme.titleMedium),
        Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 8,
          children: [
            TextButton.icon(
              onPressed: widget.permitirParcial ? parcial : null,
              icon: Icon(
                widget.permitirParcial
                    ? Icons.edit_outlined
                    : Icons.lock_outline,
              ),
              label: Text(
                moeda(plano.agora),
                style: Theme.of(context).textTheme.headlineMedium,
              ),
            ),
            if (widget.permitirParcial)
              TextButton(
                onPressed:
                    plano.restante == 0
                        ? parcial
                        : () => setState(() => plano.valor(plano.saldo)),
                child: Text(tr(plano.restante == 0 ? 'part' : 'all')),
              ),
          ],
        ),
      ],
      const SizedBox(height: 6),
      if (lote?.agrupado == true) ...distribuicao(lote!),
      if (!plano.dividido)
        Text(tr('how'), style: Theme.of(context).textTheme.titleMedium),
      const SizedBox(height: 10),
      if (_carregandoTipos)
        const LinearProgressIndicator()
      else if (_opcoes.isEmpty)
        TextButton(onPressed: _carregarTipos, child: Text(tr('check')))
      else ...[
        ...formasDoPlano(),
        if (!plano.dividido && plano.temDinheiro) ...campoDinheiro(),
      ],
      ExpansionTile(
        tilePadding: EdgeInsets.zero,
        title: Text(tr('details')),
        children: [
          Text(widget.descricao),
          if (plano.dividido && info != null && lote?.agrupado != true) ...[
            linha(tr('original'), (info.original * 100).round()),
            linha(
              tr('before'),
              ((info.original * 100).round() - plano.saldo).clamp(
                0,
                (info.original * 100).round(),
              ),
            ),
          ],
          if (info != null) ...[
            if (info.responsavel.isNotEmpty) Text(info.responsavel),
            for (final i in info.itens)
              ListTile(
                title: Text(i.nome),
                subtitle: Text(
                  '${reg.formatDecimal(i.qtd)} × ${reg.formatCurrency(i.unitario)}',
                ),
              ),
          ],
        ],
      ),
      const Divider(),
      if (!expandirNota)
        TextButton.icon(
          onPressed: () => setState(() => expandirNota = true),
          icon: const Icon(Icons.add),
          label: Text(tr('note')),
        )
      else ...[
        TextField(
          controller: _observacaoController,
          maxLength: 500,
          maxLines: 3,
          onChanged: (_) => setState(() {}),
          decoration: InputDecoration(
            labelText: tr('note'),
            border: const OutlineInputBorder(),
          ),
        ),
        if (_observacaoController.text.trim().isNotEmpty)
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            value: plano.publicar,
            onChanged: (v) => setState(() => plano.publicar = v == true),
            title: Text(tr('publish')),
          ),
      ],
      if (_erroValor != null)
        Text(
          _erroValor!,
          style: TextStyle(color: Theme.of(context).colorScheme.error),
        ),
    ];
  }

  Widget acao() => FilledButton.icon(
    onPressed:
        ocupado ||
                !plano.podeConfirmar(widget.permitirParcial) ||
                (lote?.diferenca(plano.agora) ?? 0) != 0
            ? null
            : receber,
    style: FilledButton.styleFrom(minimumSize: const Size(0, 50)),
    icon: const Icon(Icons.payments_outlined),
    label: Text(
      ocupado
          ? tr('loadingPayment')
          : plano.dividido
          ? rotuloConferencia
          : '${tr("receive")} ${moeda(plano.agora)}',
    ),
  );
  Widget comercial() => PopScope(
    canPop: false,
    onPopInvokedWithResult: (popped, _) {
      if (!popped) sair();
    },
    child: Scaffold(
      body: SafeArea(
        child: AbsorbPointer(
          absorbing: ocupado,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 8, 10, 10),
                child: cabecalhoComercial(),
              ),
              const Divider(height: 1),
              Expanded(
                child: SingleChildScrollView(
                  keyboardDismissBehavior:
                      ScrollViewKeyboardDismissBehavior.onDrag,
                  padding: const EdgeInsets.fromLTRB(18, 4, 18, 18),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      ...campos(),
                      const SizedBox(height: 12),
                      resumoComercial(),
                    ],
                  ),
                ),
              ),
              const Divider(height: 1),
              Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (plano.dividido) ...[
                      ConstrainedBox(
                        constraints: BoxConstraints(
                          maxHeight:
                              (MediaQuery.sizeOf(context).height -
                                  MediaQuery.viewInsetsOf(context).bottom) *
                              .38,
                        ),
                        child: SingleChildScrollView(child: resumoDivisao()),
                      ),
                      const SizedBox(height: 8),
                    ],
                    if (!plano.dividido && plano.temDinheiro) ...[
                      if (plano.troco > 0) destaque(plano.troco),
                      if (plano.troco < 0)
                        DestaqueRecebimento(erro: true, texto: tr('shortCash'))
                      else if (plano.valido &&
                          MediaQuery.viewInsetsOf(context).bottom == 0) ...[
                        linha(tr('recordTotal'), plano.agora),
                        situacao(),
                      ],
                      const SizedBox(height: 8),
                    ],
                    acao(),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    if (widget.comercial) return comercial();
    final ThemeData theme = Theme.of(context);
    final SixMobileColorScheme colors = _colors;
    final EdgeInsets viewInsets = MediaQuery.of(context).viewInsets;
    final Color? stateColor =
        _tipo == SixMobileRecebimentoTipo.total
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
                gradient:
                    stateColor == null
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
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Flexible(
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
                                onPressed:
                                    _salvando
                                        ? null
                                        : () => Navigator.of(context).pop(),
                                icon: const Icon(Icons.close),
                              ),
                            ),
                          _header(theme),
                          const SizedBox(height: 16),
                          _resumoValor(),
                          const SizedBox(height: 16),
                          if (!dividindoAgenda) _decisionTitle(),
                          const SizedBox(height: 10),
                          if (!dividindoAgenda) _tipoSelector(),
                          AnimatedSize(
                            duration: _revealDuration,
                            curve: Curves.easeOutCubic,
                            alignment: Alignment.topCenter,
                            child:
                                _tipo == null
                                    ? const SizedBox.shrink()
                                    : Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.stretch,
                                      children: <Widget>[
                                        const SizedBox(height: 16),
                                        if (_exigeContaSelecionada) ...[
                                          ContaFinanceiraMobileField(
                                            key: const ValueKey(
                                              'settlement-account',
                                            ),
                                            espaco: widget.espacoFinanceiro,
                                            service: widget.contaService,
                                            value: _contaFinanceiraId,
                                            label: context.t(
                                              widget.pagamento
                                                  ? 'agenda.settlement.sourceAccount'
                                                  : 'agenda.settlement.destinationAccount',
                                            ),
                                            onChanged:
                                                (value) => setState(() {
                                                  _contaFinanceiraId = value;
                                                  _erroValor = null;
                                                }),
                                          ),
                                          const SizedBox(height: 14),
                                        ],
                                        if (widget.dadosBaixa != null)
                                          _dadosAgenda(),
                                        _formasRecebimentoSection(),
                                        const SizedBox(height: 14),
                                        TextField(
                                          maxLength: LimiteEntrada.observacao,
                                          maxLengthEnforcement:
                                              LimiteEntrada
                                                  .controlePorFormatador,
                                          inputFormatters: [
                                            const LimiteEntrada(
                                              LimiteEntrada.observacao,
                                            ),
                                          ],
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
                                              borderRadius:
                                                  BorderRadius.circular(16),
                                            ),
                                          ),
                                        ),
                                        const SizedBox(height: 18),
                                        KeyedSubtree(
                                          key: _confirmActionKey,
                                          child: FilledButton.icon(
                                            onPressed:
                                                dinheiroInsuficiente ||
                                                        _carregandoTipos ||
                                                        (agendaReceber &&
                                                            _opcoes.isEmpty) ||
                                                        _salvando ||
                                                        ocupado ||
                                                        (dividindoAgenda &&
                                                            !divisaoAgendaValida)
                                                    ? null
                                                    : dividindoAgenda
                                                    ? receber
                                                    : _confirmar,
                                            icon:
                                                _salvando
                                                    ? const SizedBox(
                                                      width: 20,
                                                      height: 20,
                                                      child:
                                                          CircularProgressIndicator(
                                                            strokeWidth: 2,
                                                          ),
                                                    )
                                                    : const Icon(
                                                      Icons
                                                          .check_circle_outline,
                                                    ),
                                            label: Text(
                                              dividindoAgenda
                                                  ? rotuloConferencia
                                                  : _tipo ==
                                                      SixMobileRecebimentoTipo
                                                          .total
                                                  ? (widget.pagamento
                                                      ? context.t(
                                                        'agenda.settlement.payTotal',
                                                      )
                                                      : context.t(
                                                        'recebimento.receberTotal',
                                                        fallback:
                                                            'Receber total',
                                                      ))
                                                  : (widget.pagamento
                                                      ? context.t(
                                                        'agenda.settlement.payPartial',
                                                      )
                                                      : context.t(
                                                        'recebimento.receberParcial',
                                                        fallback:
                                                            'Receber parcial',
                                                      )),
                                            ),
                                            style: FilledButton.styleFrom(
                                              minimumSize:
                                                  const Size.fromHeight(50),
                                              backgroundColor: stateColor,
                                              foregroundColor: Colors.white,
                                              shape: RoundedRectangleBorder(
                                                borderRadius:
                                                    BorderRadius.circular(18),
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
                  if (viewInsets.bottom > 0 &&
                      (dividindoAgenda
                          ? plano.valido && plano.troco > 0
                          : trocoAvulso > 0))
                    destaque(dividindoAgenda ? plano.troco : trocoAvulso),
                ],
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
    final LocaleSettingsProvider formatter =
        context.read<LocaleSettingsProvider>();
    final String? dataFormatada =
        data == null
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

    descricao =
        descricao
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
            label:
                (widget.pagamento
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
        color:
            selecionado
                ? selectedColor.withValues(alpha: 0.16)
                : colors.surfaceElevated,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: selecionado ? selectedColor : colors.border,
          width: selecionado ? 1.4 : 1,
        ),
        boxShadow:
            selecionado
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

    if (agendaReceber && _opcoes.isEmpty)
      return TextButton(onPressed: _carregarTipos, child: Text(tr('check')));
    if (dividindoAgenda) {
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          ...formasDoPlano(),
          resumoDivisao(),
          if (_erroValor != null)
            Text(
              _erroValor!,
              style: TextStyle(color: Theme.of(context).colorScheme.error),
            ),
        ],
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
        if (agendaReceber) ...formasDoPlano(),
        ..._formas.asMap().entries.map(
          (entry) => Padding(
            padding: EdgeInsets.only(
              bottom: entry.key == _formas.length - 1 ? 0 : 12,
            ),
            child: _formaRecebimentoCard(entry.key, entry.value),
          ),
        ),
        if (dinheiroAvulso > 0) ...[
          ...campoDinheiro(avulso: true),
          if (trocoAvulso > 0 && MediaQuery.viewInsetsOf(context).bottom == 0)
            destaque(trocoAvulso),
          if (dinheiroInsuficiente)
            DestaqueRecebimento(texto: tr('shortCash'), erro: true),
        ],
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
        if (!agendaReceber)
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
    final Set<String> usadosEmOutrasFormas =
        _formas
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
                    prefixText:
                        context.read<LocaleSettingsProvider>().currencyPrefix,
                    suffixText:
                        context.read<LocaleSettingsProvider>().currencySuffix,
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
                        entregueAvulso = null;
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
    final Set<String> usados =
        _formas.map((forma) => forma.opcao.codigoTipo).toSet();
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
            text:
                _tipo == SixMobileRecebimentoTipo.total && restante > 0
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
      entregueAvulso = null;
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
    final double restante =
        (_totalAjustado - totalOutrasFormas)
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
    final LocaleSettingsProvider formatter =
        context.read<LocaleSettingsProvider>();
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
