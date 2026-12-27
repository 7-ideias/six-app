import 'package:sixpos/core/utils/limite_entrada.dart';
import 'package:sixpos/presentation/components/nomes_atuais.dart';
import '../components/pendencias_recebimento.dart';
import '../components/web/six_web_recebimento_caixa_dialog.dart';
import '../components/cash_calendar.dart';
import '../components/cash_history_widgets.dart';
import '../../data/models/cash_history.dart';
import 'package:sixpos/presentation/components/estorno_recebimento_web.dart';
import '../components/web/six_web_multi_select_field.dart';
import 'package:sixpos/presentation/components/web/six_web_modal_header.dart';
import 'package:sixpos/presentation/components/web/six_web_modal_route.dart';
import 'dart:convert';

import 'package:flutter/material.dart';
import '../theme/six_web_action_styles.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';

import '../../core/di/caixa_module.dart';
import '../components/cash_desk_name_form.dart';
import '../../data/models/caixa_completo_movimentos_models.dart';
import '../../data/models/caixa_models.dart';
import '../../data/services/caixa/caixa_api_client.dart';
import '../../domain/services/caixa/caixa_service.dart';
import '../../domain/services/usuario/usuario_service.dart';
import '../../l10n/six_i18n.dart';
import '../../providers/colaborador_autorizacoes_provider.dart';
import '../../providers/empresa_provider.dart';
import '../../providers/locale_settings_provider.dart';
import '../../providers/usuario_provider.dart';
import '../components/web/six_web_cash_header.dart';
import '../components/web/six_web_cash_movement_cancel_dialog.dart';
import '../components/web/six_web_cash_session_close_dialog.dart';
import '../components/web/six_web_operational_launch_dialog.dart';
import '../components/web/six_web_select_field.dart';
import '../components/web_dashboard_widgets.dart';
import 'consulta_vendas_web_page.dart';
import '../layouts/six_web_page_shell.dart';
import '../theme/web_theme_tokens.dart';



class OperacoesCaixaWebPage extends StatefulWidget {
  const OperacoesCaixaWebPage({super.key, this.embedded = false, this.onBack, this.idCaixaInicial, this.idMovimentoInicial, this.todayOnly = false, this.onCaixaDisponivelParaVenda, this.caixaService});

  final CaixaService? caixaService;
  final VoidCallback? onCaixaDisponivelParaVenda;
  final String? idCaixaInicial;
  final String? idMovimentoInicial;
  final bool todayOnly;
  final bool embedded;
  final VoidCallback? onBack;

  @override
  State<OperacoesCaixaWebPage> createState() => _OperacoesCaixaWebPageState();
}

class _OperacoesCaixaWebPageState extends State<OperacoesCaixaWebPage>
    with CashCalendar<OperacoesCaixaWebPage>, NomesAtuais<OperacoesCaixaWebPage> {
  @override
  Future<void> atualizarNomes(CadastroAlterado tipo) async {
    if (tipo == CadastroAlterado.cliente || widget.onCaixaDisponivelParaVenda != null) return;
    if (_isLoading) return;
    if (_caixaService is PagedCaixaService && historySessions.isNotEmpty) {
      await Future.wait<void>([readHistory(), _atualizarOcupacao().then<void>((_) {})]);
    } else {
      await _carregarDadosIniciais(idCaixaPreferencial: _caixaSelecionado?.id);
    }
  }

  static const String _historicoTodosKey = '__all__';
  static const String _periodoSessao = 'session';
  static const String _periodoHoje = 'Hoje';
  static const String _periodoUltimos7Dias = 'Últimos 7 dias';
  static const String _periodoUltimos30Dias = 'Últimos 30 dias';
  static const String _periodoEsteMes = 'Este mês';
  static const String _periodoMesPassado = 'Mês passado';
  static const String _periodoIntervaloPersonalizado =
      'Intervalo personalizado';
  static const List<String> _periodosFiltroHistorico = <String>[
    _periodoSessao,
    _periodoHoje,
    _periodoUltimos7Dias,
    _periodoUltimos30Dias,
    _periodoEsteMes,
    _periodoMesPassado,
    _periodoIntervaloPersonalizado,
  ];

  late final CaixaService _caixaService = widget.caixaService ?? CaixaModule.operacoes;
  final ScrollController _scrollController = ScrollController();

  final TextEditingController _trocoInicialController = TextEditingController();
  final TextEditingController _fechamentoDinheiroController =
      TextEditingController();
  final TextEditingController _fechamentoPixController =
      TextEditingController();
  final TextEditingController _fechamentoCartaoController =
      TextEditingController();
  final TextEditingController _fechamentoObservacaoController =
      TextEditingController();

  bool _isLoading = false;
  bool _confirmandoAberturaCaixa = false;
  bool _mostrarPainelFechamento = false;
  bool _usuarioEhAdministrador = false;
  late DateTime _dataHistoricoInicial;
  late DateTime _dataHistoricoFinal;
  late DateTime _dataHistoricoInicioPersonalizada;
  late DateTime _dataHistoricoFimPersonalizada;
  String _periodoHistoricoSelecionado = _periodoSessao;
  String? _filtroHistoricoNatureza;
  String? _filtroHistoricoStatus;
  String? _filtroHistoricoTipo;
  String? _filtroHistoricoForma;

  CaixaSessao? _sessaoAtual;
  CaixaSessao? _sessaoFiltroSelecionada;
  InformacoesBasicasCaixaResponse? _infoAbertura;
  CaixaSessao? _minhaSessao;
  String? _responsavel;
  Map<String, String> get _elegiveis => _infoAbertura?.responsaveisDisponiveis ?? const {};
  bool get _operadorDisponivel => _responsavel == null ? _minhaSessao == null : _elegiveis.containsKey(_responsavel);

  String _estadoCaixa(CaixaOuGuiche caixa) {
    if (_minhaSessao?.idCaixaOuGuiche == caixa.id) return context.t('cashDesk.own');
    if (!_ocupados.contains(caixa.id)) return context.t('cashDesk.free');
    final nome = _infoAbertura?.ocupacaoPorCaixa[caixa.id] ?? '';
    return nome.isEmpty ? context.t('cashDesk.occupied') : context.t('cashDesk.usedBy').replaceAll('{nome}', nome);
  }

  Future<void> _verMeuCaixa() async {
    final caixa = _minhaSessao?.idCaixaOuGuiche;
    if (caixa == null) return;
    setState(() => _idsFiltro = {caixa});
    await _carregarDadosIniciais(idCaixaPreferencial: caixa);
  }

  Set<String> _ocupados = {};
  CaixaOuGuiche? _caixaSelecionado;
  CaixaOuGuiche? get _caixaParaAbrir {
    final selecionado = _caixaSelecionado;
    if (selecionado != null && !_ocupados.contains(selecionado.id)) return selecionado;
    return null;
  }

  String get _avisoSelecao => context.t(_caixasDisponiveis.isNotEmpty && _caixasDisponiveis.every((c) => _ocupados.contains(c.id))
      ? 'cashDesk.allOccupied' : 'caixa.operacoes.mobile.select');

  InformacoesCaixaComSomatorioResponse? _movimentosComSomatorio;
  ResumoCaixa? _resumo;
  Set<String>? _idsFiltro;
  Set<String> get _selecaoAtual => _idsFiltro ?? {
    if (_caixaSelecionado != null) _caixaSelecionado!.id,
  };
  String get _rotuloFiltro {
    final ids = _selecaoAtual;
    if (ids.isEmpty) return context.t('cashDesk.filter.all');
    if (ids.length == 1) return _caixasDisponiveis.where((c) => ids.contains(c.id)).firstOrNull?.nome ?? '';
    return context.t('agenda.web.selectedCount').replaceAll('{count}', context.read<LocaleSettingsProvider>().formatInteger(ids.length));
  }
  List<CaixaSessao> get _sessoesDoFiltro => sessoesDoFiltroCaixa(_sessoesAbertasVisiveis, _selecaoAtual, _caixasDisponiveis);


  List<CaixaOuGuiche> _caixasDisponiveis = <CaixaOuGuiche>[];
  List<CaixaSessao> _sessoesAbertasVisiveis = <CaixaSessao>[];
  List<TiposRecebimento> _tiposRecebimento = <TiposRecebimento>[];
  List<MovimentoCaixa> _movimentos = <MovimentoCaixa>[];

  @override
  void initState() {
    super.initState();
    _periodoHistoricoSelecionado = widget.todayOnly
        ? _periodoHoje
        : _periodoSessao;
    final DateTime hoje = _hojeNormalizado();
    _dataHistoricoInicial = hoje;
    _dataHistoricoFinal = hoje;
    _dataHistoricoInicioPersonalizada = hoje;
    _dataHistoricoFimPersonalizada = hoje;
    _abrirCaixaInicial();
  }

  @override
  void dispose() {
    _scrollController.dispose();
    _trocoInicialController.dispose();
    _fechamentoDinheiroController.dispose();
    _fechamentoPixController.dispose();
    _fechamentoCartaoController.dispose();
    _fechamentoObservacaoController.dispose();
    super.dispose();
  }

  bool get _somenteEstorno {
    final acesso = context.read<ColaboradorAutorizacoesProvider?>();
    return acesso?.podeEstornarRecebimentos == true && acesso?.podeReceberVendaPdv != true;
  }

  bool get _podeFiltrarTodosOsCaixas =>
      (_usuarioEhAdministrador || _somenteEstorno) && _caixasDisponiveis.length > 1;

  bool get _visaoConsolidada =>
      _podeFiltrarTodosOsCaixas &&
      _idsFiltro != null && _idsFiltro!.length != 1;

  bool get _temCaixaAberto {
    if (_visaoConsolidada) {
      return _sessoesDoFiltro.any(_sessaoCaixaAberta);
    }
    final CaixaSessao? sessao = _sessaoEmFoco;
    return sessao != null && _sessaoCaixaAberta(sessao);
  }

  CaixaSessao? get _sessaoEmFoco {
    if (_visaoConsolidada) {
      return null;
    }
    final CaixaSessao? selecionada = _sessaoFiltroSelecionada;
    if (selecionada != null) {
      for (final CaixaSessao sessao in _sessoesAbertasVisiveis) {
        if (sessao.idSessaoCaixa == selecionada.idSessaoCaixa) {
          return sessao;
        }
      }
    }
    final CaixaOuGuiche? caixaSelecionado = _caixaSelecionado;
    if (caixaSelecionado != null) {
      final CaixaSessao? sessaoDaCaixa = _sessaoAbertaPorCaixa(
        caixaSelecionado,
      );
      return sessaoDaCaixa;
    }
    return _sessaoAtual;
  }

  bool _sessaoCaixaAberta(CaixaSessao sessao) {
    final String status = sessao.status.trim().toLowerCase();
    return status == 'aberta' ||
        status == 'open' ||
        status == 'active' ||
        status == 'ativa' ||
        status == 'true';
  }

  CaixaSessao? _sessaoAbertaPorCaixaId(String idCaixaOuGuiche) {
    return _primeiraSessaoDaListaPorCaixaId(
      _sessoesAbertasVisiveis,
      idCaixaOuGuiche,
    );
  }

  CaixaSessao? _sessaoAbertaPorCaixa(CaixaOuGuiche caixa) {
    final CaixaSessao? porId = _sessaoAbertaPorCaixaId(caixa.id);
    if (porId != null) {
      return porId;
    }
    return _primeiraSessaoDaListaPorNome(_sessoesAbertasVisiveis, caixa.nome);
  }

  CaixaSessao? _primeiraSessaoDaListaPorCaixaId(
    List<CaixaSessao> sessoes,
    String idCaixaOuGuiche,
  ) {
    for (final CaixaSessao sessao in sessoes) {
      if (sessao.idCaixaOuGuiche == idCaixaOuGuiche) {
        return sessao;
      }
    }
    return null;
  }

  CaixaSessao? _primeiraSessaoDaListaPorNome(
    List<CaixaSessao> sessoes,
    String nomeCaixa,
  ) {
    final String nomeNormalizado = nomeCaixa.trim().toLowerCase();
    if (nomeNormalizado.isEmpty) {
      return null;
    }
    for (final CaixaSessao sessao in sessoes) {
      if (sessao.idCaixaOuGuiche.trim().isEmpty && sessao.nomeCaixa.trim().toLowerCase() == nomeNormalizado) {
        return sessao;
      }
    }
    return null;
  }

  CaixaOuGuiche? _primeiroCaixaPorId(String idCaixaOuGuiche) {
    for (final CaixaOuGuiche caixa in _caixasDisponiveis) {
      if (caixa.id == idCaixaOuGuiche) {
        return caixa;
      }
    }
    return null;
  }

  Future<bool> _atualizarOcupacao() async {
    try {
      final info = await _caixaService.buscarInformacoesBasicasDoCaixa();
      if (!mounted) return false;
      setState(() {
        _infoAbertura = info;
        _minhaSessao = info.minhaSessao;
        _ocupados = info.idsGuichesOcupados;
      });
      return true;
    } catch (error) {
      if (mounted) _mostrarErro(error.toString());
      return false;
    }
  }

  @override
  CaixaService get historyService => _caixaService;

  @override
  CashHistoryQuery historyQuery(String zone) {
    final range = _periodoHistoricoSelecionado == _periodoSessao
        ? null
        : _resolverPeriodoHistoricoSelecionado();
    return CashHistoryQuery(
      historySessions,
      zone,
      page: historyIndex,
      start: range?.start,
      end: range?.end,
      nature: _filtroHistoricoNatureza,
      status: _filtroHistoricoStatus,
      type: _filtroHistoricoTipo,
      method: _filtroHistoricoForma,
    );
  }

  @override
  void applyHistory(CashHistoryPage data) {
    _movimentos = data.rows;
    _movimentosComSomatorio = data.methods;
    _resumo = data.summary;
  }

  Future<void> _abrirCaixaInicial() async {
    await _carregarDadosIniciais(idCaixaPreferencial: widget.idCaixaInicial);
    final id = widget.idMovimentoInicial;
    if (!mounted || id == null) return;
    var movimento = _movimentos
        .where((item) => item.idMovimento == id)
        .firstOrNull;
    final service = _caixaService;
    if (movimento == null &&
        service is PagedCaixaService &&
        historySessions.isNotEmpty) {
      try {
        final result = await service.history(CashHistoryQuery(historySessions,
            context.read<LocaleSettingsProvider>().timeZone, movement: id));
        movimento = result.rows.firstOrNull;
      } catch (_) {
        // The movement may no longer be available to this operator.
      }
      if (!mounted) return;
    }
    if (movimento == null) {
      _mostrarErro(context.t('sale.movementUnavailable'));
      return;
    }
    await _abrirDetalhesMovimento(movimento);
  }

  Future<void> _carregarDadosIniciais({String? idCaixaPreferencial}) async {
    resetHistory();
    final localeVersion = context.read<LocaleSettingsProvider>().configurationVersion;
    setState(() => _isLoading = true);
    try {
      final bool usuarioEhAdministrador =
          context.read<ColaboradorAutorizacoesProvider>().ehAdministrador;
      final informacoesBasicas =
          await _caixaService.buscarInformacoesBasicasDoCaixa();

      if (mounted && informacoesBasicas.regionalizacao != null &&
          localeVersion == context.read<LocaleSettingsProvider>().configurationVersion) {
        await context
            .read<LocaleSettingsProvider>()
            .atualizarConfiguracaoDaEmpresaPorResponse(
              informacoesBasicas.regionalizacao!,
            );
      }

      if (widget.onCaixaDisponivelParaVenda == null) {
        await UsuarioService().buscarDadosDoUsuario_atualizaProviders();
      }
      final List<Object?> dados = await Future.wait<Object?>(<Future<Object?>>[
        _caixaService.buscarSessaoAtual(),
        _caixaService.listarSessoesAbertas(),
      ]);
      final CaixaSessao? sessao = dados[0] as CaixaSessao?;
      final List<CaixaSessao> sessoesAbertas = (dados[1] as List<CaixaSessao>)
          .toList(growable: false);

      final caixas =
          informacoesBasicas.caixaOuGuiche.isNotEmpty
              ? informacoesBasicas.caixaOuGuiche
              : informacoesBasicas.caixas
                  .map((nome) => CaixaOuGuiche(id: nome, nome: nome))
                  .toList(growable: false);

      if (!mounted) return;
      final continuarVenda = widget.onCaixaDisponivelParaVenda;
      if (continuarVenda != null) {
        if (sessao != null && _sessaoCaixaAberta(sessao)) {
          continuarVenda();
          return;
        }
        setState(() {
          _usuarioEhAdministrador = usuarioEhAdministrador;
          _infoAbertura = informacoesBasicas;
          _minhaSessao = sessao;
          _caixaSelecionado ??= caixas.length == 1 ? caixas.single : null;

          _caixasDisponiveis = caixas;
          _ocupados = {
            ...informacoesBasicas.idsGuichesOcupados,
            for (final aberta in sessoesAbertas) aberta.idCaixaOuGuiche,
          };
        });
        return;
      }

      final bool podeExibirTodosOsCaixas =
          (usuarioEhAdministrador || _somenteEstorno) && caixas.length > 1;
      final idsFiltro = podeExibirTodosOsCaixas
          ? _idsFiltro?.intersection(caixas.map((c) => c.id).toSet())
          : null;
      final idPreferencial = (idsFiltro?.length == 1 ? idsFiltro!.single : idCaixaPreferencial) ?? _caixaSelecionado?.id;
      CaixaOuGuiche? caixaPreferencial;
      if (idPreferencial != null) {
        for (final caixa in caixas) {
          if (caixa.id == idPreferencial) {
            caixaPreferencial = caixa;
            break;
          }
        }
      }

      CaixaSessao? sessaoPreferencial;
      final String? idSessaoPreferencial =
          _sessaoFiltroSelecionada?.idSessaoCaixa ??
          _sessaoAtual?.idSessaoCaixa;
      if (idSessaoPreferencial != null) {
        for (final CaixaSessao sessaoAberta in sessoesAbertas) {
          if (sessaoAberta.idSessaoCaixa == idSessaoPreferencial) {
            sessaoPreferencial = sessaoAberta;
            break;
          }
        }
      }

      if (!mounted) return;
      final consolidado = idsFiltro != null && idsFiltro.length != 1;
      final CaixaSessao? sessaoDoCaixaPreferencial =
          caixaPreferencial != null
              ? _primeiraSessaoDaListaPorCaixaId(
                    sessoesAbertas,
                    caixaPreferencial.id,
                  ) ??
                  _primeiraSessaoDaListaPorNome(
                    sessoesAbertas,
                    caixaPreferencial.nome,
                  )
              : null;
      final CaixaSessao? sessaoEmFoco =
          consolidado
              ? null
              : caixaPreferencial != null
              ? sessaoDoCaixaPreferencial
              : sessaoPreferencial ??
                  sessao ??
                  (sessoesAbertas.isNotEmpty ? sessoesAbertas.first : null);
      setState(() {
        _usuarioEhAdministrador = usuarioEhAdministrador;
        _infoAbertura = informacoesBasicas;
        _minhaSessao = sessao;

        _idsFiltro = idsFiltro;
        _ocupados = {...informacoesBasicas.idsGuichesOcupados, for (final s in sessoesAbertas) s.idCaixaOuGuiche};
        _caixasDisponiveis = caixas;
        _sessoesAbertasVisiveis = sessoesAbertas;
        _tiposRecebimento = informacoesBasicas.tiposRecebimento;
        _caixaSelecionado =
            caixaPreferencial ??
            caixas.where((c) => c.id == sessaoEmFoco?.idCaixaOuGuiche).firstOrNull ??
            (_caixasDisponiveis.isNotEmpty ? _caixasDisponiveis.first : null);
        _sessaoAtual = sessaoEmFoco;
        _sessaoFiltroSelecionada = sessaoEmFoco;
        _movimentos = <MovimentoCaixa>[];
        _movimentosComSomatorio = null;
        _resumo = null;
      });

      historySessions = consolidado
          ? _sessoesDoFiltro.map((s) => s.idSessaoCaixa).toList()
          : [if (sessaoEmFoco != null) sessaoEmFoco.idSessaoCaixa];
      if (_caixaService is PagedCaixaService && historySessions.isNotEmpty) {
        await readHistory();
      } else if (consolidado) {
        await _carregarMovimentosEResumoConsolidados(_sessoesDoFiltro);
      } else if (sessaoEmFoco != null) {
        await _carregarMovimentosEResumo(sessaoEmFoco.idSessaoCaixa);
      }
    } catch (e) {
      _mostrarErro('Erro ao carregar dados do caixa: $e');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<void> _carregarMovimentosEResumo(String idCaixaSessao) async {
    try {
      final movimentos = await _caixaService.listarMovimentacoes(idCaixaSessao);
      if (!mounted) return;
      setState(() => _movimentos = movimentos);
    } catch (e) {
      _mostrarErro('Erro ao carregar movimentações: $e');
    }

    try {
      final movimentosComSomatorio = await _caixaService
          .buscarResumoDeMovimentosComSomatorio(idCaixaSessao);
      if (!mounted) return;
      setState(() {
        _movimentosComSomatorio = movimentosComSomatorio;
        if (_movimentos.isEmpty &&
            movimentosComSomatorio.movimento.isNotEmpty) {
          _movimentos = movimentosComSomatorio.movimento;
        }
      });
    } catch (e) {
      _mostrarErro('Erro ao carregar resumo de movimentações: $e');
    }

    try {
      final resumo = await _caixaService.buscarResumo(idCaixaSessao);
      if (!mounted) return;
      setState(() => _resumo = resumo);
    } catch (e) {
      _mostrarErro('Erro ao carregar resumo do caixa: $e');
    }
  }

  Future<void> _carregarMovimentosEResumoConsolidados(
    List<CaixaSessao> sessoes,
  ) async {
    try {
      final List<_OperacoesCaixaSessaoCarregada> carregadas =
          await Future.wait<_OperacoesCaixaSessaoCarregada>(
            sessoes.map(_carregarDadosDaSessao),
          );
      final List<MovimentoCaixa> movimentos = carregadas
        .expand((item) => item.movimentos)
        .toList(growable: false)..sort(_compararMovimentoPorDataDesc);
      final InformacoesCaixaComSomatorioResponse somatorio =
          _somarMovimentosComSomatorio(
            carregadas.map((item) => item.movimentosComSomatorio).toList(),
            movimentos,
          );
      final ResumoCaixa resumo = _somarResumos(
        carregadas.map((item) => item.resumo).toList(),
      );

      if (!mounted) return;
      setState(() {
        _movimentos = movimentos;
        _movimentosComSomatorio = somatorio;
        _resumo = resumo;
      });
    } catch (e) {
      _mostrarErro('Erro ao carregar resumo consolidado dos caixas: $e');
    }
  }

  Future<_OperacoesCaixaSessaoCarregada> _carregarDadosDaSessao(
    CaixaSessao sessao,
  ) async {
    final List<Object> dados = await Future.wait<Object>(<Future<Object>>[
      _caixaService.listarMovimentacoes(sessao.idSessaoCaixa),
      _caixaService.buscarResumoDeMovimentosComSomatorio(sessao.idSessaoCaixa),
      _caixaService.buscarResumo(sessao.idSessaoCaixa),
    ]);
    return _OperacoesCaixaSessaoCarregada(
      movimentos: dados[0] as List<MovimentoCaixa>,
      movimentosComSomatorio: dados[1] as InformacoesCaixaComSomatorioResponse,
      resumo: dados[2] as ResumoCaixa,
    );
  }

  void _mostrarErro(String mensagem) {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(mensagem),
        backgroundColor: Theme.of(context).colorScheme.error,
      ),
    );
  }

  void _mostrarAvisoCaixaNaoAberto() {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(context.t('interface.antesDeLancarOperacoesFacaAAberturaDoCaixa', fallback: 'Antes de lançar operações, faça a abertura do caixa.')),
      ),
    );
  }

  void _sairDaTela() {
    if (widget.onBack != null) {
      widget.onBack!.call();
      return;
    }
    Navigator.of(context).maybePop();
  }

  void _alternarPainelFechamento() {
    if (!_temCaixaAberto) {
      _mostrarAvisoCaixaNaoAberto();
      return;
    }

    setState(() => _mostrarPainelFechamento = !_mostrarPainelFechamento);
  }

  @override
  Widget build(BuildContext context) {
    context.select<ColaboradorAutorizacoesProvider?, bool>((p) => p?.podeEstornarRecebimentos == true && p?.podeReceberVendaPdv != true);
    final bool podeFecharTela = widget.onBack != null || !widget.embedded;
    final Widget content = Focus(
      autofocus: podeFecharTela,
      child: _buildContent(context),
    );
    final Widget closeAwareContent = Shortcuts(
      shortcuts: const <ShortcutActivator, Intent>{
        SingleActivator(LogicalKeyboardKey.escape): _SairDaTelaIntent(),
      },
      child: Actions(
        actions: <Type, Action<Intent>>{
          _SairDaTelaIntent: CallbackAction<Intent>(
            onInvoke: (_) {
              _sairDaTela();
              return null;
            },
          ),
        },
        child: content,
      ),
    );

    if (widget.embedded) {
      return podeFecharTela ? closeAwareContent : content;
    }

    final WebThemeTokens tokens = WebThemeTokens.of(context);
    return Scaffold(
      backgroundColor: tokens.workspaceBackground,
      body: SafeArea(child: closeAwareContent),
    );
  }

  Widget _buildContent(BuildContext context) {
    final theme = Theme.of(context);
    final tokens = WebThemeTokens.of(context);
    final initialLoading =
        _isLoading && _sessaoAtual == null && _resumo == null;
    if (_somenteEstorno) {
      return SixWebPageScrollArea(child: ListView(padding: SixWebPageShell.scrollPadding, children: [
        Text(context.t('web.navigation.operations.cash'), style: theme.textTheme.headlineSmall),
        if (_podeFiltrarTodosOsCaixas) _buildFiltroCaixaAction(),
        if (_isLoading) _buildLoading() else _buildHistorico(theme),
      ]));
    }
    final Widget body =
        initialLoading
            ? SizedBox.expand(
              key: const ValueKey<String>('operacoes-caixa-loading'),
              child: _buildLoading(),
            )
            : SizedBox.expand(
              key: const ValueKey<String>('operacoes-caixa-content'),
              child: SixWebPageScrollArea(child: SingleChildScrollView(
                controller: _scrollController,
                padding: SixWebPageShell.scrollPadding,
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    if (widget.onCaixaDisponivelParaVenda != null) {
                      return _buildPainelAbertura(theme);
                    }
                    final isWide = constraints.maxWidth >= 1120;
                    return Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
            PendenciasRecebimento((c)=>fluxoWeb(c)),
                        if (_usuarioEhAdministrador || (_temCaixaAberto && !_visaoConsolidada)) ...[
                          SixWebCashSessionBar(
                            filter: _usuarioEhAdministrador ? _buildFiltroCaixaAction() : null,
                            onClose: _temCaixaAberto && !_visaoConsolidada ? _confirmarEncerramentoSessao : null,
                          ),
                          SixWebPageShell.sectionGap,
                        ],
                        SixWebEntry(order: 0, child: _buildKpis(theme)),
                        SixWebPageShell.sectionGap,
                        if (!_temCaixaAberto && !_visaoConsolidada)
                          SixWebEntry(
                            order: 1,
                            child: _buildPainelAbertura(theme),
                          )
                        else if (isWide)
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Expanded(
                                child: Column(
                                  children: <Widget>[
                                    SixWebEntry(
                                      order: 1,
                                      child: _buildContextoOperacao(theme),
                                    ),
                                    if (_mostrarPainelFechamento) ...<Widget>[
                                      SixWebPageShell.sectionGap,
                                      SixWebEntry(
                                        order: 2,
                                        child: _buildPainelFechamento(theme),
                                      ),
                                    ],
                                    SixWebPageShell.sectionGap,
                                    SixWebEntry(
                                      order: 3,
                                      child: _buildHistorico(theme),
                                    ),
                                  ],
                                ),
                              ),
                              SixWebPageShell.columnGap,
                              SizedBox(
                                width: 390,
                                child: SixWebEntry(
                                  order: 4,
                                  child: _buildResumoLateral(theme),
                                ),
                              ),
                            ],
                          )
                        else
                          Column(
                            children: <Widget>[
                              SixWebEntry(
                                order: 1,
                                child: _buildContextoOperacao(theme),
                              ),
                              SixWebPageShell.sectionGap,
                              SixWebEntry(
                                order: 2,
                                child: _buildResumoLateral(theme),
                              ),
                              if (_mostrarPainelFechamento) ...<Widget>[
                                SixWebPageShell.sectionGap,
                                SixWebEntry(
                                  order: 3,
                                  child: _buildPainelFechamento(theme),
                                ),
                              ],
                              SixWebPageShell.sectionGap,
                              SixWebEntry(
                                order: 4,
                                child: _buildHistorico(theme),
                              ),
                            ],
                          ),
                      ],
                    );
                  },
                ),
              )),
            );

    return SixWebPageShell.scrollable(
      child: Material(
        color: tokens.workspaceBackground,
        child: Theme(
          data: theme.copyWith(
            outlinedButtonTheme: OutlinedButtonThemeData(
              style: _outlinedButtonStyle(theme),
            ),
            filledButtonTheme: FilledButtonThemeData(
              style: _filledButtonStyle(theme),
            ),
            checkboxTheme: _checkboxTheme(theme),
          ),
          child: Column(
            children: <Widget>[
              SixWebPageInset(child: _buildHeader()),
              Expanded(
                child: SixWebPageBody(
                  child: AnimatedContainer(
                    duration: WebThemeTokens.transitionDuration,
                    curve: WebThemeTokens.transitionCurve,
                    color: tokens.workspaceBackground,
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 280),
                      switchInCurve: Curves.easeOutCubic,
                      switchOutCurve: Curves.easeInCubic,
                      child: body,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLoading() {
    return Semantics(
      label: context.t('common.loading'),
      liveRegion: true,
      child: SixWebPageScrollArea(child: SingleChildScrollView(
        primary: false,
        padding: SixWebPageShell.scrollPadding,
        child: LayoutBuilder(
          builder: (context, constraints) => Column(
            children: [
              sixWebResponsiveGroup(
                compact: constraints.maxWidth < 820,
                spacing: SixWebPageShell.sectionSpacing,
                children: const [
                  SixWebLoadingBlock(height: 104, highlight: true),
                  SixWebLoadingBlock(height: 104),
                  SixWebLoadingBlock(height: 104),
                  SixWebLoadingBlock(height: 104),
                ],
              ),
              SixWebPageShell.sectionGap,
              const SixWebLoadingBlock(height: 240),
            ],
          ),
        ),
      )),
    );
  }

  Widget _buildHeader() {
    final empresa = EmpresaProvider().empresa?.nomeFantasia ?? 'Empresa';
    final movimentos = _resumo?.quantidadeMovimentos ?? _movimentos.length;
    final format = context.read<LocaleSettingsProvider>().formatInteger;
    final status =
        _visaoConsolidada
            ? context
                .t('caixa.operacoes.openRegisters')
                .replaceAll('{n}', format(_sessoesDoFiltro.length))
            : context.t(
              _temCaixaAberto
                  ? 'homeToday.cashOpen'
                  : (_caixaSelecionado == null ? 'caixa.operacoes.awaitingOpen' : _ocupados.contains(_caixaSelecionado!.id) ? 'cashDesk.occupied' : 'cashDesk.free'),
            );
    final movementCount = context
        .t(
          movimentos == 1
              ? 'caixa.operacoes.movement.one'
              : 'caixa.operacoes.movement.many',
        )
        .replaceAll('{n}', format(movimentos));
    return SixWebCashHeader(
      subtitle: '$empresa • $movementCount • $status',
      showSessionActions: _temCaixaAberto && !_visaoConsolidada,
      showClosingPanel: _mostrarPainelFechamento,
      onBack: widget.embedded && widget.onBack == null ? null : _sairDaTela,
      onAdd: _isLoading ? null : _abrirDialogoLancamentoOperacional,
      onPrepare: _alternarPainelFechamento,
      onRefresh: _isLoading ? null : _carregarDadosIniciais,
    );
  }

  Widget _buildKpis(ThemeData theme) {
    final resumo = _resumo;
    final helperMovimentos = context.t('cashDay.current');
    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth < 820;
        final width =
            compact
                ? constraints.maxWidth
                : (constraints.maxWidth - 3 * SixWebPageShell.sectionSpacing) /
                    4;
        return Wrap(
          spacing: SixWebPageShell.sectionSpacing,
          runSpacing: SixWebPageShell.sectionSpacing,
          children: <Widget>[
            _summaryCard(
              theme,
              width: width,
              label: 'Saldo esperado',
              value: _animatedCurrencyText(
                theme,
                animationKey: 'saldo-esperado',
                value: resumo?.saldoEsperado ?? 0,
                highlight: true,
              ),
              helper:
                  _temCaixaAberto ? helperMovimentos : 'Aguardando abertura',
              icon: Icons.account_balance_wallet_outlined,
              highlight: true,
            ),
            _summaryCard(
              theme,
              width: width,
              label: 'Entradas',
              value: _animatedCurrencyText(
                theme,
                animationKey: 'total-entradas',
                value: resumo?.totalEntradas ?? 0,
              ),
              helper: helperMovimentos,
              icon: Icons.south_west_rounded,
            ),
            _summaryCard(
              theme,
              width: width,
              label: 'Saídas',
              value: _animatedCurrencyText(
                theme,
                animationKey: 'total-saidas',
                value: resumo?.totalSaidas ?? 0,
              ),
              helper: helperMovimentos,
              icon: Icons.north_east_rounded,
            ),
            _summaryCard(
              theme,
              width: width,
              label: 'Movimentos',
              value: Text(
                '${resumo?.quantidadeMovimentos ?? _movimentos.length}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: theme.colorScheme.onSurface,
                  fontSize: 20,
                  fontWeight: FontWeight.w900,
                ),
              ),
              helper: helperMovimentos,
              icon: Icons.receipt_long_outlined,
            ),
          ],
        );
      },
    );
  }

  Widget _summaryCard(
    ThemeData theme, {
    required double width,
    required String label,
    required Widget value,
    required String helper,
    required IconData icon,
    bool highlight = false,
  }) {
    final colorScheme = theme.colorScheme;
    final tokens = WebThemeTokens.of(context);
    final Color accent = highlight ? tokens.info : colorScheme.primary;
    return SizedBox(
      width: width,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: highlight ? tokens.surfaceMuted : tokens.cardBackground,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(
            color: highlight ? tokens.selectedBorder : tokens.cardBorder,
          ),
          boxShadow: <BoxShadow>[
            BoxShadow(
              color: colorScheme.shadow.withValues(alpha: 0.05),
              blurRadius: 12,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: Row(
          children: <Widget>[
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color:
                    highlight ? tokens.selectedBackground : tokens.surfaceMuted,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(icon, color: accent, size: 21),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: tokens.secondaryText,
                      fontWeight: FontWeight.w700,
                      fontSize: 12,
                    ),
                  ),
                  const SizedBox(height: 4),
                  value,
                  const SizedBox(height: 2),
                  Text(
                    helper,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(color: tokens.mutedText, fontSize: 12),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _animatedCurrencyText(
    ThemeData theme, {
    required String animationKey,
    required double value,
    bool highlight = false,
    double fontSize = 20,
    TextAlign textAlign = TextAlign.end,
  }) {
    final regionalizacao = context.watch<LocaleSettingsProvider>();
    final color = WebThemeTokens.of(context).primaryText;
    return TweenAnimationBuilder<double>(
      key: ValueKey<String>(
        '$animationKey:${regionalizacao.currencyCode}:${value.toStringAsFixed(4)}',
      ),
      tween: Tween<double>(begin: 0, end: value),
      duration: const Duration(milliseconds: 720),
      curve: Curves.easeOutCubic,
      builder: (context, animatedValue, child) {
        return Text(
          regionalizacao.formatCurrency(animatedValue),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          textAlign: textAlign,
          style: TextStyle(
            color: color,
            fontSize: fontSize,
            fontWeight: FontWeight.w900,
          ),
        );
      },
    );
  }

  Widget _buildPainelAbertura(ThemeData theme) {
    final cashDeskLabel = context.t('caixa.operacoes.mobile.cashDesk');
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: _cardDecoration(theme),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          _sectionHeader(
            theme,
            title: 'Abertura de caixa',
            subtitle:
                'Defina o caixa, o troco inicial e inicie a operação do dia.',
            icon: Icons.lock_open_rounded,
          ),
          const SizedBox(height: 18),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: <Widget>[
              _buildFieldBox(
                theme,
                width: 340,
                label: cashDeskLabel,
                child: SixWebSelectField(
                  label: cashDeskLabel,
                  showInlineLabel: false,
                  icon: Icons.store_mall_directory_outlined,
                  value: _caixaParaAbrir?.id ?? '',
                  displayValue: _caixaSelecionado?.nome ?? _avisoSelecao,
                  items: [for (final desk in _caixasDisponiveis) desk.id],
                  beforeOpen: _atualizarOcupacao,
                  itemEnabled: (id) => !_ocupados.contains(id),
                  itemLabel: (id) {
                    final nome = _primeiroCaixaPorId(id)?.nome ?? id;
                    final caixa = _primeiroCaixaPorId(id);
                    return caixa == null ? nome : '$nome · ${_estadoCaixa(caixa)}';
                  },
                  enabled: !_confirmandoAberturaCaixa &&
                      (_usuarioEhAdministrador || _caixasDisponiveis.isNotEmpty),
                  onSelected: (id) => setState(() {
                    _caixaSelecionado = _primeiroCaixaPorId(id);
                    if (_idsFiltro != null) _idsFiltro = {id};
                  }),
                  addLabel: context.t('cashDesk.create.add'),
                  onAdd: _usuarioEhAdministrador ? () => _editarNomeCaixa() : null,
                  editLabel: context.t('cashDesk.rename.title'),
                  onEdit: _usuarioEhAdministrador ? (id) {
                    final caixa = _primeiroCaixaPorId(id);
                    if (caixa != null) _editarNomeCaixa(atual: caixa);
                  } : null,
                ),
              ),
              _buildFieldBox(
                theme,
                width: 220,
                label: 'Troco inicial',
                child: _buildTextField(
                  theme,
                  controller: _trocoInicialController,
                  hint: context.read<LocaleSettingsProvider>().formatDecimal(0),
                  prefix: _currencyInputPrefix(),
                ),
              ),
              _buildFieldBox(
                theme,
                width: 280,
                label: 'Colaborador responsável',
                child: _usuarioEhAdministrador && widget.onCaixaDisponivelParaVenda == null ? SixWebSelectField(
                  label: context.t('caixa.operacoes.mobile.responsible'), showInlineLabel: false, value: _responsavel ?? '',
                  displayValue: _elegiveis[_responsavel] ?? (_minhaSessao == null && _responsavel == null ? (UsuarioProvider().usuario?.nomeDeGuerra ?? '--') : context.t('cashDesk.chooseOperator')),
                  items: [if (_minhaSessao == null) '', ..._elegiveis.keys], enabled: !_isLoading && !_confirmandoAberturaCaixa,
                  beforeOpen: _atualizarOcupacao,
                  itemLabel: (id) => _elegiveis[id] ?? (UsuarioProvider().usuario?.nomeDeGuerra ?? '--'),
                  onSelected: (id) => setState(() => _responsavel = id.isEmpty ? null : id),
                ) : _buildReadOnlyField(
                  theme,
                  UsuarioProvider().usuario?.nomeDeGuerra ?? '--',
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          if (_minhaSessao != null && _responsavel == null) ...[
            Text(context.t('cashDesk.alreadyOperating').replaceAll('{caixa}', _minhaSessao!.nomeCaixa)),
            TextButton(onPressed: _verMeuCaixa, child: Text(context.t('cashDesk.viewOwn'))),
          ],
          FilledButton.icon(
            onPressed:
                _isLoading || _confirmandoAberturaCaixa || !_operadorDisponivel || _caixaParaAbrir == null ? null : _abrirCaixa,
            icon: const Icon(Icons.play_arrow_rounded),
            label: Text(context.t('interface.abrirCaixa', fallback: 'Abrir caixa')),
          ),
        ],
      ),
    );
  }

  Widget _buildContextoOperacao(ThemeData theme) {
    final CaixaSessao? sessao = _sessaoEmFoco;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: _cardDecoration(theme),
      child: Wrap(
        spacing: 12,
        runSpacing: 12,
        children: <Widget>[
          _miniMetric(
            theme,
            title: 'Caixa',
            value:
                _visaoConsolidada
                    ? _rotuloFiltro
                    : sessao?.nomeCaixa ?? '--',
            icon: Icons.store_mall_directory_outlined,
          ),
          _miniMetric(
            theme,
            title: _visaoConsolidada ? 'Sessões abertas' : 'Abertura',
            value:
                _visaoConsolidada
                    ? '${_sessoesDoFiltro.length}'
                    : _formatDateTime(sessao?.dataHoraAbertura),
            icon: Icons.schedule_rounded,
          ),
          _miniMetric(
            theme,
            title:
                _visaoConsolidada ? 'Troco consolidado' : 'Troco inicial',
            valueWidget: _animatedCurrencyText(
              theme,
              animationKey: 'contexto-troco-inicial',
              value:
                  _visaoConsolidada
                      ? (_resumo?.trocoInicial ?? 0)
                      : (sessao?.valorAbertura ?? 0),
              fontSize: 14.5,
              textAlign: TextAlign.start,
            ),
            icon: Icons.account_balance_wallet_outlined,
          ),
          if (!_visaoConsolidada && sessao != null && _temCaixaAberto)
            _miniMetric(theme, title: context.t('cashAge.title'),
              valueWidget: cashAge(sessao.dataHoraAbertura), icon: Icons.timer_outlined),
        ],
      ),
    );
  }

  Widget _miniMetric(
    ThemeData theme, {
    required String title,
    String? value,
    Widget? valueWidget,
    required IconData icon,
  }) {
    final tokens = WebThemeTokens.of(context);
    return Container(
      constraints: const BoxConstraints(minWidth: 190, maxWidth: 270),
      padding: const EdgeInsets.all(14),
      decoration: _softBox(theme),
      child: Row(
        children: <Widget>[
          Icon(icon, color: Theme.of(context).colorScheme.primary, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: tokens.secondaryText,
                    fontSize: 12,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 3),
                valueWidget ??
                    Text(
                      value ?? '--',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontWeight: FontWeight.w900,
                        fontSize: 14.5,
                      ),
                    ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildHistorico(ThemeData theme) {
    final tokens = WebThemeTokens.of(context);
    final regionalizacao = context.watch<LocaleSettingsProvider>();
    final results = historyPage?.rows ?? _movimentosHistoricoFiltrados();
    final movimentosVisiveis = historyPage == null
        ? results.skip(historyIndex * 50).take(50).toList()
        : results;
    final count = historyPage?.total ?? results.length;
    final opcoesNatureza = _opcoesFiltroHistoricoNatureza();
    final opcoesStatus = _opcoesFiltroHistoricoStatus();
    final opcoesTipo = _opcoesFiltroHistoricoTipo();
    final opcoesForma = _opcoesFiltroHistoricoForma();
    const double campoFiltroLargura = 220;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: _cardDecoration(theme),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: _sectionHeader(
                  theme,
                  title: 'Histórico de movimentações',
                  subtitle: context
                      .t('cashAge.visible')
                      .replaceAll('{n}', regionalizacao.formatInteger(count)),
                  icon: Icons.history_rounded,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: _softBox(theme),
            child: Wrap(
              spacing: 10,
              runSpacing: 10,
              children: <Widget>[
                for (final period in [_periodoHoje, _periodoSessao, _periodoIntervaloPersonalizado])
                  ChoiceChip(
                    label: Text(_historicoPeriodoItemLabel(period)),
                    selected: _periodoHistoricoSelecionado == period,
                    onSelected: (_) => _selecionarPeriodoHistorico(period),
                  ),
                SixWebSelectField(
                  width: campoFiltroLargura,
                  label: _txt('caixa.operacoes.historyPeriod', 'Período'),
                  value: _historicoPeriodoFiltroLabel(regionalizacao),
                  items: <String>[
                    for (final String value in _periodosFiltroHistorico)
                      _historicoPeriodoItemLabel(value),
                  ],
                  icon: Icons.date_range_rounded,
                  onSelected: (String selected) {
                    _selecionarPeriodoHistorico(
                      _historicoPeriodoValueFromLabel(selected),
                    );
                  },
                ),
                if (opcoesNatureza.length > 1)
                  _buildHistoricoPopupFiltro(
                    theme,
                    icon: Icons.compare_arrows_rounded,
                    title: _txt('caixa.operacoes.historyNature', 'Natureza'),
                    value: _filtroHistoricoNatureza,
                    options: opcoesNatureza,
                    onSelected:
                        (value)
                            { setState(() => _filtroHistoricoNatureza = value); changePage(0); },
                  ),
                if (opcoesStatus.length > 1)
                  _buildHistoricoPopupFiltro(
                    theme,
                    icon: Icons.flag_outlined,
                    title: _txt('caixa.operacoes.historyStatus', 'Status'),
                    value: _filtroHistoricoStatus,
                    options: opcoesStatus,
                    onSelected:
                        (value)
                            { setState(() => _filtroHistoricoStatus = value); changePage(0); },
                  ),
                if (opcoesTipo.length > 1)
                  _buildHistoricoPopupFiltro(
                    theme,
                    icon: Icons.receipt_long_outlined,
                    title: _txt('caixa.operacoes.historyOperation', 'Operação'),
                    value: _filtroHistoricoTipo,
                    options: opcoesTipo,
                    onSelected:
                        (value) { setState(() => _filtroHistoricoTipo = value); changePage(0); },
                  ),
                if (opcoesForma.length > 1)
                  _buildHistoricoPopupFiltro(
                    theme,
                    icon: Icons.payments_outlined,
                    title: _txt('caixa.operacoes.historyMethod', 'Forma'),
                    value: _filtroHistoricoForma,
                    options: opcoesForma,
                    onSelected:
                        (value)
                            { setState(() => _filtroHistoricoForma = value); changePage(0); },
                  ),
                if (_temFiltrosHistoricoAtivos)
                  OutlinedButton.icon(
                    onPressed: _limparFiltrosHistorico,
                    icon: const Icon(Icons.filter_alt_off_rounded, size: 18),
                    label: Text(
                      _txt(
                        'caixa.operacoes.historyClearFilters',
                        'Limpar filtros',
                      ),
                    ),
                    style: _outlinedButtonStyle(theme),
                  ),
              ],
            ),
          ),
          if (_usaPeriodoHistoricoPersonalizado) ...<Widget>[
            const SizedBox(height: 12),
            Wrap(
              spacing: 10,
              runSpacing: 10,
              children: <Widget>[
                _HistoricoDateFilterButton(
                  tokens: tokens,
                  width: campoFiltroLargura,
                  label: _txt(
                    'caixa.operacoes.historyStartDate',
                    'Data inicial',
                  ),
                  value: regionalizacao.formatDate(
                    _dataHistoricoInicioPersonalizada,
                  ),
                  onPressed:
                      () =>
                          _selecionarDataHistoricoPersonalizada(inicial: true),
                ),
                _HistoricoDateFilterButton(
                  tokens: tokens,
                  width: campoFiltroLargura,
                  label: _txt('caixa.operacoes.historyEndDate', 'Data final'),
                  value: regionalizacao.formatDate(
                    _dataHistoricoFimPersonalizada,
                  ),
                  onPressed:
                      () =>
                          _selecionarDataHistoricoPersonalizada(inicial: false),
                ),
              ],
            ),
          ],
          const SizedBox(height: 14),
          Text(context.t('cashAge.scope')),
          const SizedBox(height: 8),
          if (readingHistory)
            const LinearProgressIndicator()
          else if (historyError)
            TextButton(onPressed: readHistory, child: Text(context.t('cashAge.failed') + ' ↻'))
          else if (movimentosVisiveis.isEmpty)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(18),
              decoration: _softBox(theme),
              child: CashEmpty(historyPage?.sessionTotal ?? _movimentos.length, regionalizacao.formatInteger(historyPage?.sessionTotal ?? _movimentos.length),
                _periodoHistoricoSelecionado == _periodoHoje &&
                _filtroHistoricoNatureza == null && _filtroHistoricoStatus == null &&
                _filtroHistoricoTipo == null && _filtroHistoricoForma == null, _limparFiltrosHistorico),
            )
          else
            ListView.separated(
              shrinkWrap: true,
              primary: false,
              itemCount: movimentosVisiveis.length,
              separatorBuilder: (_, __) => const SizedBox(height: 10),
              itemBuilder:
                  (context, index) =>
                      _buildMovimentoCard(theme, movimentosVisiveis[index]),
            ),
          if (!readingHistory && !historyError)
            CashPages(historyIndex, count, changePage),
        ],
      ),
    );
  }

  Widget _buildHistoricoPopupFiltro(
    ThemeData theme, {
    required IconData icon,
    required String title,
    required String? value,
    required List<_HistoricoFiltroOption> options,
    required ValueChanged<String?> onSelected,
  }) {
    final tokens = WebThemeTokens.of(context);
    final selectedLabel = _labelFiltroHistoricoSelecionado(options, value);
    return PopupMenuButton<String>(
      tooltip: title,
      color: tokens.surfaceElevated,
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      onSelected:
          (selected) =>
              onSelected(selected == _historicoTodosKey ? null : selected),
      itemBuilder: (context) {
        final List<_HistoricoFiltroOption> menuOptions =
            <_HistoricoFiltroOption>[
              _HistoricoFiltroOption(
                value: _historicoTodosKey,
                label: _txt('common.all', 'Todos'),
              ),
              ...options,
            ];
        return menuOptions
            .map((option) {
              final bool selected =
                  value == null
                      ? option.value == _historicoTodosKey
                      : option.value == value;
              return PopupMenuItem<String>(
                value: option.value,
                child: Row(
                  children: <Widget>[
                    Icon(
                      selected
                          ? Icons.check_circle_rounded
                          : Icons.radio_button_unchecked_rounded,
                      size: 18,
                      color: selected ? Theme.of(context).colorScheme.primary : tokens.secondaryText,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        option.label,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: tokens.primaryText,
                          fontWeight:
                              selected ? FontWeight.w800 : FontWeight.w600,
                        ),
                      ),
                    ),
                  ],
                ),
              );
            })
            .toList(growable: false);
      },
      child: Container(
        constraints: const BoxConstraints(minWidth: 170, maxWidth: 240),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: tokens.cardBackground,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(
            color: value == null ? tokens.cardBorder : tokens.selectedBorder,
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(icon, size: 18, color: tokens.secondaryText),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                '$title: $selectedLabel',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: tokens.primaryText,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Icon(Icons.expand_more_rounded, size: 18, color: tokens.mutedText),
          ],
        ),
      ),
    );
  }

  Widget _buildMovimentoCard(ThemeData theme, MovimentoCaixa movimento) {
    final cor = _corPorNatureza(movimento.natureza);
    final forma = _descricaoTipoRecebimentoMovimento(movimento);
    final tokens = WebThemeTokens.of(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: tokens.surfaceMuted,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: tokens.cardBorder),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final compact = constraints.maxWidth < 760;
          final main = Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: Color.alphaBlend(
                    cor.withValues(alpha: 0.10),
                    tokens.cardBackground,
                  ),
                  borderRadius: BorderRadius.circular(15),
                ),
                child: Icon(
                  movimento.natureza.toLowerCase() == 'entrada'
                      ? Icons.south_west_rounded
                      : Icons.north_east_rounded,
                  color: cor,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: <Widget>[
                        Text(
                          _labelTipo(movimento.tipoMovimento),
                          style: const TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                        _statusPill(
                          _labelStatusMovimento(movimento.status),
                          _corPorStatus(movimento.status),
                        ),
                        _statusPill(_labelNatureza(movimento.natureza), cor),
                        _statusPill(forma, tokens.info),
                      ],
                    ),
                    const SizedBox(height: 7),
                    Text(
                      movimento.observacao.isEmpty
                          ? 'Sem observação informada.'
                          : movimento.observacao,
                      style: TextStyle(
                        color: tokens.secondaryText,
                        height: 1.35,
                      ),
                    ),
                    const SizedBox(height: 9),
                    Wrap(
                      spacing: 12,
                      runSpacing: 8,
                      children: <Widget>[
                        _inlineInfo(
                          theme,
                          Icons.person_outline_rounded,
                          '${_rotuloOperador(movimento)} · ${_operadorMovimento(movimento)}',
                        ),
                        _inlineInfo(theme, Icons.store_outlined, _caixaDoMovimento(movimento)),
                        _inlineInfo(theme, Icons.payments_outlined, forma),
                        _inlineInfo(
                          theme,
                          Icons.receipt_long_outlined,
                          movimento.referencia.isEmpty
                              ? 'Sem referência'
                              : movimento.referencia,
                        ),
                        if (movimento.codigoOperacao.trim().isNotEmpty)
                          _inlineInfo(
                            theme,
                            Icons.tag_rounded,
                            movimento.codigoOperacao,
                          ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          );

          final actions = Column(
            crossAxisAlignment:
                compact ? CrossAxisAlignment.start : CrossAxisAlignment.end,
            children: <Widget>[
              Text(
                _formatCurrency(movimento.valor),
                style: TextStyle(
                  color: cor,
                  fontSize: 22,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 4),
              Text(
                _formatDateTime(movimento.dataHoraMovimento),
                style: TextStyle(
                  color: tokens.mutedText,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w600,
                ),
              ),
              const SizedBox(height: 9),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: <Widget>[
                  OutlinedButton(
                    onPressed: () => _abrirDetalhesMovimento(movimento),
                    child: Text(context.t('interface.detalhes', fallback: 'Detalhes')),
                  ),
                  if (movimento.status.toLowerCase() != 'cancelada' && (movimento.estornoDisponivel ? context.watch<ColaboradorAutorizacoesProvider?>()?.podeEstornarDe(movimento.idColaborador) == true : !movimento.recebimentoVinculadoAoFinanceiro && !_somenteEstorno && (!movimento.ehRecebimento || context.watch<ColaboradorAutorizacoesProvider?>()?.podeEstornarDe(movimento.idColaborador) == true)))
                    OutlinedButton(
                      onPressed: () => _cancelarMovimento(movimento),
                      child: Text(movimento.estornoDisponivel ? context.t('receipt.reverse') : context.t('common.cancel')),
                    ),
                ],
              ),
            ],
          );

          return compact
              ? Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[main, const SizedBox(height: 12), actions],
              )
              : Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Expanded(child: main),
                  const SizedBox(width: 14),
                  ConstrainedBox(
                    constraints: const BoxConstraints(minWidth: 210),
                    child: actions,
                  ),
                ],
              );
        },
      ),
    );
  }

  Widget _buildResumoLateral(ThemeData theme) {
    return Column(
      children: <Widget>[
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(18),
          decoration: _cardDecoration(theme),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              _sectionHeader(
                theme,
                title: 'Conferência por forma',
                subtitle: 'Resumo pelos tipos configurados no caixa.',
                icon: Icons.fact_check_outlined,
              ),
              const SizedBox(height: 14),
              ..._linhasResumoPorTipoRecebimento().map(
                (linha) => _buildResumoSecundario(
                  theme,
                  label: linha.label,
                  value: linha.valor,
                ),
              ),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(18),
          decoration: _cardDecoration(theme),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              _sectionHeader(
                theme,
                title: 'Checklist operacional',
                subtitle: 'Conferência rápida da sessão.',
                icon: Icons.rule_folder_outlined,
              ),
              const SizedBox(height: 14),
              _checkItem(
                theme,
                checked: _temCaixaAberto,
                title: 'Caixa aberto',
              ),
              _checkItem(
                theme,
                checked: (historyPage?.sessionTotal ?? _movimentos.length) > 0,
                title: 'Movimentações registradas',
              ),
              _checkItem(
                theme,
                checked: _movimentos.any(
                  (m) => m.status.toLowerCase() == 'pendenteconferencia',
                ),
                title: 'Há pendências para conferência',
              ),
              _checkItem(
                theme,
                checked: _mostrarPainelFechamento,
                title: 'Fechamento preparado',
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildPainelFechamento(ThemeData theme) {
    if (_visaoConsolidada) {
      return const SizedBox.shrink();
    }
    final resumo = _resumo;
    if (resumo == null) return const SizedBox.shrink();

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: _cardDecoration(theme),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          _sectionHeader(
            theme,
            title: 'Fechamento de caixa',
            subtitle:
                'Informe os valores apurados para comparar com o saldo esperado.',
            icon: Icons.task_alt_rounded,
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 12,
            runSpacing: 12,
            children: <Widget>[
              _buildFieldBox(
                theme,
                width: 230,
                label:
                    '${_labelTipoRecebimentoPorCodigo('tipo1', 'Dinheiro')} apurado',
                child: _buildTextField(
                  theme,
                  controller: _fechamentoDinheiroController,
                  hint: _formatCurrency(resumo.totalDinheiro),
                  prefix: _currencyInputPrefix(),
                ),
              ),
              _buildFieldBox(
                theme,
                width: 230,
                label:
                    '${_labelTipoRecebimentoPorCodigo('tipo2', 'Pix')} apurado',
                child: _buildTextField(
                  theme,
                  controller: _fechamentoPixController,
                  hint: _formatCurrency(resumo.totalPix),
                  prefix: _currencyInputPrefix(),
                ),
              ),
              _buildFieldBox(
                theme,
                width: 250,
                label: 'Cartões apurados',
                child: _buildTextField(
                  theme,
                  controller: _fechamentoCartaoController,
                  hint: _formatCurrency(
                    resumo.totalCartaoCredito + resumo.totalCartaoDebito,
                  ),
                  prefix: _currencyInputPrefix(),
                ),
              ),
              SizedBox(
                width: 280,
                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: _softBox(theme),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        context.t('interface.saldoEsperado', fallback: 'Saldo esperado'),
                        style: TextStyle(
                          color: WebThemeTokens.of(context).secondaryText,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 8),
                      _animatedCurrencyText(
                        theme,
                        animationKey: 'fechamento-saldo-esperado',
                        value: resumo.saldoEsperado,
                        fontSize: 22,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          _buildFieldBox(
            theme,
            width: double.infinity,
            label: 'Observação do fechamento',
            child: TextField(
              maxLength: 1000,
              maxLengthEnforcement: LimiteEntrada.controlePorFormatador,
              inputFormatters: [const LimiteEntrada(1000)],
              controller: _fechamentoObservacaoController,
              maxLines: 3,
              decoration: _inputDecoration(
                theme,
                hint:
                    'Detalhe divergências, conferências e observações finais.',
              ),
            ),
          ),
          const SizedBox(height: 16),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: <Widget>[
              FilledButton.icon(
                onPressed: _isLoading ? null : _confirmarEncerramentoSessao,
                icon: const Icon(Icons.task_alt_rounded),
                label: Text(context.t('interface.concluirFechamento', fallback: 'Concluir fechamento')),
              ),
              OutlinedButton.icon(
                onPressed:
                    () => setState(() => _mostrarPainelFechamento = false),
                icon: const Icon(Icons.close_rounded),
                label: Text(context.t('interface.cancelarFechamento', fallback: 'Cancelar fechamento')),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _sectionHeader(
    ThemeData theme, {
    required String title,
    required String subtitle,
    required IconData icon,
  }) {
    final tokens = WebThemeTokens.of(context);
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: tokens.selectedBackground,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Icon(icon, color: Theme.of(context).colorScheme.primary, size: 22,),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(
                title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.titleMedium?.copyWith(
                  color: tokens.primaryText,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: tokens.secondaryText,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildResumoSecundario(
    ThemeData theme, {
    required String label,
    required double value,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
          Flexible(
            child: Align(
              alignment: Alignment.centerRight,
              child: _animatedCurrencyText(
                theme,
                animationKey: 'resumo-tipo-$label',
                value: value,
                fontSize: 14,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _checkItem(
    ThemeData theme, {
    required bool checked,
    required String title,
  }) {
    final tokens = WebThemeTokens.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: <Widget>[
          Icon(
            checked ? Icons.check_circle_rounded : Icons.radio_button_unchecked,
            size: 19,
            color: checked ? tokens.success : tokens.statusNeutral,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              title,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }

  Widget _statusPill(String label, Color color) {
    final tokens = WebThemeTokens.of(context);
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Color.alphaBlend(
          color.withValues(alpha: 0.10),
          tokens.cardBackground,
        ),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.36)),
      ),
      child: Text(
        label,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          color: color,
          fontSize: 12,
          fontWeight: FontWeight.w900,
        ),
      ),
    );
  }

  Widget _inlineInfo(ThemeData theme, IconData icon, String text) {
    final tokens = WebThemeTokens.of(context);
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Icon(icon, size: 15, color: tokens.mutedText),
        const SizedBox(width: 6),
        Flexible(
          child: Text(
            text,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: tokens.secondaryText,
              fontSize: 12.8,
              fontWeight: FontWeight.w600,
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildFieldBox(
    ThemeData theme, {
    required double width,
    required String label,
    required Widget child,
    bool showLabel = true,
  }) {
    final tokens = WebThemeTokens.of(context);
    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        if (showLabel) ...<Widget>[
          Text(
            label,
            style: TextStyle(
              color: tokens.secondaryText,
              fontSize: 13,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 8),
        ],
        child,
      ],
    );
    return width == double.infinity
        ? SizedBox(width: double.infinity, child: content)
        : SizedBox(width: width, child: content);
  }

  Widget _buildReadOnlyField(ThemeData theme, String value) {
    final tokens = WebThemeTokens.of(context);
    return Container(
      height: 52,
      alignment: Alignment.centerLeft,
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: _softBox(theme, radius: 16),
      child: Text(
        value,
        overflow: TextOverflow.ellipsis,
        style: TextStyle(
          color: tokens.primaryText,
          fontWeight: FontWeight.w800,
        ),
      ),
    );
  }

  Widget _buildTextField(
    ThemeData theme, {
    required TextEditingController controller,
    required String hint,
    String? prefix,
  }) {
    return TextField(
      inputFormatters: [const LimiteEntrada(LimiteEntrada.valor)],
      controller: controller,
      decoration: _inputDecoration(theme, hint: hint, prefixText: prefix),
    );
  }

  Future<CaixaOuGuiche?> _editarNomeCaixa({CaixaOuGuiche? atual, bool selecionar = true}) async {
    final novo = await showSixWebDialog<CaixaOuGuiche>(
      context: context,
      barrierDismissible: false,
      builder: (dialogContext) => AlertDialog(
        title: Text(dialogContext.t(atual == null ? 'cashDesk.create.add' : 'cashDesk.rename.title')),
        content: SizedBox(width: 360, child: CashDeskNameForm(
          service: _caixaService,
          existing: _caixasDisponiveis,
          current: atual,
        )),
      ),
    );
    if (!mounted || novo == null) return null;
    setState(() {
      _caixasDisponiveis = [
        for (final desk in _caixasDisponiveis) desk.id == novo.id ? novo : desk,
        if (!_caixasDisponiveis.any((desk) => desk.id == novo.id)) novo,
      ];
      if (selecionar && (atual == null || _caixaSelecionado?.id == novo.id)) {
        _caixaSelecionado = novo;
      }
    });
    return novo;
  }

  Widget _buildFiltroCaixaAction() => SixWebMultiSelectField(
    width: 260,
    label: context.t('cashDesk.filter.title'),
    value: _rotuloFiltro,
    icon: Icons.store_outlined,
    enabled: !_isLoading,
    allLabel: context.t('cashDesk.filter.all'),
    createAction: _usuarioEhAdministrador ? (
      label: context.t('cashDesk.create.add'),
      create: () async {
        final caixa = await _editarNomeCaixa(selecionar: false);
        return caixa == null ? null : SixWebMultiSelectOption(value: caixa.id, label: caixa.nome);
      },
    ) : null,
    searchHint: context.t('common.search'),
    emptyLabel: _txt('caixa.operacoes.mobile.noCashDesk', 'Nenhum caixa disponível.'),
    selectedValues: _selecaoAtual,
    options: [for (final caixa in _caixasDisponiveis)
      SixWebMultiSelectOption(
        value: caixa.id,
        label: caixa.nome,
        badge: _estadoCaixa(caixa),
      )],
    onChanged: (ids) {
      setState(() {
        _idsFiltro = ids;
        _mostrarPainelFechamento = false;
      });
      _carregarDadosIniciais();
    },
  );

  InputDecoration _inputDecoration(
    ThemeData theme, {
    required String? hint,
    String? prefixText,
  }) {
    final tokens = WebThemeTokens.of(context);
    return InputDecoration(
      hintText: hint,
      prefixText: prefixText == null ? null : context.read<LocaleSettingsProvider>().currencyPrefix,
      suffixText: prefixText == null ? null : context.read<LocaleSettingsProvider>().currencySuffix,
      filled: true,
      fillColor: tokens.inputBackground,
      hintStyle: TextStyle(color: tokens.mutedText),
      prefixStyle: TextStyle(
        color: tokens.secondaryText,
        fontWeight: FontWeight.w700,
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: tokens.cardBorder),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: tokens.selectedBorder, width: 1.4),
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: tokens.cardBorder),
      ),
    );
  }

  ButtonStyle _outlinedButtonStyle(ThemeData theme) => SixWebActionStyles.secondary(context);

  ButtonStyle _filledButtonStyle(ThemeData theme) => SixWebActionStyles.primary(context);

  CheckboxThemeData _checkboxTheme(ThemeData theme) {
    final tokens = WebThemeTokens.of(context);
    return CheckboxThemeData(
      fillColor: WidgetStateProperty.resolveWith<Color>((states) {
        if (states.contains(WidgetState.disabled)) {
          return tokens.disabledBackground;
        }
        if (states.contains(WidgetState.selected)) {
          return tokens.info;
        }
        return Colors.transparent;
      }),
      checkColor: WidgetStateProperty.all(const Color(0xFF08111F)),
      side: BorderSide(color: tokens.secondaryText, width: 1.5),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(6)),
    );
  }

  BoxDecoration _cardDecoration(ThemeData theme) {
    final tokens = WebThemeTokens.of(context);
    return BoxDecoration(
      color: tokens.cardBackground,
      borderRadius: BorderRadius.circular(24),
      border: Border.all(color: tokens.cardBorder),
      boxShadow: <BoxShadow>[
        BoxShadow(
          color: theme.colorScheme.shadow.withValues(alpha: 0.045),
          blurRadius: 12,
          offset: const Offset(0, 6),
        ),
      ],
    );
  }

  BoxDecoration _softBox(ThemeData theme, {double radius = 18}) {
    final tokens = WebThemeTokens.of(context);
    return BoxDecoration(
      color: tokens.surfaceMuted,
      borderRadius: BorderRadius.circular(radius),
      border: Border.all(color: tokens.cardBorder),
    );
  }

  List<TiposRecebimento> _tiposRecebimentoAtivosOrdenados() {
    return _tiposRecebimento.where((item) => item.ativo).toList(growable: false)
      ..sort((a, b) => a.ordemExibicao.compareTo(b.ordemExibicao));
  }

  bool get _temFiltrosHistoricoAtivos =>
      _periodoHistoricoSelecionado != _periodoSessao ||
      _filtroHistoricoNatureza != null ||
      _filtroHistoricoStatus != null ||
      _filtroHistoricoTipo != null ||
      _filtroHistoricoForma != null;

  bool get _usaPeriodoHistoricoPersonalizado =>
      _periodoHistoricoSelecionado == _periodoIntervaloPersonalizado;

  void _limparFiltrosHistorico() {
    setState(() {
      final DateTime hoje = _hojeNormalizado();
      _periodoHistoricoSelecionado = _periodoSessao;
      _dataHistoricoInicial = hoje;
      _dataHistoricoFinal = hoje;
      _dataHistoricoInicioPersonalizada = hoje;
      _dataHistoricoFimPersonalizada = hoje;
      _filtroHistoricoNatureza = null;
      _filtroHistoricoStatus = null;
      _filtroHistoricoTipo = null;
      _filtroHistoricoForma = null;
    });
    changePage(0);
  }

  List<MovimentoCaixa> _movimentosHistoricoFiltrados() {
    Iterable<MovimentoCaixa> movimentos = _movimentos;
    if (_periodoHistoricoSelecionado != _periodoSessao) {
      final periodo = _resolverPeriodoHistoricoSelecionado();
      movimentos = movimentos.where((m) => _isWithinDateRange(m.dataHoraMovimento, periodo));
    }

    if (_filtroHistoricoNatureza != null) {
      movimentos = movimentos.where(
        (m) =>
            _normalizeHistoricoFiltro(m.natureza) == _filtroHistoricoNatureza,
      );
    }

    if (_filtroHistoricoStatus != null) {
      movimentos = movimentos.where(
        (m) => _normalizeHistoricoFiltro(m.status) == _filtroHistoricoStatus,
      );
    }

    if (_filtroHistoricoTipo != null) {
      movimentos = movimentos.where(
        (m) =>
            _normalizeHistoricoFiltro(m.tipoMovimento) == _filtroHistoricoTipo,
      );
    }

    if (_filtroHistoricoForma != null) {
      movimentos = movimentos.where(
        (m) => _chaveFiltroHistoricoForma(m) == _filtroHistoricoForma,
      );
    }

    return movimentos.toList(growable: false);
  }

  DateTime _hojeNormalizado() {
    final DateTime agora = context.read<LocaleSettingsProvider>().calendarNow;
    return DateTime(agora.year, agora.month, agora.day);
  }

  DateTime _normalizarData(DateTime value) {
    return DateTime(value.year, value.month, value.day);
  }

  DateTimeRange _resolverPeriodoHistoricoSelecionado() {
    final DateTime hoje = _hojeNormalizado();
    switch (_periodoHistoricoSelecionado) {
      case _periodoHoje:
        return DateTimeRange(start: hoje, end: hoje);
      case _periodoUltimos7Dias:
        return DateTimeRange(
          start: DateTime(hoje.year, hoje.month, hoje.day - 6),
          end: hoje,
        );
      case _periodoEsteMes:
        return DateTimeRange(
          start: DateTime(hoje.year, hoje.month, 1),
          end: hoje,
        );
      case _periodoMesPassado:
        final DateTime inicioMesAtual = DateTime(hoje.year, hoje.month, 1);
        final DateTime ultimoDiaMesPassado = inicioMesAtual.subtract(
          const Duration(days: 1),
        );
        return DateTimeRange(
          start: DateTime(
            ultimoDiaMesPassado.year,
            ultimoDiaMesPassado.month,
            1,
          ),
          end: ultimoDiaMesPassado,
        );
      case _periodoIntervaloPersonalizado:
        final DateTime inicio = _normalizarData(
          _dataHistoricoInicioPersonalizada,
        );
        final DateTime fim = _normalizarData(_dataHistoricoFimPersonalizada);
        return DateTimeRange(
          start: inicio.isAfter(fim) ? fim : inicio,
          end: fim.isBefore(inicio) ? inicio : fim,
        );
      case _periodoUltimos30Dias:
      default:
        return DateTimeRange(
          start: DateTime(hoje.year, hoje.month, hoje.day - 29),
          end: hoje,
        );
    }
  }

  void _sincronizarPeriodoHistoricoComDatas() {
    if (_periodoHistoricoSelecionado == _periodoSessao) return;
    final DateTimeRange periodo = _resolverPeriodoHistoricoSelecionado();
    _dataHistoricoInicial = periodo.start;
    _dataHistoricoFinal = periodo.end;
  }

  void _ajustarPeriodoHistoricoPersonalizadoSeguro() {
    final DateTime inicio = _normalizarData(_dataHistoricoInicioPersonalizada);
    final DateTime fim = _normalizarData(_dataHistoricoFimPersonalizada);
    if (fim.isBefore(inicio)) {
      _dataHistoricoFimPersonalizada = inicio;
    }
  }

  void _selecionarPeriodoHistorico(String selected) {
    if (!_periodosFiltroHistorico.contains(selected) ||
        _periodoHistoricoSelecionado == selected) {
      return;
    }
    setState(() {
      _periodoHistoricoSelecionado = selected;
      if (_usaPeriodoHistoricoPersonalizado) {
        _ajustarPeriodoHistoricoPersonalizadoSeguro();
      }
      _sincronizarPeriodoHistoricoComDatas();
    });
    changePage(0);
  }

  Future<void> _selecionarDataHistoricoPersonalizada({
    required bool inicial,
  }) async {
    final DateTime atual =
        inicial
            ? _dataHistoricoInicioPersonalizada
            : _dataHistoricoFimPersonalizada;
    final DateTime firstDate =
        inicial ? DateTime(2020) : _dataHistoricoInicioPersonalizada;
    final DateTime? selecionada = await showDatePicker(
      builder: sixWebModalBackdrop,
      context: context,
      initialDate: atual,
      firstDate: firstDate,
      lastDate: context.read<LocaleSettingsProvider>().calendarNow.add(const Duration(days: 365),),
      helpText: _txt(
        inicial
            ? 'caixa.operacoes.historyStartDateHelp'
            : 'caixa.operacoes.historyEndDateHelp',
        inicial ? 'Selecionar data inicial' : 'Selecionar data final',
      ),
    );
    if (selecionada == null || !mounted) return;

    setState(() {
      final DateTime normalizada = _normalizarData(selecionada);
      if (inicial) {
        _dataHistoricoInicioPersonalizada = normalizada;
        _ajustarPeriodoHistoricoPersonalizadoSeguro();
      } else {
        _dataHistoricoFimPersonalizada = normalizada;
      }
      _sincronizarPeriodoHistoricoComDatas();
    });
    changePage(0);
  }

  String _historicoPeriodoItemLabel(String periodo) {
    switch (periodo) {
      case _periodoSessao:
        return context.t('cashDay.current');
      case _periodoHoje:
        return _txt('caixa.operacoes.historyPeriodToday', 'Hoje');
      case _periodoUltimos7Dias:
        return _txt('caixa.operacoes.historyPeriodLast7Days', 'Últimos 7 dias');
      case _periodoEsteMes:
        return _txt('caixa.operacoes.historyPeriodThisMonth', 'Este mês');
      case _periodoMesPassado:
        return _txt('caixa.operacoes.historyPeriodLastMonth', 'Mês passado');
      case _periodoIntervaloPersonalizado:
        return _txt(
          'caixa.operacoes.historyPeriodCustomRange',
          'Intervalo personalizado',
        );
      case _periodoUltimos30Dias:
      default:
        return _txt(
          'caixa.operacoes.historyPeriodLast30Days',
          'Últimos 30 dias',
        );
    }
  }

  String _historicoPeriodoFiltroLabel(LocaleSettingsProvider regionalizacao) {
    if (_usaPeriodoHistoricoPersonalizado) {
      return '${regionalizacao.formatDate(_dataHistoricoInicial)} - ${regionalizacao.formatDate(_dataHistoricoFinal)}';
    }
    return _historicoPeriodoItemLabel(_periodoHistoricoSelecionado);
  }

  String _historicoPeriodoValueFromLabel(String label) {
    for (final String value in _periodosFiltroHistorico) {
      if (_historicoPeriodoItemLabel(value) == label) {
        return value;
      }
    }
    return _periodoSessao;
  }

  List<_HistoricoFiltroOption> _opcoesFiltroHistoricoNatureza() {
    final Set<String> naturezas =
        (historyPage?.options ?? _movimentos)
            .map((m) => _normalizeHistoricoFiltro(m.natureza))
            .where((value) => value.isNotEmpty)
            .toSet();
    final List<_HistoricoFiltroOption> options = <_HistoricoFiltroOption>[];
    for (final value in <String>['entrada', 'saida']) {
      if (naturezas.contains(value)) {
        options.add(
          _HistoricoFiltroOption(value: value, label: _labelNatureza(value)),
        );
      }
    }
    return options;
  }

  List<_HistoricoFiltroOption> _opcoesFiltroHistoricoStatus() {
    final Map<String, String> labels = <String, String>{};
    for (final movimento in (historyPage?.options ?? _movimentos)) {
      final value = _normalizeHistoricoFiltro(movimento.status);
      if (value.isEmpty || labels.containsKey(value)) continue;
      labels[value] = _labelStatusMovimento(movimento.status);
    }

    final List<String> orderedKeys = <String>[
      'concluida',
      'aberta',
      'pendenteconferencia',
      'cancelada',
    ];
    final List<_HistoricoFiltroOption> options = <_HistoricoFiltroOption>[];
    for (final key in orderedKeys) {
      final label = labels.remove(key);
      if (label != null) {
        options.add(_HistoricoFiltroOption(value: key, label: label));
      }
    }

    final remaining =
        labels.entries.toList()..sort((a, b) => a.value.compareTo(b.value));
    options.addAll(
      remaining.map(
        (entry) => _HistoricoFiltroOption(value: entry.key, label: entry.value),
      ),
    );
    return options;
  }

  List<_HistoricoFiltroOption> _opcoesFiltroHistoricoTipo() {
    final Map<String, String> labels = <String, String>{};
    for (final movimento in (historyPage?.options ?? _movimentos)) {
      final value = _normalizeHistoricoFiltro(movimento.tipoMovimento);
      if (value.isEmpty || labels.containsKey(value)) continue;
      labels[value] = _labelTipo(movimento.tipoMovimento);
    }

    final entries =
        labels.entries.toList()..sort((a, b) => a.value.compareTo(b.value));
    return entries
        .map(
          (entry) =>
              _HistoricoFiltroOption(value: entry.key, label: entry.value),
        )
        .toList(growable: false);
  }

  List<_HistoricoFiltroOption> _opcoesFiltroHistoricoForma() {
    final Map<String, String> labels = <String, String>{};
    for (final movimento in (historyPage?.options ?? _movimentos)) {
      final value = _chaveFiltroHistoricoForma(movimento);
      if (value.isEmpty || labels.containsKey(value)) continue;
      labels[value] = _descricaoTipoRecebimentoMovimento(movimento);
    }

    final entries =
        labels.entries.toList()..sort((a, b) => a.value.compareTo(b.value));
    return entries
        .map(
          (entry) =>
              _HistoricoFiltroOption(value: entry.key, label: entry.value),
        )
        .toList(growable: false);
  }

  String _labelFiltroHistoricoSelecionado(
    List<_HistoricoFiltroOption> options,
    String? value,
  ) {
    if (value == null) {
      return _txt('common.all', 'Todos');
    }
    for (final option in options) {
      if (option.value == value) return option.label;
    }
    return _txt('common.all', 'Todos');
  }

  String _chaveFiltroHistoricoForma(MovimentoCaixa movimento) {
    final codigo = _normalizeHistoricoFiltro(movimento.codigoTipoRecebimento);
    if (codigo.isNotEmpty) return 'codigo:$codigo';
    final descricao = _normalizeHistoricoFiltro(
      _descricaoTipoRecebimentoMovimento(movimento),
    );
    return descricao.isNotEmpty ? 'descricao:$descricao' : '';
  }

  String _normalizeHistoricoFiltro(String? value) {
    return value?.trim().toLowerCase() ?? '';
  }

  String _descricaoTipoRecebimentoConfigurado(TiposRecebimento tipo) {
    final descricao = tipo.descricaoExibicao.trim();
    return descricao.isNotEmpty
        ? descricao
        : _labelTipoRecebimentoPorCodigo(tipo.codigoTipo, tipo.codigoTipo);
  }

  String _descricaoTipoRecebimentoMovimento(MovimentoCaixa movimento) {
    final descricao = movimento.descricaoTipoRecebimento.trim();
    if (descricao.isNotEmpty) return descricao;
    return _labelTipoRecebimentoPorCodigo(
      movimento.codigoTipoRecebimento,
      movimento.descricao.trim().isNotEmpty
          ? movimento.descricao.trim()
          : 'Forma não informada',
    );
  }

  String _labelTipoRecebimentoPorCodigo(String codigoTipo, String fallback) {
    for (final tipo in _tiposRecebimento) {
      if (tipo.codigoTipo.toLowerCase() == codigoTipo.toLowerCase()) {
        final descricao = tipo.descricaoExibicao.trim();
        if (descricao.isNotEmpty) return descricao;
      }
    }
    return fallback;
  }

  List<_ResumoTipoRecebimentoData> _linhasResumoPorTipoRecebimento() {
    final tipos = _tiposRecebimentoAtivosOrdenados();
    if (tipos.isEmpty) {
      return <_ResumoTipoRecebimentoData>[
        _ResumoTipoRecebimentoData('Forma não informada', 0),
      ];
    }

    return tipos
        .map(
          (tipo) => _ResumoTipoRecebimentoData(
            _descricaoTipoRecebimentoConfigurado(tipo),
            _valorResumoPorCodigoTipo(tipo.codigoTipo),
          ),
        )
        .toList(growable: false);
  }

  double _valorResumoPorCodigoTipo(String codigoTipo) {
    final resumo = _movimentosComSomatorio;
    if (resumo == null) return 0;
    switch (codigoTipo.toLowerCase()) {
      case 'tipo1':
        return resumo.tipo1;
      case 'tipo2':
        return resumo.tipo2;
      case 'tipo3':
        return resumo.tipo3;
      case 'tipo4':
        return resumo.tipo4;
      case 'tipo5':
        return resumo.tipo5;
      case 'tipo6':
        return resumo.tipo6;
      case 'tipo7':
        return resumo.tipo7;
      case 'tipo8':
        return resumo.tipo8;
      case 'tipo9':
        return resumo.tipo9;
      case 'tipo10':
        return resumo.tipo10;
      default:
        return 0;
    }
  }

  Future<void> _abrirCaixa() async {
    final caixaSelecionado = _caixaParaAbrir;
    if (caixaSelecionado == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.t('interface.selecioneUmCaixaGuiche', fallback: 'Selecione um caixa / guichê.'))),
      );
      return;
    }

    if (!_validarValoresCaixa([_trocoInicialController])) return;
    final valorAbertura = _parseCurrency(_trocoInicialController.text);
    setState(() => _confirmandoAberturaCaixa = true);
    bool confirmou = false;
    try {
      confirmou = await _confirmarAberturaCaixa(
        caixa: caixaSelecionado,
        valorAbertura: valorAbertura,
      );
    } finally {
      if (mounted) setState(() => _confirmandoAberturaCaixa = false);
    }
    if (!confirmou || !mounted) return;

    setState(() => _isLoading = true);
    try {
      await _caixaService.abrirCaixa(
        AbrirCaixaRequest(
          idCaixaOuGuiche: caixaSelecionado.id,
          nomeCaixa: caixaSelecionado.nome,
          valorAbertura: valorAbertura,
          idResponsavel: _responsavel,
        ),
      );
      if (!mounted) return;
      _trocoInicialController.clear();
      _responsavel = null;
      final continuarVenda = widget.onCaixaDisponivelParaVenda;
      if (continuarVenda != null) {
        continuarVenda();
        return;
      }
      await _carregarDadosIniciais();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.t('interface.caixaAbertoComSucesso', fallback: 'Caixa aberto com sucesso.'))),
      );
    } on CaixaApiException catch (erro) {
      if (!mounted) return;
      if (erro.statusCode == 409) {
        await _carregarDadosIniciais();
        if (mounted) _mostrarErro(erro.body.contains('OPERADOR_COM_CAIXA_ABERTO') ? context.t('cashDesk.operatorBusy') : _estadoCaixa(caixaSelecionado));
      } else {
        _mostrarErro(context.t('receiptFlow.error'));
      }
    } catch (e) {
      _mostrarErro(context.t('receiptFlow.error'));
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  Future<bool> _confirmarAberturaCaixa({
    required CaixaOuGuiche caixa,
    required double valorAbertura,
  }) async {
    final tokens = WebThemeTokens.of(context);
    final confirmou =
        await showSixWebDialog<bool>(
          context: context,
          barrierColor: tokens.workspaceBackground.withValues(alpha: 0.72),
          builder:
              (context) => _buildConfirmDialog(
                title: valorAbertura == 0
                      ? context.t('caixa.operacoes.openWithoutChangeTitle')
                      : context.t('caixa.operacoes.openConfirmTitle'),
                message: _mensagemConfirmacaoAbertura(
                  caixa: caixa,
                  valorAbertura: valorAbertura,
                ),
                cancelLabel: _txt('common.back', 'Voltar'),
                confirmLabel: _txt(
                  'caixa.operacoes.openConfirmAction',
                  'Abrir caixa',
                ),
              ),
        ) ??
        false;

    return confirmou;
  }

  List<OperacaoCaixaTipo> _tiposOperacaoDisponiveis() {
    return OperacaoCaixaTipo.values
        .where((tipo) => tipo != OperacaoCaixaTipo.fechamentoCaixa)
        .toList(growable: false);
  }

  Future<void> _abrirDialogoLancamentoOperacional() async {
    if (!_temCaixaAberto) {
      if(!await fluxoWeb(context).preparar()||!mounted)return;
      await _carregarDadosIniciais();
      if(!mounted||!_temCaixaAberto)return;
    }
    if (_mostrarPainelFechamento) {
      setState(() => _mostrarPainelFechamento = false);
      await WidgetsBinding.instance.endOfFrame;
      if (!mounted) return;
    }

    final CaixaSessao? sessaoAtual = _sessaoEmFoco;
    final String cashDeskName =
        sessaoAtual?.nomeCaixa.trim().isNotEmpty == true
            ? sessaoAtual!.nomeCaixa.trim()
            : _txt('caixa.operacoes.closeDialogCashDesk', 'Caixa');

    await showSixWebOperationalLaunchDialog(
      context: context,
      cashDeskName: cashDeskName,
      operationTypes: _tiposOperacaoDisponiveis(),
      relatedTypes: _tiposRecebimentoAtivosOrdenados(),
      operationLabel: _labelTipo,
      operationIcon: _iconeTipo,
      relatedTypeLabel: _descricaoTipoRecebimentoConfigurado,
      currencySymbol: _currencyInputPrefix().trim(),
      formatCurrency: _formatCurrency,
      onConfirm: _registrarMovimentacaoOperacional,
    );
  }

  Future<void> _registrarMovimentacaoOperacional(
    SixWebOperationalLaunchSubmission submission,
  ) async {
    final CaixaSessao? sessaoAtual = _sessaoEmFoco;
    if (sessaoAtual == null) {
      throw StateError('Cash session unavailable');
    }

    setState(() => _isLoading = true);
    try {
      await _caixaService.registrarMovimentacao(
        RegistrarMovimentoRequest(
          idSessaoCaixa: sessaoAtual.idSessaoCaixa,
          tipoMovimento: submission.operationType,
          codigoTipoRecebimento: submission.relatedType.codigoTipo,
          valor: submission.amount,
          observacao: submission.observation,
          referencia: submission.reference,
          vinculadoVenda: submission.linkedSale,
        ),
      );

      if (_caixaService is PagedCaixaService) {
        historyIndex = 0;
        await readHistory();
        return;
      }
      final List<MovimentoCaixa> movimentos = await _caixaService
          .listarMovimentacoes(sessaoAtual.idSessaoCaixa);
      final InformacoesCaixaComSomatorioResponse movimentosComSomatorio =
          await _caixaService.buscarResumoDeMovimentosComSomatorio(
            sessaoAtual.idSessaoCaixa,
          );
      final ResumoCaixa resumo = await _caixaService.buscarResumo(
        sessaoAtual.idSessaoCaixa,
      );

      if (!mounted) return;
      setState(() {
        _movimentosComSomatorio = movimentosComSomatorio;
        _movimentos =
            movimentos.isNotEmpty
                ? movimentos
                : movimentosComSomatorio.movimento;
        _resumo = resumo;
      });
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  FecharCaixaRequest _montarRequestFechamentoCaixa() {
    final resumo = _resumo;
    final dinheiro =
        _fechamentoDinheiroController.text.trim().isEmpty
            ? (resumo?.totalDinheiro ?? 0)
            : _parseCurrency(_fechamentoDinheiroController.text);
    final pix =
        _fechamentoPixController.text.trim().isEmpty
            ? (resumo?.totalPix ?? 0)
            : _parseCurrency(_fechamentoPixController.text);
    final cartao =
        _fechamentoCartaoController.text.trim().isEmpty
            ? ((resumo?.totalCartaoCredito ?? 0) +
                (resumo?.totalCartaoDebito ?? 0))
            : _parseCurrency(_fechamentoCartaoController.text);

    return FecharCaixaRequest(
      idSessaoCaixa: _sessaoEmFoco!.idSessaoCaixa,
      valorDinheiroApurado: dinheiro,
      valorPixApurado: pix,
      valorCartaoApurado: cartao,
      observacaoFechamento: _fechamentoObservacaoController.text.trim(),
    );
  }

  Future<void> _confirmarEncerramentoSessao() async {
    if (_caixaService is PagedCaixaService &&
        (historyError || _resumo == null || readingHistory)) {
      _mostrarErro(context.t('cashAge.failed'));
      return;
    }
    if (!_temCaixaAberto) {
      _mostrarAvisoCaixaNaoAberto();
      return;
    }

    final CaixaSessao sessao = _sessaoEmFoco!;
    final ResumoCaixa? resumo = _resumo;
    final int quantidadeMovimentos =
        resumo?.quantidadeMovimentos ?? _movimentos.length;
    final String nomeCaixa =
        sessao.nomeCaixa.trim().isEmpty
            ? _txt('caixa.operacoes.closeDialogCashDesk', 'Caixa')
            : sessao.nomeCaixa.trim();
    if (!_validarValoresCaixa([
      _fechamentoDinheiroController,
      _fechamentoPixController,
      _fechamentoCartaoController,
    ])) return;
    final bool confirmou = await showSixWebCashSessionCloseDialog(
      context: context,
      cashDeskName: nomeCaixa,
      movementCount: quantidadeMovimentos,
      expectedBalance: _formatCurrency(resumo?.saldoEsperado ?? 0),
      onConfirm: () async {
        await _caixaService.fecharCaixa(_montarRequestFechamentoCaixa());
        await _carregarDadosIniciais();
      },
    );

    if (!confirmou || !mounted) return;

    setState(() => _mostrarPainelFechamento = false);
  }

  Future<void> _cancelarMovimento(MovimentoCaixa movimento) async {
    if (movimento.estornoDisponivel) {
      if (await revisarEstornoWeb(context, movimento.idMovimento, movimento.codigoOperacao) && mounted) await _carregarDadosIniciais();
      return;
    }
    final forma = _descricaoTipoRecebimentoMovimento(movimento);
    final confirmou = await showSixWebCashMovementCancelDialog(
      context: context,
      operationLabel: '${_labelTipo(movimento.tipoMovimento)} · ${_caixaDoMovimento(movimento)}',
      paymentMethodLabel: forma,
      amountLabel: _formatCurrency(movimento.valor),
      onConfirm: () async {
        await _caixaService.cancelarMovimentacao(movimento.idMovimento);
        if (mounted) await _carregarDadosIniciais();
      },
      errorMessageBuilder: _mensagemErroCancelamentoMovimento,
    );

    if (!confirmou) return;
  }

  String _mensagemErroCancelamentoMovimento(Object error) {
    final String genericMessage = _txt(
      'caixa.operacoes.cancelDialogError',
      'Não foi possível cancelar a movimentação agora. Revise os vínculos financeiros e tente novamente.',
    );
    if (error is! CaixaApiException) return genericMessage;

    final String rawBody = error.body.trim();
    final String technicalDetails =
        '${error.toString()} $rawBody'.toLowerCase();
    if (technicalDetails.contains('recebimento_futuro') ||
        technicalDetails.contains('fk_recebimento_futuro_operacao') ||
        technicalDetails.contains('operacao_financeira')) {
      return _txt(
        'caixa.operacoes.cancelDialogLinkedRecordsError',
        'Esta movimentação possui vínculo com recebimentos ou lançamentos futuros e precisa permanecer registrada no histórico financeiro.',
      );
    }

    if (error.statusCode == 403) {
      return _txt(
        'caixa.operacoes.cancelDialogPermissionError',
        'Você não possui permissão para cancelar esta movimentação.',
      );
    }

    if (error.statusCode == 0 ||
        error.statusCode == 408 ||
        error.statusCode == 504) {
      return _txt(
        'caixa.operacoes.cancelDialogConnectivityError',
        'Não foi possível falar com o servidor agora. Verifique sua conexão e tente novamente.',
      );
    }

    final String? backendMessage = _extrairMensagemDoBody(rawBody);
    final String normalizedMessage = backendMessage?.toLowerCase() ?? '';
    final bool backendMessageIsGeneric =
        normalizedMessage.isEmpty ||
        normalizedMessage.contains('erro inesperado') ||
        normalizedMessage.contains('internal server error') ||
        normalizedMessage.contains('tente novamente');

    if (error.statusCode >= 500 &&
        (technicalDetails.contains('agf_999') || backendMessageIsGeneric)) {
      return _txt(
        'caixa.operacoes.cancelDialogLikelyLinkedError',
        'Não foi possível cancelar esta movimentação porque ela pode estar vinculada a outros registros financeiros. Revise os recebimentos relacionados e tente novamente.',
      );
    }

    if (backendMessage != null && backendMessage.trim().isNotEmpty) {
      return backendMessage;
    }

    return genericMessage;
  }

  String? _extrairMensagemDoBody(String body) {
    if (body.isEmpty) return null;

    try {
      final dynamic decoded = jsonDecode(body);
      if (decoded is Map) {
        for (final String key in <String>['message', 'mensagem', 'title']) {
          final String? value = decoded[key]?.toString();
          if (value != null && value.trim().isNotEmpty) {
            return value.trim();
          }
        }
      }
    } catch (_) {
      // Alguns endpoints retornam corpo não JSON; nesse caso usamos o fallback.
    }

    return null;
  }

  int _compararMovimentoPorDataDesc(MovimentoCaixa a, MovimentoCaixa b) {
    final DateTime? dataB = DateTime.tryParse(b.dataHoraMovimento);
    final DateTime? dataA = DateTime.tryParse(a.dataHoraMovimento);
    if (dataA == null && dataB == null) return 0;
    if (dataB == null) return -1;
    if (dataA == null) return 1;
    return dataB.compareTo(dataA);
  }

  InformacoesCaixaComSomatorioResponse _somarMovimentosComSomatorio(
    List<InformacoesCaixaComSomatorioResponse> somatorios,
    List<MovimentoCaixa> movimentos,
  ) {
    double tipo1 = 0;
    double tipo2 = 0;
    double tipo3 = 0;
    double tipo4 = 0;
    double tipo5 = 0;
    double tipo6 = 0;
    double tipo7 = 0;
    double tipo8 = 0;
    double tipo9 = 0;
    double tipo10 = 0;

    for (final InformacoesCaixaComSomatorioResponse item in somatorios) {
      tipo1 += item.tipo1;
      tipo2 += item.tipo2;
      tipo3 += item.tipo3;
      tipo4 += item.tipo4;
      tipo5 += item.tipo5;
      tipo6 += item.tipo6;
      tipo7 += item.tipo7;
      tipo8 += item.tipo8;
      tipo9 += item.tipo9;
      tipo10 += item.tipo10;
    }

    return InformacoesCaixaComSomatorioResponse(
      tipo1: tipo1,
      tipo2: tipo2,
      tipo3: tipo3,
      tipo4: tipo4,
      tipo5: tipo5,
      tipo6: tipo6,
      tipo7: tipo7,
      tipo8: tipo8,
      tipo9: tipo9,
      tipo10: tipo10,
      movimento: movimentos,
    );
  }

  ResumoCaixa _somarResumos(List<ResumoCaixa> resumos) {
    double trocoInicial = 0;
    double totalEntradas = 0;
    double totalSaidas = 0;
    double saldoEsperado = 0;
    int quantidadeMovimentos = 0;
    double totalDinheiro = 0;
    double totalPix = 0;
    double totalCartao = 0;
    double totalCartaoCredito = 0;
    double totalCartaoDebito = 0;
    double totalBoleto = 0;
    double totalFiado = 0;
    double totalCrediario = 0;
    double totalConvenio = 0;
    double totalVale = 0;
    double totalOutros = 0;

    for (final ResumoCaixa item in resumos) {
      trocoInicial += item.trocoInicial;
      totalEntradas += item.totalEntradas;
      totalSaidas += item.totalSaidas;
      saldoEsperado += item.saldoEsperado;
      quantidadeMovimentos += item.quantidadeMovimentos;
      totalDinheiro += item.totalDinheiro;
      totalPix += item.totalPix;
      totalCartao += item.totalCartao;
      totalCartaoCredito += item.totalCartaoCredito;
      totalCartaoDebito += item.totalCartaoDebito;
      totalBoleto += item.totalBoleto;
      totalFiado += item.totalFiado;
      totalCrediario += item.totalCrediario;
      totalConvenio += item.totalConvenio;
      totalVale += item.totalVale;
      totalOutros += item.totalOutros;
    }

    return ResumoCaixa(
      trocoInicial: trocoInicial,
      totalEntradas: totalEntradas,
      totalSaidas: totalSaidas,
      saldoEsperado: saldoEsperado,
      quantidadeMovimentos: quantidadeMovimentos,
      totalDinheiro: totalDinheiro,
      totalPix: totalPix,
      totalCartao: totalCartao,
      totalCartaoCredito: totalCartaoCredito,
      totalCartaoDebito: totalCartaoDebito,
      totalBoleto: totalBoleto,
      totalFiado: totalFiado,
      totalCrediario: totalCrediario,
      totalConvenio: totalConvenio,
      totalVale: totalVale,
      totalOutros: totalOutros,
    );
  }

  AlertDialog _buildConfirmDialog({
    required String title,
    required String message,
    required String cancelLabel,
    required String confirmLabel,
    bool danger = false,
  }) {
    final tokens = WebThemeTokens.of(context);
    return AlertDialog(
      backgroundColor: tokens.surfaceElevated,
      surfaceTintColor: Colors.transparent,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      title: SixWebAlertTitle(
        onClose: () => Navigator.pop(context, false),
        child: Text(
        title,
        style: TextStyle(
          color: tokens.primaryText,
          fontWeight: FontWeight.w900,
        ),
      ),
      ),
      content: Text(message, style: TextStyle(color: tokens.secondaryText)),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: Text(cancelLabel),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, true),
          style:
              danger
                  ? SixWebActionStyles.danger(context)
                  : null,
          child: Text(confirmLabel),
        ),
      ],
    );
  }

  Color _corPorNatureza(String? natureza) {
    final tokens = WebThemeTokens.of(context);
    if (natureza == null) return tokens.statusNeutral;
    return natureza.toLowerCase() == 'entrada'
        ? tokens.financialPositive
        : tokens.financialNegative;
  }

  Color _corPorStatus(String? status) {
    final tokens = WebThemeTokens.of(context);
    if (status == null) return tokens.statusNeutral;
    switch (status.toLowerCase()) {
      case 'aberta':
        return tokens.info;
      case 'concluida':
        return tokens.success;
      case 'cancelada':
        return tokens.danger;
      case 'pendenteconferencia':
        return tokens.warning;
      default:
        return tokens.statusNeutral;
    }
  }

  IconData _iconeTipo(OperacaoCaixaTipo tipo) {
    switch (tipo) {
      case OperacaoCaixaTipo.aberturaCaixa:
        return Icons.lock_open_rounded;
      case OperacaoCaixaTipo.fechamentoCaixa:
        return Icons.lock_outline_rounded;
      case OperacaoCaixaTipo.suprimento:
        return Icons.add_circle_outline_rounded;
      case OperacaoCaixaTipo.sangria:
        return Icons.remove_circle_outline_rounded;
      case OperacaoCaixaTipo.retiradaDespesa:
        return Icons.receipt_long_outlined;
      case OperacaoCaixaTipo.ajuste:
        return Icons.tune_rounded;
      case OperacaoCaixaTipo.estorno:
        return Icons.undo_rounded;
      case OperacaoCaixaTipo.recebimentoAvulso:
        return Icons.call_received_rounded;
      case OperacaoCaixaTipo.pagamentoAvulso:
        return Icons.call_made_rounded;
    }
  }

  String _rotuloOperador(MovimentoCaixa movimento) => context.t(
    movimento.ehRecebimento ? 'cashDesk.movement.receivedBy' : 'cashDesk.movement.recordedBy',
  );

  String _operadorMovimento(MovimentoCaixa movimento) =>
      movimento.nomeColaborador.trim().isEmpty
          ? context.t('cashDesk.movement.unknownOperator')
          : movimento.nomeColaborador;

  String _caixaDoMovimento(MovimentoCaixa movimento) =>
      movimento.nomeDoCaixa(_sessoesAbertasVisiveis, _caixasDisponiveis) ??
      context.t('cashDesk.movement.unknownDesk');

  Future<void> _abrirDetalhesMovimento(MovimentoCaixa movimento) async {
    final venda = movimento.identificadorVendaVinculada;
    final campos = <String, String>{
      context.t(movimento.ehRecebimento ? 'cashDesk.movement.receivingDesk' : 'caixa.operacoes.closeDialogCashDesk'): _caixaDoMovimento(movimento),
      context.t('caixa.operacoes.cancelDialogOperation'): _labelTipo(movimento.tipoMovimento),
      context.t('caixa.operacoes.cancelDialogAmount'): _formatCurrency(movimento.valor),
      context.t('caixa.operacoes.historyStatus'): _labelStatusMovimento(movimento.status),
      context.t('caixa.operacoes.cancelDialogMethod'): _descricaoTipoRecebimentoMovimento(movimento),
      _rotuloOperador(movimento): _operadorMovimento(movimento),
      context.t('cashDesk.movement.dateTime'): _formatDateTime(movimento.dataHoraMovimento),
      context.t('caixa.operacoes.launchDialogReferenceLabel'): movimento.referencia,
      context.t('cashDesk.movement.code'): movimento.codigoOperacao,
      context.t('caixa.operacoes.launchDialogObservationLabel'): movimento.observacao,
    };
    final abrirVenda = await showSixWebDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: Text(context.t('cashDesk.movement.details')),
        content: SizedBox(
          width: 460,
          child: SingleChildScrollView(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final campo in campos.entries.where((item) => item.value.trim().isNotEmpty))
                  ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    title: Text(campo.key),
                    subtitle: SelectableText(campo.value),
                  ),
              ],
            ),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext), child: Text(context.t('common.close'))),
          if (venda != null)
            FilledButton(
              onPressed: () => Navigator.pop(dialogContext, true),
              child: Text(context.t('cashDesk.movement.openSale')),
            ),
        ],
      ),
    );
    if (abrirVenda == true && mounted && venda != null) {
      await showVendaDetalheWebDialog(context: context, identificador: venda,
          onEstorno: () { if (mounted) _carregarDadosIniciais(); });
    }
  }

  String _labelTipo(dynamic tipo) {
    String? tipoStr;
    if (tipo is OperacaoCaixaTipo) {
      tipoStr = tipo.name;
    } else if (tipo is String) {
      tipoStr = tipo;
    }
    if (tipoStr == null) return '--';
    switch (tipoStr) {
      case 'ATENDIMENTO_TECNICO':
        return context.t('receipt.serviceOrder');
      case 'aberturaCaixa':
      case 'ABERTURA_CAIXA':
        return 'Abertura de caixa';
      case 'fechamentoCaixa':
      case 'FECHAMENTO_CAIXA':
        return 'Fechamento de caixa';
      case 'suprimento':
      case 'SUPRIMENTO':
        return 'Suprimento';
      case 'sangria':
      case 'SANGRIA':
        return 'Sangria';
      case 'retiradaDespesa':
      case 'RETIRADA_DESPESA':
        return 'Retirada para despesa';
      case 'ajuste':
      case 'AJUSTE':
        return 'Ajuste';
      case 'estorno':
      case 'ESTORNO':
        return 'Estorno';
      case 'recebimentoAvulso':
      case 'RECEBIMENTO_AVULSO':
        return 'Recebimento avulso';
      case 'RECEBIMENTO_FINANCEIRO':
        return 'Recebimento financeiro';
      case 'pagamentoAvulso':
      case 'PAGAMENTO_AVULSO':
        return 'Pagamento avulso';
      default:
        return tipoStr;
    }
  }

  String _labelNatureza(String? natureza) {
    if (natureza == null) return '--';
    switch (natureza.toLowerCase()) {
      case 'entrada':
        return 'Entrada';
      case 'saida':
        return 'Saída';
      default:
        return natureza;
    }
  }

  String _labelStatusMovimento(String? status) {
    if (status == null) return '--';
    switch (status.toLowerCase()) {
      case 'aberta':
        return 'Aberta';
      case 'concluida':
        return 'Concluída';
      case 'cancelada':
        return 'Cancelada';
      case 'pendenteconferencia':
        return 'Pendente conferência';
      default:
        return status;
    }
  }

  String _formatCurrency(double value) {
    try {
      return context.read<LocaleSettingsProvider>().formatCurrency(value);
    } catch (_) {
      final negative = value < 0;
      final absolute = value.abs();
      final fixed = absolute.toStringAsFixed(2);
      final parts = fixed.split('.');
      final integer = parts[0];
      final decimal = parts[1];
      final buffer = StringBuffer();
      for (var i = 0; i < integer.length; i++) {
        final position = integer.length - i;
        buffer.write(integer[i]);
        if (position > 1 && position % 3 == 1) buffer.write('.');
      }
      return '${negative ? '-' : ''}${buffer.toString()},$decimal';
    }
  }

  String _currencyInputPrefix() {
    try {
      return '${context.read<LocaleSettingsProvider>().currencySymbol} ';
    } catch (_) {
      return '';
    }
  }

  bool _validarValoresCaixa(List<TextEditingController> campos) {
    final locale = context.read<LocaleSettingsProvider>();
    if (campos.every((campo) => locale.validAdjustment(campo.text))) return true;
    _mostrarErro(_txt('caixa.operacoes.mobile.invalidAmount', 'Informe um valor válido.'));
    return false;
  }

  double _parseCurrency(String text) =>
      context.read<LocaleSettingsProvider>().tryParseAmount(text) ?? 0;

  String _mensagemConfirmacaoAbertura({
    required CaixaOuGuiche caixa,
    required double valorAbertura,
  }) {
    return _txt(
          'caixa.operacoes.openConfirmMessage',
          'Deseja abrir {cashDesk} com troco inicial de {amount}?',
        )
        .replaceAll('{cashDesk}', _responsavel == null ? caixa.nome :
            context.t('cashDesk.forOperator').replaceAll('{caixa}', caixa.nome).replaceAll('{nome}', _elegiveis[_responsavel] ?? ''))
        .replaceAll('{amount}', _formatCurrency(valorAbertura));
  }

  String _txt(String key, String fallback) =>
      context.t(key, fallback: fallback);

  String _formatDateTime(String? value) {
    if (value == null || value.isEmpty) return '--';
    try {
      return context.read<LocaleSettingsProvider>().formatDateTime(cashInstant(value)!);
    } catch (_) {
      return value;
    }
  }

  bool _isWithinDateRange(String? value, DateTimeRange range) {
    if (value == null || value.isEmpty) return false;
    try {
      final dateTime = context.read<LocaleSettingsProvider>().instantInCompany(cashInstant(value)!);
      final DateTime current = DateTime(
        dateTime.year,
        dateTime.month,
        dateTime.day,
      );
      return !current.isBefore(range.start) && !current.isAfter(range.end);
    } catch (_) {
      return false;
    }
  }
}

class _SairDaTelaIntent extends Intent {
  const _SairDaTelaIntent();
}

enum NaturezaMovimento { entrada, saida }

enum NaturezaRecebimento { imediato, futuro }

enum StatusMovimento { aberta, concluida, cancelada, pendenteConferencia }

enum StatusSessaoCaixa { aberta, fechada }

class _ResumoTipoRecebimentoData {
  const _ResumoTipoRecebimentoData(this.label, this.valor);

  final String label;
  final double valor;
}

class _OperacoesCaixaSessaoCarregada {
  const _OperacoesCaixaSessaoCarregada({
    required this.movimentos,
    required this.movimentosComSomatorio,
    required this.resumo,
  });

  final List<MovimentoCaixa> movimentos;
  final InformacoesCaixaComSomatorioResponse movimentosComSomatorio;
  final ResumoCaixa resumo;
}

class _HistoricoFiltroOption {
  const _HistoricoFiltroOption({required this.value, required this.label});

  final String value;
  final String label;
}

class _HistoricoDateFilterButton extends StatelessWidget {
  const _HistoricoDateFilterButton({
    required this.tokens,
    required this.width,
    required this.label,
    required this.value,
    required this.onPressed,
  });

  final WebThemeTokens tokens;
  final double width;
  final String label;
  final String value;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    return SizedBox(
      width: width,
      child: OutlinedButton(
        style: SixWebActionStyles.secondary(context),
        onPressed: onPressed,
        child: Row(
          children: <Widget>[
            Icon(Icons.calendar_today_outlined, size: 18, color: Theme.of(context).colorScheme.primary,),
            const SizedBox(width: 9),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    label,
                    style: theme.textTheme.labelSmall?.copyWith(
                      color: tokens.mutedText,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    value,
                    style: theme.textTheme.labelLarge?.copyWith(
                      color: tokens.primaryText,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
