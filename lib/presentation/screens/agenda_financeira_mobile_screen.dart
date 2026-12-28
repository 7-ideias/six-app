import '../components/pendencias_recebimento.dart';
import 'package:sixpos/core/utils/limite_entrada.dart';
import 'package:sixpos/presentation/components/nomes_atuais.dart';
import '../components/mobile/recebimento_caixa_mobile.dart';
import '../components/novo_acesso.dart' show registrarEspacoFinanceiroVisivel;
import 'package:sixpos/presentation/components/today_page_items.dart';
import 'package:sixpos/data/models/today_query.dart';
import '../../core/utils/numero_publico.dart';
import '../../data/models/agenda_financeira_origem.dart';
import 'consulta_vendas_mobile_screen.dart' show showVendaDetalheMobileSheet;
import '../components/estorno_recebimento.dart' show sessaoDaBaixaFechada;
import 'package:sixpos/presentation/components/estorno_recebimento_mobile.dart';
import 'package:sixpos/providers/colaborador_autorizacoes_provider.dart';
import '../components/mobile/finance_context_mobile.dart';
import 'faturas_cartao_mobile_screen.dart';
import 'package:provider/provider.dart';
import 'package:sixpos/providers/locale_settings_provider.dart';
import 'package:sixpos/data/models/agenda_financeira_baixa_model.dart';
import 'package:sixpos/core/services/agenda_venda_comprovante_service.dart';
import 'package:sixpos/presentation/components/agenda_itens_venda_resumo.dart';
import 'package:sixpos/data/models/operacao_models.dart';
import '../../core/utils/agenda_forma_pagamento_exibicao.dart';
import 'package:sixpos/presentation/components/agenda_financeira_resumo_visual.dart';
import 'package:sixpos/data/models/agenda_financeira_calendario_resumo.dart';
import 'package:sixpos/presentation/components/mobile/agenda_financeira_lancamento_card_mobile.dart';
import '../components/mobile/payment_name_editor_mobile.dart';
import '../../domain/services/caixa/caixa_service.dart';

import 'package:sixpos/data/models/agenda_imposto_renda.dart';
import 'package:sixpos/presentation/components/mobile/agenda_imposto_renda_mobile_fields.dart';

import 'recebiveis_vendas_mobile.dart';
import 'configuracoes_espaco_mobile.dart';

import 'package:sixpos/presentation/components/mobile/six_mobile_recebimento_bottom_sheet.dart';
import 'package:sixpos/l10n/six_i18n.dart';
import 'package:sixpos/presentation/components/agenda_recorrencia_labels.dart';
import 'package:sixpos/presentation/components/agenda_recorrencia_confirmacao.dart';
import 'package:sixpos/data/models/agenda_financeira_recorrencia.dart';
import 'package:sixpos/data/models/agenda_financeira_detalhe_valores.dart';

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:sixpos/core/services/agenda_financeira_acoes_financeiras.dart';
import 'package:sixpos/core/services/agenda_financeira_lancamento_service.dart';
import 'package:sixpos/data/models/agenda_financeira_lancamento_model.dart';
import 'package:sixpos/data/models/caixa_models.dart';
import 'package:sixpos/data/models/usuario_model.dart';
import 'package:sixpos/data/services/caixa/caixa_api_client.dart';
import 'package:sixpos/design_system/themes/six_mobile_color_scheme.dart';
import 'package:sixpos/domain/services/usuario/usuario_service.dart';
import 'package:sixpos/presentation/components/date_selector_mobile_bottom_sheet.dart';
import 'package:sixpos/presentation/components/mobile/six_mobile_page_shell.dart';
import 'package:sixpos/presentation/components/mobile_motion.dart';
import 'package:sixpos/providers/usuario_provider.dart';

import 'agenda_financeira_lancamento_mobile_create_screen.dart';
import 'agenda_financeira_lancamento_mobile_edit_screen.dart';

enum AgendaContasMobile { receber, pagar }

class AgendaFinanceiraMobileScreen extends StatefulWidget {
  final TodayQuery? today;
  const AgendaFinanceiraMobileScreen({
    this.today,
    super.key,
    this.lancamentoService,
    this.acoesFinanceiras,
    this.caixaApiClient,
    this.enablePeriodHint = true,
    this.contas,
    this.espacoInicial,
    this.periodoInicial,
    this.statusInicial,
  });

  final AgendaFinanceiraLancamentoService? lancamentoService;
  final AgendaFinanceiraAcoesFinanceiras? acoesFinanceiras;
  final CaixaApiClient? caixaApiClient;
  final bool enablePeriodHint;
  final AgendaContasMobile? contas;
  final String? espacoInicial;
  final AgendaFinanceiraPeriodoRequest? periodoInicial;
  final String? statusInicial;

  @override
  State<AgendaFinanceiraMobileScreen> createState() =>
      _AgendaFinanceiraMobileScreenState();
}

class _AgendaFinanceiraMobileScreenState
    extends State<AgendaFinanceiraMobileScreen> with NomesAtuais<AgendaFinanceiraMobileScreen> {
  @override
  Future<void> atualizarNomes(CadastroAlterado tipo) async {
    await _consultar();
  }

  List<TiposRecebimento> _tiposPagamentoEditaveis = [];
  bool _podeEditarTiposPagamento = false;
  bool _editandoTipoPagamento = false;

  Future<String?> _editarNomeTipoPagamento(String nome) async {
    if (!_podeEditarTiposPagamento ||
        _editandoTipoPagamento ||
        _service.espacoFinanceiro != 'EMPRESA')
      return null;
    final candidatos = _tiposPagamentoEditaveis.where(
      (t) => t.descricaoExibicao.trim() == nome,
    );
    if (candidatos.length != 1) return null;
    final tipo = candidatos.single;
    _editandoTipoPagamento = true;
    try {
      final TiposRecebimento? salvo =
          await showModalBottomSheet<TiposRecebimento>(
            context: context,
            isScrollControlled: true,
            useSafeArea: true,
            isDismissible: false,
            enableDrag: false,
            backgroundColor: context.sixMobileColors.surface,
            builder: (_) => PaymentNameEditorMobile(
              tipo: tipo,
              service: CaixaService(apiClient: _caixaApiClient),
            ),
          );
      if (!mounted || salvo == null) return null;
      setState(() {
        _tiposPagamentoEditaveis = [
          for (final item in _tiposPagamentoEditaveis)
            if (item.codigoTipo == salvo.codigoTipo) salvo else item,
        ];
        final selecionados = _formasPagamentoSelecionadas
            .map((label) => _codigoTipoPorDescricaoFormaPagamento[label])
            .whereType<String>()
            .toSet();
        final formas = _montarFormasPagamentoFiltro(_tiposPagamentoEditaveis);
        _formasPagamentoFiltro = ['Todos', ...formas];
        _formasPagamentoSelecionadas
          ..clear()
          ..addAll(
            formas.where(
              (label) => selecionados.contains(
                _codigoTipoPorDescricaoFormaPagamento[label],
              ),
            ),
          );
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.t('paymentSettings.saved'))),
      );
      return salvo.descricaoExibicao;
    } finally {
      _editandoTipoPagamento = false;
    }
  }

  bool get _visaoContas => widget.contas != null;
  String get _tipoContas =>
      widget.contas == AgendaContasMobile.receber ? 'Receber' : 'Pagar';
  int _filtroContas = 0;
  String _buscaContas = '';

  bool _trocandoEspaco = false;
  Future<void> _trocarEspaco(String espaco) async {
    if (!(context.read<ColaboradorAutorizacoesProvider?>()?.espacosFinanceiros.contains(espaco) ?? true)) return;
    if (_trocandoEspaco ||
        _carregando ||
        _executandoAcao ||
        _service.espacoFinanceiro == espaco)
      return;
    setState(() {
      widget.today?.remove(refresh: false);
      _trocandoEspaco = true;
      _gruposAgenda.clear();
      _itensConfirmados.clear();
      _centrosCustoSelecionados.clear();
      _formasPagamentoSelecionadas.clear();
      _service.espacoFinanceiro = espaco;
      _acoesService.espacoFinanceiro = espaco;
      _centrosCusto = [];
    });
    _salvarPreferenciasAgendaFinanceiraMobile();
    await _carregarTiposPagamentoConfigurados();
    await _carregarCentrosCusto();
    if (mounted) await _consultar(mostrarFeedback: true);
    if (mounted) setState(() => _trocandoEspaco = false);
  }

  Future<void> _configurarEspaco() async {
    await Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) =>
            ConfiguracoesEspacoMobile(espaco: _service.espacoFinanceiro),
      ),
    );
    if (mounted) await _carregarCentrosCusto();
  }

  bool _somenteImpostoRenda = false;
  bool _mostrarCancelados = false;
  bool _resumoExpandido = true;
  int _resumoGrupo = 0;
  bool _calendarioDataDecrescente = true;
  Future<void> _filaPreferencias = Future<void>.value();
  static const _visoesPreferencia = [
    'AGENDA',
    'CALENDARIO',
    'FLUXO_PREVISTO',
    'VALORES_CONFIRMADOS',
  ];

  bool get _ocupado => _trocandoEspaco || _carregando || _executandoAcao;

  Widget _seletorEspaco() => Row(
    children: [
      Expanded(
        child: FinanceContextSelectorMobile(
          space: _service.espacoFinanceiro,
          onChanged: _ocupado ? null : _trocarEspaco,
        ),
      ),
      if (_service.espacoFinanceiro == 'EMPRESA')
        IconButton(
          tooltip: context.t('machine.receivables'),
          icon: const Icon(Icons.payments_outlined, size: 20),
          color: _accentColor,
          onPressed: _ocupado
              ? null
              : () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const RecebiveisVendasMobile(),
                  ),
                ),
        ),
      IconButton(
        tooltip: context.t('space.settings'),
        onPressed: _ocupado ? null : _configurarEspaco,
        color: _mutedTextColor,
        icon: const Icon(Icons.account_balance_outlined, size: 20),
      ),
    ],
  );

  static const String _periodoIntervaloPersonalizado =
      'Intervalo personalizado';

  SixMobileColorScheme get _colors => context.sixMobileColors;
  Color get _backgroundColor => _colors.background;
  Color get _primaryColor => _colors.primary;
  Color get _secondaryColor => _colors.secondary;
  Color get _accentColor => _colors.accent;
  Color get _surfaceColor => _colors.surface;
  Color get _softSurfaceColor => _colors.softSurface;
  Color get _mutedTextColor => _colors.mutedText;
  Color get _titleTextColor => _colors.titleText;
  Color get _borderColor => _colors.border;
  Color get _strongBorderColor => _colors.strongBorder;
  Color get _softBlueColor => _colors.softAccentSurface;

  Color _corNaturezaFinanceira(bool entrada) =>
      AgendaFinanceiraLancamentoCardMobile.corNatureza(context, entrada);

  Color _corStatusFinanceiro(String status) =>
      AgendaFinanceiraLancamentoCardMobile.corStatus(context, status);

  late final AgendaFinanceiraLancamentoService _service =
      widget.lancamentoService ?? AgendaFinanceiraLancamentoService();
  late final AgendaFinanceiraAcoesFinanceiras _acoesService =
      widget.acoesFinanceiras ?? AgendaFinanceiraAcoesFinanceiras();
  late final CaixaApiClient _caixaApiClient =
      widget.caixaApiClient ??
      HttpCaixaApiClient(espacoFinanceiro: () => _service.espacoFinanceiro);
  final UsuarioService _usuarioService = UsuarioService();
  final UsuarioProvider _usuarioProvider = UsuarioProvider();

  final List<String> _abas = <String>[
    'Agenda',
    'Calendário',
    'Fluxo previsto',
    'Valores confirmados',
  ];
  final List<String> _periodos = <String>[
    'Hoje',
    'Próximos 7 dias',
    'Este mês',
    'Próximo mês',
    _periodoIntervaloPersonalizado,
  ];
  final List<String> _tipos = <String>['Todos', 'Receber', 'Pagar'];
  final List<String> _status = <String>[
    'Todos',
    'Previsto',
    'Pendente',
    'Vence hoje',
    'Vencido',
    'Pago',
    'Recebido',
    'Parcial',
    'Cancelado',
  ];
  final Map<String, String> _codigoTipoPorDescricaoFormaPagamento =
      <String, String>{
        'Dinheiro': 'tipo1',
        'Pix': 'tipo2',
        'Cartão de crédito': 'tipo3',
        'Cartão de débito': 'tipo4',
        'Boleto': 'tipo5',
        'Fiado': 'tipo6',
        'Débito automático': 'tipo7',
        'Transferência': 'tipo8',
        'Vale': 'tipo9',
        'Outros': 'tipo10',
      };
  final Map<String, String> _descricaoPorCodigoTipoFormaPagamento =
      <String, String>{
        'tipo1': 'Dinheiro',
        'tipo2': 'Pix',
        'tipo3': 'Cartão de crédito',
        'tipo4': 'Cartão de débito',
        'tipo5': 'Boleto',
        'tipo6': 'Fiado',
        'tipo7': 'Débito automático',
        'tipo8': 'Transferência',
        'tipo9': 'Vale',
        'tipo10': 'Outros',
      };
  List<String> _formasPagamentoFiltro = <String>['Todos'];
  List<CentroCustoModel> _centrosCusto = <CentroCustoModel>[];

  static const _allDates = 'ALL_DATES';
  bool _pendingToday = false;

  void _checkTodayFilters() {
    final today = widget.today;
    if (today == null || today.indicator == null) return;
    final period = _periodoRequest();
    final incompatible =
        _tipoSelecionado != (today.receivable ? 'Receber' : 'Pagar') ||
        (_periodoSelecionado != _allDates &&
            !today.acceptsPeriod(period.dataInicio, period.dataFim, _hojeNormalizado())) ||
        !{'Parcial', 'Pendente', today.dueStatus}
            .contains(_statusSelecionado);
    if (incompatible) today.remove(refresh: false);
  }

  int _abaSelecionada = 0;
  final Set<String> _diasCalendarioExpandidos = <String>{};
  String _periodoSelecionado = 'Próximos 7 dias';
  late DateTime _dataInicioPersonalizada;
  late DateTime _dataFimPersonalizada;
  String _tipoSelecionado = 'Todos';
  String _statusSelecionado = 'Todos';
  final Set<String> _formasPagamentoSelecionadas = <String>{};
  final Set<String> _centrosCustoSelecionados = <String>{};

  bool _carregando = false;
  bool _executandoAcao = false;
  bool _aplicandoPreferencias = false;
  bool _usuarioAlterouFiltros = false;
  String? _erroConsulta;
  DateTime? _ultimaConsultaEm;
  String? _espacoConsultado;

  final List<Map<String, dynamic>> _gruposAgenda = <Map<String, dynamic>>[];
  final List<Map<String, dynamic>> _itensConfirmados = <Map<String, dynamic>>[];

  @override
  void initState() {
    super.initState();
    final today = widget.today;
    if (today != null) {
      _periodos.add(_allDates);
      today.reload = () {
        if (!mounted) return;
        setState(() {
          _tipoSelecionado = 'Todos';
          _statusSelecionado = 'Todos';
          if (_periodoSelecionado == 'Hoje') _periodoSelecionado = _allDates;
          _gruposAgenda.clear();
        });
        _consultar();
      };
      _periodoSelecionado = today.indicator != null && !today.overdue ? 'Hoje' : _allDates;
      if (today.indicator != null) {
        _tipoSelecionado = today.receivable ? 'Receber' : 'Pagar';
        _statusSelecionado = today.dueStatus;
      }
    }
    final DateTime hoje = _hojeNormalizado();
    _dataInicioPersonalizada = DateTime(hoje.year, hoje.month, 1);
    _dataFimPersonalizada = hoje;
    if (_visaoContas) {
      _tipoSelecionado = _tipoContas;
      _periodoSelecionado = 'Este mês';
    }
    if (widget.espacoInicial != null) {
      _service.espacoFinanceiro = widget.espacoInicial!;
      _acoesService.espacoFinanceiro = widget.espacoInicial!;
    }
    if (widget.periodoInicial != null) {
      _periodoSelecionado = _periodoIntervaloPersonalizado;
      _dataInicioPersonalizada = widget.periodoInicial!.dataInicio;
      _dataFimPersonalizada = widget.periodoInicial!.dataFim;
    }
    if (widget.statusInicial != null)
      _statusSelecionado = widget.statusInicial!;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await _restaurarPreferenciasAgendaFinanceiraMobile();
      await _carregarTiposPagamentoConfigurados();
      await _carregarCentrosCusto();
      if (!mounted) return;
      await _restaurarPreferenciasAgendaFinanceiraMobile();
      await _consultar();
      unawaited(_restaurarPreferenciasAgendaFinanceiraMobileBackend());
    });
  }

  Future<void> _restaurarPreferenciasAgendaFinanceiraMobile() async {
    if (widget.today != null) return;
    final PreferenciasIndividuaisDoUsuarioModel? preferencias =
        await _usuarioService.carregarPreferenciasIndividuaisDoCache();
    if (!mounted || preferencias == null || _usuarioAlterouFiltros) return;
    _aplicarPreferenciasAgendaFinanceiraMobile(
      preferencias.agendaFinanceiraFiltrosMobile,
    );
  }

  Future<void> _restaurarPreferenciasAgendaFinanceiraMobileBackend() async {
    if (widget.today != null) return;
    try {
      if (_usuarioProvider.usuario == null) {
        await _usuarioService.buscarDadosDoUsuario_atualizaProviders();
      }
      final PreferenciasIndividuaisDoUsuarioModel? preferencias =
          _usuarioProvider.usuario?.preferenciasIndividuaisDoUsuario;
      if (!mounted || preferencias == null || _usuarioAlterouFiltros) return;
      final String assinaturaAnterior = _assinaturaFiltrosAgendaMobile();
      final espacoAnterior = _service.espacoFinanceiro;
      _aplicarPreferenciasAgendaFinanceiraMobile(
        preferencias.agendaFinanceiraFiltrosMobile,
      );
      if (espacoAnterior != _service.espacoFinanceiro) {
        await _carregarTiposPagamentoConfigurados();
        await _carregarCentrosCusto();
        if (!mounted || _usuarioAlterouFiltros) return;
        _aplicarPreferenciasAgendaFinanceiraMobile(
          preferencias.agendaFinanceiraFiltrosMobile,
        );
      }
      if (mounted && assinaturaAnterior != _assinaturaFiltrosAgendaMobile()) {
        await _consultar();
      }
    } catch (error, stackTrace) {
      debugPrint(
        'Erro ao restaurar preferencias da agenda financeira mobile: '
        '$error\n$stackTrace',
      );
    }
  }

  void _aplicarPreferenciasAgendaFinanceiraMobile(
    AgendaFinanceiraFiltrosPreferencia filtros,
  ) {
    if (widget.espacoInicial != null || widget.periodoInicial != null) return;
    final options = context.read<ColaboradorAutorizacoesProvider?>()?.espacosFinanceiros;
    final espaco = options == null || options.contains(filtros.espacoFinanceiro)
        ? filtros.espacoFinanceiro : options.firstOrNull ?? 'EMPRESA';
    if (_visaoContas) {
      if (!_usuarioAlterouFiltros) {
        setState(() {
          _service.espacoFinanceiro = espaco;
          _acoesService.espacoFinanceiro = espaco;
        });
      }
      return;
    }
    final String periodo = _periodoLabelPreferencia(filtros.periodo);
    final String tipo = _tipoLabelPreferencia(filtros.tipo);
    final String status = _statusLabelPreferencia(filtros.status);
    final Set<String> formasPagamento = filtros.tiposDePagamento
        .map(_formaPagamentoLabelPorCodigoPreferencia)
        .whereType<String>()
        .where(_formasPagamentoFiltro.contains)
        .toSet();

    _aplicandoPreferencias = true;
    setState(() {
      _service.espacoFinanceiro = espaco;
      _acoesService.espacoFinanceiro = espaco;
      _somenteImpostoRenda = filtros.somenteImpostoRenda;
      _mostrarCancelados = filtros.mostrarCancelados;
      _calendarioDataDecrescente = filtros.calendarioDataDecrescente;
      _abaSelecionada = _visoesPreferencia.indexOf(filtros.visaoSelecionada);
      if (_abaSelecionada < 0) _abaSelecionada = 0;
      _centrosCustoSelecionados
        ..clear()
        ..addAll(
          _centrosCusto
              .where((c) => filtros.centrosCustoIds.contains(c.id))
              .map((c) => c.nome),
        );
      if (_periodos.contains(periodo)) _periodoSelecionado = periodo;
      if (_tipos.contains(tipo)) _tipoSelecionado = tipo;
      if (_status.contains(status)) _statusSelecionado = status;
      if (filtros.dataInicio != null) {
        _dataInicioPersonalizada = _normalizarData(filtros.dataInicio!);
      }
      if (filtros.dataFim != null) {
        _dataFimPersonalizada = _normalizarData(filtros.dataFim!);
      }
      _formasPagamentoSelecionadas
        ..clear()
        ..addAll(formasPagamento);
      if (_usaPeriodoPersonalizado) _ajustarPeriodoPersonalizadoSeguro();
    });
    _aplicandoPreferencias = false;
  }

  void _salvarPreferenciasAgendaFinanceiraMobile() {
    if (widget.today != null) return;
    if (_aplicandoPreferencias) return;
    _usuarioAlterouFiltros = true;
    if (_visaoContas ||
        widget.periodoInicial != null ||
        widget.espacoInicial != null)
      return;
    final AgendaFinanceiraFiltrosPreferencia filtros =
        AgendaFinanceiraFiltrosPreferencia(
          espacoFinanceiro: _service.espacoFinanceiro,
          somenteImpostoRenda: _somenteImpostoRenda,
          mostrarCancelados: _mostrarCancelados,
          calendarioDataDecrescente: _calendarioDataDecrescente,
          visaoSelecionada: _visoesPreferencia[_abaSelecionada],
          centrosCustoIds: _centrosCusto
              .where((c) => _centrosCustoSelecionados.contains(c.nome))
              .map((c) => c.id)
              .toList(),
          periodo: AgendaFinanceiraPeriodoWebPreferenciaApi.fromCodigo(
            _periodoCodigoPreferencia(_periodoSelecionado),
            AgendaFinanceiraPeriodoWebPreferencia.proximos7Dias,
          ),
          dataInicio: _usaPeriodoPersonalizado
              ? _dataInicioPersonalizada
              : null,
          dataFim: _usaPeriodoPersonalizado ? _dataFimPersonalizada : null,
          tipo: AgendaFinanceiraTipoWebPreferenciaApi.fromCodigo(
            _tipoCodigoPreferencia(_tipoSelecionado),
            AgendaFinanceiraTipoWebPreferencia.todos,
          ),
          status: AgendaFinanceiraStatusWebPreferenciaApi.fromCodigo(
            _statusCodigoPreferencia(_statusSelecionado),
            AgendaFinanceiraStatusWebPreferencia.todos,
          ),
          tiposDePagamento: _codigosTipoPagamentoPreferencia(
            _formasPagamentoSelecionadas,
          ),
        );
    _filaPreferencias = _filaPreferencias
        .then(
          (_) => _usuarioService.atualizarPreferenciasIndividuais(
            agendaFinanceiraFiltrosMobile: filtros.toJson(),
          ),
        )
        .catchError((Object error, StackTrace stackTrace) {
          debugPrint(
            'Erro ao salvar preferencias da agenda financeira mobile: '
            '$error\n$stackTrace',
          );
        });
  }

  String _assinaturaFiltrosAgendaMobile() => <Object?>[
    _service.espacoFinanceiro,
    _somenteImpostoRenda,
    _mostrarCancelados,
    _abaSelecionada,
    _calendarioDataDecrescente,
    ...(_centrosCustoSelecionados.toList()..sort()),
    _periodoSelecionado,
    _dataInicioPersonalizada.toIso8601String(),
    _dataFimPersonalizada.toIso8601String(),
    _tipoSelecionado,
    _statusSelecionado,
    ...(_formasPagamentoSelecionadas.toList()..sort()),
  ].join('|');

  List<Map<String, dynamic>> get _itensAgenda {
    return _gruposAgenda
        .expand(
          (grupo) => (grupo['itens'] as List).cast<Map<String, dynamic>>(),
        )
        .where(_passaFiltrosLocais)
        .toList();
  }

  List<Map<String, dynamic>> get _itensConfirmadosFiltrados =>
      _itensConfirmados.where(_passaFiltrosLocais).toList();

  List<Map<String, dynamic>> get _itensSomaveis => _itensAgenda
      .where((item) => item['status']?.toString() != 'Cancelado')
      .toList();

  double get _totalReceberPrevisto =>
      _somar(_itensSomaveis, 'receber', 'valorRestante');
  double get _totalPagarPrevisto =>
      _somar(_itensSomaveis, 'pagar', 'valorRestante');
  double get _totalRecebidoConfirmado =>
      _somar(_itensConfirmadosFiltrados, 'receber', 'valorConfirmado');
  double get _totalPagoConfirmado =>
      _somar(_itensConfirmadosFiltrados, 'pagar', 'valorConfirmado');
  double get _saldoARealizar => _totalReceberPrevisto - _totalPagarPrevisto;
  double get _saldoPrevisto =>
      (_totalRecebidoConfirmado + _totalReceberPrevisto) -
      (_totalPagoConfirmado + _totalPagarPrevisto);
  double get _saldoConfirmado =>
      _totalRecebidoConfirmado - _totalPagoConfirmado;

  bool _passaFiltrosLocais(Map<String, dynamic> item) {
    final tipoOk =
        _tipoSelecionado == 'Todos' ||
        (_tipoSelecionado == 'Receber' && item['tipo'] == 'receber') ||
        (_tipoSelecionado == 'Pagar' && item['tipo'] == 'pagar');
    final statusOk =
        _usingDueStatus || _statusSelecionado == 'Todos' || item['status'] == _statusSelecionado;
    final formaOk =
        _formasPagamentoSelecionadas.isEmpty ||
        _codigosTipoRecebimentoFiltro().contains(
          item['codigoTipoRecebimento']?.toString().trim().toLowerCase(),
        );
    return tipoOk &&
        statusOk &&
        formaOk &&
        (_mostrarCancelados ||
            _statusSelecionado == 'Cancelado' ||
            item['status'] != 'Cancelado');
  }

  Future<void> _consultar({bool mostrarFeedback = false}) async {
    if (_carregando) {
      if (widget.today != null) _pendingToday = true;
      return;
    }
    _checkTodayFilters();
    final version = widget.today?.revision;
    final String? erroPeriodo = _validarPeriodoSelecionado();
    if (erroPeriodo != null) {
      ScaffoldMessenger.of(
        context,
      ).showSnackBar(SnackBar(content: Text(erroPeriodo)));
      return;
    }
    setState(() => _carregando = true);
    try {
      final request = _buildRequest();
      final resultado = await _service.consultarAgendaEmParalelo(request);
      if (!mounted) return;
      if (version != widget.today?.revision) return;
      _aplicarAgenda(resultado.agenda);
      _aplicarConfirmados(resultado.valoresConfirmados);
      _sincronizarValoresConfirmadosNosLancamentos();
      _espacoConsultado = _service.espacoFinanceiro;
      widget.today?.report(_itensAgenda.length);
      _ultimaConsultaEm = DateTime.now().toUtc();
      _erroConsulta = null;
      if (!resultado.valoresConfirmadosDisponiveis) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              context.t('interface.agendaAtualizadaMasOsValoresConfirmadosNaoPuderamSer', fallback: 'Agenda atualizada, mas os valores confirmados não puderam ser carregados.'),
            ),
          ),
        );
      } else if (mostrarFeedback) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              'Agenda atualizada: ${_itensAgenda.length} lançamento(s).',
            ),
          ),
        );
      }
    } on AgendaFinanceiraLancamentoApiException catch (e) {
      if (!mounted) return;
      setState(
        () => _erroConsulta = 'Falha ao consultar agenda (${e.statusCode}).',
      );
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Falha ao consultar agenda (${e.statusCode}).')),
      );
    } catch (_) {
      if (!mounted) return;
      setState(
        () => _erroConsulta = 'Não foi possível consultar a agenda financeira.',
      );
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(context.t('interface.naoFoiPossivelConsultarAAgendaFinanceira', fallback: 'Não foi possível consultar a agenda financeira.')),
        ),
      );
    } finally {
      if (mounted && _pendingToday) {
        _pendingToday = false;
        Future.microtask(() { if (mounted) _consultar(); });
      }
      if (mounted) setState(() => _carregando = false);
    }
  }

  AgendaFinanceiraConsultaRequest _buildRequest() {
    return AgendaFinanceiraConsultaRequest(
      indicador: widget.today?.indicator,
      periodo: _periodoRequest(),
      filtros: AgendaFinanceiraFiltrosRequest(
        tipo: _tipoSelecionado == 'Todos'
            ? 'TODOS'
            : _tipoSelecionado.toUpperCase(),
        status: _statusFiltro(),
        origens: <String>[],
        categorias: <String>[],
        formasPagamento: <String>[],
        codigosTipoRecebimento: _codigosTipoRecebimentoFiltro(),
        centrosCusto: _centrosCustoSelecionados.toList(growable: false),
        clienteFornecedor: null,
        somenteCriticos: false,
        somenteImpostoRenda: _somenteImpostoRenda,
      ),
      visaoSelecionada: _abas[_abaSelecionada].toUpperCase().replaceAll(
        ' ',
        '_',
      ),
    );
  }

  Future<void> _carregarTiposPagamentoConfigurados() async {
    final espaco = _service.espacoFinanceiro;
    _podeEditarTiposPagamento = false;
    try {
      final InformacoesBasicasCaixaResponse informacoes = await _caixaApiClient
          .getInformacoesBasicasDoCaixa();
      if (!mounted || espaco != _service.espacoFinanceiro) return;
      final List<String> formas = _montarFormasPagamentoFiltro(
        informacoes.tiposRecebimento,
      );
      setState(() {
        _tiposPagamentoEditaveis = informacoes.tiposRecebimento;
        _podeEditarTiposPagamento =
            espaco == 'EMPRESA' && informacoes.podeEditarTiposRecebimento;
        _formasPagamentoFiltro = <String>['Todos', ...formas];
        _formasPagamentoSelecionadas.removeWhere(
          (String forma) => !_formasPagamentoFiltro.contains(forma),
        );
      });
    } catch (_) {
      // Mantém as formas padrão quando a configuração do caixa não carregar.
    }
  }

  Future<void> _carregarCentrosCusto() async {
    try {
      final centros = await _service.listarCentrosCusto();
      if (!mounted) return;
      setState(() => _centrosCusto = centros);
    } catch (_) {
      // Mantém a agenda disponível mesmo sem o catálogo.
    }
  }

  List<String> _montarFormasPagamentoFiltro(List<TiposRecebimento> tipos) {
    final List<String> descricoes = <String>[];
    final Map<String, String> codigosAtualizados = Map<String, String>.from(
      _codigoTipoPorDescricaoFormaPagamento,
    );
    final Map<String, String> descricoesAtualizadas = Map<String, String>.from(
      _descricaoPorCodigoTipoFormaPagamento,
    );
    final List<TiposRecebimento> ativos =
        tipos.where((TiposRecebimento tipo) => tipo.ativo).toList()..sort(
          (TiposRecebimento a, TiposRecebimento b) =>
              a.ordemExibicao.compareTo(b.ordemExibicao),
        );
    for (final TiposRecebimento tipo in ativos) {
      final String codigo = tipo.codigoTipo.trim().toLowerCase();
      if (codigo.isEmpty) continue;
      final String descricao = tipo.descricaoExibicao.trim().isNotEmpty
          ? tipo.descricaoExibicao.trim()
          : (_descricaoPorCodigoTipoFormaPagamento[codigo] ?? codigo);
      if (descricao.isEmpty || descricoes.contains(descricao)) continue;
      descricoes.add(descricao);
      codigosAtualizados[descricao] = codigo;
      descricoesAtualizadas[codigo] = descricao;
    }
    if (descricoes.isNotEmpty) {
      _codigoTipoPorDescricaoFormaPagamento
        ..clear()
        ..addAll(codigosAtualizados);
      _descricaoPorCodigoTipoFormaPagamento
        ..clear()
        ..addAll(descricoesAtualizadas);
    }
    return descricoes;
  }

  List<String> _codigosTipoRecebimentoFiltro() {
    if (_formasPagamentoSelecionadas.isEmpty) return <String>[];
    return _formasPagamentoSelecionadas
        .map((String forma) => _codigoTipoPorDescricaoFormaPagamento[forma])
        .whereType<String>()
        .where((String codigo) => codigo.trim().isNotEmpty)
        .toList();
  }

  AgendaFinanceiraPeriodoRequest _periodoRequest() {
    final hoje = _hojeNormalizado();
    switch (_periodoSelecionado) {
      case _allDates:
        return AgendaFinanceiraPeriodoRequest(
          modo: 'TODOS_VENCIMENTOS',
          dataInicio: _hojeNormalizado(),
          dataFim: _hojeNormalizado(),
        );
      case 'Hoje':
        return AgendaFinanceiraPeriodoRequest(
          modo: 'HOJE',
          dataInicio: hoje,
          dataFim: hoje,
        );
      case 'Este mês':
        return AgendaFinanceiraPeriodoRequest(
          modo: 'ESTE_MES',
          dataInicio: DateTime(hoje.year, hoje.month, 1),
          dataFim: DateTime(hoje.year, hoje.month + 1, 0),
        );
      case 'Próximo mês':
        return AgendaFinanceiraPeriodoRequest(
          modo: 'PROXIMO_MES',
          dataInicio: DateTime(hoje.year, hoje.month + 1, 1),
          dataFim: DateTime(hoje.year, hoje.month + 2, 0),
        );
      case _periodoIntervaloPersonalizado:
        return AgendaFinanceiraPeriodoRequest(
          modo: 'PERSONALIZADO',
          dataInicio: _normalizarData(_dataInicioPersonalizada),
          dataFim: _normalizarData(_dataFimPersonalizada),
        );
      default:
        return AgendaFinanceiraPeriodoRequest(
          modo: 'PROXIMOS_7_DIAS',
          dataInicio: hoje,
          dataFim: hoje.add(Duration(days: 7)),
        );
    }
  }

  DateTime _hojeNormalizado() {
    final DateTime agora = context.read<LocaleSettingsProvider>().calendarNow;
    return DateTime(agora.year, agora.month, agora.day);
  }

  DateTime _normalizarData(DateTime data) =>
      DateTime(data.year, data.month, data.day);

  bool get _usaPeriodoPersonalizado =>
      _periodoSelecionado == _periodoIntervaloPersonalizado;

  DateTime _limiteFimPeriodoPersonalizado(DateTime inicio) {
    final DateTime normalizada = _normalizarData(inicio);
    final DateTime limite = DateTime(
      normalizada.year + 1,
      normalizada.month,
      normalizada.day,
    );
    if (limite.month != normalizada.month) {
      return DateTime(normalizada.year + 1, normalizada.month + 1, 0);
    }
    return limite;
  }

  void _ajustarPeriodoPersonalizadoSeguro() {
    _dataInicioPersonalizada = _normalizarData(_dataInicioPersonalizada);
    _dataFimPersonalizada = _normalizarData(_dataFimPersonalizada);
    if (_dataFimPersonalizada.isBefore(_dataInicioPersonalizada)) {
      _dataFimPersonalizada = _dataInicioPersonalizada;
    }
    final DateTime limite = _limiteFimPeriodoPersonalizado(
      _dataInicioPersonalizada,
    );
    if (_dataFimPersonalizada.isAfter(limite)) {
      _dataFimPersonalizada = limite;
    }
  }

  String? _validarPeriodoSelecionado() {
    if (!_usaPeriodoPersonalizado) return null;
    if (_dataFimPersonalizada.isBefore(_dataInicioPersonalizada)) {
      return 'A data final não pode ser anterior à data inicial.';
    }
    if (_dataFimPersonalizada.isAfter(
      _limiteFimPeriodoPersonalizado(_dataInicioPersonalizada),
    )) {
      return 'O intervalo personalizado deve ter no máximo 1 ano.';
    }
    return null;
  }

  String _periodoCodigoPreferencia(String periodo) {
    switch (periodo) {
      case 'Hoje':
        return AgendaFinanceiraPeriodoWebPreferencia.hoje.codigo;
      case 'Este mês':
        return AgendaFinanceiraPeriodoWebPreferencia.esteMes.codigo;
      case 'Próximo mês':
        return AgendaFinanceiraPeriodoWebPreferencia.proximoMes.codigo;
      case _periodoIntervaloPersonalizado:
        return AgendaFinanceiraPeriodoWebPreferencia.personalizado.codigo;
      default:
        return AgendaFinanceiraPeriodoWebPreferencia.proximos7Dias.codigo;
    }
  }

  String _periodoLabelPreferencia(
    AgendaFinanceiraPeriodoWebPreferencia periodo,
  ) {
    switch (periodo) {
      case AgendaFinanceiraPeriodoWebPreferencia.hoje:
        return 'Hoje';
      case AgendaFinanceiraPeriodoWebPreferencia.esteMes:
        return 'Este mês';
      case AgendaFinanceiraPeriodoWebPreferencia.proximoMes:
        return 'Próximo mês';
      case AgendaFinanceiraPeriodoWebPreferencia.personalizado:
        return _periodoIntervaloPersonalizado;
      case AgendaFinanceiraPeriodoWebPreferencia.proximos7Dias:
        return 'Próximos 7 dias';
    }
  }

  String _tipoCodigoPreferencia(String tipo) {
    switch (tipo) {
      case 'Receber':
        return AgendaFinanceiraTipoWebPreferencia.receber.codigo;
      case 'Pagar':
        return AgendaFinanceiraTipoWebPreferencia.pagar.codigo;
      default:
        return AgendaFinanceiraTipoWebPreferencia.todos.codigo;
    }
  }

  String _tipoLabelPreferencia(AgendaFinanceiraTipoWebPreferencia tipo) {
    switch (tipo) {
      case AgendaFinanceiraTipoWebPreferencia.receber:
        return 'Receber';
      case AgendaFinanceiraTipoWebPreferencia.pagar:
        return 'Pagar';
      case AgendaFinanceiraTipoWebPreferencia.todos:
        return 'Todos';
    }
  }

  String _statusCodigoPreferencia(String status) {
    switch (status) {
      case 'Previsto':
        return AgendaFinanceiraStatusWebPreferencia.previsto.codigo;
      case 'Pendente':
        return AgendaFinanceiraStatusWebPreferencia.pendente.codigo;
      case 'Vence hoje':
        return AgendaFinanceiraStatusWebPreferencia.venceHoje.codigo;
      case 'Vencido':
        return AgendaFinanceiraStatusWebPreferencia.vencido.codigo;
      case 'Pago':
        return AgendaFinanceiraStatusWebPreferencia.pago.codigo;
      case 'Recebido':
        return AgendaFinanceiraStatusWebPreferencia.recebido.codigo;
      case 'Parcial':
        return AgendaFinanceiraStatusWebPreferencia.parcial.codigo;
      case 'Cancelado':
        return AgendaFinanceiraStatusWebPreferencia.cancelado.codigo;
      default:
        return AgendaFinanceiraStatusWebPreferencia.todos.codigo;
    }
  }

  String _statusLabelPreferencia(AgendaFinanceiraStatusWebPreferencia status) {
    switch (status) {
      case AgendaFinanceiraStatusWebPreferencia.previsto:
        return 'Previsto';
      case AgendaFinanceiraStatusWebPreferencia.pendente:
        return 'Pendente';
      case AgendaFinanceiraStatusWebPreferencia.venceHoje:
        return 'Vence hoje';
      case AgendaFinanceiraStatusWebPreferencia.vencido:
        return 'Vencido';
      case AgendaFinanceiraStatusWebPreferencia.pago:
        return 'Pago';
      case AgendaFinanceiraStatusWebPreferencia.recebido:
        return 'Recebido';
      case AgendaFinanceiraStatusWebPreferencia.parcial:
        return 'Parcial';
      case AgendaFinanceiraStatusWebPreferencia.cancelado:
        return 'Cancelado';
      case AgendaFinanceiraStatusWebPreferencia.todos:
        return 'Todos';
    }
  }

  List<String> _codigosTipoPagamentoPreferencia(Set<String> formasPagamento) {
    final List<String> codigos =
        formasPagamento
            .map((String forma) => _codigoTipoPorDescricaoFormaPagamento[forma])
            .whereType<String>()
            .where((String codigo) => codigo.trim().isNotEmpty)
            .toSet()
            .toList(growable: false)
          ..sort();
    return codigos;
  }

  String? _formaPagamentoLabelPorCodigoPreferencia(String codigo) {
    final String normalizado = codigo.trim().toLowerCase();
    if (normalizado.isEmpty) return null;
    return _descricaoPorCodigoTipoFormaPagamento[normalizado];
  }

  // The due-date aggregate also includes partially settled entries.
  bool get _usingDueStatus => widget.today?.indicator != null &&
      _statusSelecionado == widget.today!.dueStatus;

  List<String> _statusFiltro() {
    if (_usingDueStatus) return const [];
    switch (_statusSelecionado) {
      case 'Previsto':
        return <String>['PREVISTO'];
      case 'Pendente':
        return <String>['PENDENTE'];
      case 'Vence hoje':
        return <String>['VENCE_HOJE'];
      case 'Vencido':
        return <String>['VENCIDO'];
      case 'Pago':
        return <String>['PAGO'];
      case 'Recebido':
        return <String>['RECEBIDO'];
      case 'Parcial':
        return <String>['PARCIAL'];
      case 'Cancelado':
        return <String>['CANCELADO'];
      default:
        return <String>[];
    }
  }

  void _aplicarAgenda(Map<String, dynamic> payload) {
    final gruposRaw = payload['gruposAgenda'];
    final grupos = <Map<String, dynamic>>[];
    if (gruposRaw is List) {
      for (final grupo in gruposRaw.whereType<Map<String, dynamic>>()) {
        final itensRaw = grupo['itens'];
        grupos.add(<String, dynamic>{
          'grupo': grupo['titulo']?.toString() ?? 'Lançamentos',
          'descricao': grupo['descricao']?.toString() ?? '',
          'itens': itensRaw is List
              ? itensRaw
                    .whereType<Map<String, dynamic>>()
                    .map(_mapearItemAgenda)
                    .toList()
              : <Map<String, dynamic>>[],
        });
      }
    }
    _gruposAgenda
      ..clear()
      ..addAll(grupos);
  }

  void _aplicarConfirmados(Map<String, dynamic> payload) {
    final itens = payload['itens'];
    _itensConfirmados
      ..clear()
      ..addAll(
        itens is List
            ? itens
                  .whereType<Map<String, dynamic>>()
                  .map(_mapearItemConfirmado)
                  .toList()
            : <Map<String, dynamic>>[],
      );
  }

  Map<String, dynamic> _mapearItemAgenda(Map<String, dynamic> item) {
    final tipo = item['tipo']?.toString().toUpperCase() == 'PAGAR'
        ? 'pagar'
        : 'receber';
    final valorOriginal = _toDouble(item['valorOriginal'] ?? item['valor']);
    final quitado = const [
      'PAGO',
      'RECEBIDO',
    ].contains(item['status']?.toString().toUpperCase());
    final valorConfirmado = _toDouble(
      item['valorConfirmado'] ?? (quitado ? valorOriginal : 0),
    );
    final valorRestante = _toDouble(
      item['valorRestante'] ?? (valorOriginal - valorConfirmado),
    );
    final acoesRaw = item['acoesDisponiveis'];
    final acoes = acoesRaw is List
        ? acoesRaw
              .map((acao) => _acaoLabel(acao?.toString()))
              .where((acao) => acao.isNotEmpty)
              .toList()
        : <String>[];

    if (item['serieRecorrenciaId'] != null &&
        ![
          'PAGO',
          'RECEBIDO',
          'CANCELADO',
          'PARCIAL',
        ].contains(item['status']?.toString().toUpperCase())) {
      acoes.add('Cancelar');
    }
    return <String, dynamic>{
      ...item,
      'id': item['idLancamento']?.toString() ?? '',
      'contaFinanceiraId': item['contaFinanceiraId']?.toString(),
      'uuidOperacaoApp': item['uuidOperacaoApp']?.toString(),
      'codigoOperacao': item['codigoOperacao']?.toString(),
      'tipo': tipo,
      'descricao': descricaoSemHashAssistencia(item['descricao']?.toString() ?? 'Sem descrição', item['numeroCurto']),
      'contato': item['nomeContato']?.toString() ?? 'Não informado',
      'valorOriginal': valorOriginal,
      'valorConfirmado': valorConfirmado,
      'valorRestante': valorRestante,
      'valor': item['valorEvento'] ?? (valorRestante > 0 ? valorRestante : valorOriginal),
      'dataAgendaFormatada': _formatarDataIsoParaBr((item['dataAgenda'] ?? item['dataVencimento'])?.toString()),
      'vencimento': _formatarDataIsoParaBr(item['dataVencimento']?.toString()),
      'status': _statusLabel(item['status']?.toString()),
      'origem': AgendaFinanceiraOrigem.codigo(item['origem']),
      'codigoTipoRecebimento': _codigoTipoRecebimentoItem(item),
      'formaPagamento': agendaFormaPagamentoExibicao(item),
      'empresa': _empresaNome(item['empresa']),
      'categoria': item['categoria']?.toString() ?? '',
      'centroCustoId': item['centroCustoId']?.toString(),
      'centroDeCusto': item['centroDeCusto']?.toString() ?? '',
      'responsavel': item['responsavel']?.toString() ?? '',
      'observacoes': item['observacaoResumida']?.toString() ?? '',
      'acoes': acoes.isNotEmpty
          ? acoes
          : <String>['Liquidar', 'Registrar parcial', 'Detalhes'],
      'liquidacoes': _mapearLiquidacoes(item['liquidacoes']),
      'dataOperacao': item['dataOperacao']?.toString(),
      'dataCompetencia': item['dataCompetencia']?.toString(),
    };
  }

  Map<String, dynamic> _mapearItemConfirmado(Map<String, dynamic> item) {
    final tipo = item['tipo']?.toString().toUpperCase() == 'PAGAR'
        ? 'pagar'
        : 'receber';
    return <String, dynamic>{
      ...item,
      'acoes': <String>{
        'Detalhes',
        ...((item['acoesDisponiveis'] as List?) ?? [])
            .map((a) => _acaoLabel(a?.toString()))
            .where((a) => a.isNotEmpty),
      }.toList(),
      'id': item['idLancamento']?.toString() ?? '',
      'contaFinanceiraId': item['contaFinanceiraId']?.toString(),
      'uuidOperacaoApp': item['uuidOperacaoApp']?.toString(),
      'tipo': tipo,
      'descricao': descricaoSemHashAssistencia(item['descricao']?.toString() ?? 'Sem descrição', item['numeroCurto']),
      'contato': item['nomeContato']?.toString() ?? 'Não informado',
      'valorOriginal': _toDouble(item['valorOriginal']),
      'valorConfirmado': _toDouble(item['valorConfirmado']),
      'valorRestante': _toDouble(item['valorRestante']),
      'data': _formatarDataIsoParaBr(
        (item['dataUltimaConfirmacao'] ?? item['dataVencimento'])?.toString(),
      ),
      'dataAgendaFormatada': _formatarDataIsoParaBr((item['dataAgenda'] ?? item['dataVencimento'])?.toString()),
      'vencimento': _formatarDataIsoParaBr(item['dataVencimento']?.toString()),
      'status': _statusLabel(item['status']?.toString()),
      'codigoTipoRecebimento': _codigoTipoRecebimentoItem(item),
      'formaPagamento': agendaFormaPagamentoExibicao(item),
      'empresa': item['empresa']?.toString() ?? '',
      'quantidadeConfirmacoes':
          item['quantidadeConfirmacoes'] ?? item['quantidadeLiquidacoes'] ?? 1,
      'liquidacoes': _mapearLiquidacoes(item['liquidacoes']),
    };
  }

  List<Map<String, dynamic>> _mapearLiquidacoes(dynamic raw) {
    return raw is List
        ? raw
              .whereType<Map<String, dynamic>>()
              .map((item) => Map<String, dynamic>.from(item))
              .toList()
        : <Map<String, dynamic>>[];
  }

  void _sincronizarValoresConfirmadosNosLancamentos() {
    final confirmadosPorId = <String, Map<String, dynamic>>{
      for (final item in _itensConfirmados) item['id'].toString(): item,
    };
    for (final grupo in _gruposAgenda) {
      final itens = (grupo['itens'] as List).cast<Map<String, dynamic>>();
      for (final item in itens) {
        // Event values already represent only this date, never the whole operation.
        if (item['tipoEvento'] != null) continue;
        final confirmado = confirmadosPorId[item['id']?.toString()];
        if (confirmado == null) continue;
        if (confirmado['valorOriginal'] != null) {
          item['valorOriginal'] = confirmado['valorOriginal'];
        }
        item['valorConfirmado'] = confirmado['valorConfirmado'];
        item['valorRestante'] = confirmado['valorRestante'];
        item['valor'] = _toDouble(confirmado['valorRestante']) > 0
            ? confirmado['valorRestante']
            : item['valorOriginal'];
        item['liquidacoes'] =
            confirmado['liquidacoes'] ?? <Map<String, dynamic>>[];
        item['quantidadeConfirmacoes'] =
            confirmado['quantidadeConfirmacoes'] ?? 0;
        if (_toDouble(confirmado['valorConfirmado']) > 0 &&
            _toDouble(confirmado['valorRestante']) > 0) {
          item['status'] = 'Parcial';
        }
      }
    }
  }

  Future<void> _duplicarLancamento(Map<String, dynamic> origem) async {
    if (_executandoAcao) return;
    setState(() => _executandoAcao = true);
    Map<String, dynamic>? copia;
    try {
      copia = await _service.prepararDuplicacao(origem,
        descricaoModelo: context.t('agenda.duplicate.description'),
        hoje: context.read<LocaleSettingsProvider>().calendarNow,
      );
    } catch (_) {
      if (mounted) ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.t('agenda.duplicate.error'))),
      );
    } finally {
      if (mounted) setState(() => _executandoAcao = false);
    }
    if (mounted && copia != null) await _novoLancamento(
      copia: {...copia, 'idOrigemParaConsulta': origem['id']},
    );
  }

  Future<void> _novoLancamento({Map<String, dynamic>? copia}) async {
    final item = await Navigator.of(context).push<Map<String, dynamic>>(
      MaterialPageRoute<Map<String, dynamic>>(
        builder: (_) => AgendaFinanceiraLancamentoMobileCreateScreen(
          service: _service,
          caixaApiClient: _caixaApiClient,
          tipoInicial: _visaoContas ? _tipoContas : null,
          lancamentoInicial: copia,
        ),
      ),
    );
    if (!mounted || item == null) return;
    final espaco = item['espacoFinanceiro']?.toString();
    if (espaco != null && espaco != _service.espacoFinanceiro) {
      await _trocarEspaco(espaco);
      if (!mounted) return;
    }
    if (item['registrarPagamento'] == true) {
      if ((item['id']?.toString().trim() ?? '').isEmpty) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(
          content: Text(context.t('agenda.saved.openFromList')),
        ));
        await _consultar();
        return;
      }
      await _liquidarComFormas(item, parcialInicial: false, recemSalvo: true);
      if (mounted) await _consultar();
      return;
    }
    if (!mounted) return;
    await _consultar(mostrarFeedback: true);
  }

  Future<void> _editarLancamento(Map<String, dynamic> item) async {
    final itemAtualizado = await Navigator.of(context,)
        .push<Map<String, dynamic>>(
          MaterialPageRoute<Map<String, dynamic>>(
            builder: (_) => AgendaFinanceiraLancamentoMobileEditScreen(
              lancamento: item,
              service: _service,
              caixaApiClient: _caixaApiClient,
            ),
          ),
        );
    if (!mounted || itemAtualizado == null) return;
    if (itemAtualizado['registrarPagamento'] == true) {
      await _liquidarComFormas(itemAtualizado, parcialInicial: false);
    }
    if (!mounted) return;
    await _consultar(mostrarFeedback: true);
  }

  Future<void> _executarAcao(String acao, Map<String, dynamic> item) async {
    final faturaId = item['faturaCartaoId']?.toString();
    if (faturaId != null && faturaId.isNotEmpty) { await _abrirFaturaMobile(faturaId); return; }
    final comando = acao.trim().toLowerCase();
    if (comando == 'detalhes') {
      await _mostrarDetalhes(item);
      return;
    }
    if (comando == 'ver venda') {
      final codigo = item['codigoOperacao'].toString();
      await showVendaDetalheMobileSheet(context: context, identificador: codigo, title: codigo);
      if (mounted) await _consultar();
      return;
    }
    if (comando == 'duplicar') {
      await _duplicarLancamento(item);
      return;
    }
    if (comando == 'editar') {
      await _editarLancamento(item);
      return;
    }
    if (comando == 'excluir') {
      await _excluirLancamentoDaLista(item);
      return;
    }
    if (comando == 'cancelar') {
      await _cancelarRecorrencia(item);
      return;
    }
    if (comando == 'registrar parcial') {
      await _registrarParcial(item);
      return;
    }
    if (comando == 'liquidar' || comando == 'receber' || comando == 'pagar') {
      await _confirmarTotal(
        item,
        item['tipo'] == 'pagar' ? 'Pagar' : 'Receber',
      );
      return;
    }
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(context.t(
          'agenda.actionUnavailable',
          fallback: 'Esta ação ainda não está disponível.',
        )),
      ),
    );
  }

  Future<void> _excluirLancamentoDaLista(Map<String, dynamic> item) async {
    final confirmado = await showModalBottomSheet<bool>(
      context: context,
      useSafeArea: true,
      backgroundColor: _surfaceColor,
      builder: (sheetContext) => Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              recorrenciaLabel(context, 'deleteConfirm'),
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 12),
            Text(item['descricao']?.toString() ?? ''),
            const SizedBox(height: 20),
            FilledButton(
              onPressed: () => Navigator.pop(sheetContext, true),
              style: FilledButton.styleFrom(backgroundColor: _colors.error),
              child: Text(context.t('common.confirm', fallback: 'Confirmar'),),
            ),
            OutlinedButton(
              onPressed: () => Navigator.pop(sheetContext, false),
              child: Text(context.t('common.cancel', fallback: 'Cancelar')),
            ),
          ],
        ),
      ),
    );
    if (confirmado != true || !mounted) return;
    await _executarComLoading(() async {
      await _service.excluirLancamento(item['id'].toString());
      await _consultar();
    });
  }

  Future<bool> _cancelarRecorrencia(Map<String, dynamic> item) async {
    if (_executandoAcao || item['serieRecorrenciaId'] == null) return false;
    final id = item['id']?.toString() ?? '';
    if (id.isEmpty) return false;
    final config = AgendaFinanceiraRecorrencia.fromJson(item);
    final confirmacao = await confirmarImpactoRecorrencia(
      context,
      mobile: true,
      recorrencia: config,
      descricao: item['descricao']?.toString() ?? 'Lançamento recorrente',
      valorFormatado: _formatarMoeda(
        _toDouble(item['valorOriginal'] ?? item['valor']),
      ),
      vencimentoFormatado: item['vencimento']?.toString() ?? '',
      cancelar: true,
      permitirTrocarEscopo: true,
    );
    if (confirmacao == null || !mounted) return false;
    setState(() => _executandoAcao = true);
    try {
      await _service.cancelarRecorrencia(
        id,
        escopo: confirmacao.escopo,
        motivo: confirmacao.motivo,
      );
      if (!mounted) return false;
      await _consultar(mostrarFeedback: true);
      return true;
    } on AgendaFinanceiraLancamentoApiException catch (e) {
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              recorrenciaLabel(context, e.codigoRecorrencia ?? 'saveError'),
            ),
          ),
        );
      return false;
    } catch (_) {
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(context.t('interface.naoFoiPossivelCancelarAOcorrencia', fallback: 'Não foi possível cancelar a ocorrência.')),
          ),
        );
      return false;
    } finally {
      if (mounted) setState(() => _executandoAcao = false);
    }
  }

  Future<void> _registrarParcial(Map<String, dynamic> item) =>
      _liquidarComFormas(item, parcialInicial: true);

  Future<void> _confirmarTotal(Map<String, dynamic> item, String label) =>
      _liquidarComFormas(item, parcialInicial: false);

  void _oferecerRetomada(Map<String, dynamic> item) {
    final espaco = _service.espacoFinanceiro;
    final messenger = ScaffoldMessenger.of(context);
    messenger.hideCurrentSnackBar();
    messenger.showSnackBar(SnackBar(
      content: Text(context.t('agenda.saved.checkSettlement')),
      action: SnackBarAction(
        label: context.t('agenda.saved.resume'),
        onPressed: () async {
          if (!mounted || ModalRoute.of(context)?.isCurrent != true ||
              _service.espacoFinanceiro != espaco) return;
          await _liquidarComFormas(item, parcialInicial: false, recemSalvo: true);
          if (mounted) await _consultar();
        },
      ),
    ));
  }

  Future<void> _liquidarComFormas(
    Map<String, dynamic> item, {
    required bool parcialInicial,
    bool recemSalvo = false,
  }) async {
    if (_executandoAcao) return;
    final bool pagamento = item['tipo']?.toString().toLowerCase() == 'pagar';
    final destinosFinanceiros =
        !pagamento &&
        _service.espacoFinanceiro == 'EMPRESA' &&
        item['origem']?.toString().toUpperCase() == 'VENDA';
    late AgendaBaixaDados dadosBaixa;
    setState(() => _executandoAcao = true);
    try {
      final detalhe = await _service.buscarDetalheLancamento(
        item['id'].toString(),
      );
      if (detalhe.isEmpty) throw const FormatException('Detalhe vazio');
      final faturaId =
          detalhe['faturaCartaoId']?.toString() ??
          item['faturaCartaoId']?.toString();
      if (faturaId != null && faturaId.isNotEmpty) {
        if (mounted) setState(() => _executandoAcao = false);
        if (mounted) await _abrirFaturaMobile(faturaId);
        return;
      }
      if (AgendaBaixaDados.encerrada(detalhe)) {
        if (mounted && !recemSalvo) await _consultar();
        return;
      }
      dadosBaixa = AgendaBaixaDados.fromDetalhe(detalhe, item);
    } catch (_) {
      if (recemSalvo && mounted) {
        _oferecerRetomada(item);
        return;
      }
      if (mounted) {
        ScaffoldMessenger.of(
          context,
        ).showSnackBar(SnackBar(content: Text(context.t('space.retry'))));
      }
      return;
    } finally {
      if (mounted) setState(() => _executandoAcao = false);
    }
    if (!mounted) return;
    final fluxo = fluxoMobile(context, consultar: _buscarIdSessaoCaixaAberta);
    final exigeCaixa = !pagamento && _service.espacoFinanceiro == 'EMPRESA';
    if (exigeCaixa && (!await fluxo.preparar() || !mounted)) return;
    final resultado = await SixMobileRecebimentoBottomSheet.show(
      context,
      destinosFinanceiros: destinosFinanceiros,
      exigirConta: true,
      espacoFinanceiro: _service.espacoFinanceiro,
      contaFinanceiraInicial: dadosBaixa.contaPrevistaId,
      dadosBaixa: dadosBaixa,
      agendaService: _service,
      titulo: context.t(
        pagamento
            ? 'agenda.settlement.payTitle'
            : 'agenda.settlement.receiveTitle',
      ),
      descricao: item['descricao']?.toString() ?? '',
      contato: item['contato']?.toString(),
      valorAberto: dadosBaixa.valorAberto,
      valorOriginal: dadosBaixa.valorOriginal,
      valorJaRecebido: _toDouble(item['valorConfirmado']),
      pagamento: pagamento,
      tipoInicial:
          parcialInicial
              ? SixMobileRecebimentoTipo.parcial
              : SixMobileRecebimentoTipo.total,
      codigoTipoInicial: item['codigoTipoRecebimento']?.toString(),
      caixaApiClient: _caixaApiClient,
      fecharAoFalhar: recemSalvo,
      onConfirm: (resultado) async {
        final dataLiquidacao =
            resultado.dataLiquidacao ??
            context.read<LocaleSettingsProvider>().calendarNow;
        final contaFinanceiraId =
            resultado.recebimentos.first.contaFinanceiraId;
        Future<void> enviar(String? idSessaoCaixa) async {
          if (resultado.total) {
            await _acoesService.executarTotal(
              idLancamento: item['id'].toString(),
              request: AgendaFinanceiraLiquidacaoRequest(
                contaFinanceiraId: contaFinanceiraId,
                tipoLiquidacao: 'TOTAL',
                dataLiquidacao: dataLiquidacao,
                desconto: resultado.desconto,
                acrescimo: resultado.acrescimo,
                classificacao: resultado.classificacao,
                valorLiquidado: resultado.valor,
                formaPagamentoRealizada: resultado.codigoTipoRecebimento,
                recebimentos: resultado.recebimentos,
                troco: resultado.troco,
                observacoes: resultado.observacao,
                referenciaExterna: item['id']?.toString(),
                idSessaoCaixa: idSessaoCaixa,
              ),
            );
          } else {
            await _acoesService.executarAbatimento(
              idLancamento: item['id'].toString(),
              request: AgendaFinanceiraParcialRequest(
                contaFinanceiraId: contaFinanceiraId,
                tipoLiquidacao: 'PARCIAL',
                dataLiquidacao: dataLiquidacao,
                desconto: resultado.desconto,
                acrescimo: resultado.acrescimo,
                classificacao: resultado.classificacao,
                valorLiquidado: resultado.valor,
                formaPagamentoRealizada: resultado.codigoTipoRecebimento,
                recebimentos: resultado.recebimentos,
                troco: resultado.troco,
                observacoes: resultado.observacao,
                idSessaoCaixa: idSessaoCaixa,
              ),
            );
          }
        }

        if (!exigeCaixa) {
          await enviar(null);
          return;
        }
        await fluxo.executar(
          referencia: 'AGENDA:${item["id"]}',
          saldo: dadosBaixa.valorAberto,
          saldoAtual: () async {
            final atual = await _service.buscarDetalheLancamento(
              item['id'].toString(),
            );
            if (atual.isEmpty) return null;
            return AgendaBaixaDados.encerrada(atual)
                ? 0.0
                : AgendaBaixaDados.fromDetalhe(atual, item).valorAberto;
          },
          enviar: enviar,
        );
      },
    );
    if (!mounted) return;
    if (resultado == null) {
      if (recemSalvo) _oferecerRetomada(item);
      return;
    }
    if (!recemSalvo) await _consultar();
    if (mounted)
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.t('agenda.settlement.success'))),
      );
  }

  Future<String?> _buscarIdSessaoCaixaAberta() async {
    final CaixaSessao? sessao = await _caixaApiClient.getSessaoAtual();
    final String? idSessaoCaixa = sessao?.idSessaoCaixa.trim();
    return idSessaoCaixa == null || idSessaoCaixa.isEmpty
        ? null
        : idSessaoCaixa;
  }

  Future<void> _executarComLoading(Future<void> Function() action) async {
    if (_executandoAcao) return;
    setState(() => _executandoAcao = true);
    try {
      await action();
    } on AgendaFinanceiraLancamentoApiException catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Falha na ação (${e.statusCode}).')),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(context.t('interface.naoFoiPossivelExecutarAAcao', fallback: 'Não foi possível executar a ação.'))),
      );
    } finally {
      if (mounted) setState(() => _executandoAcao = false);
    }
  }

  ButtonStyle _filledCtaStyle() {
    return FilledButton.styleFrom(
      backgroundColor: _accentColor,
      foregroundColor: _colors.onAccent,
      disabledBackgroundColor: _softSurfaceColor,
      disabledForegroundColor: _mutedTextColor,
      elevation: 0,
      padding: EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      textStyle: TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
    );
  }

  ButtonStyle _outlinedCtaStyle() {
    return OutlinedButton.styleFrom(
      backgroundColor: _softSurfaceColor,
      foregroundColor: _accentColor,
      disabledBackgroundColor: _softSurfaceColor.withValues(alpha: 0.72),
      disabledForegroundColor: _mutedTextColor,
      side: BorderSide(color: _accentColor.withValues(alpha: 0.34)),
      padding: EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      textStyle: TextStyle(fontWeight: FontWeight.w800, fontSize: 14),
    );
  }

  @override
  Widget build(BuildContext context) {
    final acesso = context.watch<ColaboradorAutorizacoesProvider?>();
    if (acesso != null && !acesso.espacosFinanceiros.contains(_service.espacoFinanceiro)) {
      return Scaffold(appBar: AppBar(), body: Center(child: Text(context.t('finance.accessUnavailable'))));
    }
    if (!_carregando && _espacoConsultado == _service.espacoFinanceiro) {
      registrarEspacoFinanceiroVisivel(context, _service.espacoFinanceiro);
    }
    final title = context.t(
      _visaoContas
          ? (widget.contas == AgendaContasMobile.receber
                ? 'gestao.finance.receivable'
                : 'gestao.finance.payable')
          : 'agenda.mobile.title',
    );
    final space = _service.espacoFinanceiro;
    return SixMobilePageShell(
      title: title,
      titleWidget: AnimatedSwitcher(
        duration: financeContextDuration(context),
        child: Column(
          key: ValueKey('$title-$space'),
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              title,
              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w700),
            ),
            Text(
              context.t(
                space == 'PESSOAL'
                    ? 'finance.mobile.personalTitle'
                    : 'finance.mobile.companyTitle',
              ),
              style: const TextStyle(fontSize: 11, fontWeight: FontWeight.w500),
            ),
          ],
        ),
      ),
      backgroundBuilder: (_, child) =>
          FinanceContextBackgroundMobile(space: space, child: child),
      appBarAnimationDuration: financeContextDuration(context),
      backgroundColor: _backgroundColor,
      primaryColor: financeContextTopColor(context, space),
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
        onPressed: () => Navigator.of(context).maybePop(),
      ),
      actions: <Widget>[
        IconButton(
          tooltip: context.t('common.refresh'),
          onPressed: _ocupado ? null : () => _consultar(mostrarFeedback: true),
          icon: const Icon(Icons.refresh_rounded),
        ),
        IconButton(
          tooltip: context.t('interface.novoLancamento', fallback: 'Novo lançamento'),
          onPressed: _executandoAcao ? null : _novoLancamento,
          icon: Icon(Icons.add_rounded),
        ),
      ],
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
      child: RefreshIndicator(
        onRefresh: () => _consultar(mostrarFeedback: true),
        child: ListView(
          controller: scrollController,
          physics: AlwaysScrollableScrollPhysics(),
          padding: EdgeInsets.fromLTRB(16, topInset + 10, 16, 28),
          children: <Widget>[
if(_service.espacoFinanceiro=='EMPRESA') PendenciasRecebimento((c)=>fluxoMobile(c)),
            SixStaggeredEntry(
              delay: Duration(milliseconds: 60),
              child: _buildFilterCard(),
            ),
            if (_trocandoEspaco || _carregando || _executandoAcao) ...<Widget>[
              SizedBox(height: 10),
              LinearProgressIndicator(minHeight: 3),
            ],
            SizedBox(height: 14),
            SixStaggeredEntry(
              delay: Duration(milliseconds: 110),
              child: _visaoContas ? _buildResumoContas() : _buildResumo(),
            ),
            SizedBox(height: 16),
            SixStaggeredEntry(
              delay: Duration(milliseconds: 160),
              child: _visaoContas ? _buildFiltrosContas() : _buildTabs(),
            ),
            SizedBox(height: 12),
            SixStaggeredEntry(
              delay: Duration(milliseconds: 210),
              child: _visaoContas ? _buildListaContas() : _buildConteudoAba(),
            ),
          ],
        ),
      ),
    );
  }

  List<String> get _filtrosAtivos => [
    if (!_visaoContas && _tipoSelecionado != 'Todos') _tipoSelecionado,
    if (_statusSelecionado != 'Todos') _statusSelecionado,
    ..._formasPagamentoSelecionadas,
    ..._centrosCustoSelecionados,
    if (_somenteImpostoRenda) context.t('ir.filter'),
    if (_mostrarCancelados) context.t('agenda.list.showCanceled'),
  ];

  String _periodoExibicao(String periodo) =>
      periodo == _allDates ? context.t('homeToday.allDates') : context.t(
    'agenda.mobile.period.${_periodos.indexOf(periodo)}',
    fallback: periodo,
  );

  bool _contaAberta(Map<String, dynamic> item) =>
      !['Cancelado', 'Pago', 'Recebido'].contains(item['status']) &&
      _toDouble(item['valorRestante']) > 0;

  Widget _buildResumoContas() {
    if (_carregando || _erroConsulta != null) return const SizedBox.shrink();
    final abertas = _itensAgenda.where(_contaAberta).toList();
    final total = abertas.fold<double>(
      0,
      (s, i) => s + _toDouble(i['valorRestante']),
    );
    final cor = AgendaFinanceiraLancamentoCardMobile.corNatureza(
      context,
      widget.contas == AgendaContasMobile.receber,
    );
    return Container(
      key: const ValueKey('contas-mobile-summary'),
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: _surfaceColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            context.t('accounts.mobile.openPeriod'),
            style: TextStyle(color: _mutedTextColor),
          ),
          const SizedBox(height: 6),
          TweenAnimationBuilder<double>(
            key: ValueKey('contas-total-$total'),
            tween: Tween(begin: 0, end: total),
            duration: MediaQuery.disableAnimationsOf(context)
                ? Duration.zero
                : const Duration(milliseconds: 350),
            builder: (_, value, __) => Text(
              _formatarMoeda(value),
              style: TextStyle(
                color: cor,
                fontSize: 28,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            context
                .t('accounts.mobile.count')
                .replaceAll('{count}', '${abertas.length}'),
            style: TextStyle(color: _mutedTextColor),
          ),
        ],
      ),
    );
  }

  Widget _buildFiltrosContas() => Column(
    children: [
      TextField(
        inputFormatters: [const LimiteEntrada(LimiteEntrada.busca)],
        key: const ValueKey('contas-mobile-search'),
        onChanged: (v) => setState(() => _buscaContas = v.trim().toLowerCase()),
        decoration: InputDecoration(
          hintText: context.t('accounts.mobile.search'),
          prefixIcon: const Icon(Icons.search_rounded),
          filled: true,
          fillColor: _surfaceColor,
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
        ),
      ),
      const SizedBox(height: 10),
      SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            for (int i = 0; i < 4; i++)
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  key: ValueKey('contas-mobile-filter-$i'),
                  label: Text(
                    context.t(
                      [
                        'accounts.mobile.open',
                        'accounts.mobile.overdue',
                        widget.contas == AgendaContasMobile.receber
                            ? 'accounts.mobile.received'
                            : 'accounts.mobile.paid',
                        'accounts.mobile.all',
                      ][i],
                    ),
                  ),
                  selected: _filtroContas == i,
                  onSelected: _ocupado
                      ? null
                      : (_) => setState(() => _filtroContas = i),
                  selectedColor: _softBlueColor,
                  backgroundColor: _surfaceColor,
                ),
              ),
          ],
        ),
      ),
    ],
  );

  Widget _buildListaContas() {
    if (_erroConsulta != null) return _buildErrorState(_erroConsulta!);
    if (_carregando) return const SizedBox.shrink();
    final itens =
        _itensAgenda.where((item) {
          final texto = '${item['descricao'] ?? ''} ${item['contato'] ?? ''}'
              .toLowerCase();
          if (!texto.contains(_buscaContas)) return false;
          switch (_filtroContas) {
            case 0:
              return _contaAberta(item);
            case 1:
              final data = _parseDataBr(item['vencimento']?.toString());
              return _contaAberta(item) &&
                  data != null &&
                  data.isBefore(_hojeNormalizado());
            case 2:
              return ['Pago', 'Recebido'].contains(item['status']);
            default:
              return true;
          }
        }).toList()..sort(
          (a, b) =>
              (_parseDataBr((a['dataAgendaFormatada'] ?? a['vencimento'])?.toString()) ?? DateTime(9999))
                  .compareTo(
                    _parseDataBr((b['dataAgendaFormatada'] ?? b['vencimento'])?.toString()) ?? DateTime(9999),
                  ),
        );
    if (itens.isEmpty) {
      return _buildEmptyState(
        icon: Icons.task_alt_rounded,
        title: context.t('accounts.mobile.empty'),
        subtitle: context.t('accounts.mobile.emptyHelp'),
      );
    }
    return Column(children: itens.map(_buildLancamentoCard).toList());
  }

  Widget _buildFilterCard() {
    final filtros = _filtrosAtivos;
    return Container(
      key: const ValueKey('agenda-mobile-filters'),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: _surfaceColor,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: _borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _seletorEspaco(),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  key: const ValueKey('agenda-mobile-period'),
                  onPressed: _ocupado ? null : _abrirFiltros,
                  style: _outlinedCtaStyle().copyWith(
                    padding: const WidgetStatePropertyAll(
                      EdgeInsets.symmetric(horizontal: 10, vertical: 12),
                    ),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.date_range_outlined,
                        size: 18,
                        color: _accentColor,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          _usaPeriodoPersonalizado
                              ? '${_formatarDataCurta(_dataInicioPersonalizada)} – ${_formatarDataCurta(_dataFimPersonalizada)}'
                              : _periodoExibicao(_periodoSelecionado),
                          maxLines: 2,
                          style: TextStyle(
                            color: _titleTextColor,
                            fontSize: 12,
                          ),
                        ),
                      ),
                      Icon(
                        Icons.expand_more_rounded,
                        size: 18,
                        color: _mutedTextColor,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(width: 8),
              OutlinedButton.icon(
                key: const ValueKey('agenda-mobile-open-filters'),
                onPressed: _ocupado ? null : _abrirFiltros,
                icon: Badge(
                  isLabelVisible: filtros.isNotEmpty,
                  label: Text('${filtros.length}'),
                  backgroundColor: _accentColor,
                  textColor: _colors.onAccent,
                  child: const Icon(Icons.tune_rounded, size: 18),
                ),
                label: Text(context.t('agenda.mobile.filters')),
                style: _outlinedCtaStyle().copyWith(
                  backgroundColor: WidgetStatePropertyAll(_softBlueColor),
                  padding: const WidgetStatePropertyAll(
                    EdgeInsets.symmetric(horizontal: 12, vertical: 14),
                  ),
                ),
              ),
            ],
          ),
          if (filtros.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                filtros.join(' · '),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(color: _mutedTextColor, fontSize: 12),
              ),
            ),
          if (_ultimaConsultaEm != null)
            Padding(
              padding: const EdgeInsets.only(top: 6),
              child: Text(
                context
                    .t('agenda.mobile.updated')
                    .replaceAll(
                      '{time}',
                      context.read<LocaleSettingsProvider>().formatTime(
                        _ultimaConsultaEm!,
                      ),
                    ),
                style: TextStyle(color: _mutedTextColor, fontSize: 11),
              ),
            ),
        ],
      ),
    );
  }

  Future<void> _abrirFiltros() async {
    bool irTemp = _somenteImpostoRenda;
    bool canceladosTemp = _mostrarCancelados;
    String periodoTemp = _periodoSelecionado;
    DateTime dataInicioTemp = _dataInicioPersonalizada;
    DateTime dataFimTemp = _dataFimPersonalizada;
    String tipoTemp = _tipoSelecionado;
    String statusTemp = _statusSelecionado;
    final Set<String> formasPagamentoTemp = Set<String>.from(
      _formasPagamentoSelecionadas,
    );
    final Set<String> centrosCustoTemp = Set<String>.from(
      _centrosCustoSelecionados,
    );
    final result = await showModalBottomSheet<_AgendaMobileFiltro>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (BuildContext sheetContext) {
        return StatefulBuilder(
          builder: (BuildContext context, StateSetter setModalState) {
            return Container(
              padding: EdgeInsets.fromLTRB(
                16,
                16,
                16,
                MediaQuery.of(context).viewInsets.bottom + 18,
              ),
              decoration: BoxDecoration(
                color: _surfaceColor,
                borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
              ),
              child: SafeArea(
                top: false,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Flexible(
                      child: SingleChildScrollView(
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Center(
                              child: Container(
                                width: 42,
                                height: 4,
                                decoration: BoxDecoration(
                                  color: _strongBorderColor,
                                  borderRadius: BorderRadius.circular(999),
                                ),
                              ),
                            ),
                            SizedBox(height: 18),
                            Text(
                              context.t('agenda.mobile.filterTitle'),
                              style: TextStyle(
                                color: _titleTextColor,
                                fontSize: 18,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                            SizedBox(height: 16),
                            Wrap(
                              spacing: 8,
                              runSpacing: 4,
                              children: [
                                FilterChip(
                                  key: const ValueKey('ir-filter'),
                                  label: Text(context.t('ir.filter')),
                                  selected: irTemp,
                                  onSelected: (value) =>
                                      setModalState(() => irTemp = value),
                                  selectedColor: _softBlueColor,
                                  backgroundColor: _softSurfaceColor,
                                  checkmarkColor: _accentColor,
                                  labelStyle: TextStyle(color: _titleTextColor),
                                ),
                                FilterChip(
                                  label: Text(
                                    context.t('agenda.list.showCanceled'),
                                  ),
                                  selected: canceladosTemp,
                                  onSelected: (value) => setModalState(
                                    () => canceladosTemp = value,
                                  ),
                                  selectedColor: _softBlueColor,
                                  backgroundColor: _softSurfaceColor,
                                  checkmarkColor: _accentColor,
                                  labelStyle: TextStyle(color: _titleTextColor),
                                ),
                              ],
                            ),
                            const SizedBox(height: 16),
                            _buildFilterOptions(
                              title: context.t('agenda.mobile.period'),
                              values: _periodos,
                              selected: periodoTemp,
                              onSelected: (String value) {
                                setModalState(() {
                                  periodoTemp = value;
                                  if (periodoTemp ==
                                      _periodoIntervaloPersonalizado) {
                                    if (dataFimTemp.isBefore(dataInicioTemp)) {
                                      dataFimTemp = dataInicioTemp;
                                    }
                                    final DateTime limite =
                                        _limiteFimPeriodoPersonalizado(
                                          dataInicioTemp,
                                        );
                                    if (dataFimTemp.isAfter(limite)) {
                                      dataFimTemp = limite;
                                    }
                                  }
                                });
                              },
                            ),
                            if (periodoTemp ==
                                _periodoIntervaloPersonalizado) ...<Widget>[
                              SizedBox(height: 16),
                              Row(
                                children: <Widget>[
                                  Expanded(
                                    child: _buildDataFiltroMobile(
                                      label: 'Início',
                                      data: dataInicioTemp,
                                      onTap: () async {
                                        final DateTime? selecionada =
                                            await _abrirSeletorDataMobile(
                                              sheetContext,
                                              titulo: 'Data inicial',
                                              dataInicial: dataInicioTemp,
                                              primeiraData: DateTime(2000),
                                              ultimaData: DateTime(
                                                2100,
                                                12,
                                                31,
                                              ),
                                            );
                                        if (selecionada == null ||
                                            !sheetContext.mounted) {
                                          return;
                                        }
                                        setModalState(() {
                                          dataInicioTemp = _normalizarData(
                                            selecionada,
                                          );
                                          if (dataFimTemp.isBefore(
                                            dataInicioTemp,
                                          )) {
                                            dataFimTemp = dataInicioTemp;
                                          }
                                          final DateTime limite =
                                              _limiteFimPeriodoPersonalizado(
                                                dataInicioTemp,
                                              );
                                          if (dataFimTemp.isAfter(limite)) {
                                            dataFimTemp = limite;
                                          }
                                        });
                                      },
                                    ),
                                  ),
                                  SizedBox(width: 10),
                                  Expanded(
                                    child: _buildDataFiltroMobile(
                                      label: 'Fim',
                                      data: dataFimTemp,
                                      onTap: () async {
                                        final DateTime limite =
                                            _limiteFimPeriodoPersonalizado(
                                              dataInicioTemp,
                                            );
                                        final DateTime ultimaData =
                                            limite.isAfter(
                                              DateTime(2100, 12, 31),
                                            )
                                            ? DateTime(2100, 12, 31)
                                            : limite;
                                        final DateTime? selecionada =
                                            await _abrirSeletorDataMobile(
                                              sheetContext,
                                              titulo: 'Data final',
                                              dataInicial: dataFimTemp,
                                              primeiraData: dataInicioTemp,
                                              ultimaData: ultimaData,
                                            );
                                        if (selecionada == null ||
                                            !sheetContext.mounted) {
                                          return;
                                        }
                                        setModalState(
                                          () => dataFimTemp = _normalizarData(
                                            selecionada,
                                          ),
                                        );
                                      },
                                    ),
                                  ),
                                ],
                              ),
                            ],
                            SizedBox(height: 16),
                            if (!_visaoContas)
                              _buildFilterOptions(
                                title: 'Tipo',
                                values: _tipos,
                                selected: tipoTemp,
                                onSelected: (value) =>
                                    setModalState(() => tipoTemp = value),
                              ),
                            SizedBox(height: 16),
                            if (!_visaoContas)
                              _buildFilterOptions(
                                title: 'Status',
                                values: _status,
                                selected: statusTemp,
                                onSelected: (value) =>
                                    setModalState(() => statusTemp = value),
                              ),
                            SizedBox(height: 16),
                            _buildFilterOptions(
                              title: 'Tipo de pagamento',
                              onEdit: !_podeEditarTiposPagamento
                                  ? null
                                  : (value) async {
                                      final atualizado =
                                          await _editarNomeTipoPagamento(value,);
                                      if (!context.mounted ||
                                          atualizado == null)
                                        return;
                                      setModalState(() {
                                        if (formasPagamentoTemp.remove(value))
                                          formasPagamentoTemp.add(atualizado);
                                      });
                                    },
                              values: _formasPagamentoFiltro,
                              selectedValues: formasPagamentoTemp,
                              onSelected: (value) {
                                setModalState(() {
                                  if (value == 'Todos') {
                                    formasPagamentoTemp.clear();
                                    return;
                                  }
                                  if (formasPagamentoTemp.contains(value)) {
                                    formasPagamentoTemp.remove(value);
                                  } else {
                                    formasPagamentoTemp.add(value);
                                  }
                                });
                              },
                            ),
                            if (_centrosCusto.isNotEmpty) ...<Widget>[
                              SizedBox(height: 16),
                              _buildFilterOptions(
                                title: 'Centro de custos',
                                values: <String>[
                                  'Todos',
                                  ..._centrosCusto.map((centro) => centro.nome),
                                ],
                                selectedValues: centrosCustoTemp,
                                onSelected: (value) {
                                  setModalState(() {
                                    if (value == 'Todos') {
                                      centrosCustoTemp.clear();
                                    } else if (!centrosCustoTemp.remove(
                                      value,
                                    )) {
                                      centrosCustoTemp.add(value);
                                    }
                                  });
                                },
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        OutlinedButton(
                          onPressed: () => Navigator.of(context).pop(),
                          style: _outlinedCtaStyle(),
                          child: Text(context.t('common.cancel')),
                        ),
                        const SizedBox(width: 8),
                        Expanded(
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              SizedBox(
                                width: double.infinity,
                                child: FilledButton.icon(
                                  onPressed: () {
                                    if (periodoTemp ==
                                            _periodoIntervaloPersonalizado &&
                                        (dataFimTemp.isBefore(dataInicioTemp) ||
                                            dataFimTemp.isAfter(
                                              _limiteFimPeriodoPersonalizado(
                                                dataInicioTemp,
                                              ),
                                            ))) {
                                      ScaffoldMessenger.of(
                                        context,
                                      ).showSnackBar(
                                        SnackBar(
                                          content: Text(
                                            context.t('interface.oIntervaloDeveSerValidoETerNoMaximo', fallback: 'O intervalo deve ser válido e ter no máximo 1 ano.'),
                                          ),
                                        ),
                                      );
                                      return;
                                    }
                                    Navigator.of(context).pop(
                                      _AgendaMobileFiltro(
                                        somenteImpostoRenda: irTemp,
                                        mostrarCancelados: canceladosTemp,
                                        periodo: periodoTemp,
                                        dataInicio: dataInicioTemp,
                                        dataFim: dataFimTemp,
                                        tipo: tipoTemp,
                                        status: statusTemp,
                                        formasPagamento: formasPagamentoTemp,
                                        centrosCusto: centrosCustoTemp,
                                      ),
                                    );
                                  },
                                  icon: Icon(Icons.check_rounded),
                                  label: Text(
                                    context.t('agenda.mobile.applyFilters'),
                                  ),
                                  style: _filledCtaStyle(),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
    if (result == null || !mounted) return;
    setState(() {
      _somenteImpostoRenda = result.somenteImpostoRenda;
      _mostrarCancelados = result.mostrarCancelados;
      _periodoSelecionado = result.periodo;
      _dataInicioPersonalizada = result.dataInicio;
      _dataFimPersonalizada = result.dataFim;
      _tipoSelecionado = result.tipo;
      _statusSelecionado = result.status;
      _formasPagamentoSelecionadas
        ..clear()
        ..addAll(result.formasPagamento);
      _centrosCustoSelecionados
        ..clear()
        ..addAll(result.centrosCusto);
      if (_usaPeriodoPersonalizado) _ajustarPeriodoPersonalizadoSeguro();
    });
    _salvarPreferenciasAgendaFinanceiraMobile();
    await _consultar(mostrarFeedback: true);
  }

  Future<DateTime?> _abrirSeletorDataMobile(
    BuildContext context, {
    required String titulo,
    required DateTime dataInicial,
    required DateTime primeiraData,
    required DateTime ultimaData,
  }) {
    return showModalBottomSheet<DateTime>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (BuildContext context) => DateSelectorMobileBottomSheet(
        title: titulo,
        initialDate: dataInicial,
        firstDate: primeiraData,
        lastDate: ultimaData,
      ),
    );
  }

  Widget _buildDataFiltroMobile({
    required String label,
    required DateTime data,
    required VoidCallback onTap,
  }) {
    return Material(
      color: _softSurfaceColor,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: EdgeInsets.symmetric(horizontal: 12, vertical: 10),
          decoration: BoxDecoration(
            border: Border.all(color: _borderColor),
            borderRadius: BorderRadius.circular(16),
          ),
          child: Row(
            children: <Widget>[
              Icon(Icons.event_outlined, size: 18, color: _accentColor),
              SizedBox(width: 8),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      label,
                      style: TextStyle(
                        color: _mutedTextColor,
                        fontSize: 11,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    Text(
                      _formatarDataCurta(data),
                      style: TextStyle(
                        color: _titleTextColor,
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildFilterOptions({
    required String title,
    required List<String> values,
    String? selected,
    Set<String>? selectedValues,
    required ValueChanged<String> onSelected,
    Future<void> Function(String)? onEdit,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text(
          title,
          style: TextStyle(
            color: _mutedTextColor,
            fontSize: 12,
            fontWeight: FontWeight.w800,
          ),
        ),
        SizedBox(height: 8),
        Wrap(
          spacing: 8,
          runSpacing: 8,
          children: values.map((value) {
            final bool isMultiSelection = selectedValues != null;
            final isSelected = isMultiSelection
                ? (value == 'Todos'
                      ? selectedValues.isEmpty
                      : selectedValues.contains(value))
                : value == selected;
            final chip = ChoiceChip(
              selected: isSelected,
              label: Text(
                _periodos.contains(value) ? _periodoExibicao(value) : value,
              ),
              onSelected: (_) => onSelected(value),
              selectedColor: _primaryColor,
              backgroundColor: _softSurfaceColor,
              side: BorderSide(
                color: isSelected ? _primaryColor : _borderColor,
              ),
              showCheckmark: false,
              labelStyle: TextStyle(
                color: isSelected ? _colors.onPrimary : _titleTextColor,
                fontWeight: FontWeight.w700,
              ),
            );
            if (onEdit == null || value == 'Todos') return chip;
            return Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Flexible(child: chip),
                IconButton.filledTonal(
                  tooltip: context.t('paymentSettings.edit'),
                  style: IconButton.styleFrom(
                    backgroundColor: _colors.softAccentSurface,
                    foregroundColor: _colors.accent,
                  ),
                  onPressed: () => onEdit(value),
                  icon: const Icon(Icons.edit_outlined, size: 18),
                ),
              ],
            );
          }).toList(),
        ),
      ],
    );
  }

  Future<void> _mostrarComposicaoConfirmada(String tipo) async {
    final itens = _itensConfirmadosFiltrados.where((i) => i['tipo'] == tipo).toList();
    await showModalBottomSheet<void>(
      context: context, isScrollControlled: true, useSafeArea: true,
      backgroundColor: _surfaceColor,
      builder: (sheetContext) => SizedBox(
        height: MediaQuery.sizeOf(sheetContext).height * .75,
        child: Padding(padding: const EdgeInsets.all(20), child: Column(children: [
          Row(children: [
            Expanded(child: Text(context.t(tipo == 'receber'
              ? 'agenda.mobile.summary.received' : 'agenda.mobile.summary.paid',),
              style: TextStyle(color: _titleTextColor, fontSize: 20, fontWeight: FontWeight.w700,),),),
            IconButton(tooltip: context.t('common.close'),
              onPressed: () => Navigator.pop(sheetContext), icon: const Icon(Icons.close),),
          ],),
          Text(context.t('agenda.summary.actualDates'),
            style: TextStyle(color: _mutedTextColor),),
          const SizedBox(height: 12),
          Text(_formatarMoeda(tipo == 'receber' ? _totalRecebidoConfirmado : _totalPagoConfirmado,),
            style: TextStyle(color: _titleTextColor, fontSize: 24, fontWeight: FontWeight.w800,),),
          const SizedBox(height: 12),
          Expanded(child: itens.isEmpty
            ? Center(child: Text(context.t('agenda.summary.noEntries'),),)
            : ListView(children: itens.map((item) => ListTile(
                contentPadding: EdgeInsets.zero,
                title: Text(item['descricao']?.toString() ?? '',),
                subtitle: Text(
                  '${item['data'] ?? ''}\n'
                  '${_formatarMoeda(_toDouble(item['valorConfirmado']))}',
                ),
                isThreeLine: true, trailing: const Icon(Icons.chevron_right,),
                onTap: () {
                  Navigator.pop(sheetContext);
                  _abrirAcoesLancamento(item);
                },
              ),).toList(),),),
        ],),),
      ),
    );
  }

  Widget _buildResumo() {
    final actual = _resumoGrupo == 1;
    final forecast = _resumoGrupo == 2;
    final total = forecast ? _saldoPrevisto : actual ? _saldoConfirmado : _saldoARealizar;
    final totalKey = forecast ? 'forecast' : actual ? 'actualResult' : 'remaining';
    final duration = MediaQuery.disableAnimationsOf(context) ||
        MediaQuery.accessibleNavigationOf(context)
        ? Duration.zero : const Duration(milliseconds: 220);
    return Column(
      key: const ValueKey('agenda-mobile-summary'),
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(children: [
          Expanded(child: Text(context.t('agenda.periodSummary.title'),
            style: TextStyle(color: _titleTextColor, fontSize: 20, fontWeight: FontWeight.w800))),
          IconButton(
            key: const ValueKey('agenda-mobile-summary-toggle'),
            tooltip: context.t(_resumoExpandido ? 'agenda.mobile.summary.hide' : 'agenda.mobile.summary.show'),
            onPressed: () => setState(() => _resumoExpandido = !_resumoExpandido),
            icon: Icon(_resumoExpandido ? Icons.expand_less_rounded : Icons.expand_more_rounded,
              color: _accentColor)),
        ]),
        _animarResumo(duration: duration,
          child: !_resumoExpandido
            ? _resumoTotal(totalKey, total)
            : Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Row(children: [
                  for (var i = 0; i < 3; i++)
                    Expanded(child: Padding(
                      padding: EdgeInsets.only(right: i == 2 ? 0 : 4),
                      child: Semantics(selected: _resumoGrupo == i, child: Material(
                        color: _resumoGrupo == i ? _colors.softAccentSurface : _surfaceColor,
                        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12),
                          side: BorderSide(color: _resumoGrupo == i ? _accentColor : _borderColor)),
                        child: InkWell(
                          key: ValueKey('agenda-mobile-summary-group-$i'),
                          borderRadius: BorderRadius.circular(12),
                          onTap: () => setState(() => _resumoGrupo = i),
                          child: ConstrainedBox(constraints: const BoxConstraints(minHeight: 48),
                            child: Padding(padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 12),
                              child: Text(context.t([
                                'agenda.periodSummary.open', 'agenda.mobile.summary.actualTab',
                                'agenda.mobile.summary.forecastTab'][i]),
                                textAlign: TextAlign.center,
                                style: TextStyle(color: _resumoGrupo == i ? _accentColor : _titleTextColor,
                                  fontWeight: _resumoGrupo == i ? FontWeight.w700 : FontWeight.w500)))),
                        ),
                      )),
                    )),
                ]),
                const SizedBox(height: 12),
                Text(context.t('agenda.periodSummary.${forecast ? 'forecastHint' : actual ? 'actualDates' : 'plannedDates'}'),
                  style: TextStyle(color: _mutedTextColor, fontSize: 12)),
                const SizedBox(height: 12),
                AnimatedSwitcher(duration: duration, child: Column(
                  key: ValueKey(_resumoGrupo), crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    if (!forecast) ...[
                      _resumoLinha(actual ? 'received' : 'receivable',
                        actual ? _totalRecebidoConfirmado : _totalReceberPrevisto,
                        Icons.south_west_rounded,
                        AgendaFinanceiraLancamentoCardMobile.corNatureza(context, true),
                        onTap: actual ? () => _mostrarComposicaoConfirmada('receber') : null),
                      const SizedBox(height: 8),
                      _resumoLinha(actual ? 'paid' : 'payable',
                        actual ? _totalPagoConfirmado : _totalPagarPrevisto,
                        Icons.north_east_rounded, _colors.error,
                        onTap: actual ? () => _mostrarComposicaoConfirmada('pagar') : null),
                      const SizedBox(height: 12),
                    ],
                    _resumoTotal(totalKey, total),
                    if (forecast) ...[
                      Text(context.t('agenda.periodSummary.estimate'),
                        style: TextStyle(color: _mutedTextColor, fontSize: 12)),
                      const SizedBox(height: 8),
                      OutlinedButton.icon(
                        style: _outlinedCtaStyle(),
                        onPressed: _mostrarCalculoResumo,
                        icon: const Icon(Icons.info_outline_rounded, size: 18),
                        label: Text(context.t('agenda.mobile.summary.calculation'))),
                    ],
                  ],
                )),
              ])),
      ],
    );
  }

  Widget _animarResumo({required Duration duration, required Widget child}) =>
      duration == Duration.zero ? child : AnimatedSize(
        duration: duration, alignment: Alignment.topCenter, child: child);

  Widget _resumoValor(String id, double value, {double fontSize = 18}) =>
    TweenAnimationBuilder<double>(
      key: ValueKey('summary-$id-$value'),
      tween: Tween(begin: 0, end: value),
      duration: MediaQuery.disableAnimationsOf(context) || MediaQuery.accessibleNavigationOf(context)
        ? Duration.zero : const Duration(milliseconds: 450),
      curve: Curves.easeOutCubic,
      builder: (context, animated, child) => FittedBox(
        fit: BoxFit.scaleDown, alignment: Alignment.centerRight,
        child: Text(_formatarMoeda(animated), maxLines: 1,
          style: TextStyle(color: value < 0 ? _colors.error : _titleTextColor,
            fontSize: fontSize, fontWeight: FontWeight.w800))),
    );

  Widget _resumoLinha(String label, double value, IconData icon, Color color,
      {VoidCallback? onTap}) => Material(
    color: _surfaceColor,
    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14),
      side: BorderSide(color: _borderColor)),
    child: InkWell(
      key: ValueKey('agenda-mobile-summary-$label'),
      borderRadius: BorderRadius.circular(14),
      onTap: _executandoAcao ? null : onTap,
      child: Padding(padding: const EdgeInsets.all(14), child: LayoutBuilder(
        builder: (context, constraints) {
          final labelWidget = Row(children: [
            Icon(icon, color: color, size: 20), const SizedBox(width: 10),
            Expanded(child: Text(context.t('agenda.periodSummary.$label'),
              style: TextStyle(color: _titleTextColor, fontWeight: FontWeight.w600))),
          ]);
          final valueWidget = Row(children: [
            Expanded(child: _resumoValor(label, value)),
            if (onTap != null) ...[const SizedBox(width: 6),
              Icon(Icons.chevron_right_rounded, color: _mutedTextColor, size: 20)],
          ]);
          if (constraints.maxWidth < 310 || MediaQuery.textScalerOf(context).scale(14) > 18) {
            return Column(crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [labelWidget, const SizedBox(height: 8), valueWidget]);
          }
          return Row(children: [Expanded(child: labelWidget), const SizedBox(width: 8),
            Expanded(child: valueWidget)]);
        },
      )),
    ),
  );

  Widget _resumoTotal(String label, double value) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 8),
    child: LayoutBuilder(builder: (context, constraints) {
      final title = Row(children: [
        Expanded(child: Text(context.t('agenda.periodSummary.$label'),
          style: TextStyle(color: _titleTextColor, fontWeight: FontWeight.w700))),
        if (label != 'forecast') Tooltip(
          message: context.t('agenda.periodSummary.${label == 'remaining' ? 'remainingHint' : 'actualHint'}'),
          triggerMode: TooltipTriggerMode.tap,
          child: Padding(padding: const EdgeInsets.all(12),
            child: Icon(Icons.info_outline_rounded, color: _mutedTextColor, size: 20))),
      ]);
      if (label == 'forecast' || constraints.maxWidth < 340 ||
          MediaQuery.textScalerOf(context).scale(14) > 18) {
        return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          title, const SizedBox(height: 8), _resumoValor(label, value, fontSize: 24)]);
      }
      return Row(children: [Expanded(child: title), const SizedBox(width: 8),
        Expanded(child: _resumoValor(label, value, fontSize: 20))]);
    }),
  );

  Future<void> _mostrarCalculoResumo() => showModalBottomSheet<void>(
    context: context, isScrollControlled: true, useSafeArea: true,
    backgroundColor: Colors.transparent,
    builder: (sheetContext) => SafeArea(top: false,
      child: Padding(padding: const EdgeInsets.fromLTRB(10, 0, 10, 10),
        child: Material(color: _surfaceColor, borderRadius: BorderRadius.circular(28),
          clipBehavior: Clip.antiAlias,
          child: SingleChildScrollView(padding: const EdgeInsets.all(20),
            child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Center(child: Container(width: 42, height: 4,
                  decoration: BoxDecoration(color: _borderColor, borderRadius: BorderRadius.circular(99)))),
                Row(children: [
                  Expanded(child: Text(context.t('agenda.mobile.summary.calculation'),
                    style: TextStyle(color: _titleTextColor, fontSize: 20, fontWeight: FontWeight.w700))),
                  IconButton(tooltip: context.t('common.close'),
                    onPressed: () => Navigator.pop(sheetContext), icon: const Icon(Icons.close_rounded)),
                ]),
                Text(context.t('agenda.periodSummary.forecastHint'),
                  style: TextStyle(color: _mutedTextColor)),
                _resumoTotal('actualResult', _saldoConfirmado),
                Center(child: Icon(Icons.add, color: _mutedTextColor)),
                _resumoTotal('remaining', _saldoARealizar),
                Divider(color: _borderColor),
                _resumoTotal('forecast', _saldoPrevisto),
                Text(context.t('agenda.periodSummary.estimate'), style: TextStyle(color: _mutedTextColor)),
                const SizedBox(height: 8),
                Text(context.t('agenda.periodSummary.scopeHint'), style: TextStyle(color: _mutedTextColor, fontSize: 12)),
              ]),
          ),
        ),
      ),
    ),
  );

  Widget _buildTabs() {
    return SizedBox(
      height: 42,
      child: ListView.separated(
        scrollDirection: Axis.horizontal,
        physics: BouncingScrollPhysics(),
        itemBuilder: (context, index) {
          final aba = _abas[index];
          final selected = index == _abaSelecionada;
          return ChoiceChip(
            selected: selected,
            label: Text(aba),
            onSelected: (_) {
              if (index == 3) widget.today?.remove();
              setState(() => _abaSelecionada = index);
              _salvarPreferenciasAgendaFinanceiraMobile();
            },
            selectedColor: _primaryColor,
            backgroundColor: _softSurfaceColor,
            side: BorderSide(color: selected ? _primaryColor : _borderColor),
            showCheckmark: false,
            labelStyle: TextStyle(
              color: selected ? _colors.onPrimary : _titleTextColor,
              fontWeight: FontWeight.w800,
            ),
          );
        },
        separatorBuilder: (_, __) => SizedBox(width: 8),
        itemCount: _abas.length,
      ),
    );
  }

  Widget _buildConteudoAba() {
    if (_erroConsulta != null &&
        _itensAgenda.isEmpty &&
        _itensConfirmadosFiltrados.isEmpty) {
      return _buildErrorState(_erroConsulta!);
    }

    switch (_abaSelecionada) {
      case 1:
        return Column(
          children: [
            Align(
              alignment: Alignment.centerRight,
              child: OutlinedButton.icon(
                onPressed: () {
                  setState(
                    () => _calendarioDataDecrescente =
                        !_calendarioDataDecrescente,
                  );
                  _salvarPreferenciasAgendaFinanceiraMobile();
                },
                icon: Icon(
                  _calendarioDataDecrescente ? Icons.south : Icons.north,
                ),
                label: Text(context.t('agenda.settlementEdit.due')),
              ),
            ),
            _buildCalendario(),
          ],
        );
      case 2:
        return _buildFluxo();
      case 3:
        return _buildValoresConfirmados();
      default:
        return _buildAgenda();
    }
  }

  Widget _buildAgenda() {
    if (_itensAgenda.isEmpty) {
      return _buildEmptyState(
        icon: Icons.event_busy_outlined,
        title: 'Nenhum lançamento encontrado',
        subtitle:
            'Ajuste os filtros ou cadastre um novo lançamento financeiro.',
      );
    }
    if (widget.today != null) {
      return TodayPageItems(items: _itensAgenda, builder: _buildLancamentoCard);
    }
    return Column(children: _itensAgenda.map(_buildLancamentoCard).toList());
  }

  Widget _buildLancamentoCard(
    Map<String, dynamic> item, {
    bool calendario = false,
  }) {
    return AgendaFinanceiraLancamentoCardMobile(
      item: item,
      formatarMoeda: _formatarMoeda,
      rotuloRecorrente: recorrenciaLabel(context, 'badge'),
      mostrarVencimento: !calendario,
      mostrarRotuloValor: calendario,
      onTap: _executandoAcao ? null : () => _abrirAcoesLancamento(item),
    );
  }

  Future<void> _abrirFaturaMobile(String id) async {
    await Navigator.of(context).push(MaterialPageRoute<void>(builder: (_) => FaturasCartaoMobileScreen(espaco: _service.espacoFinanceiro, faturaId: id,),),);
    if (mounted) await _consultar(mostrarFeedback: true);
  }

  Future<void> _abrirAcoesLancamento(Map<String, dynamic> item) {
    final faturaId = item['faturaCartaoId']?.toString();
    if (faturaId != null && faturaId.isNotEmpty) return _abrirFaturaMobile(faturaId);
    final Set<String> acoesInformadas = item['acoes'] is List
        ? (item['acoes'] as List).map((dynamic acao) => acao.toString()).toSet()
        : <String>{};
    if ((item['serieRecorrenciaId']?.toString() ?? '').isEmpty &&
        item['recorrente'] != true &&
        [
          'DESPESA_MANUAL',
          'RECEITA_MANUAL',
        ].contains(item['origem']?.toString().toUpperCase()) &&
        !['Pago', 'Recebido', 'Parcial'].contains(item['status']) &&
        _toDouble(item['valorConfirmado']) == 0)
      acoesInformadas.add('Excluir');
    acoesInformadas.add('Detalhes');
    if (AgendaFinanceiraOrigem.permiteDuplicar(item)) {
      acoesInformadas.add('Duplicar');
    } else {
      acoesInformadas.remove('Duplicar');
    }
    if (AgendaItensVendaResumo.ehVenda(item) &&
        (item['codigoOperacao']?.toString().trim() ?? '').isNotEmpty &&
        context.read<ColaboradorAutorizacoesProvider?>()?.podeConsultarVendas == true) {
      acoesInformadas.add('Ver venda');
    }
    const List<String> ordemAcoes = <String>[
      'Ver venda',
      'Editar',
      'Duplicar',
      'Liquidar',
      'Registrar parcial',
      'Cancelar',
      'Detalhes',
      'Excluir',
    ];
    final List<String> acoes = ordemAcoes
        .where((String acao) => acoesInformadas.contains(acao))
        .toList(growable: false);
    final bool tipoEntrada = item['tipo'] == 'receber';
    final double valorAberto = _toDouble(
      item['valorRestante'] ?? item['valor'],
    );
    final double valorConfirmado = _toDouble(item['valorConfirmado']);
    final String? contato = AgendaFinanceiraResumoVisual.contatoInformado(
      item['contato'],
    );
    final String? formaRealizada = AgendaFinanceiraResumoVisual.formaRealizada(
      item,
    );

    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      builder: (BuildContext sheetContext) {
        return Container(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(sheetContext).height * 0.88,
          ),
          decoration: BoxDecoration(
            color: _surfaceColor,
            borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
            border: Border(top: BorderSide(color: _strongBorderColor)),
          ),
          child: SafeArea(
            top: false,
            child: SingleChildScrollView(
              padding: EdgeInsets.fromLTRB(16, 10, 16, 18),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Center(
                    child: Container(
                      width: 42,
                      height: 4,
                      decoration: BoxDecoration(
                        color: _strongBorderColor,
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                  ),
                  SizedBox(height: 12),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Container(
                        width: 44,
                        height: 44,
                        decoration: BoxDecoration(
                          color: _corNaturezaFinanceira(
                            tipoEntrada,
                          ).withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(15),
                        ),
                        child: Icon(
                          tipoEntrada
                              ? Icons.south_west_rounded
                              : Icons.north_east_rounded,
                          color: _corNaturezaFinanceira(tipoEntrada),
                        ),
                      ),
                      SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: <Widget>[
                            Text(
                              descricaoSemHashAssistencia(item['descricao']?.toString() ?? 'Sem descrição', item['numeroCurto']),
                              style: TextStyle(
                                color: _titleTextColor,
                                fontSize: 18,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                            if (contato != null) ...[
                              SizedBox(height: 3),
                              Text(
                                contato,
                                style: TextStyle(
                                  color: _mutedTextColor,
                                  fontSize: 13,
                                ),
                              ),
                            ],
                          ],
                        ),
                      ),
                      IconButton(
                        tooltip: context.t('interface.fechar', fallback: 'Fechar'),
                        onPressed: () => Navigator.of(sheetContext).pop(),
                        icon: Icon(Icons.close_rounded),
                        color: _titleTextColor,
                      ),
                    ],
                  ),
                  SizedBox(height: 14),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: <Widget>[
                      _pill(
                        tipoEntrada ? 'Receber' : 'Pagar',
                        tipoEntrada
                            ? Icons.south_west_rounded
                            : Icons.north_east_rounded,
                        cor: _corNaturezaFinanceira(tipoEntrada),
                      ),
                      _pill(
                        item['status']?.toString() ?? '-',
                        Icons.flag_outlined,
                        cor: _corStatusFinanceiro(
                          item['status']?.toString() ?? '',
                        ),
                      ),
                      if (item['ocorrenciaAjustada'] == true)
                        _pill('Ajustado', Icons.tune_outlined),
                      if (valorConfirmado > 0)
                        _pill(
                          'Confirmado: ${_formatarMoeda(valorConfirmado)}',
                          Icons.verified_outlined,
                          cor: _corNaturezaFinanceira(true),
                        ),
                      if (valorAberto > 0)
                        _pill(
                          'Aberto: ${_formatarMoeda(valorAberto)}',
                          Icons.pending_actions_outlined,
                          cor:
                              item['status']?.toString().toLowerCase() ==
                                  'vencido'
                              ? _colors.error
                              : _mutedTextColor,
                        ),
                    ],
                  ),
                  SizedBox(height: 16),
                  Container(
                    width: double.infinity,
                    padding: EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: _softSurfaceColor,
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(color: _borderColor),
                    ),
                    child: Column(
                      children: <Widget>[
                        if ((item['codigoOperacao']?.toString().trim() ?? '')
                            .isNotEmpty)
                          _detalheLinha(
                            'Código da operação',
                            item['codigoOperacao'].toString(),
                          ),
                        _detalheLinha(
                          'Vencimento',
                          item['vencimento']?.toString() ?? '-',
                        ),
                        if (formaRealizada != null)
                          _detalheLinha('Forma realizada', formaRealizada),
                        _detalheLinha(
                          'Valor original',
                          _formatarMoeda(_toDouble(item['valorOriginal'])),
                        ),
                        if ((item['categoria']?.toString() ?? '').isNotEmpty)
                          _detalheLinha(
                            'Categoria',
                            item['categoria'].toString(),
                          ),
                        if ((item['centroDeCusto']?.toString() ?? '')
                            .isNotEmpty)
                          _detalheLinha(
                            'Centro de custos',
                            item['centroDeCusto'].toString(),
                          ),
                      ],
                    ),
                  ),
                  SizedBox(height: 16),
                  Text(
                    context.t('interface.acoes', fallback: 'Ações'),
                    style: TextStyle(
                      color: _titleTextColor,
                      fontSize: 14,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  SizedBox(height: 10),
                  for (final acao in acoes)
                    ListTile(
                      enabled: !_executandoAcao,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                      leading: Icon(_iconeAcaoAgenda(acao)),
                      title: Text(switch (acao) {
                        'Ver venda' => context.t('cashDesk.movement.openSale'),
                        'Detalhes' => context.t('agenda.journey.details'),
                        'Duplicar' => context.t('agenda.duplicate.action'),
                        'Registrar parcial' => context.t('agenda.menu.partial'),
                        'Editar' => context.t('common.edit'),
                        'Cancelar' => context.t('agenda.list.cancelOccurrence'),
                        'Excluir' => context.t('agenda.list.deleteLaunch'),
                        _ => acao,
                      }),
                      onTap: () => _executarAcaoDoBottomSheet(sheetContext, acao, item),
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  void _executarAcaoDoBottomSheet(
    BuildContext sheetContext,
    String acao,
    Map<String, dynamic> item,
  ) {
    Navigator.of(sheetContext).pop();
    Future<void>.delayed(Duration(milliseconds: 120), () async {
      if (!mounted) return;
      await _executarAcao(acao, item);
    });
  }

  IconData _iconeAcaoAgenda(String acao) {
    switch (acao) {
      case 'Ver venda':
        return Icons.receipt_long_outlined;
      case 'Duplicar':
        return Icons.copy_outlined;
      case 'Editar':
        return Icons.edit_outlined;
      case 'Liquidar':
        return Icons.check_circle_outline_rounded;
      case 'Registrar parcial':
        return Icons.pie_chart_outline_rounded;
      case 'Excluir':
        return Icons.delete_outline;
      case 'Cancelar':
        return Icons.event_busy_outlined;
      default:
        return Icons.info_outline_rounded;
    }
  }

  void _alternarDiaCalendario(String data) {
    setState(() {
      if (!_diasCalendarioExpandidos.add(data)) {
        _diasCalendarioExpandidos.remove(data);
      }
    });
  }

  Widget _buildCalendario() {
    // Mesmos filtros e lançamentos da Agenda, agrupados pela data do evento.
    final itens = List<Map<String, dynamic>>.from(_itensSomaveis);
    itens.sort((a, b) {
      final dataA = _parseDataBr((a['dataAgendaFormatada'] ?? a['vencimento'])?.toString()) ?? DateTime(9999);
      final dataB = _parseDataBr((b['dataAgendaFormatada'] ?? b['vencimento'])?.toString()) ?? DateTime(9999);
      return _calendarioDataDecrescente
          ? dataB.compareTo(dataA)
          : dataA.compareTo(dataB);
    });
    if (itens.isEmpty) {
      return _buildEmptyState(
        icon: Icons.calendar_month_outlined,
        title: 'Calendário sem lançamentos',
        subtitle: 'Nenhuma previsão encontrada para o período selecionado.',
      );
    }
    final itensPorData = <String, List<Map<String, dynamic>>>{};
    for (final item in itens) {
      final data = (item['dataAgendaFormatada'] ?? item['vencimento'])?.toString() ?? '-';
      itensPorData.putIfAbsent(data, () => <Map<String, dynamic>>[]).add(item);
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: itensPorData.entries.map((entry) {
        final data = _parseDataBr(entry.key);
        final titulo = data == null
            ? entry.key
            : MaterialLocalizations.of(context).formatMediumDate(data);
        final resumo = AgendaFinanceiraCalendarioResumo.calcular(entry.value,);
        final verde = _corNaturezaFinanceira(true);
        final vermelho = _corNaturezaFinanceira(false);
        final expandido = _diasCalendarioExpandidos.contains(entry.key);
        final acao = expandido
            ? context.t('agenda.calendar.collapse')
            : context.t('agenda.calendar.expand');

        return Padding(
          padding: const EdgeInsets.only(bottom: 9),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Material(
                color: _softSurfaceColor,
                borderRadius: BorderRadius.circular(15),
                child: InkWell(
                  borderRadius: BorderRadius.circular(15),
                  onTap: () => _alternarDiaCalendario(entry.key),
                  child: Container(
                    padding: const EdgeInsets.fromLTRB(12, 8, 6, 8),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(15),
                      border: Border.all(color: _borderColor),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Row(
                          children: [
                            Icon(
                              Icons.calendar_month_outlined,
                              color: _accentColor,
                              size: 17,
                            ),
                            const SizedBox(width: 7),
                            Expanded(
                              child: Text(
                                titulo,
                                key: Key('agenda-calendario-dia-${entry.key}',),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: TextStyle(
                                  color: _titleTextColor,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w800,
                                ),
                              ),
                            ),
                            Text(
                              '${entry.value.length} ${context.t(entry.value.length == 1 ? 'agenda.calendar.launchSingular' : 'agenda.calendar.launchPlural')}',
                              style: TextStyle(
                                color: _mutedTextColor,
                                fontSize: 10,
                              ),
                            ),
                            IconButton(
                              key: Key('agenda-calendario-toggle-${entry.key}',),
                              tooltip: acao,
                              onPressed: () =>
                                  _alternarDiaCalendario(entry.key),
                              visualDensity: VisualDensity.compact,
                              constraints: const BoxConstraints(
                                minWidth: 40,
                                minHeight: 40,
                              ),
                              icon: Icon(
                                expandido
                                    ? Icons.keyboard_arrow_up_rounded
                                    : Icons.keyboard_arrow_down_rounded,
                                color: _titleTextColor,
                                size: 22,
                              ),
                            ),
                          ],
                        ),
                        if (resumo.recebido > 0 ||
                            resumo.pago > 0 ||
                            resumo.aReceber > 0 ||
                            resumo.aPagar > 0)
                          Padding(
                            padding: const EdgeInsets.only(top: 1, bottom: 2,),
                            child: Wrap(
                              spacing: 13,
                              runSpacing: 5,
                              children: [
                                if (resumo.recebido > 0)
                                  _resumoCalendarioDia(
                                    context.t('agenda.calendar.received'),
                                    resumo.recebido,
                                    verde,
                                  ),
                                if (resumo.pago > 0)
                                  _resumoCalendarioDia(
                                    context.t('agenda.calendar.paid'),
                                    resumo.pago,
                                    vermelho,
                                  ),
                                if (resumo.aReceber > 0)
                                  _resumoCalendarioDia(
                                    context.t('agenda.calendar.toReceive'),
                                    resumo.aReceber,
                                    verde,
                                  ),
                                if (resumo.aPagar > 0)
                                  _resumoCalendarioDia(
                                    context.t('agenda.calendar.toPay'),
                                    resumo.aPagar,
                                    vermelho,
                                  ),
                              ],
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
              AnimatedSize(
                duration: const Duration(milliseconds: 180),
                curve: Curves.easeInOut,
                alignment: Alignment.topCenter,
                child: expandido
                    ? Padding(
                        padding: const EdgeInsets.only(top: 8),
                        child: Column(
                          children: [
                            ...entry.value.map(
                              (item) =>
                                  _buildLancamentoCard(item, calendario: true,),
                            ),
                          ],
                        ),
                      )
                    : const SizedBox(width: double.infinity, height: 0),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }

  Widget _resumoCalendarioDia(String titulo, double valor, Color cor) {
    // Um resumo linear ocupa menos espaço que os cartões individuais.
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 6,
          height: 6,
          decoration: BoxDecoration(color: cor, shape: BoxShape.circle),
        ),
        const SizedBox(width: 5),
        Text(
          '$titulo ',
          style: TextStyle(color: _mutedTextColor, fontSize: 11),
        ),
        Text(
          _formatarMoeda(valor),
          style: TextStyle(
            color: cor,
            fontSize: 11,
            fontWeight: FontWeight.w800,
          ),
        ),
      ],
    );
  }

  Widget _buildFluxo() {
    final fluxoPorMes = <String, Map<String, double>>{};
    for (final item in _itensSomaveis) {
      final data = _parseDataBr((item['dataAgendaFormatada'] ?? item['vencimento'])?.toString());
      final mes = data == null
          ? 'Sem competência'
          : '${data.year}-${data.month.toString().padLeft(2, '0')}';
      final valor = _toDouble(item['valorRestante'] ?? item['valor']);
      final registro = fluxoPorMes.putIfAbsent(
        mes,
        () => <String, double>{'entradas': 0, 'saidas': 0},
      );
      if (item['tipo'] == 'receber') {
        registro['entradas'] = (registro['entradas'] ?? 0) + valor;
      } else {
        registro['saidas'] = (registro['saidas'] ?? 0) + valor;
      }
    }
    if (fluxoPorMes.isEmpty) {
      return _buildEmptyState(
        icon: Icons.query_stats_outlined,
        title: 'Fluxo previsto vazio',
        subtitle: 'Nenhuma entrada ou saída prevista para o período.',
      );
    }
    final mesesOrdenados = fluxoPorMes.keys.toList()..sort();
    return Column(
      children: mesesOrdenados.map((mes) {
        final entrada = fluxoPorMes[mes]?['entradas'] ?? 0;
        final saida = fluxoPorMes[mes]?['saidas'] ?? 0;
        final saldo = entrada - saida;
        return Container(
          margin: EdgeInsets.only(bottom: 12),
          padding: EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: _surfaceColor,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: _borderColor),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: <Widget>[
                  Text(
                    mes,
                    style: TextStyle(
                      color: _titleTextColor,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  Text(
                    'Saldo: ${_formatarMoeda(saldo)}',
                    style: TextStyle(
                      color: _titleTextColor,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ],
              ),
              SizedBox(height: 14),
              _buildFluxoBarra(entrada: entrada, saida: saida),
              SizedBox(height: 12),
              Row(
                children: <Widget>[
                  Expanded(
                    child: _fluxoValor(
                      'Entradas',
                      entrada,
                      Icons.south_west_rounded,
                    ),
                  ),
                  SizedBox(width: 10),
                  Expanded(
                    child: _fluxoValor(
                      'Saídas',
                      saida,
                      Icons.north_east_rounded,
                    ),
                  ),
                ],
              ),
            ],
          ),
        );
      }).toList(),
    );
  }

  Widget _buildFluxoBarra({required double entrada, required double saida}) {
    final total = entrada + saida;
    final percentualEntrada = total <= 0 ? 0.0 : entrada / total;
    final percentualSaida = total <= 0 ? 0.0 : saida / total;
    return LayoutBuilder(
      builder: (context, constraints) {
        return Container(
          height: 30,
          width: double.infinity,
          decoration: BoxDecoration(
            color: _borderColor,
            borderRadius: BorderRadius.circular(999),
          ),
          clipBehavior: Clip.antiAlias,
          child: TweenAnimationBuilder<double>(
            tween: Tween<double>(begin: 0, end: 1),
            duration: MediaQuery.disableAnimationsOf(context)
                ? Duration.zero
                : const Duration(milliseconds: 650),
            curve: Curves.easeOutCubic,
            builder: (context, value, child) {
              return Row(
                children: <Widget>[
                  AnimatedContainer(
                    duration: MediaQuery.disableAnimationsOf(context)
                        ? Duration.zero
                        : const Duration(milliseconds: 650),
                    width: constraints.maxWidth * percentualEntrada * value,
                    height: 30,
                    color: _accentColor,
                  ),
                  AnimatedContainer(
                    duration: MediaQuery.disableAnimationsOf(context)
                        ? Duration.zero
                        : const Duration(milliseconds: 650),
                    width: constraints.maxWidth * percentualSaida * value,
                    height: 30,
                    color: Color(0xFFE11D48),
                  ),
                ],
              );
            },
          ),
        );
      },
    );
  }

  Widget _fluxoValor(String label, double value, IconData icon) {
    return Container(
      padding: EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: _softBlueColor,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Icon(icon, color: _accentColor, size: 18),
          SizedBox(height: 8),
          Text(
            label,
            style: TextStyle(
              color: _mutedTextColor,
              fontSize: 12,
              fontWeight: FontWeight.w800,
            ),
          ),
          SizedBox(height: 4),
          Text(
            _formatarMoeda(value),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: _titleTextColor,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildValoresConfirmados() {
    if (_itensConfirmados.isEmpty) {
      return _buildEmptyState(
        icon: Icons.verified_outlined,
        title: 'Nenhum valor confirmado',
        subtitle: 'As liquidações confirmadas aparecerão aqui.',
      );
    }
    return Column(
      children: _itensConfirmados.map((item) {
        final tipoEntrada = item['tipo'] == 'receber';
        final corNatureza = _corNaturezaFinanceira(tipoEntrada);
        final contato = AgendaFinanceiraResumoVisual.contatoInformado(
          item['contato'],
        );
        final formaRealizada = AgendaFinanceiraResumoVisual.formaRealizada(
          item,
        );
        final data = item['data']?.toString() ?? '';
        final metadados = <String>[
          if (contato != null) contato,
          if (data.isNotEmpty && data != '-') data,
          if (formaRealizada != null) formaRealizada,
        ];
        return Container(
          margin: EdgeInsets.only(bottom: 12),
          padding: EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: _surfaceColor,
            borderRadius: BorderRadius.circular(22),
            border: Border.all(color: _borderColor),
          ),
          child: Row(
            children: <Widget>[
              Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: corNatureza.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(
                  tipoEntrada
                      ? Icons.south_west_rounded
                      : Icons.north_east_rounded,
                  color: corNatureza,
                  size: 20,
                ),
              ),
              SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      item['descricao']?.toString() ?? '-',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: _titleTextColor,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    if (metadados.isNotEmpty) ...[
                      SizedBox(height: 4),
                      Text(
                        metadados.join(' • '),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(color: _mutedTextColor, fontSize: 12,),
                      ),
                    ],
                  ],
                ),
              ),
              SizedBox(width: 10),
              Text(
                _formatarMoeda(_toDouble(item['valorConfirmado'])),
                style: TextStyle(
                  color: corNatureza,
                  fontWeight: FontWeight.w900,
                ),
              ),
            ],
          ),
        );
      }).toList(),
    );
  }

  Widget _pill(String label, IconData icon, {Color? cor}) {
    final Color destaque = cor ?? _accentColor;
    return Container(
      padding: EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: destaque.withValues(alpha: 0.10),
        border: Border.all(color: destaque.withValues(alpha: 0.22)),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(icon, color: destaque, size: 15),
          SizedBox(width: 5),
          Text(
            label,
            style: TextStyle(
              color: destaque,
              fontSize: 12,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildEmptyState({
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    return Container(
      padding: EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: _surfaceColor,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: _borderColor),
      ),
      child: Column(
        children: <Widget>[
          Icon(icon, color: _accentColor, size: 34),
          SizedBox(height: 12),
          Text(
            title,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: _titleTextColor,
              fontSize: 16,
              fontWeight: FontWeight.w900,
            ),
          ),
          SizedBox(height: 6),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: TextStyle(color: _mutedTextColor, height: 1.35),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorState(String message) {
    return Container(
      padding: EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: _surfaceColor,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: _colors.errorBorder),
      ),
      child: Column(
        children: <Widget>[
          Icon(Icons.error_outline_rounded, color: _colors.error, size: 34),
          SizedBox(height: 12),
          Text(
            context.t('interface.agendaIndisponivel', fallback: 'Agenda indisponível'),
            textAlign: TextAlign.center,
            style: TextStyle(
              color: _titleTextColor,
              fontSize: 16,
              fontWeight: FontWeight.w900,
            ),
          ),
          SizedBox(height: 6),
          Text(
            message,
            textAlign: TextAlign.center,
            style: TextStyle(color: _mutedTextColor, height: 1.35),
          ),
          SizedBox(height: 14),
          OutlinedButton.icon(
            onPressed: _carregando
                ? null
                : () => _consultar(mostrarFeedback: true),
            icon: Icon(Icons.refresh_rounded),
            label: Text(context.t('interface.tentarNovamente', fallback: 'Tentar novamente')),
            style: _outlinedCtaStyle(),
          ),
        ],
      ),
    );
  }

  Future<void> _mostrarDetalhes(Map<String, dynamic> item) async {
    final String id = item['id']?.toString() ?? '';
    if (id.isNotEmpty) {
      try {
        final Map<String, dynamic> detalhe = await _service
            .buscarDetalheLancamento(id);
        if (detalhe.isNotEmpty) {
          item = AgendaFinanceiraDetalheValores.combinar(item, detalhe);
        }
      } catch (_) {
        // Os dados resumidos continuam disponíveis como fallback de exibição.
      }
    }
    if (!mounted) return;
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => DetalheComNomesAtuais<Map<String, dynamic>>(
        inicial: item,
        reler: (_) async {
          if (id.isEmpty) return null;
          final detalhe = await _service.buscarDetalheLancamento(id);
          if (detalhe.isEmpty) return null;
          return AgendaFinanceiraDetalheValores.combinar(item, detalhe);
        },
        builder: _conteudoDetalhe,
      ),
    );
  }

  Widget _conteudoDetalhe(BuildContext context, Map<String, dynamic> item) {
    return Container(
      padding: EdgeInsets.fromLTRB(
        16,
        16,
        16,
        MediaQuery.of(context).viewInsets.bottom + 18,
      ),
      decoration: BoxDecoration(
        color: _surfaceColor,
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      child: SafeArea(
        top: false,
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Center(
                child: Container(
                  width: 42,
                  height: 4,
                  decoration: BoxDecoration(
                    color: _strongBorderColor,
                    borderRadius: BorderRadius.circular(999),
                  ),
                ),
              ),
              SizedBox(height: 18),
              Text(
                descricaoSemHashAssistencia(item['descricao']?.toString() ?? 'Detalhes', item['codigoOperacao']),
                style: TextStyle(
                  color: _titleTextColor,
                  fontSize: 18,
                  fontWeight: FontWeight.w900,
                ),
              ),
              SizedBox(height: 14),
              if (AgendaImpostoRenda.fromJson(item).marcado ||
                  AgendaImpostoRenda.fromJson(item).comprovantes.isNotEmpty)
                AgendaImpostoRendaMobileFields(
                  draft: AgendaImpostoRenda.fromJson(item),
                  enabled: false,
                  onChanged: () {},
                ),
              if (AgendaFinanceiraResumoVisual.contatoInformado(
                    item['contato'],
                  ) !=
                  null)
                _detalheLinha(
                  'Contato',
                  AgendaFinanceiraResumoVisual.contatoInformado(
                    item['contato'],
                  )!,
                ),
              _detalheLinha(
                'Vencimento',
                item['vencimento']?.toString() ?? '-',
              ),
              _detalheLinha('Status', item['status']?.toString() ?? '-'),
              if ((item['codigoOperacao']?.toString().trim() ?? '')
                  .isNotEmpty)
                _detalheLinha(
                  'Código da operação',
                  item['codigoOperacao'].toString(),
                ),
              if ((item['centroDeCusto']?.toString().trim() ?? '')
                  .isNotEmpty)
                _detalheLinha(
                  'Centro de custos',
                  item['centroDeCusto'].toString(),
                ),
              if (AgendaFinanceiraResumoVisual.formaRealizada(item) != null)
                _detalheLinha(
                  'Forma realizada',
                  AgendaFinanceiraResumoVisual.formaRealizada(item)!,
                ),
              for (final campo in ['liquidacoes', 'liquidacoesEstornadas'])
                for (final baixa in _mapearLiquidacoes(item[campo])) ...[
                  const Divider(),
                  if (campo == 'liquidacoes' && AgendaItensVendaResumo.ehVenda(item) && sessaoDaBaixaFechada(baixa))
                    ListTile(
                      dense: true,
                      leading: const Icon(Icons.lock_outline_rounded),
                      title: Text(context.t('receipt.reversalClosed')),
                    )
                  else if (campo == 'liquidacoes' && AgendaItensVendaResumo.ehVenda(item) &&
                      (baixa['idMovimentoCaixa']?.toString() ?? '').isNotEmpty &&
                      context.watch<ColaboradorAutorizacoesProvider?>()?.podeEstornarRecebimentos == true)
                    TextButton.icon(icon: const Icon(Icons.undo_rounded), label: Text(context.t('receipt.reverse')),
                      onPressed: () async {
                        final concluiu = await revisarEstornoMobile(context, baixa['idMovimentoCaixa'].toString(),
                            item['codigoOperacao']?.toString() ?? '');
                        if (concluiu && context.mounted) {
                          Navigator.pop(context);
                          if (mounted) await _consultar();
                        }
                      }),
                  if (campo == 'liquidacoesEstornadas')
                    Text(context.t('agenda.adjustments.reversed')),
                  _detalheLinha(context.t('caixa.operacoes.cancelDialogAmount'),
                      _formatarMoeda(_toDouble(baixa['valorLiquidado']))),
                  _detalheLinha(context.t(item['tipo']?.toString().toUpperCase() == 'PAGAR'
                      ? 'cashDesk.movement.paidBy' : 'cashDesk.movement.receivedBy'),
                      baixa['nomeOperadorBaixa']?.toString() ?? context.t('cashDesk.movement.unknownOperator')),
                  _detalheLinha(context.t(item['tipo']?.toString().toUpperCase() == 'PAGAR'
                      ? 'caixa.operacoes.closeDialogCashDesk' : 'cashDesk.movement.receivingDesk'),
                      baixa['nomeCaixaBaixa']?.toString() ?? context.t('cashDesk.movement.unknownDesk')),
                  if ((baixa['contaFinanceiraNome']?.toString() ?? '').isNotEmpty)
                    _detalheLinha(context.t('space.actualAccount'), baixa['contaFinanceiraNome'].toString()),
                ],
              _detalheLinha(
                'Valor original',
                _formatarMoeda(_toDouble(item['valorOriginal'])),
              ),
              _detalheLinha(
                'Valor confirmado',
                _formatarMoeda(_toDouble(item['valorConfirmado'])),
              ),
              _detalheLinha(
                'Valor em aberto',
                _formatarMoeda(_toDouble(item['valorRestante'])),
              ),
              if (AgendaItensVendaResumo.ehVenda(item)) ...[
                const SizedBox(height: 16),
                AgendaItensVendaResumo(
                  itens: AgendaItensVendaResumo.lerItens(item),
                  formatarMoeda: _formatarMoeda,
                  mostrarVazio: true,
                ),
              ],
              if (item['comprovanteVendaDisponivel'] == true) ...[
                const SizedBox(height: 18),
                SizedBox(
                  width: double.infinity,
                  child: PopupMenuButton<FormatoImpressaoOperacao>(
                    tooltip: context.t('agenda.saleItems.sharePdf'),
                    onSelected: (formato) => _compartilharComprovanteVenda(
                      item['idOperacaoComprovante']?.toString() ?? '',
                      formato,
                    ),
                    itemBuilder: (_) => [
                      PopupMenuItem(
                        value: FormatoImpressaoOperacao.a4,
                        child: Text(context.t('agenda.saleItems.pdfA4'),),
                      ),
                      PopupMenuItem(
                        value: FormatoImpressaoOperacao.cupomTermico,
                        child: Text(context.t('agenda.saleItems.pdfCupom'),),
                      ),
                    ],
                    child: Container(
                      alignment: Alignment.center,
                      padding: const EdgeInsets.all(15),
                      decoration: BoxDecoration(
                        border: Border.all(color: _accentColor),
                        borderRadius: BorderRadius.circular(14),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(
                            Icons.picture_as_pdf_outlined,
                            color: _accentColor,
                          ),
                          const SizedBox(width: 8),
                          Text(
                            context.t('agenda.saleItems.sharePdf'),
                            style: TextStyle(
                              color: _accentColor,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ],
              if ((item['observacoes']?.toString() ?? '').isNotEmpty)
                _detalheLinha(
                  'Observações',
                  item['observacoes'].toString(),
                ),
              SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: () => Navigator.of(context).pop(),
                  style: _filledCtaStyle(),
                  child: Text(context.t('interface.fechar', fallback: 'Fechar')),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _compartilharComprovanteVenda(
    String idOperacao,
    FormatoImpressaoOperacao formato,
  ) async {
    try {
      final servico = AgendaVendaComprovanteService();
      final pdf = await servico.gerar(idOperacao, formato: formato);
      if (!mounted) return;
      final RenderBox? caixa = context.findRenderObject() is RenderBox
          ? context.findRenderObject() as RenderBox
          : null;
      await servico.compartilharMobile(
        pdf,
        posicaoDeOrigem: caixa == null
            ? null
            : (caixa.localToGlobal(Offset.zero) & caixa.size),
      );
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            context.t('interface.naoFoiPossivelCompartilharOComprovanteDaVenda', fallback: 'Não foi possível compartilhar o comprovante da venda.'),
          ),
        ),
      );
    }
  }

  Widget _detalheLinha(String label, String value) {
    return Padding(
      padding: EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          SizedBox(
            width: 130,
            child: Text(
              label,
              style: TextStyle(
                color: _mutedTextColor,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                color: _titleTextColor,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
    );
  }

  double _somar(List<Map<String, dynamic>> itens, String tipo, String campo) {
    return itens
        .where((item) => item['tipo'] == tipo)
        .fold<double>(
          0,
          (soma, item) => soma + _toDouble(item[campo] ?? item['valor']),
        );
  }

  String _acaoLabel(String? acao) {
    switch ((acao ?? '').toUpperCase()) {
      case 'EDITAR':
      case 'ALTERAR':
        return 'Editar';
      case 'REGISTRAR_RECEBIMENTO':
      case 'RECEBER':
      case 'REGISTRAR_PAGAMENTO':
      case 'PAGAR':
        return 'Liquidar';
      case 'REGISTRAR_PARCIAL':
        return 'Registrar parcial';
      case 'DETALHAR':
      case 'DETALHES':
        return 'Detalhes';
      default:
        return '';
    }
  }

  String _statusLabel(String? status) {
    switch ((status ?? '').toUpperCase()) {
      case 'PAGO':
        return 'Pago';
      case 'RECEBIDO':
        return 'Recebido';
      case 'PARCIAL':
        return 'Parcial';
      case 'PERDA':
        return context.t('loss.status');
      case 'CANCELADO':
        return 'Cancelado';
      case 'VENCIDO':
        return 'Vencido';
      case 'VENCE_HOJE':
        return 'Vence hoje';
      case 'PREVISTO':
        return 'Previsto';
      default:
        return 'Pendente';
    }
  }

  String? _codigoTipoRecebimentoItem(Map<String, dynamic> item) {
    final codigo = item['codigoTipoRecebimento']
        ?.toString()
        .trim()
        .toLowerCase();
    if (codigo != null && RegExp(r'^tipo(10|[1-9])$').hasMatch(codigo)) {
      return codigo;
    }
    return _codigoTipoPorFormaPagamentoAntiga(
      item['formaPagamento']?.toString(),
    );
  }

  String? _codigoTipoPorFormaPagamentoAntiga(String? formaPagamento) {
    switch ((formaPagamento ?? '').trim().toUpperCase()) {
      case 'DINHEIRO':
        return 'tipo1';
      case 'PIX':
        return 'tipo2';
      case 'CARTAO_CREDITO':
        return 'tipo3';
      case 'CARTAO_DEBITO':
        return 'tipo4';
      case 'BOLETO':
        return 'tipo5';
      case 'DEBITO_AUTOMATICO':
        return 'tipo7';
      case 'TRANSFERENCIA':
        return 'tipo8';
      default:
        return null;
    }
  }

  String _empresaNome(dynamic empresa) {
    if (empresa is Map<String, dynamic>) {
      return empresa['nome']?.toString() ?? '';
    }
    return empresa?.toString() ?? '';
  }

  DateTime? _parseDataBr(String? data) {
    if (data == null || data.trim().isEmpty) return null;
    final partes = data.split('/');
    if (partes.length != 3) return null;
    final dia = int.tryParse(partes[0]);
    final mes = int.tryParse(partes[1]);
    final ano = int.tryParse(partes[2]);
    if (dia == null || mes == null || ano == null) return null;
    return DateTime(ano, mes, dia);
  }

  String _formatarDataIsoParaBr(String? dataIso) {
    if (dataIso == null || dataIso.trim().isEmpty) return '-';
    try {
      final data = DateTime.parse(dataIso);
      return '${data.day.toString().padLeft(2, '0')}/${data.month.toString().padLeft(2, '0')}/${data.year}';
    } catch (_) {
      return dataIso;
    }
  }

  String _formatarDataCurta(DateTime data) =>
      context.read<LocaleSettingsProvider>().formatDate(_normalizarData(data));

  double _toDouble(dynamic value) =>
      context.read<LocaleSettingsProvider>().parseApiNumber(value);

  String _formatarMoeda(double valor) =>
      context.read<LocaleSettingsProvider>().formatCurrency(valor);
}

class _AgendaMobileFiltro {
  const _AgendaMobileFiltro({
    required this.somenteImpostoRenda,
    required this.mostrarCancelados,
    required this.periodo,
    required this.dataInicio,
    required this.dataFim,
    required this.tipo,
    required this.status,
    required this.formasPagamento,
    required this.centrosCusto,
  });
  final bool somenteImpostoRenda;
  final bool mostrarCancelados;
  final String periodo;
  final DateTime dataInicio;
  final DateTime dataFim;
  final String tipo;
  final String status;
  final Set<String> formasPagamento;
  final Set<String> centrosCusto;
}
