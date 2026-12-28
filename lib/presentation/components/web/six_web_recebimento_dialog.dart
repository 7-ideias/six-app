import 'package:sixpos/data/models/operacao_models.dart'
    show DetalhesPagamentoPdv;
import 'package:sixpos/core/services/controle_recebimento.dart';
import 'package:sixpos/core/services/lote_vendas_service.dart';
import 'six_web_recebimento_caixa_dialog.dart';
import 'package:sixpos/data/models/plano_recebimento.dart';
import '../valor_recebimento.dart';
import 'package:sixpos/core/utils/limite_entrada.dart';
import '../../coordinators/fluxo_recebimento.dart';
import 'package:sixpos/presentation/theme/six_web_action_styles.dart';
import 'package:sixpos/presentation/components/web/six_web_modal_header.dart';
import 'package:sixpos/presentation/components/web/six_web_modal_route.dart';
import 'agenda_centro_custo_web_field.dart';
import 'package:sixpos/data/models/agenda_financeira_baixa_model.dart';
import 'package:sixpos/core/services/agenda_financeira_lancamento_service.dart';
import 'conta_financeira_web_field.dart';
import 'package:sixpos/core/services/configuracao_financeira_service.dart';
import 'dart:ui' as ui;
import 'destinos_recebimento_web.dart';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:sixpos/data/models/caixa_models.dart';
import 'package:sixpos/data/models/recebimento_forma_input.dart';
import 'package:sixpos/data/services/caixa/caixa_api_client.dart';
import 'package:sixpos/l10n/six_i18n.dart';
import 'package:sixpos/presentation/theme/web_theme_tokens.dart';
import 'package:sixpos/providers/locale_settings_provider.dart';

enum SixWebRecebimentoTipo { total, parcial }

class SixWebRecebimentoResultado {
  const SixWebRecebimentoResultado({
    required this.tipo,
    required this.valor,
    required this.codigoTipoRecebimento,
    required this.descricaoTipoRecebimento,
    required this.formaPagamentoBackend,
    required this.recebimentos,
    this.observacao,
    this.publicar = false,
    this.troco = 0,
    this.dataLiquidacao,
    this.classificacao,
    this.desconto = 0,
    this.acrescimo = 0,
  });

  final SixWebRecebimentoTipo tipo;
  final double valor;
  final double desconto;
  final double acrescimo;
  final String codigoTipoRecebimento;
  final String descricaoTipoRecebimento;
  final String formaPagamentoBackend;
  final List<RecebimentoFormaInput> recebimentos;
  final String? observacao;
  final bool publicar;
  final double troco;
  final DateTime? dataLiquidacao;
  final AgendaClassificacaoBaixa? classificacao;

  bool get total => tipo == SixWebRecebimentoTipo.total;
  bool get parcial => tipo == SixWebRecebimentoTipo.parcial;
}

class SixWebTipoRecebimentoOpcao {
  const SixWebTipoRecebimentoOpcao({
    required this.codigoTipo,
    required this.descricao,
    required this.formaPagamentoBackend,
  });

  final String codigoTipo;
  final String descricao;
  final String formaPagamentoBackend;
}

class SixWebRecebimentoDialog extends StatefulWidget {
  const SixWebRecebimentoDialog({
    super.key,
    this.comercial = false,
    this.pagamentosPdv,
    this.detalhesPdv,
    this.operacao,
    this.lote,
    this.consultarSaldo,
    required this.titulo,
    required this.descricao,
    required this.valorAberto,
    this.caixaApiClient,
    this.contato,
    this.dadosBaixa,
    this.agendaService,
    this.onConfirm,
    this.fecharAoFalhar = false,
    this.permitirParcial = true,
    this.pagamento = false,
    this.permitirAjustes = false,
    this.destinosFinanceiros = false,
    this.exigirConta = false,
    this.espacoFinanceiro = 'EMPRESA',
    this.contaFinanceiraInicial,
    this.contaService,
    this.tipoInicial = SixWebRecebimentoTipo.total,
    this.observacaoInicial,
    this.codigoTipoInicial,
  });

  final String titulo;
  final String descricao;
  final double valorAberto;
  final CaixaApiClient? caixaApiClient;
  final String? contato;
  final AgendaBaixaDados? dadosBaixa;
  final AgendaFinanceiraLancamentoService? agendaService;
  final bool fecharAoFalhar;
  final Future<void> Function(SixWebRecebimentoResultado)? onConfirm;
  final bool comercial;
  final Map<String, int>? pagamentosPdv;
  final DetalhesPagamentoPdv? detalhesPdv;
  final LoteVendas? lote;
  final Future<double> Function()? consultarSaldo;
  final ContextoRecebimento? operacao;
  final bool permitirParcial;
  final bool pagamento;
  final bool permitirAjustes;
  final bool destinosFinanceiros;
  final bool exigirConta;
  final String espacoFinanceiro;
  final String? contaFinanceiraInicial;
  final ConfiguracaoFinanceiraService? contaService;
  final SixWebRecebimentoTipo tipoInicial;
  final String? observacaoInicial;
  final String? codigoTipoInicial;

  static Future<SixWebRecebimentoResultado?> show(
    BuildContext context, {
    required String titulo,
    required String descricao,
    required double valorAberto,
    String? contato,
    AgendaBaixaDados? dadosBaixa,
    AgendaFinanceiraLancamentoService? agendaService,
    Future<void> Function(SixWebRecebimentoResultado)? onConfirm,
    bool fecharAoFalhar = false,
    bool permitirParcial = true,
    bool comercial = false,
    Map<String, int>? pagamentosPdv,
    DetalhesPagamentoPdv? detalhesPdv,
    LoteVendas? lote,
    Future<double> Function()? consultarSaldo,
    ContextoRecebimento? operacao,
    bool pagamento = false,
    bool permitirAjustes = false,
    bool destinosFinanceiros = false,
    bool exigirConta = false,
    String espacoFinanceiro = 'EMPRESA',
    String? contaFinanceiraInicial,
    ConfiguracaoFinanceiraService? contaService,
    SixWebRecebimentoTipo tipoInicial = SixWebRecebimentoTipo.total,
    String? observacaoInicial,
    String? codigoTipoInicial,
    CaixaApiClient? caixaApiClient,
  }) {
    final bool reduceMotion =
        MediaQuery.maybeOf(context)?.disableAnimations ?? false;
    return showGeneralDialog<SixWebRecebimentoResultado>(
      context: context,
      barrierDismissible: false,
      barrierColor: Colors.transparent,
      barrierLabel: MaterialLocalizations.of(context).modalBarrierDismissLabel,
      transitionDuration: Duration(milliseconds: reduceMotion ? 1 : 300),
      pageBuilder: (
        BuildContext routeContext,
        Animation<double> animation,
        Animation<double> secondaryAnimation,
      ) {
        return _RecebimentoRouteSurface(
          animation: animation,
          reduceMotion: reduceMotion,
          child: SixWebRecebimentoDialog(
            titulo: titulo,
            descricao: descricao,
            valorAberto: valorAberto,
            caixaApiClient: caixaApiClient,
            contato: contato,
            dadosBaixa: dadosBaixa,
            agendaService: agendaService,
            onConfirm: onConfirm,
            fecharAoFalhar: fecharAoFalhar,
            comercial: comercial,
            pagamentosPdv: pagamentosPdv,
            detalhesPdv: detalhesPdv,
            lote: lote,
            consultarSaldo: consultarSaldo,
            operacao: operacao,
            permitirParcial: permitirParcial,
            pagamento: pagamento,
            permitirAjustes: permitirAjustes,
            destinosFinanceiros: destinosFinanceiros,
            exigirConta: exigirConta,
            espacoFinanceiro: espacoFinanceiro,
            contaFinanceiraInicial: contaFinanceiraInicial,
            contaService: contaService,
            tipoInicial: tipoInicial,
            observacaoInicial: observacaoInicial,
            codigoTipoInicial: codigoTipoInicial,
          ),
        );
      },
      transitionBuilder:
          (
            BuildContext context,
            Animation<double> animation,
            Animation<double> secondaryAnimation,
            Widget child,
          ) => child,
    );
  }

  @override
  State<SixWebRecebimentoDialog> createState() =>
      _SixWebRecebimentoDialogState();
}

class _SixWebRecebimentoDialogState extends State<SixWebRecebimentoDialog>
    with SingleTickerProviderStateMixin {
  Color get _totalColor => WebThemeTokens.of(context).success;
  Color get _partialColor => WebThemeTokens.of(context).warning;

  late final CaixaApiClient _caixaApiClient;
  final TextEditingController _observacaoController = TextEditingController();
  final _categoriaController = TextEditingController();
  final _contatoController = TextEditingController();
  final _observacaoLancamentoController = TextEditingController();
  late DateTime _dataLiquidacao;
  String? _centroCustoId;
  String _centroCustoNome = '';
  bool _centroAlterado = false;
  bool _sucesso = false;
  late double _saldoRevisado = widget.valorAberto;
  double get _totalInformado =>
      _formas.fold(0, (sum, f) => sum + _parseValor(f.controller.text));
  bool get _valoresValidos =>
      _valorAjustado > 0 &&
      _totalInformado > 0 &&
      _formas.every((f) => _parseValor(f.controller.text) > 0) &&
      _ajusteValido(_descontoController.text) &&
      _ajusteValido(_acrescimoController.text) &&
      (_tipo == SixWebRecebimentoTipo.total
          ? _centavos(_totalInformado) == _centavos(_valorAjustado)
          : _centavos(_totalInformado) < _centavos(_valorAjustado) &&
              _centavos(_totalInformado + _desconto - _acrescimo) > 0);

  final _descontoController = TextEditingController();
  final _acrescimoController = TextEditingController();
  double get _desconto =>
      widget.permitirAjustes ? _parseValor(_descontoController.text) : 0;
  double get _acrescimo =>
      widget.permitirAjustes ? _parseValor(_acrescimoController.text) : 0;
  int _centavos(double valor) => (valor * 100).round();
  double get _valorAjustado =>
      (_centavos(_saldoRevisado) +
          _centavos(_acrescimo) -
          _centavos(_desconto)) /
      100;

  final List<_RecebimentoFormaDraft> _formas = <_RecebimentoFormaDraft>[];
  late final AnimationController _iconController;

  bool _carregandoTipos = true;
  bool _processando = false;
  String? _erroValor;
  String? _contaFinanceiraId;

  bool _formaExigeConta(String codigo) =>
      widget.exigirConta &&
      (widget.pagamento || codigo.trim().toLowerCase() != 'tipo1');

  bool get _exigeContaSelecionada =>
      dividindoAgenda
          ? plano.formas.keys.any(_formaExigeConta)
          : _formas.any((f) => _formaExigeConta(f.opcao.codigoTipo));
  SixWebRecebimentoTipo _tipo = SixWebRecebimentoTipo.total;
  List<SixWebTipoRecebimentoOpcao> _opcoes = _opcoesFallback;

  bool get _reduceMotion =>
      MediaQuery.maybeOf(context)?.disableAnimations ?? false;

  Color get _stateColor =>
      _tipo == SixWebRecebimentoTipo.total ? _totalColor : _partialColor;

  static const List<SixWebTipoRecebimentoOpcao> _opcoesFallback =
      <SixWebTipoRecebimentoOpcao>[
        SixWebTipoRecebimentoOpcao(
          codigoTipo: 'tipo1',
          descricao: 'Dinheiro',
          formaPagamentoBackend: 'DINHEIRO',
        ),
        SixWebTipoRecebimentoOpcao(
          codigoTipo: 'tipo2',
          descricao: 'Pix',
          formaPagamentoBackend: 'PIX',
        ),
        SixWebTipoRecebimentoOpcao(
          codigoTipo: 'tipo3',
          descricao: 'Cartão de crédito',
          formaPagamentoBackend: 'CARTAO_CREDITO',
        ),
        SixWebTipoRecebimentoOpcao(
          codigoTipo: 'tipo4',
          descricao: 'Cartão de débito',
          formaPagamentoBackend: 'CARTAO_DEBITO',
        ),
        SixWebTipoRecebimentoOpcao(
          codigoTipo: 'tipo5',
          descricao: 'Boleto',
          formaPagamentoBackend: 'BOLETO',
        ),
        SixWebTipoRecebimentoOpcao(
          codigoTipo: 'tipo7',
          descricao: 'Débito automático',
          formaPagamentoBackend: 'DEBITO_AUTOMATICO',
        ),
      ];

  @override
  void initState() {
    super.initState();
    if (widget.consultarSaldo != null)
      ControleRecebimento.mudancas.addListener(atualizarSaldo);
    final dados = widget.dadosBaixa;
    _dataLiquidacao =
        dados?.dataInicial ??
        context.read<LocaleSettingsProvider>().calendarNow;
    if (_dataLiquidacao.isAfter(
      context.read<LocaleSettingsProvider>().calendarNow,
    ))
      _dataLiquidacao = context.read<LocaleSettingsProvider>().calendarNow;
    _categoriaController.text = dados?.categoria ?? '';
    _contatoController.text = dados?.contato ?? '';
    _observacaoLancamentoController.text = dados?.observacoes ?? '';
    _centroCustoId = dados?.centroCustoId;
    _centroCustoNome = dados?.centroCustoNome ?? '';

    _contaFinanceiraId = widget.contaFinanceiraInicial;
    _tipo =
        widget.permitirParcial
            ? widget.tipoInicial
            : SixWebRecebimentoTipo.total;
    _caixaApiClient = widget.caixaApiClient ?? HttpCaixaApiClient();
    _iconController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 760),
    );
    _formas.add(
      _RecebimentoFormaDraft(
        opcao: _resolverInicial(_opcoes),
        controller: TextEditingController(
          text:
              _tipo == SixWebRecebimentoTipo.total
                  ? _formatarValorDigitavel(_saldoRevisado)
                  : '',
        ),
      ),
    );
    _observacaoController.text =
        widget.comercial ? '' : widget.observacaoInicial ?? '';
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      if (_reduceMotion) {
        _iconController.value = 1;
      } else {
        _iconController.forward();
      }
    });
    _carregarTipos();
  }

  @override
  void dispose() {
    ControleRecebimento.mudancas.removeListener(atualizarSaldo);
    for (final _RecebimentoFormaDraft forma in _formas) {
      forma.controller.dispose();
    }
    _iconController.dispose();
    _observacaoController.dispose();
    _categoriaController.dispose();
    _contatoController.dispose();
    _observacaoLancamentoController.dispose();
    _descontoController.dispose();
    _acrescimoController.dispose();
    super.dispose();
  }

  Future<void> _carregarTipos() async {
    try {
      final InformacoesBasicasCaixaResponse informacoes =
          await _caixaApiClient.getInformacoesBasicasDoCaixa();
      final List<SixWebTipoRecebimentoOpcao> opcoes = _montarOpcoes(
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
        final anteriores = widget.pagamentosPdv;
        if (anteriores != null &&
            anteriores.isNotEmpty &&
            !plano.alterado &&
            anteriores.entries.every(
              (e) => e.value > 0 && _opcoes.any((o) => o.codigoTipo == e.key),
            )) {
          final total = anteriores.values.fold<int>(0, (a, b) => a + b);
          if (total <= plano.saldo) {
            plano.valor(total);
            plano.dividido = anteriores.length > 1;
            plano.formas.addAll(anteriores);
            final detalhe = widget.detalhesPdv;
            if (detalhe != null) {
              if (detalhe.troco > 0 && plano.dinheiro > 0)
                plano.entregue = plano.dinheiro + (detalhe.troco * 100).round();
              _observacaoController.text = detalhe.nota ?? '';
              expandirNota = _observacaoController.text.isNotEmpty;
              plano.publicar = detalhe.publicar;
            }
          }
        }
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

  List<SixWebTipoRecebimentoOpcao> _montarOpcoes(List<TiposRecebimento> tipos) {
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

    final List<SixWebTipoRecebimentoOpcao> opcoes =
        <SixWebTipoRecebimentoOpcao>[];
    for (final TiposRecebimento tipo in ativos) {
      final String codigo = tipo.codigoTipo.trim().toLowerCase();
      final String? backend = _formaPagamentoBackendPorCodigo(codigo);
      if (backend == null) continue;
      final String descricao =
          tipo.descricaoExibicao.trim().isNotEmpty
              ? tipo.descricaoExibicao.trim()
              : _descricaoPadraoPorBackend(backend);
      if (descricao.isEmpty) continue;
      if (opcoes.any(
        (SixWebTipoRecebimentoOpcao opcao) => opcao.codigoTipo == codigo,
      )) {
        continue;
      }
      opcoes.add(
        SixWebTipoRecebimentoOpcao(
          codigoTipo: codigo,
          descricao: descricao,
          formaPagamentoBackend: backend,
        ),
      );
    }
    return opcoes;
  }

  SixWebTipoRecebimentoOpcao _resolverInicial(
    List<SixWebTipoRecebimentoOpcao> opcoes,
  ) {
    final String inicial = widget.codigoTipoInicial?.trim().toLowerCase() ?? '';
    if (inicial.isNotEmpty) {
      for (final SixWebTipoRecebimentoOpcao opcao in opcoes) {
        if (opcao.codigoTipo == inicial) return opcao;
      }
    }
    return opcoes.isEmpty ? _opcoesFallback.first : opcoes.first;
  }

  void _sincronizarOpcoesDasFormas() {
    for (final _RecebimentoFormaDraft forma in _formas) {
      final String codigo = forma.opcao.codigoTipo;
      forma.opcao = _opcoes.firstWhere(
        (SixWebTipoRecebimentoOpcao opcao) => opcao.codigoTipo == codigo,
        orElse: () => _resolverInicial(_opcoes),
      );
    }
  }

  void _alterarTipo(SixWebRecebimentoTipo tipo) {
    setState(() {
      entregueAvulso = null;
      _tipo = tipo;
      _erroValor = null;
      if (tipo == SixWebRecebimentoTipo.total && _formas.length == 1) {
        _formas.first.controller.text = _formatarValorDigitavel(_valorAjustado);
      }
    });
  }

  Future<void> _confirmar() async {
    if (dinheiroInsuficiente || (agendaReceber && _opcoes.isEmpty)) return;
    if (!_ajusteValido(_descontoController.text) ||
        !_ajusteValido(_acrescimoController.text) ||
        _valorAjustado <= 0) {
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
    if (_processando) return;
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
    for (final (opcao, valorForma) in entradas) {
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

      if (valorForma <= 0) {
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
          valor: valorForma,
        ),
      );
    }

    final double valor = recebimentos.fold<double>(
      0,
      (double total, RecebimentoFormaInput forma) => total + forma.valor,
    );
    if (valor <= 0) {
      setState(
        () =>
            _erroValor = context.t(
              'recebimento.erroValorMaiorQueZero',
              fallback: 'Informe um valor maior que zero.',
            ),
      );
      return;
    }
    if (_tipo == SixWebRecebimentoTipo.parcial &&
        (_centavos(valor) >= _centavos(_valorAjustado) ||
            _centavos(valor + _desconto - _acrescimo) <= 0)) {
      setState(
        () => _erroValor = context.t('agenda.adjustments.partialInvalid'),
      );
      return;
    }
    if (_tipo == SixWebRecebimentoTipo.total &&
        _centavos(valor) != _centavos(_valorAjustado)) {
      setState(
        () =>
            _erroValor = context.t(
              'recebimento.erroTotalIgualSaldo',
              fallback: 'Para total, o valor precisa quitar o saldo em aberto.',
            ),
      );
      return;
    }

    if (widget.destinosFinanceiros) {
      final destinos = await selecionarDestinosWeb(context, recebimentos);
      if (destinos == null || !mounted) return;
      recebimentos.clear();
      recebimentos.addAll(destinos);
    }
    final primeiraForma = entradas.first.$1;
    FocusScope.of(context).unfocus();
    setState(() => _processando = true);
    final SixWebRecebimentoResultado resultado = SixWebRecebimentoResultado(
      dataLiquidacao: widget.dadosBaixa == null ? null : _dataLiquidacao,
      classificacao:
          widget.dadosBaixa == null
              ? null
              : AgendaClassificacaoBaixa(
                categoria:
                    _categoriaController.text == widget.dadosBaixa!.categoria
                        ? null
                        : _categoriaController.text,
                nomeContato:
                    _contatoController.text == widget.dadosBaixa!.contato
                        ? null
                        : _contatoController.text,
                alterarCentroCusto: _centroAlterado,
                centroCustoId: _centroCustoId,
                observacoesLancamento:
                    _observacaoLancamentoController.text ==
                            widget.dadosBaixa!.observacoes
                        ? null
                        : _observacaoLancamentoController.text,
              ),
      desconto: _desconto,
      acrescimo: _acrescimo,
      tipo: _tipo,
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
    try {
      if (widget.onConfirm != null) await widget.onConfirm!(resultado);
      if (!mounted) return;
      setState(() => _sucesso = widget.onConfirm != null);
      await Future<void>.delayed(
        Duration(
          milliseconds:
              _reduceMotion
                  ? 80
                  : widget.onConfirm == null
                  ? 220
                  : 700,
        ),
      );
      if (mounted) Navigator.of(context).pop(resultado);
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
        _processando = false;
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
          _processando = false;
          _erroValor = context.t('agenda.settlementEdit.saveError');
        });
    }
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
    return showDialog<int>(
      context: context,
      builder:
          (c) => Dialog(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 410),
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
          _tipo == SixWebRecebimentoTipo.parcial &&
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
  int get saldoAgenda => (_valorAjustado * 100).round();
  bool get divisaoAgendaValida =>
      plano.podeConfirmar(widget.permitirParcial) && plano.saldo == saldoAgenda;
  void atualizarAlvoAgenda() {
    if (!dividindoAgenda) return;
    final saldo = saldoAgenda;
    plano.atualizarSaldoAjustado(
      saldo,
      total: _tipo == SixWebRecebimentoTipo.total,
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
                          ? '${tr(widget.pagamentosPdv != null
                              ? "applyPayment"
                              : plano.restante > 0
                              ? "confirmPart"
                              : "confirmSum")} ${moeda(plano.agora)}'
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
                ? SixWebRecebimentoTipo.total
                : SixWebRecebimentoTipo.parcial;
      }
      await _confirmar();
    } finally {
      if (mounted) setState(() => ocupado = false);
    }
  }

  Widget linha(String label, int centavos) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 7),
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
            : ((info?.original ?? widget.valorAberto) * 100).round();
    final historico = [...?info?.historico]..sort(
      (a, b) => (b.data?.millisecondsSinceEpoch ?? 0).compareTo(
        a.data?.millisecondsSinceEpoch ?? 0,
      ),
    );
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
          if (plano.dividido)
            resumoDivisao()
          else ...[
            Text(tr('summary'), style: Theme.of(context).textTheme.titleMedium),
            linha(tr('original'), original),
            linha(tr('before'), (original - plano.saldo).clamp(0, original)),
            linha(tr('outstanding'), plano.saldo),
            const Divider(),
            if (plano.troco > 0) ...[
              linha(tr('tendered'), plano.bruto),
              destaque(plano.troco),
            ],
            linha(tr('recordTotal'), plano.agora),
            if (plano.troco < 0)
              DestaqueRecebimento(erro: true, texto: tr('shortCash'))
            else if (plano.valido)
              situacao(),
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
                                  () => fluxoWeb(context).documento(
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
          padding: const EdgeInsets.only(bottom: 14),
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
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: LayoutBuilder(
              builder: (context, box) {
                final codigo = o.codigoTipo;
                final label = Row(
                  children: [
                    Icon(
                      switch (codigo) {
                        'tipo1' => Icons.payments_outlined,
                        'tipo2' => Icons.pix,
                        'tipo3' || 'tipo4' => Icons.credit_card,
                        _ => Icons.account_balance_outlined,
                      },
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
                    if (box.maxWidth < 300) ...[
                      label,
                      const SizedBox(height: 6),
                      campo,
                    ] else
                      Row(
                        children: [
                          Expanded(child: label),
                          SizedBox(
                            width:
                                box.maxWidth >= 430 ? 166 : box.maxWidth * .5,
                            child: campo,
                          ),
                          if (box.maxWidth >= 430)
                            SizedBox(width: 136, child: completar),
                        ],
                      ),
                    if (box.maxWidth < 430 && completar != null) completar,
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
      const SizedBox(height: 12),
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
      const SizedBox(height: 14),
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
          : '${tr(widget.pagamentosPdv == null ? "receive" : "applyPayment")} ${moeda(plano.agora)}',
    ),
  );
  Widget comercial() {
    final theme = Theme.of(context);
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (popped, _) {
        if (!popped) sair();
      },
      child: CallbackShortcuts(
        bindings: {
          const SingleActivator(LogicalKeyboardKey.f8): () {
            if (!ocupado && !plano.dividido)
              setState(() => plano.valor(plano.saldo));
          },
          const SingleActivator(LogicalKeyboardKey.f9): parcial,
          const SingleActivator(LogicalKeyboardKey.enter, control: true):
              receber,
          const SingleActivator(LogicalKeyboardKey.escape): sair,
        },
        child: Focus(
          autofocus: true,
          child: Dialog(
            backgroundColor: WebThemeTokens.of(context).surface,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(22),
            ),
            insetPadding: const EdgeInsets.symmetric(
              horizontal: 18,
              vertical: 16,
            ),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 960),
              child: AbsorbPointer(
                absorbing: ocupado,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      padding: const EdgeInsets.fromLTRB(24, 12, 16, 12),
                      decoration: BoxDecoration(
                        color: theme.colorScheme.primary.withValues(alpha: .06),
                        borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(22),
                        ),
                      ),
                      child: cabecalhoComercial(),
                    ),
                    Flexible(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.symmetric(
                          horizontal: 24,
                          vertical: 12,
                        ),
                        child: LayoutBuilder(
                          builder: (c, b) {
                            final entrada = Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.stretch,
                              children: campos(),
                            );
                            if (b.maxWidth < 680)
                              return Column(
                                children: [entrada, resumoComercial()],
                              );
                            return Row(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Expanded(flex: 3, child: entrada),
                                const SizedBox(width: 24),
                                Expanded(flex: 2, child: resumoComercial()),
                              ],
                            );
                          },
                        ),
                      ),
                    ),
                    const Divider(height: 1),
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Align(
                        alignment: Alignment.centerRight,
                        child: Wrap(
                          spacing: 14,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          children: [
                            TextButton(
                              onPressed: sair,
                              child: Text(tr('cancel')),
                            ),
                            acao(),
                          ],
                        ),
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

  @override
  Widget build(BuildContext context) {
    if (widget.comercial) return comercial();
    final ThemeData theme = Theme.of(context);
    final WebThemeTokens tokens = WebThemeTokens.of(context);
    final Color accent = _stateColor;
    final Color surface = tokens.surfaceElevated;
    final Color outline = tokens.cardBorder;
    final Color accentSofter = Color.alphaBlend(
      accent.withValues(alpha: 0.08),
      tokens.surfaceMuted,
    );
    final primaryActionStyle = SixWebActionStyles.primary(context);
    final cancelActionStyle = SixWebActionStyles.secondary(context);
    return PopScope(
      canPop: !_processando,
      child: Shortcuts(
        shortcuts: const <ShortcutActivator, Intent>{
          SingleActivator(LogicalKeyboardKey.escape): DismissIntent(),
        },
        child: Actions(
          actions: <Type, Action<Intent>>{
            DismissIntent: CallbackAction<DismissIntent>(
              onInvoke: (DismissIntent intent) {
                if (_processando) return null;
                Navigator.of(context).maybePop();
                return null;
              },
            ),
          },
          child: Focus(
            autofocus: true,
            child: Semantics(
              namesRoute: true,
              label: widget.titulo,
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: 640,
                  maxHeight: MediaQuery.sizeOf(context).height * 0.9,
                ),
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: outline),
                    boxShadow: <BoxShadow>[
                      BoxShadow(
                        color: const Color(0xFF020617).withValues(alpha: 0.30),
                        blurRadius: 44,
                        offset: const Offset(0, 24),
                      ),
                    ],
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(24),
                    child: Material(
                      color: surface,
                      surfaceTintColor: Colors.transparent,
                      child: ExcludeFocus(
                        excluding: _processando,
                        child: Stack(
                          children: <Widget>[
                            Positioned.fill(
                              child: DecoratedBox(
                                decoration: BoxDecoration(
                                  gradient: LinearGradient(
                                    begin: Alignment.topCenter,
                                    end: Alignment.bottomCenter,
                                    colors: <Color>[
                                      Color.alphaBlend(
                                        accent.withValues(
                                          alpha:
                                              theme.brightness ==
                                                      Brightness.dark
                                                  ? 0.14
                                                  : 0.08,
                                        ),
                                        surface,
                                      ),
                                      surface,
                                      surface,
                                    ],
                                    stops: const <double>[0, 0.25, 0.58],
                                  ),
                                ),
                              ),
                            ),
                            Positioned(
                              top: 0,
                              left: 0,
                              right: 0,
                              child: Container(
                                key: const Key(
                                  'six-web-recebimento-state-strip',
                                ),
                                height: 3,
                                color: accent,
                              ),
                            ),
                            Padding(
                              padding: const EdgeInsets.fromLTRB(
                                28,
                                28,
                                28,
                                24,
                              ),
                              child: Column(
                                mainAxisSize: MainAxisSize.max,
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: <Widget>[
                                  Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: <Widget>[
                                      _RecebimentoDialogIcon(
                                        animation: _iconController,
                                        accent: accent,
                                        surfaceColor: surface,
                                      ),
                                      const SizedBox(width: 18),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: <Widget>[
                                            Text(
                                              widget.titulo,
                                              style: theme
                                                  .textTheme
                                                  .headlineSmall
                                                  ?.copyWith(
                                                    color: tokens.primaryText,
                                                    fontWeight: FontWeight.w900,
                                                    height: 1.12,
                                                  ),
                                            ),
                                            const SizedBox(height: 8),
                                            Text(
                                              widget.descricao,
                                              maxLines: 2,
                                              overflow: TextOverflow.ellipsis,
                                              style: theme.textTheme.bodyMedium
                                                  ?.copyWith(
                                                    color: tokens.secondaryText,
                                                    height: 1.45,
                                                  ),
                                            ),
                                            if (widget.contato != null &&
                                                widget.contato!
                                                    .trim()
                                                    .isNotEmpty) ...<Widget>[
                                              const SizedBox(height: 8),
                                              Text(
                                                widget.contato!,
                                                maxLines: 1,
                                                overflow: TextOverflow.ellipsis,
                                                style: theme
                                                    .textTheme
                                                    .labelLarge
                                                    ?.copyWith(
                                                      color: tokens.mutedText,
                                                      fontWeight:
                                                          FontWeight.w700,
                                                    ),
                                              ),
                                            ],
                                          ],
                                        ),
                                      ),
                                      SixWebModalClose(
                                        onPressed:
                                            _processando || _sucesso
                                                ? null
                                                : () =>
                                                    Navigator.of(
                                                      context,
                                                    ).maybePop(),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 22),
                                  _buildSummaryHighlights(
                                    theme,
                                    tokens,
                                    accent,
                                    accentSofter,
                                  ),
                                  const SizedBox(height: 18),
                                  Expanded(
                                    child: SingleChildScrollView(
                                      child: Column(
                                        mainAxisSize: MainAxisSize.min,
                                        crossAxisAlignment:
                                            CrossAxisAlignment.stretch,
                                        children: <Widget>[
                                          if (widget.permitirParcial &&
                                              !dividindoAgenda)
                                            Theme(
                                              data: theme.copyWith(
                                                segmentedButtonTheme: SegmentedButtonThemeData(
                                                  style: ButtonStyle(
                                                    backgroundColor: WidgetStateProperty.resolveWith((
                                                      Set<WidgetState> states,
                                                    ) {
                                                      if (states.contains(
                                                        WidgetState.selected,
                                                      )) {
                                                        final bool
                                                        selectedTotal =
                                                            _tipo ==
                                                            SixWebRecebimentoTipo
                                                                .total;
                                                        final Color
                                                        selectedColor =
                                                            selectedTotal
                                                                ? _totalColor
                                                                : _partialColor;
                                                        return selectedColor.withValues(
                                                          alpha:
                                                              theme.brightness ==
                                                                      Brightness
                                                                          .dark
                                                                  ? 0.18
                                                                  : 0.12,
                                                        );
                                                      }
                                                      return surface;
                                                    }),
                                                    foregroundColor:
                                                        WidgetStateProperty.resolveWith((
                                                          Set<WidgetState>
                                                          states,
                                                        ) {
                                                          final bool
                                                          selectedTotal =
                                                              _tipo ==
                                                              SixWebRecebimentoTipo
                                                                  .total;
                                                          final Color
                                                          selectedColor =
                                                              selectedTotal
                                                                  ? _totalColor
                                                                  : _partialColor;
                                                          return states.contains(
                                                                WidgetState
                                                                    .selected,
                                                              )
                                                              ? selectedColor
                                                              : tokens
                                                                  .secondaryText;
                                                        }),
                                                    side: WidgetStateProperty.resolveWith((
                                                      Set<WidgetState> states,
                                                    ) {
                                                      return BorderSide(
                                                        color:
                                                            states.contains(
                                                                  WidgetState
                                                                      .selected,
                                                                )
                                                                ? (_tipo ==
                                                                            SixWebRecebimentoTipo.total
                                                                        ? _totalColor
                                                                        : _partialColor)
                                                                    .withValues(
                                                                      alpha:
                                                                          0.65,
                                                                    )
                                                                : outline,
                                                      );
                                                    }),
                                                    overlayColor:
                                                        WidgetStateProperty.all(
                                                          accent.withValues(
                                                            alpha: 0.08,
                                                          ),
                                                        ),
                                                    textStyle:
                                                        WidgetStateProperty.all(
                                                          theme
                                                              .textTheme
                                                              .bodyMedium
                                                              ?.copyWith(
                                                                fontWeight:
                                                                    FontWeight
                                                                        .w800,
                                                              ),
                                                        ),
                                                    shape: WidgetStateProperty.all(
                                                      RoundedRectangleBorder(
                                                        borderRadius:
                                                            BorderRadius.circular(
                                                              16,
                                                            ),
                                                      ),
                                                    ),
                                                    padding:
                                                        WidgetStateProperty.all(
                                                          const EdgeInsets.symmetric(
                                                            vertical: 14,
                                                          ),
                                                        ),
                                                  ),
                                                ),
                                              ),
                                              child: SegmentedButton<
                                                SixWebRecebimentoTipo
                                              >(
                                                selected:
                                                    <SixWebRecebimentoTipo>{
                                                      _tipo,
                                                    },
                                                onSelectionChanged:
                                                    (
                                                      Set<SixWebRecebimentoTipo>
                                                      value,
                                                    ) => _alterarTipo(
                                                      value.first,
                                                    ),
                                                segments: <
                                                  ButtonSegment<
                                                    SixWebRecebimentoTipo
                                                  >
                                                >[
                                                  ButtonSegment<
                                                    SixWebRecebimentoTipo
                                                  >(
                                                    value:
                                                        SixWebRecebimentoTipo
                                                            .total,
                                                    label: Text(
                                                      context.t(
                                                        'recebimento.total',
                                                        fallback: 'Total',
                                                      ),
                                                    ),
                                                    icon: const Icon(
                                                      Icons.done_all_rounded,
                                                    ),
                                                  ),
                                                  ButtonSegment<
                                                    SixWebRecebimentoTipo
                                                  >(
                                                    value:
                                                        SixWebRecebimentoTipo
                                                            .parcial,
                                                    label: Text(
                                                      context.t(
                                                        'recebimento.parcial',
                                                        fallback: 'Parcial',
                                                      ),
                                                    ),
                                                    icon: const Icon(
                                                      Icons.call_split_rounded,
                                                    ),
                                                  ),
                                                ],
                                              ),
                                            ),
                                          if (widget.permitirParcial &&
                                              !dividindoAgenda)
                                            const SizedBox(height: 16),
                                          if (widget.dadosBaixa != null) ...[
                                            _dataBaixaField(),
                                            const SizedBox(height: 14),
                                          ],
                                          if (_exigeContaSelecionada) ...[
                                            ContaFinanceiraWebField(
                                              key: const ValueKey(
                                                'settlement-account',
                                              ),
                                              enabled: !_processando,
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
                                          if (widget.permitirAjustes) ...[
                                            _ajustesSection(),
                                            const SizedBox(height: 14),
                                          ],
                                          _formasRecebimentoSection(),
                                          if (widget.dadosBaixa != null) ...[
                                            const SizedBox(height: 14),
                                            _classificacaoSection(),
                                            _maisInformacoesSection(),
                                          ],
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
                                                widget.dadosBaixa == null
                                                    ? 'recebimento.observacao'
                                                    : 'agenda.settlementEdit.note',
                                                fallback: 'Observação',
                                              ),
                                              filled: true,
                                              fillColor: tokens.inputBackground,
                                              border: OutlineInputBorder(
                                                borderRadius:
                                                    BorderRadius.circular(14),
                                              ),
                                              enabledBorder: OutlineInputBorder(
                                                borderRadius:
                                                    BorderRadius.circular(14),
                                                borderSide: BorderSide(
                                                  color: outline,
                                                ),
                                              ),
                                              focusedBorder: OutlineInputBorder(
                                                borderRadius:
                                                    BorderRadius.circular(14),
                                                borderSide: BorderSide(
                                                  color: accent.withValues(
                                                    alpha: 0.7,
                                                  ),
                                                ),
                                              ),
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                                  const SizedBox(height: 20),
                                  Wrap(
                                    alignment: WrapAlignment.end,
                                    runSpacing: 8,
                                    children: <Widget>[
                                      TextButton(
                                        style: cancelActionStyle,
                                        onPressed:
                                            _processando
                                                ? null
                                                : () =>
                                                    Navigator.of(context).pop(),
                                        child: Text(
                                          context.t(
                                            'common.cancel',
                                            fallback: 'Cancelar',
                                          ),
                                        ),
                                      ),
                                      const SizedBox(width: 12),
                                      FilledButton.icon(
                                        style: primaryActionStyle,
                                        onPressed:
                                            dinheiroInsuficiente ||
                                                    _carregandoTipos ||
                                                    (agendaReceber &&
                                                        _opcoes.isEmpty) ||
                                                    _processando ||
                                                    ocupado ||
                                                    (dividindoAgenda
                                                        ? !divisaoAgendaValida
                                                        : widget.permitirAjustes &&
                                                            !_valoresValidos)
                                                ? null
                                                : dividindoAgenda
                                                ? receber
                                                : _confirmar,
                                        icon:
                                            _processando
                                                ? const SizedBox(
                                                  width: 18,
                                                  height: 18,
                                                  child:
                                                      CircularProgressIndicator(
                                                        strokeWidth: 2.2,
                                                        color: Colors.white,
                                                      ),
                                                )
                                                : const Icon(
                                                  Icons.payments_rounded,
                                                ),
                                        label: Text(
                                          _processando
                                              ? context.t(
                                                'vendasAReceber.processingTitle',
                                                fallback:
                                                    'Processando recebimento',
                                              )
                                              : dividindoAgenda
                                              ? rotuloConferencia
                                              : _tipo ==
                                                  SixWebRecebimentoTipo.total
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
                                      ),
                                    ],
                                  ),
                                ],
                              ),
                            ),
                            if (_processando)
                              Positioned.fill(
                                child: _RecebimentoProcessingOverlay(
                                  success: _sucesso,
                                  title: context.t(
                                    _sucesso
                                        ? 'agenda.settlementEdit.success'
                                        : 'vendasAReceber.processingTitle',
                                    fallback: 'Processando recebimento',
                                  ),
                                  subtitle: context.t(
                                    _sucesso
                                        ? 'agenda.settlement.success'
                                        : 'vendasAReceber.processingSubtitle',
                                    fallback:
                                        'Aguarde enquanto a operação financeira é sincronizada.',
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSummaryHighlights(
    ThemeData theme,
    WebThemeTokens tokens,
    Color accent,
    Color surfaceSoft,
  ) {
    return Wrap(
      spacing: 12,
      runSpacing: 12,
      children: <Widget>[
        _buildSummaryPill(
          theme: theme,
          tokens: tokens,
          accent: accent,
          surfaceSoft: surfaceSoft,
          icon: Icons.account_balance_wallet_rounded,
          label: context.t(
            'recebimento.valorEmAberto',
            fallback: 'Valor em aberto',
          ),
          value: _formatarMoeda(_saldoRevisado),
        ),
        if (!dividindoAgenda) ...[
          _buildSummaryPill(
            theme: theme,
            tokens: tokens,
            accent: accent,
            surfaceSoft: surfaceSoft,
            icon: Icons.rule_folder_outlined,
            label: context.t('recebimento.summaryType', fallback: 'Tipo'),
            value:
                _tipo == SixWebRecebimentoTipo.total
                    ? context.t('recebimento.total', fallback: 'Total')
                    : context.t('recebimento.parcial', fallback: 'Parcial'),
          ),
          _buildSummaryPill(
            theme: theme,
            tokens: tokens,
            accent: accent,
            surfaceSoft: surfaceSoft,
            icon: Icons.layers_outlined,
            label:
                (widget.pagamento
                    ? context.t('agenda.settlement.methods')
                    : context.t(
                      'recebimento.formasRecebimento',
                      fallback: 'Formas de recebimento',
                    )),
            value: _formas.length.toString(),
          ),
        ],
      ],
    );
  }

  Widget _buildSummaryPill({
    required ThemeData theme,
    required WebThemeTokens tokens,
    required Color accent,
    required Color surfaceSoft,
    required IconData icon,
    required String label,
    required String value,
  }) {
    return Container(
      constraints: const BoxConstraints(minWidth: 170, maxWidth: 186),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: surfaceSoft,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: tokens.cardBorder),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
              color: accent.withValues(alpha: 0.14),
              borderRadius: BorderRadius.circular(11),
            ),
            child: Icon(icon, color: accent, size: 18),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: tokens.secondaryText,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: tokens.primaryText,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _formasRecebimentoSection() {
    final WebThemeTokens tokens = WebThemeTokens.of(context);
    final addMethodStyle = SixWebActionStyles.secondary(
      context,
    ).copyWith(minimumSize: const WidgetStatePropertyAll(Size.fromHeight(48)));
    if (_carregandoTipos) {
      return Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: tokens.surfaceMuted,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: tokens.cardBorder),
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
                style: TextStyle(color: tokens.primaryText),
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
    final double restante = _valorAjustado - totalInformado;
    final bool podeAdicionar = _formas.length < _opcoes.length;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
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
                style: const TextStyle(fontWeight: FontWeight.w900),
              ),
            ),
            Text(
              '${context.t(restante < 0
                  ? 'agenda.settlementEdit.excess'
                  : _tipo == SixWebRecebimentoTipo.total
                  ? 'agenda.settlementEdit.distribute'
                  : 'agenda.adjustments.balanceAfter')}: ${_formatarMoeda(restante.abs())}',
              style: TextStyle(
                color: tokens.secondaryText,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
          ],
        ),
        const SizedBox(height: 10),
        if (agendaReceber) ...formasDoPlano(),
        ..._formas.asMap().entries.map(
          (MapEntry<int, _RecebimentoFormaDraft> entry) => Padding(
            padding: const EdgeInsets.only(bottom: 10),
            child: _formaRecebimentoCard(entry.key, entry.value),
          ),
        ),
        if (dinheiroAvulso > 0) ...[
          ...campoDinheiro(avulso: true),
          if (trocoAvulso > 0) destaque(trocoAvulso),
          if (dinheiroInsuficiente)
            DestaqueRecebimento(texto: tr('shortCash'), erro: true),
        ],
        if (_erroValor != null) ...<Widget>[
          Text(
            _erroValor!,
            style: TextStyle(
              color: tokens.danger,
              fontSize: 12,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 8),
        ],
        if (!agendaReceber)
          OutlinedButton.icon(
            onPressed: podeAdicionar ? _adicionarForma : null,
            style: addMethodStyle,
            icon: const Icon(Icons.add_rounded),
            label: Text(
              context.t(
                'recebimento.adicionarForma',
                fallback: 'Adicionar forma',
              ),
            ),
          ),
      ],
    );
  }

  Widget _formaRecebimentoCard(int index, _RecebimentoFormaDraft forma) {
    final WebThemeTokens tokens = WebThemeTokens.of(context);
    final Set<String> codigosEmUso =
        _formas
            .where((_RecebimentoFormaDraft item) => !identical(item, forma))
            .map((_RecebimentoFormaDraft item) => item.opcao.codigoTipo)
            .toSet();
    final List<SixWebTipoRecebimentoOpcao> opcoesDisponiveis = _opcoes
        .where(
          (SixWebTipoRecebimentoOpcao opcao) =>
              opcao.codigoTipo == forma.opcao.codigoTipo ||
              !codigosEmUso.contains(opcao.codigoTipo),
        )
        .toList(growable: false);

    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: tokens.surfaceMuted,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: tokens.cardBorder),
      ),
      child: Column(
        children: <Widget>[
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Expanded(
                child: TextField(
                  inputFormatters: [const LimiteEntrada(LimiteEntrada.valor)],
                  key: ValueKey('settlement-method-$index'),
                  controller: forma.controller,
                  keyboardType: const TextInputType.numberWithOptions(
                    decimal: true,
                  ),
                  onChanged: (_) => setState(() => _erroValor = null),
                  decoration: InputDecoration(
                    labelText:
                        '${context.t('recebimento.valorForma', fallback: 'Valor da forma')} ${index + 1}',
                    prefixText:
                        context.read<LocaleSettingsProvider>().currencyPrefix,
                    suffixText:
                        context.read<LocaleSettingsProvider>().currencySuffix,
                    filled: true,
                    fillColor: tokens.surfaceElevated,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                    enabledBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide(color: tokens.cardBorder),
                    ),
                    focusedBorder: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(14),
                      borderSide: BorderSide(color: tokens.selectedBorder),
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
          _TipoRecebimentoDropdown(
            label:
                (widget.pagamento
                    ? context.t('agenda.settlement.methodType')
                    : context.t(
                      'recebimento.tipoRecebimento',
                      fallback: 'Tipo de recebimento',
                    )),
            value: forma.opcao,
            options: opcoesDisponiveis,
            onSelected: (SixWebTipoRecebimentoOpcao value) {
              setState(() {
                entregueAvulso = null;
                forma.opcao = value;
                _erroValor = null;
              });
            },
          ),
        ],
      ),
    );
  }

  void _adicionarForma() {
    final Set<String> usados =
        _formas
            .map((_RecebimentoFormaDraft forma) => forma.opcao.codigoTipo)
            .toSet();
    SixWebTipoRecebimentoOpcao? novaOpcao;
    for (final SixWebTipoRecebimentoOpcao opcao in _opcoes) {
      if (!usados.contains(opcao.codigoTipo)) {
        novaOpcao = opcao;
        break;
      }
    }
    final SixWebTipoRecebimentoOpcao? opcaoDisponivel = novaOpcao;
    if (opcaoDisponivel == null) return;

    final double totalAtual = _formas.fold<double>(
      0,
      (double total, _RecebimentoFormaDraft forma) =>
          total + _parseValor(forma.controller.text),
    );
    final double restante = _valorAjustado - totalAtual;
    setState(() {
      _formas.add(
        _RecebimentoFormaDraft(
          opcao: opcaoDisponivel,
          controller: TextEditingController(
            text: _formatarValorDigitavel(restante > 0 ? restante : 0),
          ),
        ),
      );
      _erroValor = null;
    });
  }

  void _removerForma(int index) {
    setState(() {
      entregueAvulso = null;
      final _RecebimentoFormaDraft forma = _formas.removeAt(index);
      forma.controller.dispose();
      _erroValor = null;
    });
  }

  Widget _dataBaixaField() => TextFormField(
    key: ValueKey('settlement-date-${_dataLiquidacao.toIso8601String()}'),
    initialValue: context.read<LocaleSettingsProvider>().formatDate(
      _dataLiquidacao,
    ),
    readOnly: true,
    decoration: InputDecoration(
      labelText: context.t('agenda.settlementEdit.date'),
      prefixIcon: const Icon(Icons.event_available_outlined),
      suffixIcon: const Icon(Icons.expand_more),
    ),
    onTap:
        _processando
            ? null
            : () async {
              final hoje = context.read<LocaleSettingsProvider>().calendarNow;
              final selecionada = await showDatePicker(
                builder: sixWebModalBackdrop,
                context: context,
                initialDate: _dataLiquidacao,
                firstDate: DateTime(1900),
                lastDate: hoje,
              );
              if (selecionada != null && mounted)
                setState(() => _dataLiquidacao = selecionada);
            },
  );

  Widget _classificacaoSection() {
    final tokens = WebThemeTokens.of(context);
    final resumo = [
      _categoriaController.text.isEmpty
          ? context.t('agenda.settlementEdit.noCategory')
          : _categoriaController.text,
      context.t('space.${widget.espacoFinanceiro}'),
      _centroCustoNome.isEmpty
          ? context.t('agenda.costCenter.none')
          : _centroCustoNome,
    ].join(' · ');
    return Container(
      decoration: BoxDecoration(
        color: tokens.surfaceMuted,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: tokens.cardBorder),
      ),
      child: ExpansionTile(
        key: const ValueKey('settlement-classification'),
        title: Text(
          context.t('agenda.settlementEdit.classification'),
          style: const TextStyle(fontWeight: FontWeight.w700),
        ),
        subtitle: Text(resumo, maxLines: 2, overflow: TextOverflow.ellipsis),
        leading: const Icon(Icons.tune),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        children: [
          TextField(
            key: const ValueKey('settlement-contact'),
            controller: _contatoController,
            readOnly: !widget.dadosBaixa!.contatoEditavel,
            maxLength: 255,
            decoration: InputDecoration(
              labelText: context.t(
                widget.pagamento
                    ? 'agenda.settlementEdit.supplier'
                    : 'agenda.settlementEdit.customer',
              ),
              helperText:
                  widget.dadosBaixa!.contatoEditavel
                      ? null
                      : context.t('agenda.settlementEdit.originContact'),
            ),
          ),
          const SizedBox(height: 12),
          TextField(
            key: const ValueKey('settlement-category'),
            controller: _categoriaController,
            readOnly: true,
            decoration: InputDecoration(
              labelText: context.t('agenda.settlementEdit.category'),
              prefixIcon: const Icon(Icons.category_outlined),
              suffixIcon: const Icon(Icons.expand_more),
            ),
            onTap: () async {
              final categoria = await selecionarContaWeb(
                context,
                widget.espacoFinanceiro,
                grupo: 'CATEGORIAS',
                permitirLimpar: true,
              );
              if (categoria != null && mounted)
                setState(() => _categoriaController.text = categoria);
            },
          ),
          const SizedBox(height: 12),
          AgendaCentroCustoWebField(
            service: widget.agendaService,
            initialId: _centroCustoId,
            initialName: _centroCustoNome,
            enabled: !_processando,
            onChanged:
                (centro) => setState(() {
                  _centroCustoId = centro?.id;
                  _centroCustoNome = centro?.nome ?? '';
                  _centroAlterado = true;
                }),
          ),
          const SizedBox(height: 12),
          Text(
            context.t('agenda.settlementEdit.onlyOccurrence'),
            style: TextStyle(color: tokens.secondaryText, fontSize: 12),
          ),
        ],
      ),
    );
  }

  Widget _maisInformacoesSection() {
    final dados = widget.dadosBaixa!;
    final regional = context.read<LocaleSettingsProvider>();
    return ExpansionTile(
      key: const ValueKey('settlement-more-info'),
      title: Text(context.t('agenda.settlementEdit.moreInfo')),
      childrenPadding: const EdgeInsets.symmetric(vertical: 12),
      children: [
        TextField(
          key: const ValueKey('settlement-launch-note'),
          controller: _observacaoLancamentoController,
          minLines: 2,
          maxLines: 4,
          maxLength: 4000,
          decoration: InputDecoration(
            labelText: context.t('agenda.settlementEdit.launchNote'),
          ),
        ),
        const SizedBox(height: 12),
        Align(
          alignment: Alignment.centerLeft,
          child: Wrap(
            spacing: 16,
            runSpacing: 8,
            children: [
              Text(
                '${context.t('agenda.settlementEdit.original')}: ${_formatarMoeda(dados.valorOriginal)}',
              ),
              if (dados.vencimento != null)
                Text(
                  '${context.t('agenda.settlementEdit.due')}: ${regional.formatDate(dados.vencimento!)}',
                ),
              if (dados.competencia != null)
                Text(
                  '${context.t('agenda.settlementEdit.competence')}: ${regional.formatDate(dados.competencia!)}',
                ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        Text(context.t('agenda.settlementEdit.originalHint')),
      ],
    );
  }

  bool _ajusteValido(String text) =>
      context.read<LocaleSettingsProvider>().validAdjustment(text);

  Widget _ajustesSection() {
    final tokens = WebThemeTokens.of(context);
    final informado =
        dividindoAgenda
            ? plano.distribuido / 100
            : _formas.fold<double>(
              0,
              (sum, f) => sum + _parseValor(f.controller.text),
            );
    Widget campo(String key, TextEditingController controller) => TextField(
      inputFormatters: [const LimiteEntrada(LimiteEntrada.valor)],
      key: ValueKey('settlement-$key'),
      controller: controller,
      enabled: !_processando,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      decoration: InputDecoration(
        labelText: context.t('agenda.adjustments.$key'),
        prefixText: context.read<LocaleSettingsProvider>().currencyPrefix,
        suffixText: context.read<LocaleSettingsProvider>().currencySuffix,
      ),
      onChanged:
          (_) => setState(() {
            _erroValor = null;
            atualizarAlvoAgenda();
            if (_tipo == SixWebRecebimentoTipo.total && _formas.length == 1) {
              _formas.first.controller.text = _formatarValorDigitavel(
                _valorAjustado > 0 ? _valorAjustado : 0,
              );
            }
          }),
    );
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: tokens.surfaceMuted,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: tokens.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            context.t('agenda.adjustments.title'),
            style: const TextStyle(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(child: campo('discount', _descontoController)),
              const SizedBox(width: 12),
              Expanded(child: campo('surcharge', _acrescimoController)),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            '${context.t('agenda.adjustments.adjusted')}: ${_formatarMoeda(_valorAjustado)}',
          ),
          Text(
            '${context.t(_valorAjustado - informado < 0 ? 'agenda.settlementEdit.excess' : 'agenda.adjustments.balanceAfter')}: ${_formatarMoeda((_valorAjustado - informado).abs())}',
          ),
        ],
      ),
    );
  }

  String _formatarMoeda(double valor) =>
      context.read<LocaleSettingsProvider>().formatCurrency(valor);
  String _formatarValorDigitavel(double valor) =>
      context.read<LocaleSettingsProvider>().formatDecimal(valor);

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
}

class _TipoRecebimentoDropdown extends StatefulWidget {
  const _TipoRecebimentoDropdown({
    required this.label,
    required this.value,
    required this.options,
    required this.onSelected,
  });

  final String label;
  final SixWebTipoRecebimentoOpcao value;
  final List<SixWebTipoRecebimentoOpcao> options;
  final ValueChanged<SixWebTipoRecebimentoOpcao> onSelected;

  @override
  State<_TipoRecebimentoDropdown> createState() =>
      _TipoRecebimentoDropdownState();
}

class _TipoRecebimentoDropdownState extends State<_TipoRecebimentoDropdown> {
  bool _open = false;
  bool _hover = false;

  Future<void> _showOptions() async {
    if (widget.options.isEmpty) return;
    setState(() => _open = true);

    final RenderBox box = context.findRenderObject()! as RenderBox;
    final RenderBox overlay =
        Overlay.of(context).context.findRenderObject()! as RenderBox;
    final Offset position = box.localToGlobal(Offset.zero, ancestor: overlay);
    final WebThemeTokens tokens = WebThemeTokens.of(context);

    final SixWebTipoRecebimentoOpcao? selected =
        await showMenu<SixWebTipoRecebimentoOpcao>(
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
          ),
          elevation: 12,
          color: tokens.menuBackground,
          surfaceTintColor: Colors.transparent,
          constraints: BoxConstraints.tightFor(width: box.size.width),
          items: widget.options
              .map(
                (SixWebTipoRecebimentoOpcao option) =>
                    PopupMenuItem<SixWebTipoRecebimentoOpcao>(
                      value: option,
                      height: 48,
                      padding: const EdgeInsets.symmetric(
                        horizontal: 8,
                        vertical: 2,
                      ),
                      child: _TipoRecebimentoDropdownItem(
                        label: option.descricao,
                        selected: option.codigoTipo == widget.value.codigoTipo,
                      ),
                    ),
              )
              .toList(growable: false),
        );

    if (!mounted) return;
    setState(() => _open = false);
    if (selected != null && selected.codigoTipo != widget.value.codigoTipo) {
      widget.onSelected(selected);
    }
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final WebThemeTokens tokens = WebThemeTokens.of(context);
    final bool active = _open || _hover;
    final Color borderColor =
        active ? tokens.selectedBorder : tokens.cardBorder;
    final Color backgroundColor =
        active
            ? Color.alphaBlend(
              tokens.info.withValues(alpha: 0.10),
              tokens.surfaceElevated,
            )
            : tokens.inputBackground;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Semantics(
          button: true,
          enabled: true,
          label: '${widget.label}: ${widget.value.descricao}',
          child: Tooltip(
            message: widget.label,
            waitDuration: const Duration(milliseconds: 450),
            child: MouseRegion(
              cursor: SystemMouseCursors.click,
              onEnter: (_) => setState(() => _hover = true),
              onExit: (_) => setState(() => _hover = false),
              child: Material(
                color: Colors.transparent,
                borderRadius: BorderRadius.circular(18),
                child: InkWell(
                  borderRadius: BorderRadius.circular(18),
                  onTap: _showOptions,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 180),
                    curve: Curves.easeOutCubic,
                    height: 60,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: backgroundColor,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: borderColor),
                      boxShadow:
                          active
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
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 180),
                          curve: Curves.easeOutCubic,
                          width: 32,
                          height: 32,
                          decoration: BoxDecoration(
                            color:
                                active
                                    ? tokens.info.withValues(alpha: 0.16)
                                    : tokens.surfaceElevated,
                            borderRadius: BorderRadius.circular(10),
                          ),
                          child: Icon(
                            Icons.payments_outlined,
                            size: 18,
                            color: tokens.info,
                          ),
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
                                widget.value.descricao,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.bodyMedium?.copyWith(
                                  color: tokens.primaryText,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 180),
                          curve: Curves.easeOutCubic,
                          width: 26,
                          height: 26,
                          decoration: BoxDecoration(
                            color:
                                active
                                    ? tokens.info.withValues(alpha: 0.16)
                                    : tokens.surfaceMuted,
                            borderRadius: BorderRadius.circular(999),
                          ),
                          child: Center(
                            child: AnimatedRotation(
                              turns: _open ? 0.5 : 0,
                              duration: const Duration(milliseconds: 180),
                              curve: Curves.easeOutCubic,
                              child: Icon(
                                Icons.keyboard_arrow_down_rounded,
                                color: active ? tokens.info : tokens.mutedText,
                                size: 18,
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _TipoRecebimentoDropdownItem extends StatelessWidget {
  const _TipoRecebimentoDropdownItem({
    required this.label,
    required this.selected,
  });

  final String label;
  final bool selected;

  @override
  Widget build(BuildContext context) {
    final WebThemeTokens tokens = WebThemeTokens.of(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 11),
      decoration: BoxDecoration(
        color: selected ? tokens.selectedBackground : Colors.transparent,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: <Widget>[
          Icon(
            selected
                ? Icons.check_circle_rounded
                : Icons.radio_button_unchecked_rounded,
            color: selected ? tokens.info : tokens.mutedText,
            size: 20,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              label,
              maxLines: 2,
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

class _RecebimentoFormaDraft {
  _RecebimentoFormaDraft({required this.opcao, required this.controller});

  SixWebTipoRecebimentoOpcao opcao;
  final TextEditingController controller;
}

class _RecebimentoRouteSurface extends StatelessWidget {
  const _RecebimentoRouteSurface({
    required this.animation,
    required this.reduceMotion,
    required this.child,
  });

  final Animation<double> animation;
  final bool reduceMotion;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: animation,
      builder: (BuildContext context, Widget? child) {
        final double progress =
            reduceMotion ? 1 : Curves.easeOutCubic.transform(animation.value);
        return Stack(
          fit: StackFit.expand,
          children: <Widget>[
            BackdropFilter(
              filter: ui.ImageFilter.blur(
                sigmaX: 12 * progress,
                sigmaY: 12 * progress,
              ),
              child: ColoredBox(
                color: const Color(
                  0xFF081120,
                ).withValues(alpha: 0.78 * progress),
              ),
            ),
            SafeArea(
              child: Center(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Opacity(
                    opacity: progress,
                    child: Transform.translate(
                      offset: Offset(0, 18 * (1 - progress)),
                      child: Transform.scale(
                        scale: 0.96 + (0.04 * progress),
                        child: child,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
      child: child,
    );
  }
}

class _RecebimentoDialogIcon extends StatelessWidget {
  const _RecebimentoDialogIcon({
    required this.animation,
    required this.accent,
    required this.surfaceColor,
  });

  final Animation<double> animation;
  final Color accent;
  final Color surfaceColor;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: animation,
      builder: (BuildContext context, Widget? child) {
        final double halo = Curves.easeOutCubic.transform(
          const Interval(0, 0.72).transform(animation.value),
        );
        final double settle = Curves.easeOutBack
            .transform(const Interval(0.30, 1).transform(animation.value))
            .clamp(0.0, 1.0);
        return SizedBox(
          width: 68,
          height: 68,
          child: Stack(
            alignment: Alignment.center,
            clipBehavior: Clip.none,
            children: <Widget>[
              Opacity(
                opacity: (1 - halo) * 0.28,
                child: Transform.scale(
                  scale: 0.74 + (halo * 0.42),
                  child: Container(
                    width: 68,
                    height: 68,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: accent.withValues(alpha: 0.20),
                    ),
                  ),
                ),
              ),
              Transform.scale(
                scale: 0.92 + (settle * 0.08),
                child: Container(
                  width: 58,
                  height: 58,
                  decoration: BoxDecoration(
                    color: accent.withValues(alpha: 0.14),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(color: accent.withValues(alpha: 0.38)),
                    boxShadow: <BoxShadow>[
                      BoxShadow(
                        color: accent.withValues(alpha: 0.14),
                        blurRadius: 18,
                        offset: const Offset(0, 10),
                      ),
                    ],
                  ),
                  child: Center(
                    child: Stack(
                      alignment: Alignment.center,
                      children: <Widget>[
                        Transform.translate(
                          offset: Offset(0, 4 * (1 - settle)),
                          child: Icon(
                            Icons.payments_outlined,
                            color: accent,
                            size: 24,
                          ),
                        ),
                        Positioned(
                          right: 10,
                          top: 10,
                          child: Opacity(
                            opacity: (0.45 + (0.55 * settle)).clamp(0.0, 1.0),
                            child: Container(
                              width: 8,
                              height: 8,
                              decoration: BoxDecoration(
                                color: surfaceColor,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: accent.withValues(alpha: 0.55),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

class _RecebimentoProcessingOverlay extends StatelessWidget {
  const _RecebimentoProcessingOverlay({
    this.success = false,
    required this.title,
    required this.subtitle,
  });

  final bool success;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final WebThemeTokens tokens = WebThemeTokens.of(context);
    final Color accent = success ? tokens.success : tokens.info;

    return AbsorbPointer(
      child: Container(
        color: const Color(0xFF081120).withValues(alpha: 0.34),
        alignment: Alignment.center,
        padding: const EdgeInsets.all(24),
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 380),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: tokens.surfaceElevated,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(color: tokens.cardBorder),
              boxShadow: <BoxShadow>[
                BoxShadow(
                  color: const Color(0xFF020617).withValues(alpha: 0.30),
                  blurRadius: 32,
                  offset: const Offset(0, 18),
                ),
              ],
            ),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(22, 20, 22, 18),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Row(
                    children: <Widget>[
                      Container(
                        width: 46,
                        height: 46,
                        decoration: BoxDecoration(
                          color: accent.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(16),
                        ),
                        child: Center(
                          child:
                              success
                                  ? Icon(
                                    Icons.check_circle_rounded,
                                    color: accent,
                                  )
                                  : const SizedBox(
                                    width: 20,
                                    height: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2.4,
                                    ),
                                  ),
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              title,
                              style: theme.textTheme.titleMedium?.copyWith(
                                color: tokens.primaryText,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                            const SizedBox(height: 4),
                            Text(
                              subtitle,
                              style: theme.textTheme.bodyMedium?.copyWith(
                                color: tokens.secondaryText,
                                height: 1.4,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(999),
                    child: LinearProgressIndicator(
                      value: success ? 1 : null,
                      minHeight: 5,
                      backgroundColor: accent.withValues(alpha: 0.12),
                      valueColor: AlwaysStoppedAnimation<Color>(accent),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
