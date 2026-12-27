import 'package:sixpos/core/utils/limite_entrada.dart';
import 'package:sixpos/presentation/components/nomes_atuais.dart';
import '../../core/services/connection_monitor.dart';
import '../../core/utils/numero_publico.dart';
import 'dart:math';

import '../components/numero_venda_input.dart';

import 'consulta_vendas_web_page.dart';

import 'package:flutter/material.dart';
import '../theme/six_web_action_styles.dart';
import 'package:provider/provider.dart';

import '../../data/models/caixa_models.dart';
import '../../data/models/devolucao_produto_models.dart';
import '../../data/models/produto_model.dart';
import '../../data/models/web_header_assets_model.dart';
import '../../data/services/devolucao_produto/devolucao_produto_api_client.dart';
import '../../domain/services/devolucao_produto/devolucao_produto_service.dart';
import '../../providers/locale_settings_provider.dart';
import '../../l10n/six_i18n.dart';
import '../components/six_visual_asset_shimmer.dart';
import '../components/web_dashboard_widgets.dart' show SixWebLoadingBlock;
import '../components/web/six_managed_web_hero.dart';
import '../components/web/six_web_operational_texts.dart';
import '../layouts/six_web_page_shell.dart';
import '../theme/web_theme_tokens.dart';

class DevolucoesProdutosJornada extends StatefulWidget {
  const DevolucoesProdutosJornada({
    super.key,
    required this.web,
    this.scrollController,
    this.padding,
    this.service,
  });

  final bool web;
  final ScrollController? scrollController;
  final EdgeInsetsGeometry? padding;
  final DevolucaoProdutoService? service;

  @override
  State<DevolucoesProdutosJornada> createState() =>
      _DevolucoesProdutosJornadaState();
}

class _DevolucoesProdutosJornadaState extends State<DevolucoesProdutosJornada> with NomesAtuais<DevolucoesProdutosJornada> {
  @override
  Future<void> atualizarNomes(CadastroAlterado tipo) async {
    if (tipo == CadastroAlterado.colaborador || _salvando) return;
    final anterior = _venda;
    final numero = _identificadorController.text.trim();
    await _recarregarRecentes();
    if (!mounted || anterior == null || !identical(_venda, anterior) || _salvando) return;
    final atual = await _service.localizarVenda(numero);
    if (mounted && identical(_venda, anterior) && anterior.idOperacao == atual.idOperacao &&
        anterior.idCliente == atual.idCliente && atual.nomeCliente.trim().isNotEmpty) {
      setState(() => _nomeAtual = (anterior, atual.nomeCliente.trim()));
    }
  }

  final TextEditingController _identificadorController =
      TextEditingController();
  final TextEditingController _observacoesController = TextEditingController();

  late final DevolucaoProdutoService _service;

  (VendaElegivelDevolucao, String)? _nomeAtual;
  VendaElegivelDevolucao? _venda;
  TipoDevolucaoProduto _tipo = TipoDevolucaoProduto.devolucao;
  final Map<String, _ItemDevolucaoEdicao> _itens =
      <String, _ItemDevolucaoEdicao>{};
  final Map<String, _ItemTrocaEdicao> _itensTroca =
      <String, _ItemTrocaEdicao>{};

  List<ProdutoModel> _produtosTroca = <ProdutoModel>[];
  List<TiposRecebimento> _tiposAcerto = <TiposRecebimento>[];
  List<DevolucaoProdutoResponse> _recentes = <DevolucaoProdutoResponse>[];

  String? _produtoTrocaSelecionadoId;
  String? _codigoTipoRecebimento;
  String? _chaveIdempotenciaAtual;
  final FocusNode _buscaFocus = FocusNode();
  VendaComRecebimentoPendente? _pendente;
  bool _naoEncontrada = false;
  bool _numeroInvalido = false;
  String? _erro;
  DevolucaoProdutoResponse? _resultado;

  bool _carregandoRecentes = true;
  int _consultaRecentes = 0;
  String? _erroRecentes;
  bool _carregandoApoio = true;
  bool _buscandoVenda = false;
  bool _salvando = false;

  @override
  void initState() {
    super.initState();
    ConnectionMonitor.instance.recovered.addListener(_atualizarTela);
    _service = widget.service ?? DevolucaoProdutoService();
    _atualizarTela();
  }

  @override
  void dispose() {
    ConnectionMonitor.instance.recovered.removeListener(_atualizarTela);
    _buscaFocus.dispose();
    _identificadorController.dispose();
    _observacoesController.dispose();
    _descartarEditores();
    super.dispose();
  }

  Future<void> _atualizarTela() async {
    await Future.wait([_carregarApoio(), _recarregarRecentes()]);
  }

  Future<void> _carregarApoio() async {
    if (mounted) {
      setState(() {
        _carregandoApoio = true;
        _erro = null;
      });
    }

    try {
      final List<dynamic> resultados =
          await Future.wait<dynamic>(<Future<dynamic>>[
            _service.listarProdutosParaTroca(),
            _service.listarTiposDeAcertoImediato(),
          ]);
      if (!mounted) return;
      setState(() {
        _produtosTroca = resultados[0] as List<ProdutoModel>;
        _tiposAcerto = resultados[1] as List<TiposRecebimento>;
        if (_tiposAcerto.isNotEmpty && _codigoTipoRecebimento == null) {
          _codigoTipoRecebimento = _tiposAcerto.first.codigoTipo;
        }
      });
    } catch (error) {
      if (!mounted) return;
      setState(() => _erro = _mensagemErro(error));
    } finally {
      if (mounted) setState(() => _carregandoApoio = false);
    }
  }

  void _limparNumero() {
    _identificadorController.clear();
    _atualizarNumero();
    _buscaFocus.requestFocus();
  }

  void _atualizarNumero() {
    setState(() {
      _numeroInvalido = false;
      _naoEncontrada = false;
      _pendente = null;
      if (_venda != null) {
        _venda = null;
        _descartarEditores();
        _observacoesController.clear();
        _chaveIdempotenciaAtual = null;
      }
    });
  }

  Future<void> _buscarVenda() async {
    if (_buscandoVenda || _salvando) return;
    FocusScope.of(context).unfocus();
    final String identificador = _identificadorController.text.trim();
    if (!NumeroVendaInput.valido(identificador)) {
      setState(() => _numeroInvalido = true);
      _buscaFocus.requestFocus();
      return;
    }

    setState(() {
      _buscandoVenda = true;
      _pendente = null;
      _naoEncontrada = false;
      _venda = null;
      _erro = null;
      _resultado = null;
    });

    try {
      final VendaElegivelDevolucao venda = await _service.localizarVenda(
        identificador,
      );
      if (!mounted) return;
      _descartarEditores();
      setState(() {
        _venda = venda;
        _tipo = TipoDevolucaoProduto.devolucao;
        _chaveIdempotenciaAtual = null;
        _itensTroca.clear();
        for (final ItemVendaElegivelDevolucao item in venda.itens) {
          if (item.quantidadeDisponivel <= 0) continue;
          _itens[item.idItemVenda] = _ItemDevolucaoEdicao(item);
        }
      });
    } catch (error) {
      if (!mounted) return;
      setState(() {
        if (error is VendaComRecebimentoPendente) {
          _pendente = error;
        } else if (error is DevolucaoProdutoApiException &&
            error.statusCode == 404 && error.codigo == 'DEV_001') {
          _naoEncontrada = true;
        } else {
          _erro = _mensagemErro(error);
        }
      });
    } finally {
      if (mounted) setState(() => _buscandoVenda = false);
    }
  }

  Future<void> _registrar() async {
    FocusScope.of(context).unfocus();
    final VendaElegivelDevolucao? venda = _venda;
    if (venda == null) return;

    final List<ItemDevolvidoRequest> devolvidos = <ItemDevolvidoRequest>[];
    for (final _ItemDevolucaoEdicao edicao in _itens.values) {
      if (!edicao.selecionado) continue;
      final double? quantidade = _numero(edicao.quantidadeController.text);
      if (quantidade == null || quantidade <= 0) {
        _mostrarMensagem(
          'Informe uma quantidade válida para ${edicao.item.nomeProduto}.',
        );
        return;
      }
      if (quantidade - edicao.item.quantidadeDisponivel > 0.0001) {
        _mostrarMensagem(
          'A quantidade de ${edicao.item.nomeProduto} supera o saldo devolvível.',
        );
        return;
      }
      final String motivo = edicao.motivoController.text.trim();
      if (motivo.isEmpty) {
        _mostrarMensagem(
          'Informe o motivo da devolução de ${edicao.item.nomeProduto}.',
        );
        return;
      }
      devolvidos.add(
        ItemDevolvidoRequest(
          idItemVenda: edicao.item.idItemVenda,
          quantidade: quantidade,
          motivo: motivo,
          condicao: edicao.condicao,
          retornarAoEstoque: edicao.retornarAoEstoque,
        ),
      );
    }

    if (devolvidos.isEmpty) {
      _mostrarMensagem('Selecione pelo menos um produto para devolver.');
      return;
    }

    final List<ItemTrocaRequest> trocas = <ItemTrocaRequest>[];
    if (_tipo == TipoDevolucaoProduto.troca) {
      for (final _ItemTrocaEdicao edicao in _itensTroca.values) {
        final double? quantidade = _numero(edicao.quantidadeController.text);
        if (quantidade == null || quantidade <= 0) {
          _mostrarMensagem(
            'Informe uma quantidade válida para ${edicao.produto.nomeProduto}.',
          );
          return;
        }
        trocas.add(
          ItemTrocaRequest(
            idProduto: edicao.produto.id!,
            quantidade: quantidade,
          ),
        );
      }
      if (trocas.isEmpty) {
        _mostrarMensagem('Adicione pelo menos um produto para a troca.');
        return;
      }
    }

    final double saldo = _saldoFinanceiro;
    if (saldo.abs() > 0.009 &&
        (_codigoTipoRecebimento == null ||
            _codigoTipoRecebimento!.trim().isEmpty)) {
      _mostrarMensagem('Selecione a forma usada no acerto da diferença.');
      return;
    }

    final String chave = _chaveIdempotenciaAtual ?? _novaChaveIdempotencia();
    _chaveIdempotenciaAtual = chave;

    setState(() {
      _salvando = true;
      _erro = null;
    });

    try {
      final DevolucaoProdutoResponse resultado = await _service.registrar(
        RegistrarDevolucaoProdutoRequest(
          chaveIdempotencia: chave,
          identificadorVenda: venda.idOperacao,
          tipo: _tipo,
          itensDevolvidos: devolvidos,
          itensTroca: trocas,
          codigoTipoRecebimento:
              saldo.abs() > 0.009 ? _codigoTipoRecebimento : null,
          observacoes: _observacoesController.text,
        ),
      );
      if (!mounted) return;

      _descartarEditores();
      setState(() {
        _resultado = resultado;
        _venda = null;
        _identificadorController.clear();
        _observacoesController.clear();
        _itensTroca.clear();
        _chaveIdempotenciaAtual = null;
      });
      await _recarregarRecentes();
      if (!mounted) return;
      _mostrarMensagem(
        'Operação ${resultado.codigoDevolucao} concluída com sucesso.',
        sucesso: true,
      );
    } catch (error) {
      if (!mounted) return;
      setState(() => _erro = _mensagemErro(error));
    } finally {
      if (mounted) setState(() => _salvando = false);
    }
  }

  Future<void> _recarregarRecentes() async {
    final consulta = ++_consultaRecentes;
    setState(() {
      _carregandoRecentes = true;
      _erroRecentes = null;
    });
    try {
      final List<DevolucaoProdutoResponse> recentes =
          await _service.listarRecentes();
      if (mounted && consulta == _consultaRecentes) {
        setState(() => _recentes = recentes);
      }
    } catch (error) {
      if (mounted && consulta == _consultaRecentes) {
        setState(() => _erroRecentes = _mensagemErro(error));
      }
    } finally {
      if (mounted && consulta == _consultaRecentes) {
        setState(() => _carregandoRecentes = false);
      }
    }
  }

  void _descartarEditores() {
    for (final _ItemDevolucaoEdicao item in _itens.values) {
      item.dispose();
    }
    for (final _ItemTrocaEdicao item in _itensTroca.values) {
      item.dispose();
    }
    _itens.clear();
    _itensTroca.clear();
  }

  void _invalidarChave() {
    _chaveIdempotenciaAtual = null;
    _resultado = null;
  }

  void _adicionarProdutoTroca() {
    final String? id = _produtoTrocaSelecionadoId;
    if (id == null || id.isEmpty) return;
    final ProdutoModel? produto = _produtoPorId(id);
    if (produto == null) return;

    setState(() {
      _invalidarChave();
      final _ItemTrocaEdicao? existente = _itensTroca[id];
      if (existente == null) {
        _itensTroca[id] = _ItemTrocaEdicao(produto);
      } else {
        final double quantidade =
            _numero(existente.quantidadeController.text) ?? 0;
        existente.quantidadeController.text = _quantidadeTexto(quantidade + 1);
      }
      _produtoTrocaSelecionadoId = null;
    });
  }

  ProdutoModel? _produtoPorId(String id) {
    for (final ProdutoModel produto in _produtosTroca) {
      if (produto.id == id) return produto;
    }
    return null;
  }

  double get _totalDevolvido {
    double total = 0;
    for (final _ItemDevolucaoEdicao edicao in _itens.values) {
      if (!edicao.selecionado) continue;
      total +=
          (_numero(edicao.quantidadeController.text) ?? 0) *
          edicao.item.valorUnitario;
    }
    return total;
  }

  double get _totalTroca {
    if (_tipo != TipoDevolucaoProduto.troca) return 0;
    double total = 0;
    for (final _ItemTrocaEdicao edicao in _itensTroca.values) {
      total +=
          (_numero(edicao.quantidadeController.text) ?? 0) *
          edicao.produto.precoVenda;
    }
    return total;
  }

  double get _saldoFinanceiro => _totalTroca - _totalDevolvido;

  String _novaChaveIdempotencia() {
    final int aleatorio = Random.secure().nextInt(0x7fffffff);
    return 'dev-${DateTime.now().microsecondsSinceEpoch}-$aleatorio';
  }

  double? _numero(String value) {
    final String normalizado = value
        .trim()
        .replaceAll('.', '')
        .replaceAll(',', '.');
    if (value.contains('.') && !value.contains(',')) {
      return double.tryParse(value.trim());
    }
    return double.tryParse(normalizado);
  }

  String _quantidadeTexto(double value) {
    if (value == value.roundToDouble()) return value.toInt().toString();
    return value
        .toStringAsFixed(3)
        .replaceFirst(RegExp(r'0+$'), '')
        .replaceFirst(RegExp(r'\.$'), '');
  }

  String _moeda(double value) {
    try {
      return context.read<LocaleSettingsProvider>().formatCurrency(value);
    } catch (_) {
      return value.toStringAsFixed(2);
    }
  }

  String _mensagemErro(Object error) {
    if (error is DevolucaoProdutoApiException) return error.mensagemUsuario;
    if (error is DevolucaoProdutoValidacaoException) return error.mensagem;
    return context.t('link.failure');
  }

  void _mostrarMensagem(String mensagem, {bool sucesso = false}) {
    final ScaffoldMessengerState? messenger = ScaffoldMessenger.maybeOf(
      context,
    );
    final WebThemeTokens? tokens =
        widget.web ? WebThemeTokens.of(context) : null;
    messenger?.hideCurrentSnackBar();
    messenger?.showSnackBar(
      SnackBar(
        content: Text(mensagem),
        behavior: SnackBarBehavior.floating,
        backgroundColor:
            sucesso
                ? tokens?.success ?? Theme.of(context).colorScheme.primary
                : null,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData baseTheme = Theme.of(context);
    final WebThemeTokens? tokens =
        widget.web ? WebThemeTokens.of(context) : null;
    final Color background =
        tokens?.workspaceBackground ?? baseTheme.colorScheme.surface;
    final EdgeInsetsGeometry padding =
        widget.padding ??
        (widget.web
            ? SixWebPageShell.scrollPadding
            : const EdgeInsets.fromLTRB(16, 18, 16, 32));

    final Widget content = ColoredBox(
      color: background,
      child: RefreshIndicator(
        onRefresh: _atualizarTela,
        child: ListView(
          controller: widget.scrollController,
          padding: padding,
          children: <Widget>[
            Center(
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxWidth: widget.web ? double.infinity : 1180,
                ),
                child: Column(
                  crossAxisAlignment:
                      widget.web
                          ? CrossAxisAlignment.stretch
                          : CrossAxisAlignment.start,
                  children: <Widget>[
                    _buildCabecalho(),
                    SizedBox(
                      height:
                          widget.web ? SixWebPageShell.sectionSpacing : 16,
                    ),
                    if (_erro != null) ...<Widget>[
                      _buildErro(),
                      SizedBox(
                        height:
                            widget.web ? SixWebPageShell.sectionSpacing : 16,
                      ),
                    ],
                    if (_resultado != null) ...<Widget>[
                      _buildResultado(),
                      SizedBox(
                        height:
                            widget.web ? SixWebPageShell.sectionSpacing : 16,
                      ),
                    ],
                    _buildBuscaVenda(),
                    if (_pendente != null) ...<Widget>[
                      const SizedBox(height: 12),
                      _buildVendaPendente(_pendente!),
                    ],
                    if (_buscandoVenda) ...<Widget>[
                      SixWebPageShell.sectionGap,
                      _buildSkeleton(height: 100),
                    ] else if (_venda != null) ...<Widget>[
                      SizedBox(
                        height:
                            widget.web ? SixWebPageShell.sectionSpacing : 16,
                      ),
                      _buildResumoVenda(),
                      SizedBox(
                        height:
                            widget.web ? SixWebPageShell.sectionSpacing : 16,
                      ),
                      _buildItensDevolucao(),
                      SizedBox(
                        height:
                            widget.web ? SixWebPageShell.sectionSpacing : 16,
                      ),
                      _buildTipoOperacao(),
                      if (_tipo == TipoDevolucaoProduto.troca) ...<Widget>[
                        SizedBox(
                          height:
                              widget.web
                                  ? SixWebPageShell.sectionSpacing
                                  : 16,
                        ),
                        _buildItensTroca(),
                      ],
                      SizedBox(
                        height:
                            widget.web ? SixWebPageShell.sectionSpacing : 16,
                      ),
                      _buildAcertoFinanceiro(),
                      SizedBox(
                        height:
                            widget.web ? SixWebPageShell.sectionSpacing : 16,
                      ),
                      _buildConfirmacao(),
                    ],
                    SizedBox(
                      height:
                          widget.web ? SixWebPageShell.sectionSpacing : 20,
                    ),
                    _buildRecentes(),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
    if (tokens != null) {
      final theme = WebThemeTokens.applyTo(baseTheme, palette: tokens).copyWith(
        inputDecorationTheme: _buildWebInputDecorationTheme(tokens),
      );
      return SixWebPageShell.scrollable(
        child: SixWebPageScrollArea(child: Theme(data: theme, child: content)),
      );
    }
    return AnimatedTheme(
      data: baseTheme,
      duration: WebThemeTokens.transitionDuration,
      curve: WebThemeTokens.transitionCurve,
      child: content,
    );
  }

  Widget _buildCabecalho() {
    if (widget.web) {
      return SixManagedWebHero(
        page: WebHeaderAssetPage.devolucoes,
        icon: Icons.assignment_return_outlined,
        title: SixWebOperationalTexts.title(
          context,
          WebHeaderAssetPage.devolucoes,
        ),
        subtitle: SixWebOperationalTexts.subtitle(
          context,
          WebHeaderAssetPage.devolucoes,
        ),
      );
    }
    final ThemeData theme = Theme.of(context);
    final WebThemeTokens? tokens =
        widget.web ? WebThemeTokens.of(context) : null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          context.t('web.navigation.operations.returns'),
          style: theme.textTheme.headlineSmall?.copyWith(
            color: tokens?.primaryText,
            fontWeight: FontWeight.w900,
          ),
        ),
        const SizedBox(height: 6),
        Text(
          'Localize a venda, selecione os produtos e conclua estoque e acerto financeiro em uma única jornada.',
          style: theme.textTheme.bodyMedium?.copyWith(
            color: tokens?.secondaryText ?? theme.colorScheme.onSurfaceVariant,
            fontWeight: widget.web ? FontWeight.w600 : null,
          ),
        ),
      ],
    );
  }

  Widget _buildErro() {
    final ThemeData theme = Theme.of(context);
    final WebThemeTokens? tokens =
        widget.web ? WebThemeTokens.of(context) : null;
    return _SectionCard(
      backgroundColor: tokens?.danger.withValues(alpha: 0.10),
      borderColor:
          tokens?.danger.withValues(alpha: 0.26) ??
          theme.colorScheme.error.withValues(alpha: 0.45),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(
            Icons.error_outline_rounded,
            color: tokens?.danger ?? theme.colorScheme.error,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              _erro!,
              style: TextStyle(
                color: tokens?.primaryText ?? theme.colorScheme.error,
                fontWeight: widget.web ? FontWeight.w600 : null,
              ),
            ),
          ),
          IconButton(
            tooltip: context.t('interface.fechar', fallback: 'Fechar'),
            onPressed: () => setState(() => _erro = null),
            color: tokens?.secondaryText,
            icon: const Icon(Icons.close_rounded),
          ),
        ],
      ),
    );
  }

  Widget _buildResultado() {
    final DevolucaoProdutoResponse resultado = _resultado!;
    final ThemeData theme = Theme.of(context);
    final WebThemeTokens? tokens =
        widget.web ? WebThemeTokens.of(context) : null;
    return _SectionCard(
      backgroundColor: tokens?.success.withValues(alpha: 0.10),
      borderColor:
          tokens?.success.withValues(alpha: 0.26) ??
          theme.colorScheme.primary.withValues(alpha: 0.50),
      child: Row(
        children: <Widget>[
          Icon(
            Icons.check_circle_rounded,
            color: tokens?.success ?? theme.colorScheme.primary,
            size: 30,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  context.t('interface.operacaoConcluida', fallback: 'Operação concluída'),
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: tokens?.primaryText,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  '${resultado.codigoDevolucao} • ${resultado.tipo} • ${resultado.status}',
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: tokens?.secondaryText,
                    fontWeight: widget.web ? FontWeight.w600 : null,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildVendaPendente(VendaComRecebimentoPendente pendente) {
    final detalhe = pendente.detalhe;
    final resumo = detalhe?.resumo;
    final numero = resumo?.identificadorPreferencial ?? pendente.numero;
    final reg = context.watch<LocaleSettingsProvider>();
    final titulo = context.t('devolucao.lookup.sale').replaceAll('{number}', numero);
    final subtitulo = [
      if (resumo != null) reg.formatCurrency(resumo.valorTotal),
      if (resumo?.dataOperacao != null) reg.formatDateTime(resumo!.dataOperacao!),
    ].join(' · ');
    return _SectionCard(
      title: titulo,
      subtitle: subtitulo.isEmpty ? null : subtitulo,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _InfoChip(icon: Icons.schedule_outlined, label: context.t('devolucao.lookup.open')),
          const SizedBox(height: 8),
          Text(context.t('devolucao.lookup.explanation')),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              if (detalhe != null)
                FilledButton(
                  onPressed: () => showVendaDetalheWebDialog(
                    context: context,
                    identificador: detalhe.resumo.idOperacao,
                    initialDetail: detalhe,
                  ),
                  child: Text(context.t('devolucao.lookup.view')),
                ),
              TextButton(
                onPressed: _limparNumero,
                child: Text(context.t('devolucao.lookup.another')),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildBuscaVenda() {
    return _SectionCard(
      title: '1. ${context.t("devolucao.mobile.introTitle")}',
      subtitle: context.t('devolucao.lookup.guide'),
      child: LayoutBuilder(
        builder: (BuildContext context, BoxConstraints constraints) {
          final bool empilhar = constraints.maxWidth < 620;
          final Widget campo = TextField(
            controller: _identificadorController,
            focusNode: _buscaFocus,
            readOnly: _buscandoVenda || _salvando,
            onChanged: (_) => _atualizarNumero(),
            keyboardType: TextInputType.number,
            inputFormatters: [NumeroVendaInput.formato],
            style: Theme.of(context).textTheme.bodyMedium,
            textInputAction: TextInputAction.search,
            onSubmitted: (_) => _buscarVenda(),
            decoration: InputDecoration(
              labelText: context.t('devolucao.lookup.number'),
              errorText: _numeroInvalido
                  ? context.t('devolucao.lookup.numberFormat')
                  : _naoEncontrada ? context.t('devolucao.lookup.missing') : null,
              suffixIcon: _identificadorController.text.isEmpty
                  ? null
                  : IconButton(
                      tooltip: context.t('devolucao.lookup.clearNumber'),
                      icon: const Icon(Icons.close_rounded),
                      onPressed: _buscandoVenda || _salvando ? null : _limparNumero,
                    ),
              prefixIcon: Icon(Icons.receipt_long_outlined),
              border: OutlineInputBorder(),
            ),
          );
          final Widget botao = FilledButton.icon(
            style: widget.web ? _webPrimaryButtonStyle(context) : null,
            onPressed: _buscandoVenda || _salvando ? null : _buscarVenda,
            icon:
                _buscandoVenda
                    ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                    : const Icon(Icons.search_rounded),
            label: Text(context.t(_buscandoVenda
                ? 'devolucao.mobile.searching'
                : 'devolucao.mobile.searchSale')),
          );

          if (empilhar) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: <Widget>[campo, const SizedBox(height: 12), botao],
            );
          }
          return Row(
            children: <Widget>[
              SizedBox(width: 300, child: campo),
              const SizedBox(width: 12),
              SizedBox(height: 56, child: botao),
            ],
          );
        },
      ),
    );
  }

  Widget _buildResumoVenda() {
    final VendaElegivelDevolucao venda = _venda!;
    final nomeCliente = identical(_nomeAtual?.$1, venda) ? _nomeAtual!.$2 : venda.nomeCliente;
    return _SectionCard(
      title: 'Venda encontrada',
      child: Wrap(
        spacing: 10,
        runSpacing: 10,
        children: <Widget>[
          _InfoChip(
            icon: Icons.tag_rounded,
            label:
                numeroPublico(venda.codigoOperacao, venda.idOperacao),
          ),
          _InfoChip(
            icon: Icons.person_outline_rounded,
            label:
                nomeCliente.isEmpty
                    ? 'Cliente não identificado'
                    : nomeCliente,
          ),
          _InfoChip(
            icon: Icons.payments_outlined,
            label: _moeda(venda.valorTotalProdutos),
          ),
          _InfoChip(
            icon:
                venda.possuiItensElegiveis
                    ? Icons.check_circle_outline_rounded
                    : Icons.block_rounded,
            label:
                venda.possuiItensElegiveis
                    ? 'Possui itens devolvíveis'
                    : 'Sem saldo devolvível',
          ),
        ],
      ),
    );
  }

  Widget _buildItensDevolucao() {
    return _SectionCard(
      title: '2. Produtos que retornam do cliente',
      subtitle: 'A quantidade disponível já desconta devoluções anteriores.',
      child: Column(
        children: <Widget>[
          for (final _ItemDevolucaoEdicao edicao in _itens.values) ...<Widget>[
            _buildItemDevolucao(edicao),
            if (edicao != _itens.values.last) const Divider(height: 28),
          ],
          if (_itens.isEmpty)
            Padding(
              padding: EdgeInsets.symmetric(vertical: 16),
              child: Text(
                context.t('interface.estaVendaNaoPossuiItensDisponiveisParaDevolucao', fallback: 'Esta venda não possui itens disponíveis para devolução.'),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildItemDevolucao(_ItemDevolucaoEdicao edicao) {
    final ThemeData theme = Theme.of(context);
    final WebThemeTokens? tokens =
        widget.web ? WebThemeTokens.of(context) : null;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 180),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color:
            edicao.selecionado
                ? tokens?.selectedBackground ??
                    theme.colorScheme.primary.withValues(alpha: 0.06)
                : Colors.transparent,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color:
              edicao.selecionado
                  ? tokens?.selectedBorder ??
                      theme.colorScheme.primary.withValues(alpha: 0.28)
                  : tokens?.cardBorder ?? theme.colorScheme.outlineVariant,
        ),
      ),
      child: Column(
        children: <Widget>[
          CheckboxListTile(
            contentPadding: EdgeInsets.zero,
            controlAffinity: ListTileControlAffinity.leading,
            value: edicao.selecionado,
            onChanged: (bool? value) {
              setState(() {
                _invalidarChave();
                edicao.selecionado = value == true;
              });
            },
            title: Text(
              edicao.item.nomeProduto,
              style: const TextStyle(fontWeight: FontWeight.w800),
            ),
            subtitle: Text(
              'Vendido: ${_quantidadeTexto(edicao.item.quantidadeVendida)} • Já devolvido: ${_quantidadeTexto(edicao.item.quantidadeJaDevolvida)} • Disponível: ${_quantidadeTexto(edicao.item.quantidadeDisponivel)} • ${_moeda(edicao.item.valorUnitario)} cada',
            ),
          ),
          if (edicao.selecionado) ...<Widget>[
            const SizedBox(height: 8),
            LayoutBuilder(
              builder: (BuildContext context, BoxConstraints constraints) {
                final bool empilhar = constraints.maxWidth < 720;
                final List<Widget> campos = <Widget>[
                  TextField(
                    inputFormatters: [const LimiteEntrada(LimiteEntrada.quantidade)],
                    controller: edicao.quantidadeController,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    onChanged: (_) => setState(_invalidarChave),
                    decoration: InputDecoration(
                      labelText: context.t('interface.quantidade', fallback: 'Quantidade'),
                      helperText:
                          'Máx. ${_quantidadeTexto(edicao.item.quantidadeDisponivel)}',
                      border: const OutlineInputBorder(),
                    ),
                  ),
                  DropdownButtonFormField<CondicaoProdutoDevolvido>(
                    value: edicao.condicao,
                    decoration: InputDecoration(
                      labelText: context.t('interface.condicaoDoProduto', fallback: 'Condição do produto'),
                      border: OutlineInputBorder(),
                    ),
                    items: CondicaoProdutoDevolvido.values
                        .map(
                          (CondicaoProdutoDevolvido value) =>
                              DropdownMenuItem<CondicaoProdutoDevolvido>(
                                value: value,
                                child: Text(_condicaoLabel(value)),
                              ),
                        )
                        .toList(growable: false),
                    onChanged: (CondicaoProdutoDevolvido? value) {
                      if (value == null) return;
                      setState(() {
                        _invalidarChave();
                        edicao.condicao = value;
                        if (value == CondicaoProdutoDevolvido.comDefeito ||
                            value == CondicaoProdutoDevolvido.avariado) {
                          edicao.retornarAoEstoque = false;
                        }
                      });
                    },
                  ),
                ];
                if (empilhar) {
                  return Column(
                    children: <Widget>[
                      campos[0],
                      const SizedBox(height: 12),
                      campos[1],
                    ],
                  );
                }
                return Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Expanded(child: campos[0]),
                    const SizedBox(width: 12),
                    Expanded(child: campos[1]),
                  ],
                );
              },
            ),
            const SizedBox(height: 12),
            TextField(
              controller: edicao.motivoController,
              onChanged: (_) => _invalidarChave(),
              maxLength: 500,
              minLines: 1,
              maxLines: 3,
              decoration: InputDecoration(
                labelText: context.t('interface.motivoDaDevolucao', fallback: 'Motivo da devolução'),
                border: OutlineInputBorder(),
              ),
            ),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              value: edicao.retornarAoEstoque,
              onChanged: (bool value) {
                setState(() {
                  _invalidarChave();
                  edicao.retornarAoEstoque = value;
                });
              },
              title: Text(context.t('interface.retornarQuantidadeAoEstoque', fallback: 'Retornar quantidade ao estoque')),
              subtitle: Text(
                edicao.retornarAoEstoque
                    ? 'O saldo disponível do produto será recomposto.'
                    : 'A devolução será registrada sem recompor o estoque.',
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildTipoOperacao() {
    final WebThemeTokens? tokens =
        widget.web ? WebThemeTokens.of(context) : null;
    return _SectionCard(
      title: '3. Destino comercial',
      child: Wrap(
        spacing: 12,
        runSpacing: 10,
        children: <Widget>[
          ChoiceChip(
            backgroundColor: tokens?.surfaceMuted,
            selectedColor: tokens?.selectedBackground,
            side: BorderSide(
              color:
                  _tipo == TipoDevolucaoProduto.devolucao
                      ? tokens?.selectedBorder ?? Colors.transparent
                      : tokens?.cardBorder ?? Colors.transparent,
            ),
            selected: _tipo == TipoDevolucaoProduto.devolucao,
            avatar: const Icon(Icons.assignment_return_outlined, size: 18),
            label: Text(context.t('interface.somenteDevolucao', fallback: 'Somente devolução')),
            onSelected: (_) {
              setState(() {
                _invalidarChave();
                _tipo = TipoDevolucaoProduto.devolucao;
              });
            },
          ),
          ChoiceChip(
            backgroundColor: tokens?.surfaceMuted,
            selectedColor: tokens?.selectedBackground,
            side: BorderSide(
              color:
                  _tipo == TipoDevolucaoProduto.troca
                      ? tokens?.selectedBorder ?? Colors.transparent
                      : tokens?.cardBorder ?? Colors.transparent,
            ),
            selected: _tipo == TipoDevolucaoProduto.troca,
            avatar: const Icon(Icons.swap_horiz_rounded, size: 18),
            label: Text(context.t('interface.trocarPorOutrosProdutos', fallback: 'Trocar por outros produtos')),
            onSelected: (_) {
              setState(() {
                _invalidarChave();
                _tipo = TipoDevolucaoProduto.troca;
              });
            },
          ),
        ],
      ),
    );
  }

  Widget _buildItensTroca() {
    final WebThemeTokens? tokens =
        widget.web ? WebThemeTokens.of(context) : null;
    final Set<String> idsAdicionados = _itensTroca.keys.toSet();
    final List<ProdutoModel> disponiveis = _produtosTroca
        .where((ProdutoModel produto) => !idsAdicionados.contains(produto.id))
        .toList(growable: false);

    return _SectionCard(
      title: '4. Produtos que o cliente receberá',
      subtitle:
          'Os produtos selecionados sairão do estoque pelo preço atual do cadastro.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          LayoutBuilder(
            builder: (BuildContext context, BoxConstraints constraints) {
              final bool empilhar = constraints.maxWidth < 620;
              final Widget seletor = DropdownButtonFormField<String>(
                value:
                    disponiveis.any(
                          (ProdutoModel item) =>
                              item.id == _produtoTrocaSelecionadoId,
                        )
                        ? _produtoTrocaSelecionadoId
                        : null,
                isExpanded: true,
                decoration: InputDecoration(
                  labelText: context.t('interface.produtoDeTroca', fallback: 'Produto de troca'),
                  border: OutlineInputBorder(),
                ),
                items: disponiveis
                    .map(
                      (ProdutoModel produto) => DropdownMenuItem<String>(
                        value: produto.id,
                        child: Text(
                          '${produto.nomeProduto} • ${_moeda(produto.precoVenda)}',
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    )
                    .toList(growable: false),
                onChanged: (String? value) {
                  setState(() => _produtoTrocaSelecionadoId = value);
                },
              );
              final Widget botao = FilledButton.icon(
                style: widget.web ? _webPrimaryButtonStyle(context) : null,
                onPressed:
                    _produtoTrocaSelecionadoId == null
                        ? null
                        : _adicionarProdutoTroca,
                icon: const Icon(Icons.add_rounded),
                label: Text(context.t('interface.adicionar', fallback: 'Adicionar')),
              );
              if (empilhar) {
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: <Widget>[
                    seletor,
                    const SizedBox(height: 12),
                    botao,
                  ],
                );
              }
              return Row(
                children: <Widget>[
                  Expanded(child: seletor),
                  const SizedBox(width: 12),
                  SizedBox(height: 56, child: botao),
                ],
              );
            },
          ),
          if (_carregandoApoio) ...<Widget>[
            const SizedBox(height: 12),
            const LinearProgressIndicator(),
          ],
          if (_itensTroca.isNotEmpty) const SizedBox(height: 16),
          for (final _ItemTrocaEdicao edicao in _itensTroca.values)
            Padding(
              padding: const EdgeInsets.only(bottom: 10),
              child: Row(
                children: <Widget>[
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          edicao.produto.nomeProduto,
                          style: const TextStyle(fontWeight: FontWeight.w800),
                        ),
                        Text(
                          '${_moeda(edicao.produto.precoVenda)} por unidade',
                        ),
                      ],
                    ),
                  ),
                  SizedBox(
                    width: 110,
                    child: TextField(
                      inputFormatters: [const LimiteEntrada(LimiteEntrada.quantidade)],
                      controller: edicao.quantidadeController,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      onChanged: (_) => setState(_invalidarChave),
                      decoration: InputDecoration(
                        labelText: context.t('interface.qtd', fallback: 'Qtd.'),
                        border: OutlineInputBorder(),
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: context.t('interface.remover', fallback: 'Remover'),
                    color: tokens?.danger,
                    onPressed: () {
                      setState(() {
                        _invalidarChave();
                        _itensTroca.remove(edicao.produto.id)?.dispose();
                      });
                    },
                    icon: const Icon(Icons.delete_outline_rounded),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildAcertoFinanceiro() {
    final WebThemeTokens? tokens =
        widget.web ? WebThemeTokens.of(context) : null;
    final double saldo = _saldoFinanceiro;
    final bool diferenca = saldo.abs() > 0.009;
    final String orientacao =
        saldo > 0.009
            ? 'O cliente paga a diferença.'
            : saldo < -0.009
            ? 'A empresa reembolsa o cliente.'
            : 'Não haverá movimento financeiro.';

    return _SectionCard(
      title:
          _tipo == TipoDevolucaoProduto.troca
              ? '5. Acerto financeiro'
              : '4. Reembolso',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Wrap(
            spacing: 12,
            runSpacing: 10,
            children: <Widget>[
              _ValueCard(
                label: 'Produtos devolvidos',
                value: _moeda(_totalDevolvido),
              ),
              _ValueCard(
                label: 'Produtos da troca',
                value: _moeda(_totalTroca),
              ),
              _ValueCard(
                label:
                    saldo >= 0 ? 'Diferença a receber' : 'Valor a reembolsar',
                value: _moeda(saldo.abs()),
                emphasized: true,
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            orientacao,
            style: TextStyle(
              color: tokens?.primaryText,
              fontWeight: FontWeight.w700,
            ),
          ),
          if (diferenca) ...<Widget>[
            const SizedBox(height: 14),
            DropdownButtonFormField<String>(
              value:
                  _tiposAcerto.any(
                        (TiposRecebimento item) =>
                            item.codigoTipo == _codigoTipoRecebimento,
                      )
                      ? _codigoTipoRecebimento
                      : null,
              decoration: InputDecoration(
                labelText: context.t('interface.formaDePagamentoOuReembolso', fallback: 'Forma de pagamento ou reembolso'),
                border: OutlineInputBorder(),
                helperText: 'Exige sessão de caixa aberta.',
              ),
              items: _tiposAcerto
                  .map(
                    (TiposRecebimento item) => DropdownMenuItem<String>(
                      value: item.codigoTipo,
                      child: Text(item.descricaoExibicao),
                    ),
                  )
                  .toList(growable: false),
              onChanged: (String? value) {
                setState(() {
                  _invalidarChave();
                  _codigoTipoRecebimento = value;
                });
              },
            ),
            if (_tiposAcerto.isEmpty && !_carregandoApoio) ...<Widget>[
              const SizedBox(height: 10),
              Text(
                'Nenhuma forma imediata ativa foi encontrada. Configure as formas de recebimento antes de concluir.',
                style: TextStyle(color: tokens?.secondaryText),
              ),
            ],
          ],
        ],
      ),
    );
  }

  Widget _buildConfirmacao() {
    final WebThemeTokens? tokens =
        widget.web ? WebThemeTokens.of(context) : null;
    return _SectionCard(
      title:
          _tipo == TipoDevolucaoProduto.troca
              ? '6. Revisar e concluir'
              : '5. Revisar e concluir',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          TextField(
            controller: _observacoesController,
            maxLength: 1000,
            minLines: 2,
            maxLines: 4,
            onChanged: (_) => _invalidarChave(),
            decoration: InputDecoration(
              labelText: context.t('interface.observacoesInternasOpcional', fallback: 'Observações internas (opcional)'),
              border: OutlineInputBorder(),
            ),
          ),
          const SizedBox(height: 10),
          FilledButton.icon(
            style: widget.web ? _webPrimaryButtonStyle(context) : null,
            onPressed: _salvando ? null : _registrar,
            icon:
                _salvando
                    ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                    : const Icon(Icons.check_circle_outline_rounded),
            label: Text(
              _salvando
                  ? 'Processando...'
                  : _tipo == TipoDevolucaoProduto.troca
                  ? 'Concluir troca'
                  : 'Concluir devolução',
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'A confirmação movimenta o estoque e, quando houver diferença, registra o movimento financeiro no caixa.',
            textAlign: TextAlign.center,
            style: TextStyle(color: tokens?.secondaryText),
          ),
        ],
      ),
    );
  }

  Widget _buildSkeleton({required double height, int rows = 1}) {
    final reducedMotion = MediaQuery.disableAnimationsOf(context);
    return Semantics(
      liveRegion: true,
      label: context.t('common.loading'),
      excludeSemantics: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          for (var row = 0; row < rows; row++) ...[
            if (row > 0) const SizedBox(height: 8),
            if (reducedMotion)
              SixWebLoadingBlock(height: height)
            else
              SixVisualAssetShimmer(height: height),
          ],
        ],
      ),
    );
  }

  Widget _buildRecentes() {
    final WebThemeTokens? tokens =
        widget.web ? WebThemeTokens.of(context) : null;
    return _SectionCard(
      title: 'Operações recentes',
      subtitle: 'Últimas devoluções e trocas concluídas nesta empresa.',
      trailing: IconButton(
        tooltip: context.t('interface.atualizar', fallback: 'Atualizar'),
        onPressed: _carregandoRecentes || _carregandoApoio ? null : _atualizarTela,
        color: tokens?.info,
        icon: const Icon(Icons.refresh_rounded),
      ),
      child: _carregandoRecentes
          ? _buildSkeleton(height: 64, rows: 2)
          : _erroRecentes != null
              ? Text(_erroRecentes!)
              : _recentes.isEmpty
              ? Padding(
                padding: EdgeInsets.symmetric(vertical: 14),
                child: Text(
                  context.t('interface.nenhumaDevolucaoOuTrocaConcluidaRecentemente', fallback: 'Nenhuma devolução ou troca concluída recentemente.'),
                ),
              )
              : Column(
                children: <Widget>[
                  for (
                    int index = 0;
                    index < _recentes.length;
                    index++
                  ) ...<Widget>[
                    ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: CircleAvatar(
                        backgroundColor: tokens?.surfaceMuted,
                        child: Icon(
                          _recentes[index].tipo == 'TROCA'
                              ? Icons.swap_horiz_rounded
                              : Icons.assignment_return_outlined,
                          color: tokens?.info,
                        ),
                      ),
                      title: Text(
                        _recentes[index].codigoDevolucao,
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                      subtitle: Text(
                        '${_recentes[index].nomeCliente.isEmpty ? 'Cliente não identificado' : _recentes[index].nomeCliente} • ${_recentes[index].tipo}',
                      ),
                      trailing: Text(
                        _moeda(_recentes[index].saldoFinanceiro.abs()),
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                    ),
                    if (index < _recentes.length - 1) const Divider(height: 1),
                  ],
                ],
              ),
    );
  }

  String _condicaoLabel(CondicaoProdutoDevolvido value) {
    return switch (value) {
      CondicaoProdutoDevolvido.novo => 'Novo / lacrado',
      CondicaoProdutoDevolvido.aberto => 'Aberto',
      CondicaoProdutoDevolvido.usado => 'Usado',
      CondicaoProdutoDevolvido.comDefeito => 'Com defeito',
      CondicaoProdutoDevolvido.avariado => 'Avariado',
      CondicaoProdutoDevolvido.outro => 'Outra condição',
    };
  }
}

class _ItemDevolucaoEdicao {
  _ItemDevolucaoEdicao(this.item)
    : quantidadeController = TextEditingController(
        text:
            item.quantidadeDisponivel >= 1
                ? '1'
                : item.quantidadeDisponivel.toString(),
      ),
      motivoController = TextEditingController();

  final ItemVendaElegivelDevolucao item;
  final TextEditingController quantidadeController;
  final TextEditingController motivoController;
  bool selecionado = false;
  bool retornarAoEstoque = true;
  CondicaoProdutoDevolvido condicao = CondicaoProdutoDevolvido.novo;

  void dispose() {
    quantidadeController.dispose();
    motivoController.dispose();
  }
}

class _ItemTrocaEdicao {
  _ItemTrocaEdicao(this.produto)
    : quantidadeController = TextEditingController(text: '1');

  final ProdutoModel produto;
  final TextEditingController quantidadeController;

  void dispose() => quantidadeController.dispose();
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({
    required this.child,
    this.title,
    this.subtitle,
    this.trailing,
    this.borderColor,
    this.backgroundColor,
  });

  final Widget child;
  final String? title;
  final String? subtitle;
  final Widget? trailing;
  final Color? borderColor;
  final Color? backgroundColor;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final WebThemeTokens? webTokens = theme.extension<WebThemeTokens>();
    final Color surface =
        backgroundColor ??
        webTokens?.cardBackground ??
        theme.colorScheme.surface;
    final Color border =
        borderColor ??
        webTokens?.cardBorder ??
        theme.colorScheme.outlineVariant;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          if (title != null || trailing != null)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                if (title != null)
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        Text(
                          title!,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        if (subtitle != null) ...<Widget>[
                          const SizedBox(height: 4),
                          Text(
                            subtitle!,
                            style: theme.textTheme.bodySmall?.copyWith(
                              color:
                                  webTokens?.secondaryText ??
                                  theme.colorScheme.onSurfaceVariant,
                              fontWeight:
                                  webTokens != null ? FontWeight.w600 : null,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                if (trailing != null) trailing!,
              ],
            ),
          if (title != null || subtitle != null) const SizedBox(height: 16),
          child,
        ],
      ),
    );
  }
}

class _InfoChip extends StatelessWidget {
  const _InfoChip({required this.icon, required this.label});

  final IconData icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final WebThemeTokens? tokens = theme.extension<WebThemeTokens>();

    return Chip(
      avatar: Icon(icon, size: 17, color: tokens?.secondaryText),
      label: Text(
        label,
        style: theme.textTheme.bodySmall?.copyWith(
          color: tokens?.primaryText,
          fontWeight: FontWeight.w700,
        ),
      ),
      backgroundColor: tokens?.surfaceMuted,
      side: tokens != null ? BorderSide(color: tokens.cardBorder) : null,
    );
  }
}

class _ValueCard extends StatelessWidget {
  const _ValueCard({
    required this.label,
    required this.value,
    this.emphasized = false,
  });

  final String label;
  final String value;
  final bool emphasized;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final WebThemeTokens? tokens = theme.extension<WebThemeTokens>();
    return Container(
      constraints: const BoxConstraints(minWidth: 190),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color:
            emphasized
                ? tokens?.selectedBackground ??
                    theme.colorScheme.primary.withValues(alpha: 0.09)
                : tokens?.surfaceMuted ??
                    theme.colorScheme.surfaceContainerHighest.withValues(
                      alpha: 0.55,
                    ),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color:
              emphasized
                  ? tokens?.selectedBorder ??
                      theme.colorScheme.primary.withValues(alpha: 0.30)
                  : tokens?.cardBorder ?? theme.colorScheme.outlineVariant,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            label,
            style: theme.textTheme.labelMedium?.copyWith(
              color: tokens?.secondaryText,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            value,
            style: theme.textTheme.titleLarge?.copyWith(
              color: tokens?.primaryText,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }
}

InputDecorationTheme _buildWebInputDecorationTheme(WebThemeTokens tokens) {
  return InputDecorationTheme(
    filled: true,
    fillColor: tokens.inputBackground,
    hoverColor: tokens.hoverBackground,
    prefixIconColor: tokens.info,
    labelStyle: TextStyle(color: tokens.secondaryText),
    hintStyle: TextStyle(color: tokens.mutedText),
    border: OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: BorderSide(color: tokens.cardBorder),
    ),
    enabledBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: BorderSide(color: tokens.cardBorder),
    ),
    focusedBorder: OutlineInputBorder(
      borderRadius: BorderRadius.circular(16),
      borderSide: BorderSide(color: tokens.selectedBorder, width: 1.4),
    ),
  );
}

ButtonStyle _webPrimaryButtonStyle(BuildContext context) => SixWebActionStyles.primary(context);
