import '../coordinators/fluxo_recebimento.dart';
import 'package:sixpos/core/services/lote_vendas_service.dart';
import 'package:sixpos/data/models/plano_recebimento.dart';
import 'package:sixpos/presentation/components/nomes_atuais.dart';
import '../components/web/six_web_recebimento_caixa_dialog.dart';
import '../../core/services/agenda_venda_comprovante_service.dart';
import '../../data/models/atendimento_tecnico_models.dart';
import 'dart:async';
import '../components/web/perda_venda_web.dart';
import '../components/web/six_web_sale_cancellation_blocked_dialog.dart';
import 'package:sixpos/presentation/components/estorno_recebimento_web.dart';
import '../components/cancelamento_venda_feedback.dart';
import 'operacoes_caixa_web_page.dart';
import 'consulta_vendas_web_page.dart';
import '../components/consulta_numero_venda.dart';
import '../../providers/colaborador_autorizacoes_provider.dart';
import 'package:sixpos/presentation/theme/six_web_action_styles.dart';
import 'package:sixpos/presentation/components/web/six_web_modal_header.dart';
import 'package:sixpos/presentation/components/web/six_web_modal_route.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:sixpos/core/services/agenda_financeira_acoes_financeiras.dart';
import 'package:sixpos/data/models/agenda_financeira_lancamento_model.dart';
import 'package:sixpos/data/models/caixa_models.dart';
import 'package:sixpos/data/models/venda_nao_liquidada_models.dart';
import 'package:sixpos/data/services/caixa/caixa_api_client.dart';
import 'package:sixpos/data/services/caixa/venda_nao_liquidada_api_client.dart';
import 'package:sixpos/l10n/six_i18n.dart';
import 'package:sixpos/presentation/components/six_backend_loading.dart';
import 'package:sixpos/presentation/components/web/six_web_recebimento_dialog.dart';
import 'package:sixpos/presentation/components/web_dashboard_widgets.dart';
import 'package:sixpos/presentation/theme/web_theme_tokens.dart';
import 'package:sixpos/providers/locale_settings_provider.dart';

class VendasAReceberWebWidget extends StatefulWidget {
  const VendasAReceberWebWidget({super.key, this.onAbrirNoPdv, this.apiClient});

  final VendaNaoLiquidadaApiClient? apiClient;
  final ValueChanged<VendaNaoLiquidadaModel>? onAbrirNoPdv;

  @override
  State<VendasAReceberWebWidget> createState() =>
      _VendasAReceberWebWidgetState();
}

class _VendasAReceberWebWidgetState extends State<VendasAReceberWebWidget> with NomesAtuais<VendasAReceberWebWidget> {
  @override
  Future<void> atualizarNomes(CadastroAlterado tipo) async {
    await _carregar();
  }

  late final _api = widget.apiClient ?? VendaNaoLiquidadaApiClient();
  final AgendaFinanceiraAcoesFinanceiras _acoesFinanceiras =
      AgendaFinanceiraAcoesFinanceiras();
  final CaixaApiClient _caixaApiClient = HttpCaixaApiClient();

  bool _loading = true;
  bool _processando = false;
  String? _erro;
  DateTimeRange? _periodo;
  bool _hojeSelecionado = false;
  int _pagina = 0;
  int _porPagina = 25;
  List<VendaNaoLiquidadaModel> _vendas = [];

  List<VendaNaoLiquidadaModel> get _vendasFiltradas {
    final periodo = _periodo;
    if (periodo == null) return _vendas;
    return _vendas
        .where((v) => v.venceNoPeriodo(periodo.start, periodo.end))
        .toList();
  }

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _carregar());
  }

  bool _verPerdas = false;
  int _consulta = 0;

  Widget _abas() => context.watch<ColaboradorAutorizacoesProvider?>()?.podeGerenciarPerdas != true
      ? const SizedBox.shrink()
      : SegmentedButton<bool>(
    segments: [
      ButtonSegment(value: false, label: Text(context.t('receivables.open'))),
      ButtonSegment(value: true, label: Text(context.t('loss.view'))),
    ],
    selected: {_verPerdas},
    onSelectionChanged: (selecao) {
      if (selecao.single == _verPerdas) return;
      setState(() {
        _verPerdas = selecao.single;
        _vendas = [];
        _pagina = 0;
      });
      _carregar();
    },
  );

  Future<void> _agirSobrePerda(
    VendaNaoLiquidadaModel venda,
    String acao,
  ) async {
    final permissoes = context.read<ColaboradorAutorizacoesProvider?>();
    if (permissoes?.podeGerenciarPerdaDe(venda.idColaboradorCriacao) != true ||
        (acao == 'RECUPERAR_PERDA' && permissoes?.podeReceberDe(venda.idColaboradorCriacao) != true))
      return;
    final confirmou = await alterarPerdaWeb(
      context,
      venda.idRecebimento,
      acao,
      venda.saldoPerda,
      venda.codigoOperacao,
      apiClient: _api,
    );
    if (confirmou && mounted) await _carregar();
  }

  Future<void> _carregar() async {
    final consulta = ++_consulta;
    if (!mounted || consulta != _consulta) return;
    unawaited(context.read<ColaboradorAutorizacoesProvider?>()?.atualizarAutorizacoesDoPdv());
    setState(() {
      _loading = true;
      _erro = null;
    });
    try {
      final List<VendaNaoLiquidadaModel> vendas = await (_verPerdas ? _api.listarPerdas() : _api.listar());
      if (!mounted || consulta != _consulta) return;
      setState(() => _vendas = vendas);
    } catch (e) {
      if (!mounted || consulta != _consulta) return;
      setState(() => _erro = e.toString().replaceAll('Exception: ', ''));
    } finally {
      if (mounted && consulta == _consulta) setState(() => _loading = false);
    }
  }

  void _aplicarPeriodo(DateTimeRange? periodo, {bool hoje = false}) {
    setState(() {
      _periodo = periodo;
      _hojeSelecionado = hoje;
      _pagina = 0;
    });
  }

  Future<void> _personalizar() async {
    final periodo = await showDateRangePicker(
      context: context,
      builder: sixWebModalBackdrop,
      initialDateRange: _periodo,
      firstDate: DateTime(1900),
      lastDate: DateTime(2200),
    );
    if (periodo != null && mounted) _aplicarPeriodo(periodo);
  }

  String? _verificando;
  bool _recebendo = false;
  Future<void> _receberVenda(VendaNaoLiquidadaModel venda) async {
    if (_recebendo || _processando) return;
    _recebendo = true;
    final atraso = Timer(const Duration(milliseconds: 300), () {
      if (mounted && ModalRoute.of(context)?.isCurrent != false)
        setState(() => _verificando = venda.idRecebimento);
    });
    final fluxo = fluxoWeb(context, consultar: _buscarIdSessaoCaixaAberta);
    late List<VendaNaoLiquidadaModel> disponiveis;
    Future<VendaNaoLiquidadaModel?> atualizar() async {
      disponiveis=await _api.listar();
      return disponiveis.where((v)=>v.idRecebimento==venda.idRecebimento).firstOrNull;
    }
    try {
      if (!await fluxo.preparar() || !mounted) return;
      final inicial = await atualizar();
      if (!mounted || !fluxo.ativo) return;
      if (inicial == null || inicial.valorAberto <= 0) {
        await fluxo.aviso('paid', fluxo.t('paid'), '', ['done']);
        if (mounted) await _carregar();
        return;
      }
      if (inicial.valorAberto != venda.valorAberto) {
        await fluxo.aviso(
          'balance',
          fluxo.t('balance'),
          '${fluxo.valor(venda.valorAberto)} → ${fluxo.valor(inicial.valorAberto)}',
          ['done'],
        );
        if (!mounted || !fluxo.ativo) return;
      }
      venda = inicial;
      final outras = await LoteVendasService.opcoes(venda.idCliente);
      if (!mounted || !fluxo.ativo) return;
      final lote=LoteVendas(venda,[
        ...disponiveis, ...outras.where((v)=>v.idRecebimento.startsWith('OS:')),
      ]);
      var nomeConfirmacao = venda.nomeCliente;
      final String observacaoTotalPadrao = context.t(
        'vendasAReceber.defaultTotalReceiptNote',
        fallback: 'Recebimento total realizado no frente de caixa web.',
      );
      final String observacaoParcialPadrao = context.t(
        'vendasAReceber.defaultPartialReceiptNote',
        fallback: 'Recebimento parcial realizado no frente de caixa web.',
      );
      final SixWebRecebimentoResultado?
      resultado = await SixWebRecebimentoDialog.show(
        context,
        comercial: true,lote:lote,consultarSaldo:()async=>fluxo.ativo?(await atualizar())?.valorAberto??0:0,
        operacao: ContextoRecebimento.venda(venda),
        destinosFinanceiros: true,
        titulo: fluxo.t('sale'),
        descricao: venda.descricao,
        contato:
            venda.nomeCliente.trim().isEmpty ? null : venda.nomeCliente.trim(),
        valorAberto: venda.valorAberto,
        codigoTipoInicial: venda.codigoTipoRecebimento,
        permitirParcial: true,
        observacaoInicial: context.t(
          'vendasAReceber.defaultReceiptNote',
          fallback: 'Recebimento realizado no frente de caixa web.',
        ),

        onConfirm:
            (resultado) => fluxo.executar(
              referencia:lote.agrupado?'LOTE:${venda.idCliente}':'VENDA:${venda.idRecebimento}',
              saldo:lote.saldo/100,
              saldoAtual:()async{
                final atual=await atualizar();
                if(atual!=null)nomeConfirmacao=venda.nomeClienteRevalidado([atual])??nomeConfirmacao;
                if (!lote.agrupado) {
                  if (atual == null) return 0;
                  if (atual.idCliente != venda.idCliente) {
                    await fluxo.aviso('changed', fluxo.t('changed'), fluxo.t('review'), ['done']);
                    throw const RevisarRecebimento(fechar: true);
                  }
                  lote.vendas[lote.vendas.indexWhere((v)=>v.idRecebimento==atual.idRecebimento)] = atual;
                  venda = atual;
                  return atual.valorAberto;
                }
                final mapa={for(final v in disponiveis)if(v.idCliente==venda.idCliente)v.idRecebimento:v};
                if (lote.itens.any((v)=>v.idRecebimento.startsWith('OS:'))) {
                  final atuais=await LoteVendasService.opcoes(venda.idCliente,validar:true);
                  mapa.addEntries(atuais.map((v)=>MapEntry(v.idRecebimento,v)));
                }
                if(lote.itens.any((v)=>mapa[v.idRecebimento]?.valorAberto!=v.valorAberto)){
                  await fluxo.aviso('balance',fluxo.t('balance'),fluxo.t('review'),['done']);
                  throw const RevisarRecebimento(fechar:true);
                }
                return lote.saldo/100;
              },
              enviar:(sessao)async{
                if(lote.agrupado||resultado.observacao!=null||resultado.troco>0){
                  await LoteVendasService.registrar(lote,resultado.valor,resultado.recebimentos,resultado.observacao,resultado.publicar,resultado.troco);
                  return;
                }
                final idSessaoCaixa=sessao;
                final dataLiquidacao =
                    context.read<LocaleSettingsProvider>().calendarNow;
                if (resultado.total) {
                  await _api.liquidar(
                    idRecebimento: venda.idRecebimento,
                    input: LiquidarVendaNaoLiquidadaInput(
                      codigoTipoRecebimento: resultado.codigoTipoRecebimento,
                      valorRecebido: resultado.valor,
                      itens: venda.itens,
                      recebimentos: resultado.recebimentos,
                      observacao: resultado.observacao ?? observacaoTotalPadrao,
                      referencia:
                          venda.idOperacaoApp.isNotEmpty
                              ? venda.idOperacaoApp
                              : venda.idOperacaoFinanceira,
                      idSessaoCaixa: idSessaoCaixa,
                    ),
                  );
                } else {
                  await _acoesFinanceiras.executarAbatimento(
                    idLancamento: venda.idOperacaoFinanceira,
                    request: AgendaFinanceiraParcialRequest(
                      tipoLiquidacao: 'PARCIAL',
                      dataLiquidacao: dataLiquidacao,
                      valorLiquidado: resultado.valor,
                      formaPagamentoRealizada: resultado.formaPagamentoBackend,
                      recebimentos: resultado.recebimentos,
                      observacoes:
                          resultado.observacao ?? observacaoParcialPadrao,
                      idSessaoCaixa: idSessaoCaixa,
                    ),
                  );
                }
              },
            ),
      );
      if (!mounted || !fluxo.ativo) return;
      if (resultado != null) {
        await fluxo.sucesso(
          nomeConfirmacao,
          resultado.valor,
          resultado.total
              ? 0
              : (fluxo.revisado ?? lote.saldo/100) - resultado.valor,
          [for(final f in resultado.recebimentos)'${f.descricao} · ${fluxo.valor(f.valor)}',if(resultado.troco>0)'${fluxo.t("returned")} · ${fluxo.valor(resultado.troco)}'].join('\n'),
          () async {
            if(lote.protocolo!=null)return LoteVendasService.comprovante(lote.protocolo!);
            final d = await AgendaVendaComprovanteService().gerar(
              venda.idOperacaoApp,
            );
            return AtendimentoTecnicoPdfResponseModel(
              fileName: d.nomeArquivo,
              mimeType: d.mimeType,
              base64: d.arquivoBase64,
              sizeBytes: d.tamanhoBytes,
              generatedAt: d.geradoEm,
            );
          },lote:lote,
        );
      }
      if (fluxo.ativo) await _carregar();
    } catch (_) {
      if (fluxo.ativo)
        await fluxo.aviso('error', fluxo.t('unavailable'), '', [
          'help',
          'done',
        ]);
    } finally {
      atraso.cancel();
      _recebendo = false;
      if (mounted && _verificando != null) setState(() => _verificando = null);
    }
  }

  Future<String?> _buscarIdSessaoCaixaAberta() async {
    final CaixaSessao? sessao = await _caixaApiClient.getSessaoAtual();
    final String? idSessaoCaixa = sessao?.idSessaoCaixa.trim();
    return idSessaoCaixa == null || idSessaoCaixa.isEmpty
        ? null
        : idSessaoCaixa;
  }

  Future<void> _confirmarCancelamentoVenda(VendaNaoLiquidadaModel venda) async {
    if (_processando) return;
    final bool confirmou =
        await showSixWebDialog<bool>(
          context: context,
          builder:
              (BuildContext dialogContext) => AlertDialog(
                title: SixWebAlertTitle(
                  onClose: () => Navigator.of(dialogContext).pop(false),
                  child: Text(
                    context.t(
                      'vendasAReceber.cancelTitle',
                      fallback: 'Cancelar venda em aberto?',
                    ),
                  ),
                ),
                content: Text(
                  '${venda.codigoOperacao.isEmpty ? venda.descricao : context.t('sale.numberLabel').replaceAll('{n}', venda.codigoOperacao)}\n${_formatarValor(venda.valorAberto)}\n\n'
                  '${context.t('vendasAReceber.cancelDescription', fallback: 'Esta ação apaga a operação e devolve os produtos ao estoque quando aplicável.')}',
                ),
                actions: <Widget>[
                  TextButton(
                    onPressed: () => Navigator.of(dialogContext).pop(false),
                    child: Text(context.t('common.back', fallback: 'Voltar')),
                  ),
                  FilledButton(
                    onPressed: () => Navigator.of(dialogContext).pop(true),
                    child: Text(
                      context.t('common.confirm', fallback: 'Confirmar'),
                    ),
                  ),
                ],
              ),
        ) ??
        false;
    if (mounted && confirmou) await _cancelarVendaNaoLiquidada(venda);
  }

  Future<void> _avisarCancelamento(
    VendaNaoLiquidadaModel venda,
    CancelamentoVendaBloqueado? bloqueio,
  ) async {
    final permissoes = context.read<ColaboradorAutorizacoesProvider>();
    final numero = venda.codigoOperacao;
    final identificador = numero.isEmpty ? venda.idOperacaoApp : numero;
    final verHistorico =
        identificador.isNotEmpty && permissoes.podeConsultarVendas;
    final verMovimento = podeAbrirMovimentoDaVenda(bloqueio, permissoes);
    final mensagem = mensagemCancelamentoVenda(
      context,
      bloqueio,
      _formatarValor,
      incluirResumo: false,
    );
    final opcoes =
        bloqueio != null && permissoes.podeEstornarRecebimentos
            ? rotulosParaEstorno(bloqueio, venda, _formatarValor, _formatarData)
            : const <String, String>{};
    final escolher = context
        .t('receipt.select')
        .replaceAll('{count}', opcoes.length.toString());
    final acao = await showSixWebDialog<String>(
      context: context,
      builder:
          (dialog) => SixWebSaleCancellationBlockedDialog(
            closed: bloqueio?.situacao == 'FECHADO',
            sale: numero,
            desk: bloqueio?.nomeCaixa,
            received:
                bloqueio?.recebido == null
                    ? null
                    : _formatarValor(bloqueio!.recebido!),
            outstanding:
                bloqueio?.saldo == null
                    ? null
                    : _formatarValor(bloqueio!.saldo!),
            message: mensagem,
            actions: [
              if (verHistorico && (opcoes.isNotEmpty || verMovimento))
                TextButton(
                  onPressed: () => Navigator.pop(dialog, 'historico'),
                  child: Text(context.t('sale.history')),
                ),
              if (opcoes.length == 1)
                FilledButton(
                  onPressed: () => Navigator.pop(dialog, opcoes.keys.single),
                  child: Text(
                    context
                        .t('receipt.review')
                        .replaceAll(
                          '{amount}',
                          _formatarValor(bloqueio!.estornos.single.valor),
                        ),
                  ),
                ),
              if (opcoes.length > 1)
                SeletorEstornoWeb(
                  opcoes: opcoes,
                  escolher: escolher,
                  onSelected: (id) => Navigator.pop(dialog, id),
                ),
              if (verHistorico && opcoes.isEmpty && !verMovimento)
                FilledButton.icon(
                  icon: const Icon(Icons.history_rounded),
                  onPressed: () => Navigator.pop(dialog, 'historico'),
                  label: Text(context.t('sale.history')),
                ),
              if (verMovimento)
                FilledButton(
                  onPressed: () => Navigator.pop(dialog, 'movimento'),
                  child: Text(context.t('sale.movement')),
                ),
            ],
          ),
    );
    if (!mounted) return;
    if (acao != null &&
        bloqueio?.estornos.any((opcao) => opcao.movimento == acao) == true) {
      if (await revisarEstornoWeb(context, acao, numero) && mounted) {
        await _carregar();
      }
    } else if (acao == 'historico') {
      await showVendaDetalheWebDialog(
        context: context,
        identificador: identificador,
      );
      if (mounted) await _carregar();
    } else if (acao == 'movimento') {
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          builder:
              (_) => OperacoesCaixaWebPage(
                idCaixaInicial: bloqueio!.idCaixa,
                idMovimentoInicial: bloqueio.idMovimento,
              ),
        ),
      );
    }
  }

  Future<void> _cancelarVendaNaoLiquidada(VendaNaoLiquidadaModel venda) async {
    if (_processando) return;
    setState(() => _processando = true);
    try {
      await _api.cancelar(idRecebimento: venda.idRecebimento);
      if (!mounted) return;
      await _mostrarAviso(
        context.t(
          'vendasAReceber.saleCancelled',
          fallback: 'Venda em aberto cancelada.',
        ),
      );
      if (mounted) await _carregar();
    } catch (e) {
      if (!mounted) return;
      final bloqueio = e is VendaNaoLiquidadaApiException ? e.bloqueio : null;
      await _avisarCancelamento(venda, bloqueio);
      if (mounted && bloqueio != null) await _carregar();
    } finally {
      if (mounted) setState(() => _processando = false);
    }
  }

  Future<void> _mostrarAviso(String titulo, {String? mensagem}) async {
    await showSixWebDialog<void>(
      context: context,
      builder:
          (dialogContext) => AlertDialog(
            scrollable: true,
            icon: Image.asset(
              'assets/images/atendimento mobile/acao-operacoes-caixa.webp',
              height: 88,
              excludeFromSemantics: true,
            ),
            title: Text(titulo),
            content: mensagem == null ? null : Text(mensagem),
            actions: [
              FilledButton(
                onPressed: () => Navigator.of(dialogContext).pop(),
                child: Text(dialogContext.t('common.close')),
              ),
            ],
          ),
    );
  }

  @override
  Widget build(BuildContext context) {
    context.watch<LocaleSettingsProvider>();
    final WebThemeTokens tokens = WebThemeTokens.of(context);
    return Material(
      color: tokens.workspaceBackground,
      child: SafeArea(
        child: Stack(
          children: <Widget>[
            Column(children: <Widget>[
              _header(),
              Padding(padding: const EdgeInsets.only(top: 12), child: _abas()),
              Expanded(child: _body()),
            ]),
            if (_processando)
              Positioned.fill(
                child: _VendasAReceberProcessingOverlay(
                  title: context.t(
                    'vendasAReceber.processingTitle',
                    fallback: 'Processando recebimento',
                  ),
                  subtitle: context.t(
                    'vendasAReceber.processingSubtitle',
                    fallback:
                        'Aguarde enquanto a operação financeira é sincronizada.',
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _header() {
    return SixWebDashboardHeader(
      icon: Icons.point_of_sale_outlined,
      title: context.t('vendasAReceber.title', fallback: 'Vendas a receber'),
      subtitle: context.t(
        'vendasAReceber.subtitle',
        fallback:
            'Acompanhe vendas em aberto, vencimentos e recebimentos pendentes.',
      ),
      actions: <Widget>[
        OutlinedButton.icon(
          onPressed: _loading || _processando ? null : _carregar,
          icon: const Icon(Icons.refresh_rounded),
          label: Text(context.t('common.refresh', fallback: 'Atualizar')),
          style: SixWebActionStyles.secondary(context),
        ),
      ],
      onBack: () => Navigator.of(context).pop(),
    );
  }

  Widget _body() {
    if (_loading) return _loadingBody();
    if (_erro != null) {
      return _estado(
        Icons.error_outline,
        context.t(
          'common.unableToLoad',
          fallback: 'Não foi possível carregar.',
        ),
        _erro!,
      );
    }

    final List<VendaNaoLiquidadaModel> vendas = _verPerdas ? _vendas : _vendasFiltradas;
    return RefreshIndicator(
      onRefresh: _carregar,
      child: LayoutBuilder(
        builder: (BuildContext context, BoxConstraints constraints) {
          return ListView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(24, 24, 24, 28),
            children: <Widget>[
              Center(
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: constraints.maxWidth >= 1480 ? 1380 : 1260,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      if (!_verPerdas) SixWebEntry(order: 0, child: _filtrosData(vendas)),
                      const SizedBox(height: 16),
                      SixWebEntry(order: 1, child: _lista(vendas)),
                    ],
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _filtrosData(List<VendaNaoLiquidadaModel> vendas) {
    final hoje = _inicioDoDia(
      context.read<LocaleSettingsProvider>().calendarNow,
    );
    double total = 0;
    double proximosDias = 0;
    int vencidas = 0;
    int vencemHoje = 0;
    final ate = DateTime(hoje.year, hoje.month, hoje.day + 7);
    for (final venda in vendas) {
      total += venda.valorAberto;
      final data = venda.dataVencimento;
      if (data == null) continue;
      final dia = _inicioDoDia(data);
      if (dia.isBefore(hoje)) {
        vencidas++;
      } else if (dia == hoje) {
        vencemHoje++;
      } else if (!dia.isAfter(ate)) {
        proximosDias += venda.valorAberto;
      }
    }
    final periodo = _periodo;
    return SixWebSectionCard(
      title: context.t('receivables.period'),
      icon: Icons.date_range_outlined,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 6,
            children: [
              ChoiceChip(
                label: Text(context.t('receivables.all')),
                selected: periodo == null,
                onSelected: (_) => _aplicarPeriodo(null),
              ),
              ChoiceChip(
                label: Text(context.t('receivables.today')),
                selected: _hojeSelecionado,
                onSelected:
                    (_) => _aplicarPeriodo(
                      DateTimeRange(start: hoje, end: hoje),
                      hoje: true,
                    ),
              ),
              ChoiceChip(
                label: Text(
                  periodo == null || _hojeSelecionado
                      ? context.t('receivables.custom')
                      : '${_formatarDataDia(periodo.start)} – ${_formatarDataDia(periodo.end)}',
                ),
                selected: periodo != null && !_hojeSelecionado,
                onSelected: (_) => _personalizar(),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 10,
            runSpacing: 8,
            children: [
              _inlineInfo(
                context.t('receivables.total'),
                _formatarValor(total),
                emphasis: WebThemeTokens.of(context).success,
              ),
              _inlineInfo(
                context.t('receivables.overdue'),
                vencidas.toString(),
              ),
              _inlineInfo(
                context.t('receivables.dueToday'),
                vencemHoje.toString(),
              ),
              _inlineInfo(
                context.t('receivables.week'),
                _formatarValor(proximosDias),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _lista(List<VendaNaoLiquidadaModel> vendas) {
    final paginas = (vendas.length / _porPagina).ceil();
    final pagina = paginas == 0 ? 0 : _pagina.clamp(0, paginas - 1);
    final local = MaterialLocalizations.of(context);
    return SixWebSectionCard(
      title: context.t(_verPerdas ? 'loss.view' : 'receivables.list'),
      icon: Icons.receipt_long_outlined,
      trailing: Text(
        context
            .t(vendas.length == 1 ? 'receivables.one' : 'receivables.many')
            .replaceAll('{n}', vendas.length.toString()),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final wide = constraints.maxWidth >= 900;
          return Column(
            children: [
              if (wide && vendas.isNotEmpty)
                ColoredBox(
                  color: WebThemeTokens.of(context).surfaceMuted,
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 10),
                    child: _colunas([
                      for (final key in _verPerdas ? [
                        'receivables.sale','loss.date','common.customer','loss.reason','loss.balance',
                      ] : [
                        'receivables.sale',
                        'receivables.due',
                        'common.customer',
                        'receivables.seller',
                        'receivables.status',
                        'receivables.balance',
                      ])
                        Text(
                          context.t(key),
                          style: Theme.of(context).textTheme.labelMedium,
                        ),
                    ], const SizedBox.shrink()),
                  ),
                ),
              if (vendas.isEmpty)
                if (_verPerdas) Padding(padding: const EdgeInsets.all(16), child: Text(context.t('loss.empty'))) else _empty(),
              for (final venda in vendas
                  .skip(pagina * _porPagina)
                  .take(_porPagina)) ...[
                if (_verPerdas) _linhaPerda(venda, wide) else _linha(venda, wide),
                const Divider(height: 1),
              ],
              if (vendas.isNotEmpty)
                Wrap(
                  alignment: WrapAlignment.end,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  spacing: 8,
                  children: [
                    Text(local.rowsPerPageTitle),
                    DropdownButton<int>(
                      value: _porPagina,
                      items:
                          [10, 25, 50]
                              .map(
                                (n) => DropdownMenuItem(
                                  value: n,
                                  child: Text('$n'),
                                ),
                              )
                              .toList(),
                      onChanged: (n) {
                        if (n != null) {
                          setState(() {
                            _porPagina = n;
                            _pagina = 0;
                          });
                        }
                      },
                    ),
                    Text('${pagina + 1} / $paginas'),
                    IconButton(
                      tooltip: local.previousPageTooltip,
                      icon: const Icon(Icons.chevron_left),
                      onPressed:
                          pagina == 0
                              ? null
                              : () => setState(() => _pagina = pagina - 1),
                    ),
                    IconButton(
                      tooltip: local.nextPageTooltip,
                      icon: const Icon(Icons.chevron_right),
                      onPressed:
                          pagina + 1 >= paginas
                              ? null
                              : () => setState(() => _pagina = pagina + 1),
                    ),
                  ],
                ),
            ],
          );
        },
      ),
    );
  }

  Widget _colunas(List<Widget> cells, Widget indicador) => Row(
    children: [
      for (var i = 0; i < cells.length; i++)
        Expanded(
          flex: [4, 3, 4, 2, 2, 3][i],
          child: Align(
            alignment: i == cells.length - 1 ? Alignment.centerRight : Alignment.centerLeft,
            child: cells[i],
          ),
        ),
      SizedBox(width: 32, child: indicador),
    ],
  );

  Future<void> _registrarPerda(VendaNaoLiquidadaModel v) async {
    if (await alterarPerdaWeb(context,v.idRecebimento,'REGISTRAR_PERDA',v.valorAberto,v.codigoOperacao) && mounted) await _carregar();
  }

  Widget _linhaPerda(VendaNaoLiquidadaModel v, bool wide) {
    final permissoes = context.watch<ColaboradorAutorizacoesProvider?>();
    final cliente = v.nomeCliente.isEmpty
        ? context.t('devolucao.mobile.unidentifiedCustomer')
        : v.nomeCliente;
    final valores = [
      v.codigoOperacao.isEmpty
          ? Text(context.t('receivables.sale'))
          : NumeroVendaCopiavel(v.codigoOperacao),
      Text(v.dataPerda == null ? '—' : _formatarDataDia(v.dataPerda!)),
      Text(cliente),
      Text(v.motivoPerda),
      Text(_formatarValor(v.saldoPerda)),
    ];
    final acoes = permissoes?.podeGerenciarPerdaDe(v.idColaboradorCriacao) != true
        ? const SizedBox.shrink()
        : MenuAnchor(
            builder: (context, controller, _) => IconButton(
              tooltip: MaterialLocalizations.of(context).showMenuTooltip,
              icon: const Icon(Icons.more_vert),
              onPressed: () =>
                  controller.isOpen ? controller.close() : controller.open(),
            ),
            menuChildren: [
              if (permissoes?.podeReceberDe(v.idColaboradorCriacao) == true)
                MenuItemButton(
                  onPressed: () => _agirSobrePerda(v, 'RECUPERAR_PERDA'),
                  child: Text(context.t('loss.RECUPERAR_PERDA')),
                ),
              MenuItemButton(
                onPressed: () => _agirSobrePerda(v, 'REABRIR_COBRANCA'),
                child: Text(context.t('loss.REABRIR_COBRANCA')),
              ),
            ],
          );
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: wide
          ? _colunas(valores, acoes)
          : ListTile(
              title: valores.first,
              subtitle: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: valores.skip(1).toList(),
              ),
              trailing: acoes,
            ),
    );
  }

  Widget _linha(VendaNaoLiquidadaModel v, bool wide) {
    final permissoes = context.watch<ColaboradorAutorizacoesProvider?>();
    final id = v.codigoOperacao.isEmpty ? v.idOperacaoApp : v.codigoOperacao;
    final podeConsultar =
        permissoes?.podeConsultarVendas == true && id.isNotEmpty;

    final numero =
        v.codigoOperacao.isEmpty
            ? Text(context.t('receivables.sale'))
            : NumeroVendaCopiavel(v.codigoOperacao);
    final cliente = Text(
      v.nomeCliente.isEmpty
          ? context.t('devolucao.mobile.unidentifiedCustomer')
          : v.nomeCliente,
      maxLines: 2,
      overflow: TextOverflow.ellipsis,
    );
    final prazo = Text(
      v.dataVencimento == null
          ? context.t('receivables.noDate')
          : _formatarDataDia(v.dataVencimento!),
    );
    final status = _chip(
      Icons.payments_outlined,
      context.t(
        v.parcialmenteRecebida ? 'receivables.partial' : 'receivables.open',
      ),
    );
    final saldo = Text(
      _formatarValor(v.valorAberto),
      style: Theme.of(context).textTheme.titleSmall,
    );
    final acoes = MenuAnchor(
      builder: (context, controller, _) => IconButton(
        tooltip: MaterialLocalizations.of(context).showMenuTooltip,
        icon: _verificando==v.idRecebimento?Tooltip(message:context.t('receiptFlow.wait'),child:const SizedBox.square(dimension:20,child:CircularProgressIndicator(strokeWidth:2))):const Icon(Icons.more_vert),
        onPressed: () => controller.isOpen ? controller.close() : controller.open(),
      ),
      menuChildren: [
        MenuItemButton(
          onPressed: permissoes?.podeReceberDe(v.idColaboradorCriacao) == true
              ? () => _receberVenda(v) : null,
          child: Text(context.t('vendasAReceber.receive', fallback: 'Receber')),
        ),
        if (v.permitePerda && permissoes?.podeGerenciarPerdaDe(v.idColaboradorCriacao) == true)
          MenuItemButton(
            onPressed: () => _registrarPerda(v),
            child: Text(context.t('loss.REGISTRAR_PERDA')),
          ),
        if (widget.onAbrirNoPdv != null && v.permiteRevisao &&
            permissoes?.podeRegistrarVendaPdv == true)
          MenuItemButton(
            onPressed: () => widget.onAbrirNoPdv!(v),
            child: Text(context.t('sale.resume.edit')),
          ),
        MenuItemButton(
          onPressed: () => _confirmarCancelamentoVenda(v),
          child: Text(context.t('vendasNaoLiquidadas.cancelarVenda', fallback: 'Cancelar venda')),
        ),
      ],
    );
    return InkWell(
      onTap:
          podeConsultar
              ? () => showVendaDetalheWebDialog(
                context: context,
                identificador: id,
                onEstorno: _carregar,
              )
              : null,
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8),
        child:
            wide
                ? _colunas([
                  numero,
                  prazo,
                  cliente,
                  Text(v.nomeColaboradorCriacao),
                  status,
                  saldo,
                ], acoes)
                : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Align(
                            alignment: Alignment.centerLeft,
                            child: numero,
                          ),
                        ),
                        saldo,
                        acoes,
                      ],
                    ),
                    cliente,
                    Wrap(spacing: 8, children: [prazo, status]),
                  ],
                ),
      ),
    );
  }

  Widget _empty() {
    return SixWebNoData(
      text: context.t(
        'vendasAReceber.emptyMessage',
        fallback: 'Nenhuma venda em aberto para o período selecionado.',
      ),
      height: 180,
    );
  }

  Widget _estado(IconData icon, String titulo, String mensagem) {
    final ThemeData theme = Theme.of(context);
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            _icon(icon, size: 76),
            const SizedBox(height: 18),
            Text(
              titulo,
              textAlign: TextAlign.center,
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              mensagem,
              textAlign: TextAlign.center,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
                height: 1.4,
              ),
            ),
            const SizedBox(height: 18),
            OutlinedButton.icon(
              onPressed: _carregar,
              icon: const Icon(Icons.refresh_rounded),
              label: Text(context.t('common.refresh', fallback: 'Atualizar')),
              style: SixWebActionStyles.secondary(context),
            ),
          ],
        ),
      ),
    );
  }

  Widget _loadingBody() {
    return ListView(
      padding: const EdgeInsets.fromLTRB(24, 24, 24, 28),
      children: <Widget>[
        Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1260),
            child: Column(
              children: <Widget>[
                SixBackendLoading(
                  presentation: SixBackendLoadingPresentation.updateBanner,
                  title: context.t(
                    'vendasAReceber.loadingTitle',
                    fallback: 'Carregando vendas em aberto',
                  ),
                  subtitle: context.t(
                    'vendasAReceber.loadingSubtitle',
                    fallback: 'Buscando recebimentos pendentes no backend.',
                  ),
                  animation: SixBackendLoadingAnimation.skeletonPulse,
                  leadingIcon: Icons.cloud_sync_outlined,
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }

  Widget _icon(IconData icon, {double size = 50}) {
    final WebThemeTokens tokens = WebThemeTokens.of(context);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: tokens.info.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(size >= 48 ? 18 : 14),
      ),
      child: Icon(icon, color: tokens.info, size: size >= 48 ? 24 : 20),
    );
  }

  Widget _chip(IconData icon, String label) {
    final ThemeData theme = Theme.of(context);
    final WebThemeTokens tokens = WebThemeTokens.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
      decoration: BoxDecoration(
        color: tokens.inputBackground,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: tokens.cardBorder),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(icon, size: 14, color: tokens.secondaryText),
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.labelSmall?.copyWith(
                color: tokens.secondaryText,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ],
      ),
    );
  }

  DateTime _inicioDoDia(DateTime data) =>
      DateTime(data.year, data.month, data.day);
  String _formatarValor(double valor) =>
      context.read<LocaleSettingsProvider>().formatCurrency(valor);

  String _formatarData(DateTime? data) {
    if (data == null) return context.t('common.noDate', fallback: 'Sem data');
    final LocaleSettingsProvider locale =
        context.read<LocaleSettingsProvider>();
    return '${locale.formatDate(data)} ${locale.formatTime(data)}';
  }

  String _formatarDataDia(DateTime data) =>
      context.read<LocaleSettingsProvider>().formatDate(data);

  Widget _inlineInfo(String label, String value, {Color? emphasis}) {
    final ThemeData theme = Theme.of(context);
    final WebThemeTokens tokens = WebThemeTokens.of(context);
    return Container(
      constraints: const BoxConstraints(minWidth: 150, maxWidth: 260),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: tokens.cardBackground,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: tokens.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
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
          const SizedBox(height: 4),
          Text(
            value,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.titleMedium?.copyWith(
              color: emphasis ?? tokens.primaryText,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }
}

class _VendasAReceberProcessingOverlay extends StatelessWidget {
  const _VendasAReceberProcessingOverlay({
    required this.title,
    required this.subtitle,
  });

  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final WebThemeTokens tokens = WebThemeTokens.of(context);
    final Color accent = theme.colorScheme.primary;

    return IgnorePointer(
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
                          child: SizedBox(
                            width: 20,
                            height: 20,
                            child: CircularProgressIndicator(
                              strokeWidth: 2.4,
                              valueColor: AlwaysStoppedAnimation<Color>(accent),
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
