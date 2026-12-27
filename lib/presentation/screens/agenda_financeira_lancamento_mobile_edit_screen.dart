import 'package:sixpos/core/utils/limite_entrada.dart';
import 'package:sixpos/presentation/components/nomes_lancamento.dart';
import 'package:sixpos/presentation/components/nomes_atuais.dart';
import 'package:sixpos/presentation/components/agenda_financeira_status_labels.dart';
import 'package:sixpos/data/models/competencia_financeira.dart';
import 'package:sixpos/presentation/components/competencia_mes_ano_picker.dart';
import 'package:sixpos/data/models/agenda_financeira_origem.dart';
import 'package:sixpos/data/models/agenda_imposto_renda.dart';
import 'package:sixpos/presentation/components/mobile/agenda_imposto_renda_mobile_fields.dart';
import 'package:sixpos/providers/locale_settings_provider.dart';
import 'package:provider/provider.dart';
import 'package:sixpos/presentation/components/mobile/agenda_pagamento_mobile_fields.dart';
import 'package:sixpos/presentation/components/mobile/conta_financeira_mobile_field.dart';
import 'package:sixpos/design_system/themes/six_mobile_color_scheme.dart';
import 'package:sixpos/l10n/six_i18n.dart';
import 'package:sixpos/data/models/agenda_financeira_recorrencia.dart';
import 'package:sixpos/presentation/components/agenda_recorrencia_labels.dart';
import 'package:sixpos/presentation/components/agenda_recorrencia_confirmacao.dart';
import 'package:sixpos/presentation/components/mobile/agenda_centro_custo_mobile_field.dart';
import 'package:sixpos/presentation/components/mobile/agenda_recorrencia_mobile_fields.dart';
import 'package:flutter/material.dart';
import 'package:sixpos/core/services/agenda_financeira_lancamento_service.dart';
import 'package:sixpos/data/models/agenda_financeira_lancamento_model.dart';
import 'package:sixpos/data/models/caixa_models.dart';
import 'package:sixpos/data/services/caixa/caixa_api_client.dart';
import 'package:sixpos/design_system/themes/six_mobile_palette.dart';
import 'package:sixpos/presentation/components/date_selector_mobile_bottom_sheet.dart';

class AgendaFinanceiraLancamentoMobileEditScreen extends StatefulWidget {
  const AgendaFinanceiraLancamentoMobileEditScreen({
    super.key,
    required this.lancamento,
    this.service,
    this.caixaApiClient,
  });

  final Map<String, dynamic> lancamento;
  final AgendaFinanceiraLancamentoService? service;
  final CaixaApiClient? caixaApiClient;

  @override
  State<AgendaFinanceiraLancamentoMobileEditScreen> createState() =>
      _AgendaFinanceiraLancamentoMobileEditScreenState();
}

class _AgendaFinanceiraLancamentoMobileEditScreenState
    extends State<AgendaFinanceiraLancamentoMobileEditScreen> with NomesAtuais<AgendaFinanceiraLancamentoMobileEditScreen> {
  String get _origemNomes => _idLancamento;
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
    if (_idCliente != null && _idCliente == _idContato) _nomeCliente = _contatoController.text;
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
  static Color get _softNeutralColor => SixMobilePalette.softNeutralSurface;

  AgendaFinanceiraRecorrencia _recorrencia = AgendaFinanceiraRecorrencia();

  AgendaImpostoRenda _ir = AgendaImpostoRenda();

  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late final AgendaFinanceiraLancamentoService _service =
      widget.service ?? AgendaFinanceiraLancamentoService();
  late final CaixaApiClient _caixaApiClient =
      widget.caixaApiClient ??
      HttpCaixaApiClient(espacoFinanceiro: () => _service.espacoFinanceiro);

  final TextEditingController _descricaoController = TextEditingController();
  final TextEditingController _contatoController = TextEditingController();
  String? _contaFinanceiraId;
  final TextEditingController _categoriaController = TextEditingController();
  final TextEditingController _responsavelController = TextEditingController();
  final TextEditingController _valorController = TextEditingController();
  final TextEditingController _observacoesController = TextEditingController();
  final TextEditingController _referenciaController = TextEditingController();
  final TextEditingController _codigoOperacaoController =
      TextEditingController();
  final TextEditingController _documentoFiscalController =
      TextEditingController();
  final TextEditingController _centroCustoController = TextEditingController();

  static const List<String> _tipos = <String>['Pagar', 'Receber'];
  static const List<String> _status = <String>['Previsto', 'Pendente'];
  String _idLancamento = '';
  String _uuidOperacaoApp = '';
  String? _referenciaTecnicaPersistida;
  String? _centroCustoId;
  String _tipoSelecionado = 'Pagar';
  String _statusSelecionado = 'Pendente';
  String _origemCodigoPersistida = '';
  String _codigoTipoRecebimentoSelecionado = '';
  String _formaPagamentoRecebida = '';
  String _empresa = 'Empresa';
  String? _idContato;
  String? _idCliente;
  String? _idFornecedor;
  String? _nomeCliente;
  String? _nomeFornecedor;

  late

  DateTime _dataOperacao =
      context.read<LocaleSettingsProvider>().calendarNow;
  late
  DateTime _dataVencimento =
      context.read<LocaleSettingsProvider>().calendarNow;
  late
  DateTime _dataCompetencia = CompetenciaFinanceira.normalizar(
    context.read<LocaleSettingsProvider>().calendarNow,);

  DateTime? _dataPrevisaoPagamento;
  bool _registrarPagamento = false;
  late
  DateTime _dataPagamentoRealizado = DateUtils.dateOnly(
    context.read<LocaleSettingsProvider>().calendarNow,);
  DateTime? _dataQuitacao;

  bool _salvando = false;
  bool _carregandoDetalhe = false;
  bool _detalheDisponivel = false;
  bool _carregandoTiposRecebimento = false;
  double _valorConfirmado = 0;
  double _valorRestante = 0;
  Map<String, dynamic> _detalhe = <String, dynamic>{};
  List<String> _formasPagamento = <String>[];
  final Map<String, String> _codigoTipoPorDescricaoFormaPagamento =
      <String, String>{};
  final Map<String, String> _descricaoPorCodigoTipoFormaPagamento =
      <String, String>{};

  bool get _somenteCadastro => AgendaFinanceiraLancamentoDetalhe.fromJson(
    _detalheDisponivel ? _detalhe : widget.lancamento,
  ).somenteCadastro;

  Future<void> _salvarCadastro() async {
    setState(() => _salvando = true);
    try {
      final original = AgendaFinanceiraLancamentoDetalhe.fromJson(
        _detalhe,
      ).paraEdicao(widget.lancamento);
      await _service.editarCadastroLancamento(
        _idLancamento,
        AgendaFinanceiraEdicaoCadastroRequest(
          descricao: _descricaoController.text.trim(),
          categoria: _categoriaController.text.trim(),
          alterarCentroCusto:
              _centroCustoId != original['centroCustoId'] ||
              _centroCustoController.text !=
                  (original['centroDeCusto']?.toString() ?? ''),
          centroCustoId: _centroCustoId,
          nomeContato: (_idContato ?? '').trim().isEmpty
              ? _contatoController.text.trim()
              : null,
          nomeColaborador: _responsavelController.text.trim(),
          referenciaExterna:
              _referenciaTecnicaPersistida ?? _referenciaController.text.trim(),
          documentoFiscal: _documentoFiscalController.text.trim(),
          observacoes: _observacoesController.text.trim(),
          impostoRenda: _ir.toPayload(),
        ),
      );
      if (!mounted) return;
      _mostrarSnack(context.t('agenda.edit.saved'));
      Navigator.of(context).pop({'id': _idLancamento});
    } catch (error) {
      if (!mounted) return;
      _mostrarSnack(
        context.t(
          'agenda.edit.${error is AgendaFinanceiraLancamentoApiException ? error.codigoEdicao ?? 'error' : 'error'}',
        ),
      );
    } finally {
      if (mounted) setState(() => _salvando = false);
    }
  }

  @override
  void initState() {
    super.initState();
    _preencherComItem(widget.lancamento);
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await Future.wait(<Future<void>>[
        _carregarDetalhe(),
        _carregarTiposRecebimentoAtivos(),
      ]);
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
    _codigoOperacaoController.dispose();
    _documentoFiscalController.dispose();
    _centroCustoController.dispose();
    super.dispose();
  }

  void _preencherComItem(Map<String, dynamic> item) {
    final datas = AgendaFinanceiraLancamentoDetalhe.fromJson(item);
    _dataPrevisaoPagamento = datas.dataPrevisaoPagamento;
    _dataQuitacao = datas.dataLiquidacao;
    _recorrencia = AgendaFinanceiraRecorrencia.fromJson(item);
    _idLancamento = item['id']?.toString() ?? '';
    _uuidOperacaoApp = item['uuidOperacaoApp']?.toString() ?? _idLancamento;

    final String tipo = item['tipo']?.toString().toLowerCase() ?? '';
    _tipoSelecionado = tipo == 'receber' ? 'Receber' : 'Pagar';

    final String status = _statusLabel(item['status']?.toString());
    _statusSelecionado = status;

    _origemCodigoPersistida = item['origem']?.toString().trim() ?? '';
    _empresa = _texto(item['empresa'], fallback: 'Empresa');
    _formaPagamentoRecebida = item['formaPagamento']?.toString() ?? '';
    _codigoTipoRecebimentoSelecionado = _codigoTipoRecebimentoLabelOuEnum(
      _formaPagamentoRecebida,
    );

    _valorConfirmado = _toDouble(item['valorConfirmado']);
    _valorRestante = _toDouble(item['valorRestante']);

    final dynamic valorOriginal =
        item['valorOriginal'] ??
        item['valorTotalOperacao'] ??
        item['valorTotal'] ??
        item['valor'];
    _descricaoController.text = _texto(item['descricao']);
    _contatoController.text = _texto(item['contato']);
    _contaFinanceiraId = item['contaFinanceiraId']?.toString();
    _categoriaController.text = _texto(item['categoria']);
    _responsavelController.text = _texto(item['responsavel']);
    _registrarNomes();
    _valorController.text = _formatarValorParaCampo(valorOriginal);
    _observacoesController.text = _texto(item['observacoes']);
    _codigoOperacaoController.text = _texto(item['codigoOperacao']);
    _aplicarReferenciaParaExibicao(_texto(item['referenciaExterna']));
    _documentoFiscalController.text = _texto(item['documentoFiscal']);
    _centroCustoController.text = _texto(item['centroDeCusto']);
    _centroCustoId = item['centroCustoId']?.toString();
    _idContato = item['idContato']?.toString();

    _dataVencimento = _parseData(item['vencimento'], fallback: _dataVencimento);
    _dataOperacao = _parseData(item['dataOperacao'], fallback: _dataVencimento);
    _dataCompetencia = _parseData(
      item['dataCompetencia'],
      fallback: _dataVencimento,
    );
  }

  Future<void> _carregarDetalhe() async {
    if (_idLancamento.trim().isEmpty) return;
    setState(() => _carregandoDetalhe = true);
    try {
      final Map<String, dynamic> detalhe = await _service
          .buscarDetalheLancamento(_idLancamento);
      if (!mounted) return;
      if (detalhe.isEmpty) throw const FormatException('Detalhe vazio');
      if (detalhe['dadosEdicao'] is Map &&
          detalhe['dadosEdicao']['podeEditar'] == false) {
        _mostrarSnack(context.t('agenda.edit.AGF_EDICAO_INDISPONIVEL'));
        setState(() => _detalheDisponivel = false);
        return;
      }
      setState(() {
        _detalheDisponivel = true;
        _detalhe = detalhe;
        _preencherComDetalhe(detalhe);
      });
    } catch (_) {
      // Fallback somente para exibição; edição exige o detalhe atual.
      if (mounted) setState(() => _detalheDisponivel = false);
    } finally {
      if (mounted) setState(() => _carregandoDetalhe = false);
    }
  }

  void _preencherComDetalhe(Map<String, dynamic> detalhe) {
    _ir = AgendaImpostoRenda.fromJson(detalhe);
    final datas = AgendaFinanceiraLancamentoDetalhe.fromJson(detalhe);
    _dataPrevisaoPagamento = datas.dataPrevisaoPagamento;
    _dataQuitacao = datas.dataLiquidacao;
    _dataPagamentoRealizado =
        _dataQuitacao ?? DateUtils.dateOnly(context.read<LocaleSettingsProvider>().calendarNow);
    _registrarPagamento = false;
    final edicao = detalhe['dadosEdicao'];
    if (edicao is Map)
      detalhe = {...detalhe, ...Map<String, dynamic>.from(edicao)};
    _contaFinanceiraId = detalhe['contaFinanceiraId']?.toString();
    _recorrencia = AgendaFinanceiraRecorrencia.fromJson(detalhe);
    _idLancamento = _texto(detalhe['idLancamento'], fallback: _idLancamento);
    _uuidOperacaoApp = _texto(
      detalhe['uuidOperacaoApp'],
      fallback: _uuidOperacaoApp,
    );
    _uuidOperacaoApp = _uuidOperacaoApp.trim().isNotEmpty
        ? _uuidOperacaoApp
        : _idLancamento;
    _codigoOperacaoController.text = _texto(
      detalhe['codigoOperacao'],
      fallback: _codigoOperacaoController.text,
    );
    _centroCustoId = detalhe['centroCustoId']?.toString() ?? _centroCustoId;
    _centroCustoController.text = _texto(
      detalhe['centroDeCusto'],
      fallback: _centroCustoController.text,
    );

    final String tipo = _tipoLabel(
      detalhe['tipo']?.toString(),
      _tipoSelecionado,
    );
    if (_tipos.contains(tipo)) _tipoSelecionado = tipo;

    final String status = _statusLabel(detalhe['status']?.toString());
    _statusSelecionado = status;

    _descricaoController.text = _texto(
      detalhe['descricao'],
      fallback: _descricaoController.text,
    );
    _valorController.text = _formatarValorParaCampo(
      detalhe['valorOriginal'] ?? _valorController.text,
    );
    _valorConfirmado = _toDouble(
      detalhe['valorPagoRecebido'] ?? _valorConfirmado,
    );
    _valorRestante = _toDouble(detalhe['valorAberto'] ?? _valorRestante);
    if (_valorConfirmado > 0 && _status.contains(_statusSelecionado)) {
      _statusSelecionado = _valorRestante > 0
          ? 'Parcial'
          : (_tipoSelecionado == 'Receber' ? 'Recebido' : 'Pago');
    }

    _dataCompetencia = _parseData(
      detalhe['dataCompetencia'],
      fallback: _dataCompetencia,
    );
    _dataVencimento = _parseData(
      detalhe['dataVencimento'],
      fallback: _dataVencimento,
    );
    _dataOperacao = _parseData(
      detalhe['dataOperacao'],
      fallback: _dataOperacao,
    );

    _formaPagamentoRecebida =
        detalhe['formaPagamento']?.toString() ?? _formaPagamentoRecebida;
    _codigoTipoRecebimentoSelecionado = _codigoTipoRecebimentoLabelOuEnum(
      _formaPagamentoRecebida,
    );

    final Map<String, dynamic> contato = _mapa(detalhe['contato']);
    _contatoController.text = _texto(
      contato['nome'],
      fallback: _contatoController.text,
    );
    _idContato = _texto(contato['id'], fallback: _idContato ?? '');
    final String contatoTipo = _texto(contato['tipo']).toUpperCase();
    if (contatoTipo == 'CLIENTE') {
      _idCliente = _idContato;
      _nomeCliente = _contatoController.text.trim();
      _idFornecedor = null;
      _nomeFornecedor = null;
    } else if (contatoTipo == 'FORNECEDOR') {
      _idFornecedor = _idContato;
      _nomeFornecedor = _contatoController.text.trim();
      _idCliente = null;
      _nomeCliente = null;
    }

    final Map<String, dynamic> categoria = _mapa(detalhe['categoria']);
    _categoriaController.text = _texto(
      categoria['nome'],
      fallback: _texto(
        categoria['descricao'],
        fallback: _categoriaController.text,
      ),
    );

    final Map<String, dynamic> empresa = _mapa(detalhe['empresa']);
    _empresa = _texto(empresa['nome'], fallback: _empresa);

    final Map<String, dynamic> origem = _mapa(detalhe['origem']);
    _origemCodigoPersistida = _texto(
      origem['tipo'],
      fallback: _origemCodigoPersistida,
    );
    _aplicarReferenciaParaExibicao(
      _texto(origem['id'], fallback: _referenciaController.text),
    );

    final Map<String, dynamic> responsavel = _mapa(detalhe['responsavel']);
    _responsavelController.text = _texto(
      responsavel['nome'],
      fallback: _responsavelController.text,
    );
    _registrarNomes();
    _observacoesController.text = _texto(
      detalhe['observacoes'],
      fallback: _observacoesController.text,
    );
  }

  Future<void> _carregarTiposRecebimentoAtivos() async {
    setState(() => _carregandoTiposRecebimento = true);
    try {
      final InformacoesBasicasCaixaResponse informacoes = await _caixaApiClient
          .getInformacoesBasicasDoCaixa();
      final List<String> formas = _montarFormasPagamentoAtivas(
        informacoes.tiposRecebimento,
      );
      if (!mounted || formas.isEmpty) return;
      setState(() {
        _formasPagamento = formas;
        if (_codigoTipoRecebimentoSelecionado.isEmpty &&
            _formaPagamentoRecebida.trim().isNotEmpty) {
          _codigoTipoRecebimentoSelecionado = _codigoTipoRecebimentoLabelOuEnum(
            _formaPagamentoRecebida,
          );
        }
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
      if (mounted) setState(() => _carregandoTiposRecebimento = false);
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

  Future<void> _excluir() async {
    if (_recorrencia.serieId != null) {
      final confirmado = await confirmarImpactoRecorrencia(
        context,
        mobile: true,
        recorrencia: _recorrencia,
        descricao: _descricaoController.text,
        valorFormatado: _valorController.text,
        vencimentoFormatado:
            '${_dataVencimento.day}/${_dataVencimento.month}/${_dataVencimento.year}',
        cancelar: true,
        permitirTrocarEscopo: true,
      );
      if (confirmado == null || !mounted) return;
      setState(() => _salvando = true);
      try {
        await _service.cancelarRecorrencia(
          _idLancamento,
          escopo: confirmado.escopo,
          motivo: confirmado.motivo,
        );
        if (mounted)
          Navigator.pop(context, <String, dynamic>{
            'deleted': true,
            'id': _idLancamento,
            'status': 'CANCELADO',
          });
      } on AgendaFinanceiraLancamentoApiException catch (error) {
        if (mounted)
          _mostrarSnack(
            recorrenciaLabel(context, error.codigoRecorrencia ?? 'saveError'),
          );
      } finally {
        if (mounted) setState(() => _salvando = false);
      }
      return;
    }
    final colors = context.sixMobileColors;
    final confirmar = await showModalBottomSheet<bool>(
      context: context,
      useSafeArea: true,
      backgroundColor: colors.surface,
      builder: (sheetContext) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                recorrenciaLabel(context, 'deleteConfirm'),
                style: TextStyle(color: colors.titleText),
              ),
              const SizedBox(height: 12),
              Text(recorrenciaLabel(context, _recorrencia.escopo)),
              const SizedBox(height: 20),
              FilledButton(
                onPressed: () => Navigator.pop(sheetContext, true),
                style: FilledButton.styleFrom(
                  backgroundColor: colors.error,
                  foregroundColor: colors.surface,
                ),
                child: Text(context.t('common.confirm', fallback: 'Confirmar'),),
              ),
              OutlinedButton(
                onPressed: () => Navigator.pop(sheetContext, false),
                child: Text(context.t('common.cancel', fallback: 'Cancelar'),),
              ),
            ],
          ),
        ),
      ),
    );
    if (confirmar != true || !mounted) return;
    setState(() => _salvando = true);
    try {
      await _service.excluirLancamento(
        _idLancamento,
        escopo: _recorrencia.escopo,
      );
      if (mounted)
        Navigator.pop(context, <String, dynamic>{
          'deleted': true,
          'id': _idLancamento,
        });
    } on AgendaFinanceiraLancamentoApiException catch (error) {
      if (mounted)
        _mostrarSnack(
          recorrenciaLabel(context, error.codigoRecorrencia ?? 'saveError'),
        );
    } catch (_) {
      if (mounted) _mostrarSnack(recorrenciaLabel(context, 'saveError'));
    } finally {
      if (mounted) setState(() => _salvando = false);
    }
  }

  bool get _permitirLiquidacao =>
      _detalheDisponivel &&
      _valorConfirmado <= 0 &&
      _status.contains(_statusSelecionado);

  Widget _buildPagamentoFields() => AgendaPagamentoMobileFields(
    receber: _tipoSelecionado == 'Receber',
    previsao: _dataPrevisaoPagamento,
    registrarPagamento: _registrarPagamento,
    dataEfetiva: _dataPagamentoRealizado,
    recorrente: _recorrencia.ativa,
    enabled: !_salvando && !_carregandoDetalhe && _detalheDisponivel,
    permitirLiquidacao: _permitirLiquidacao,
    liquidacaoPersistida: _dataQuitacao,
    onPrevisaoChanged: (value) =>
        setState(() => _dataPrevisaoPagamento = value),
    onRegistrarChanged: (value) => setState(() => _registrarPagamento = value),
    onDataEfetivaChanged: (value) =>
        setState(() => _dataPagamentoRealizado = value),
  );

  Future<void> _salvar() async {
    if (_ir.carregando || _salvando) return;
    if (_carregandoDetalhe || !_detalheDisponivel) return;
    final FormState? formState = _formKey.currentState;
    if (formState == null || !formState.validate()) return;
    if (_somenteCadastro) {
      await _salvarCadastro();
      return;
    }
    final double valorTotal = context.read<LocaleSettingsProvider>().tryParseAmount(_valorController.text) ?? 0;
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

    if (_recorrencia.serieId != null) {
      final confirmado = await confirmarImpactoRecorrencia(
        context,
        mobile: true,
        recorrencia: _recorrencia,
        descricao: _descricaoController.text,
        valorFormatado: _valorController.text,
        vencimentoFormatado:
            '${_dataVencimento.day}/${_dataVencimento.month}/${_dataVencimento.year}',
        cancelar: false,
      );
      if (confirmado == null || !mounted) return;
    }
    final LancamentoAgendaFinanceiraRequest request = _buildRequest(valorTotal);
    setState(() => _salvando = true);
    try {
      final LancamentoAgendaFinanceiraResponse response = await _service
          .editarLancamento(
            _idLancamento.trim().isEmpty
                ? request.uuidOperacaoApp
                : _idLancamento,
            request,
            escopo: _recorrencia.escopo,
          );
      if (!mounted) return;
      _mostrarSnack('Lançamento atualizado com sucesso.');
      Navigator.of(context).pop({
        ...request.toAgendaItem(
          idFallback: response.id.isEmpty ? _idLancamento : response.id,
        ),
        'registrarPagamento': _registrarPagamento && _permitirLiquidacao,
        'dataLiquidacaoSolicitada': _dataPagamentoRealizado.toIso8601String(),
      });
    } on AgendaFinanceiraLancamentoApiException catch (e) {
      if (!mounted) return;
      _mostrarSnack(
        e.codigoEdicao != null
            ? context.t('agenda.edit.${e.codigoEdicao}')
            : recorrenciaLabel(context, e.codigoRecorrencia ?? 'saveError'),
      );
    } catch (_) {
      if (!mounted) return;
      _mostrarSnack('Não foi possível atualizar o lançamento.');
    } finally {
      if (mounted) setState(() => _salvando = false);
    }
  }

  LancamentoAgendaFinanceiraRequest _buildRequest(double valorTotal) {
    final bool isReceber = _tipoSelecionado == 'Receber';
    final String tipoOperacao = isReceber ? 'RECEBER' : 'PAGAR';
    final String origem = AgendaFinanceiraOrigem.preservada(
      _origemCodigoPersistida,
      _tipoSelecionado,
    );
    final String formaPagamento = _formaPagamentoParaBackend();
    final String contatoNome = _contatoController.text.trim();
    final String contatoId = _idContato?.trim() ?? '';
    final String statusBackend = _statusSelecionado;
    final bool statusQuitada = _statusEstaQuitada(
      statusBackend,
      _valorConfirmado,
      _valorRestante,
    );

    final Map<String, dynamic> payload = Map<String, dynamic>.from(
      _mapa(_detalhe['payloadOriginalJson']),
    );
    payload['agendaFinanceira'] = <String, dynamic>{
      ..._mapa(payload['agendaFinanceira']),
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
    };
    payload['contato'] = <String, dynamic>{
      'id': contatoId,
      'nome': contatoNome,
    };

    return LancamentoAgendaFinanceiraRequest(
      uuidOperacaoApp: _uuidOperacaoApp.trim().isEmpty
          ? _idLancamento
          : _uuidOperacaoApp,
      descricao: _descricaoController.text.trim(),
      tipoOperacao: tipoOperacao,
      statusOperacao: statusBackend,
      dataOperacao: _dataOperacao,
      dataVencimento: _dataVencimento,
      dataCompetencia: _dataCompetencia,
      dataQuitacao: statusQuitada ? _dataQuitacao : null,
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
      idCliente: isReceber && contatoId.isNotEmpty ? contatoId : _idCliente,
      nomeCliente: isReceber && contatoNome.isNotEmpty
          ? contatoNome
          : _nomeCliente,
      idFornecedor: !isReceber && contatoId.isNotEmpty
          ? contatoId
          : _idFornecedor,
      nomeFornecedor: !isReceber && contatoNome.isNotEmpty
          ? contatoNome
          : _nomeFornecedor,
      referenciaExterna: _referenciaController.text.trim().isEmpty
          ? _referenciaTecnicaPersistida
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

  Future<void> _selecionarValor({
    required String titulo,
    required List<String> opcoes,
    required String selecionado,
    required ValueChanged<String> onSelected,
  }) async {
    final String? result = await showModalBottomSheet<String>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (BuildContext context) => _MobilePickerSheet(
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
    final DateTime? result = await showModalBottomSheet<DateTime>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Colors.transparent,
      barrierColor: const Color(0x66000000),
      builder: (BuildContext context) {
        return DateSelectorMobileBottomSheet(
          title: titulo,
          initialDate: atual,
          firstDate: DateTime(2020),
          lastDate: DateTime(2100),
        );
      },
    );
    if (result == null || !mounted) return;
    setState(() => onSelected(_normalizarData(result)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _backgroundColor,
      appBar: AppBar(
        actions: [
          if (!_detalheDisponivel && !_carregandoDetalhe)
            IconButton(
              tooltip: context.t('common.refresh', fallback: 'Atualizar'),
              onPressed: _carregarDetalhe,
              icon: const Icon(Icons.refresh),
            ),
          if (!_somenteCadastro)
            IconButton(
              tooltip: _recorrencia.serieId != null
                  ? 'Cancelar ocorrência'
                  : recorrenciaLabel(context, 'delete'),
              onPressed: _salvando || _carregandoDetalhe ? null : _excluir,
              icon: Icon(
                _recorrencia.serieId != null
                    ? Icons.event_busy_outlined
                    : Icons.delete_outline,
              ),
            ),
        ],
        elevation: 0,
        centerTitle: true,
        backgroundColor: _primaryColor,
        foregroundColor: SixMobilePalette.onPrimary,
        title: Text(
          context.t('interface.editarLancamento', fallback: 'Editar lançamento'),
          style: TextStyle(fontWeight: FontWeight.w800),
        ),
      ),
      body: SafeArea(
        child: Stack(
          children: <Widget>[
            Form(
              key: _formKey,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 16, 16, 120),
                children: <Widget>[
                  _buildHeaderCard(),
                  if (_somenteCadastro)
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      child: Text(
                        context.t('agenda.edit.protected'),
                        style: TextStyle(color: _mutedTextColor),
                      ),
                    ),
                  if (_somenteCadastro && _recorrencia.ativa)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Text(
                        context.t('agenda.edit.onlyOccurrence'),
                        style: TextStyle(color: _mutedTextColor),
                      ),
                    ),
                  const SizedBox(height: 14),
                  _buildSection(
                    title: 'Dados principais',
                    icon: Icons.receipt_long_outlined,
                    children: <Widget>[
                      _textField(
                        limite: 255,
                        controller: _descricaoController,
                        label: 'Descrição',
                        icon: Icons.notes_outlined,
                        validator: (String? value) =>
                            (value ?? '').trim().isEmpty
                            ? 'Informe a descrição.'
                            : null,
                      ),
                      const SizedBox(height: 12),
                      Row(
                        children: <Widget>[
                          Expanded(
                            child: _selectorTile(
                              label: 'Tipo',
                              value: _tipoSelecionado,
                              icon: Icons.swap_vert_rounded,
                              onTap: null,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: _selectorTile(
                              label: context.t('agenda.form.situation'),
                              value: AgendaFinanceiraStatusLabels.rotulo(
                                context,
                                _statusSelecionado,
                              ),
                              icon: Icons.flag_outlined,
                              onTap:
                                  !_status.contains(_statusSelecionado) ||
                                      _valorConfirmado > 0
                                  ? null
                                  : () => _selecionarValor(
                                      titulo: context.t(
                                        'agenda.form.situation',
                                      ),
                                      opcoes: _status
                                          .map(
                                            (s) =>
                                                AgendaFinanceiraStatusLabels.rotulo(
                                                  context,
                                                  s,
                                                ),
                                          )
                                          .toList(),
                                      selecionado:
                                          AgendaFinanceiraStatusLabels.rotulo(
                                            context,
                                            _statusSelecionado,
                                          ),
                                      onSelected: (String value) =>
                                          _statusSelecionado =
                                              AgendaFinanceiraStatusLabels.codigoDaEscolha(
                                                context,
                                                value,
                                              ),
                                    ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  if (!_somenteCadastro) ...[
                    _buildSection(
                      title: 'Valores e pagamento',
                      icon: Icons.account_balance_wallet_outlined,
                      children: <Widget>[
                        _textField(
                          limite: LimiteEntrada.valor,
                          controller: _valorController,
                          label: 'Valor original',
                          icon: Icons.attach_money_rounded,
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          validator: (String? value) => (context.read<LocaleSettingsProvider>().tryParseAmount(value ?? '') ?? 0) <= 0
                              ? 'Informe um valor maior que zero.'
                              : null,
                        ),
                        const SizedBox(height: 12),
                        _selectorTile(
                          label: _carregandoTiposRecebimento
                              ? 'Forma prevista carregando...'
                              : 'Forma prevista de pagamento',
                          value: _formaPagamentoSelecionadaLabel(),
                          icon: Icons.payments_outlined,
                          onTap:
                              _carregandoTiposRecebimento ||
                                  _formasPagamento.isEmpty
                              ? null
                              : () => _selecionarValor(
                                  titulo: 'Forma prevista de pagamento',
                                  opcoes: _formasPagamento,
                                  selecionado:
                                      _formaPagamentoSelecionadaLabel(),
                                  onSelected: (String value) {
                                    _codigoTipoRecebimentoSelecionado =
                                        _codigoTipoPorDescricaoFormaPagamento[value] ??
                                        _codigoTipoRecebimentoSelecionado;
                                  },
                                ),
                        ),
                        const SizedBox(height: 12),
                        Row(
                          children: <Widget>[
                            Expanded(
                              child: _metricTile(
                                'Confirmado',
                                _formatarMoeda(_valorConfirmado),
                              ),
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: _metricTile(
                                'Em aberto',
                                _formatarMoeda(_valorRestante),
                              ),
                            ),
                          ],
                        ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    _buildSection(
                      title: 'Datas',
                      icon: Icons.calendar_month_outlined,
                      children: <Widget>[
                        _selectorTile(
                          label: 'Competência',
                          value: CompetenciaFinanceira.formatar(
                            _dataCompetencia,
                          ),
                          icon: Icons.event_note_outlined,
                          onTap: () => _selecionarCompetencia(),
                        ),
                        const SizedBox(height: 12),
                        _selectorTile(
                          label: context.t('agenda.form.due'),
                          value: _formatarDataBr(_dataVencimento),
                          icon: Icons.event_available_outlined,
                          onTap: () => _selecionarData(
                            titulo: context.t('agenda.form.due'),
                            atual: _dataVencimento,
                            onSelected: (DateTime value) =>
                                _dataVencimento = value,
                          ),
                        ),
                        const SizedBox(height: 12),
                        _selectorTile(
                          label: 'Operação',
                          value: _formatarDataBr(_dataOperacao),
                          icon: Icons.today_outlined,
                          onTap: () => _selecionarData(
                            titulo: 'Data da operação',
                            atual: _dataOperacao,
                            onSelected: (DateTime value) =>
                                _dataOperacao = value,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                  ],
                  AgendaImpostoRendaMobileFields(
                    draft: _ir,
                    enabled:
                        !_salvando && !_carregandoDetalhe && _detalheDisponivel,
                    onChanged: () => setState(() {}),
                  ),
                  const SizedBox(height: 16),
                  if (!_somenteCadastro) _buildPagamentoFields(),
                  const SizedBox(height: 14),
                  if (!_somenteCadastro)
                    AgendaRecorrenciaMobileFields(
                      config: _recorrencia,
                      vencimento: _dataVencimento,
                      enabled: !_salvando && !_carregandoDetalhe,
                      onChanged: () => setState(() {}),
                    ),
                  const SizedBox(height: 14),
                  _buildSection(
                    title: 'Contato e classificação',
                    icon: Icons.person_outline,
                    children: <Widget>[
                      _textField(
                        limite: 255,
                        controller: _contatoController,
                        label: _tipoSelecionado == 'Receber'
                            ? 'Cliente'
                            : 'Fornecedor',
                        readOnly:
                            _somenteCadastro &&
                            (_idContato ?? '').trim().isNotEmpty,
                        icon: Icons.person_outline,
                      ),
                      const SizedBox(height: 12),
                      _textField(
                        limite: 120,
                        controller: _categoriaController,
                        label: 'Categoria',
                        icon: Icons.sell_outlined,
                      ),
                      const SizedBox(height: 12),
                      _textField(
                        limite: 255,
                        controller: _responsavelController,
                        label: 'Responsável',
                        icon: Icons.badge_outlined,
                      ),
                      const SizedBox(height: 12),
                      Text(context.t('space.formSpace')),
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
                        onSelectionChanged: null,
                      ),
                      Text(context.t('space.editLocked')),
                      if (!_somenteCadastro)
                        ContaFinanceiraMobileField(
                          espaco: _service.espacoFinanceiro,
                          value: _contaFinanceiraId,
                          enabled: !_salvando,
                          onChanged: (id) =>
                              setState(() => _contaFinanceiraId = id),
                        ),
                      TextButton.icon(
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
                        label: Text(context.t('space.CATEGORIAS')),
                      ),
                      AgendaCentroCustoMobileField(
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
                  ),
                  const SizedBox(height: 14),
                  _buildSection(
                    title: 'Informações adicionais',
                    icon: Icons.more_horiz_outlined,
                    children: <Widget>[
                      if (_codigoOperacaoController.text.trim().isNotEmpty) ...[
                        _textField(
                          limite: 120,
                          controller: _codigoOperacaoController,
                          label: 'Código da operação',
                          icon: Icons.confirmation_number_outlined,
                          readOnly: true,
                        ),
                        const SizedBox(height: 12),
                      ],
                      if (_referenciaTecnicaPersistida == null) ...[
                        _textField(
                          limite: 120,
                          controller: _referenciaController,
                          label: 'Referência',
                          icon: Icons.tag_outlined,
                        ),
                        const SizedBox(height: 12),
                      ],
                      _textField(
                        limite: 120,
                        controller: _documentoFiscalController,
                        label: 'Documento fiscal',
                        icon: Icons.description_outlined,
                      ),
                      const SizedBox(height: 12),
                      _textField(
                        limite: LimiteEntrada.observacao,
                        controller: _observacoesController,
                        label: 'Observações',
                        icon: Icons.notes_outlined,
                        minLines: 3,
                        maxLines: 5,
                      ),
                    ],
                  ),
                ],
              ),
            ),
            if (_carregandoDetalhe)
              const Positioned(
                top: 0,
                left: 0,
                right: 0,
                child: LinearProgressIndicator(minHeight: 3),
              ),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Container(
          padding: const EdgeInsets.fromLTRB(16, 10, 16, 16),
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
                  onPressed: _salvando
                      ? null
                      : () => Navigator.of(context).pop(),
                  icon: const Icon(Icons.close_rounded),
                  label: Text(context.t('interface.cancelar', fallback: 'Cancelar')),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                flex: 2,
                child: FilledButton.icon(
                  onPressed:
                      _salvando ||
                          _ir.carregando ||
                          _carregandoDetalhe ||
                          !_detalheDisponivel
                      ? null
                      : _salvar,
                  icon: _salvando
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: SixMobilePalette.onPrimary,
                          ),
                        )
                      : const Icon(Icons.check_rounded),
                  label: Text(
                    context.t(
                      _salvando
                          ? 'agenda.form.saving'
                          : _registrarPagamento && _permitirLiquidacao
                          ? (_tipoSelecionado == 'Receber'
                                ? 'agenda.form.saveReceive'
                                : 'agenda.form.saveContinue')
                          : 'agenda.form.update',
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

  Widget _buildHeaderCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(22),
        gradient: LinearGradient(
          colors: <Color>[_primaryColor, _secondaryColor],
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
              color: const Color(0x1AFFFFFF),
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: const Color(0x33FFFFFF)),
            ),
            child: Icon(
              Icons.edit_note_rounded,
              color: SixMobilePalette.onPrimary,
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  context.t('interface.editarLancamento', fallback: 'Editar lançamento'),
                  style: TextStyle(
                    color: SixMobilePalette.onPrimary,
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  _descricaoController.text.trim().isEmpty
                      ? 'Atualize as informações do lançamento.'
                      : _descricaoController.text.trim(),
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

  Widget _buildSection({
    required String title,
    required IconData icon,
    required List<Widget> children,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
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
              Icon(icon, color: _accentColor, size: 20),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: _titleTextColor,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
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
    int minLines = 1,
    int maxLines = 1,
    bool readOnly = false,
  }) {
    return TextFormField(
      inputFormatters: [LimiteEntrada(limite)],
      controller: controller,
      readOnly: readOnly,
      keyboardType: keyboardType,
      validator: validator,
      minLines: minLines,
      maxLines: maxLines,
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon, size: 20),
        filled: true,
        fillColor: _softNeutralColor,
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
      cursorColor: _accentColor,
      style: TextStyle(color: _titleTextColor),
    );
  }

  void _aplicarReferenciaParaExibicao(String referencia) {
    final String valor = referencia.trim();
    final bool correspondeAoIdInterno =
        valor.isNotEmpty &&
        (valor == _idLancamento || valor == _uuidOperacaoApp);
    final bool possuiFormatoTecnico =
        RegExp(
          r'^[0-9a-fA-F]{8}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{4}-[0-9a-fA-F]{12}$',
        ).hasMatch(valor) ||
        RegExp(r'^[0-9a-fA-F]{24,64}$').hasMatch(valor);
    if (correspondeAoIdInterno || possuiFormatoTecnico) {
      _referenciaTecnicaPersistida = valor;
      _referenciaController.clear();
      return;
    }
    _referenciaTecnicaPersistida = null;
    _referenciaController.text = valor;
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
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
        decoration: BoxDecoration(
          color: _softNeutralColor,
          borderRadius: BorderRadius.circular(18),
          border: Border.all(color: _borderColor),
        ),
        child: Row(
          children: <Widget>[
            Icon(icon, color: _accentColor, size: 20),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(
                    label,
                    style: TextStyle(
                      color: _mutedTextColor,
                      fontSize: 12,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  const SizedBox(height: 4),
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

  Widget _metricTile(String label, String value) {
    return Container(
      padding: const EdgeInsets.all(13),
      decoration: BoxDecoration(
        color: _softBlueColor,
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(
            label,
            style: TextStyle(
              color: _mutedTextColor,
              fontSize: 12,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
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
    );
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

  bool _codigoTipoValido(String codigo) {
    return RegExp(r'^tipo(10|[1-9])$').hasMatch(codigo.trim().toLowerCase());
  }

  String _codigoTipoRecebimentoLabelOuEnum(String? value) {
    final String texto = (value ?? '').trim();
    final String lower = texto.toLowerCase();
    if (_codigoTipoValido(lower)) return lower;
    switch (texto.toUpperCase()) {
      case 'DINHEIRO':
        return 'tipo1';
      case 'PIX':
        return 'tipo2';
      case 'CARTAO_CREDITO':
      case 'CARTÃO DE CRÉDITO':
      case 'CARTAO CREDITO':
        return 'tipo3';
      case 'CARTAO_DEBITO':
      case 'CARTÃO DE DÉBITO':
      case 'CARTAO DEBITO':
        return 'tipo4';
      case 'BOLETO':
        return 'tipo5';
      case 'DEBITO_AUTOMATICO':
      case 'DÉBITO AUTOMÁTICO':
      case 'DEBITO AUTOMATICO':
        return 'tipo7';
      case 'TRANSFERENCIA':
      case 'TRANSFERÊNCIA':
        return 'tipo8';
      default:
        return _codigoTipoPorDescricaoFormaPagamento[texto] ?? '';
    }
  }

  String _tipoLabel(String? value, String fallback) {
    switch ((value ?? '').toUpperCase()) {
      case 'RECEBER':
        return 'Receber';
      case 'PAGAR':
        return 'Pagar';
      default:
        return fallback;
    }
  }

  String _statusLabel(String? status) {
    switch (LancamentoAgendaFinanceiraRequest.normalizarStatus(status ?? '')) {
      case 'PAGO':
        return 'Pago';
      case 'RECEBIDO':
        return 'Recebido';
      case 'PARCIAL':
        return 'Parcial';
      case 'CANCELADO':
      case 'CANCELADA':
        return 'Cancelado';
      case 'PREVISTO':
        return 'Previsto';
      case 'PENDENTE':
        return 'Pendente';
      default:
        return (status ?? '').trim().isEmpty ? 'Pendente' : status!.trim();
    }
  }

  bool _statusEstaQuitada(
    String status,
    double valorConfirmado,
    double valorRestante,
  ) {
    final String normalizado = _normalizarSemAcento(status).toUpperCase();
    return normalizado == 'PAGO' ||
        normalizado == 'RECEBIDO' ||
        (valorConfirmado > 0 && valorRestante <= 0);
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

  DateTime _normalizarData(DateTime data) =>
      DateTime(data.year, data.month, data.day);

  DateTime _parseData(dynamic value, {required DateTime fallback}) {
    if (value == null) return fallback;
    if (value is DateTime) return _normalizarData(value);
    final String texto = value.toString().trim();
    if (texto.isEmpty || texto == '-') return fallback;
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

  String _formatarDataBr(DateTime data) =>
      context.read<LocaleSettingsProvider>().formatDate(data);

  String _formatarValorParaCampo(dynamic valor) =>
      valor == null ? '' : context.read<LocaleSettingsProvider>().formatDecimal(_toDouble(valor));

  String _formatarMoeda(double valor) => context.read<LocaleSettingsProvider>().formatCurrency(valor);

  double _toDouble(dynamic value) => context.read<LocaleSettingsProvider>().parseApiNumber(value);

  String _texto(dynamic value, {String fallback = ''}) {
    final String texto = value?.toString().trim() ?? '';
    return texto.isEmpty || texto == '-' ? fallback : texto;
  }

  Map<String, dynamic> _mapa(dynamic value) {
    if (value is Map<String, dynamic>) return value;
    if (value is Map) return Map<String, dynamic>.from(value);
    return <String, dynamic>{};
  }

  void _mostrarSnack(String mensagem) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(mensagem), behavior: SnackBarBehavior.floating),
    );
  }
}

class _MobilePickerSheet extends StatelessWidget {
  const _MobilePickerSheet({
    required this.title,
    required this.values,
    required this.selected,
  });

  final String title;
  final List<String> values;
  final String selected;

  static Color get _backgroundColor => SixMobilePalette.background;
  static Color get _primaryColor => SixMobilePalette.primary;
  static Color get _accentColor => SixMobilePalette.accent;
  static Color get _titleTextColor => SixMobilePalette.titleText;
  static Color get _mutedTextColor => SixMobilePalette.mutedText;
  static Color get _surfaceColor => SixMobilePalette.surface;
  static Color get _borderColor => SixMobilePalette.border;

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
        color: _backgroundColor,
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
            const SizedBox(height: 18),
            Text(
              title,
              style: TextStyle(
                color: _titleTextColor,
                fontSize: 18,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              context.t('interface.toqueEmUmaOpcaoParaAplicar', fallback: 'Toque em uma opção para aplicar.'),
              style: TextStyle(color: _mutedTextColor, fontSize: 13),
            ),
            const SizedBox(height: 14),
            Flexible(
              child: ListView.separated(
                shrinkWrap: true,
                itemCount: values.length,
                separatorBuilder: (_, __) => const SizedBox(height: 8),
                itemBuilder: (BuildContext context, int index) {
                  final String value = values[index];
                  final bool isSelected = value == selected;
                  return InkWell(
                    borderRadius: BorderRadius.circular(18),
                    onTap: () => Navigator.of(context).pop(value),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 13,
                      ),
                      decoration: BoxDecoration(
                        color: isSelected ? _primaryColor : _surfaceColor,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                          color: isSelected ? _primaryColor : _borderColor,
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
                                : _accentColor,
                            size: 20,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              value,
                              style: TextStyle(
                                color: isSelected
                                    ? SixMobilePalette.onPrimary
                                    : _titleTextColor,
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
