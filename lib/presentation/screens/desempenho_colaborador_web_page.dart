import 'package:sixpos/core/utils/limite_entrada.dart';
import 'package:sixpos/presentation/components/nomes_atuais.dart';
import 'package:sixpos/presentation/components/web/six_web_modal_header.dart';
import 'package:sixpos/presentation/components/web/six_web_modal_route.dart';
import '../../providers/locale_settings_provider.dart';
import 'package:provider/provider.dart';
import 'package:flutter/material.dart';
import '../theme/six_web_action_styles.dart';
import 'package:intl/intl.dart';

import '../../data/models/colaborador_usuario_model.dart';
import '../../data/models/desempenho_colaborador_model.dart';
import '../../data/models/web_header_assets_model.dart';
import '../../data/services/desempenho_colaborador/desempenho_colaborador_api_client.dart';
import '../../l10n/six_i18n.dart';
import '../components/six_visual_asset_shimmer.dart';
import '../components/web_dashboard_widgets.dart' show SixWebLoadingBlock;
import '../components/web/six_managed_web_hero.dart';
import '../components/web/six_web_multi_select_field.dart';
import '../components/web/six_web_operational_texts.dart';
import '../layouts/six_web_page_shell.dart';
import '../theme/web_theme_tokens.dart';

class DesempenhoColaboradorWebPage extends StatefulWidget {
  const DesempenhoColaboradorWebPage({super.key, this.onBack, this.apiClient});

  final VoidCallback? onBack;
  final DesempenhoColaboradorApiClient? apiClient;

  @override
  State<DesempenhoColaboradorWebPage> createState() =>
      _DesempenhoColaboradorWebPageState();
}

enum _SituacaoParticipante { ativos, inativos, todos }

class _DesempenhoColaboradorWebPageState
    extends State<DesempenhoColaboradorWebPage> with NomesAtuais<DesempenhoColaboradorWebPage> {
  @override
  Future<void> atualizarNomes(CadastroAlterado tipo) async {
    if (tipo != CadastroAlterado.cliente) await _load();
  }

  late final DesempenhoColaboradorApiClient _api =
      widget.apiClient ?? HttpDesempenhoColaboradorApiClient();


  late DateTime _inicio;
  late DateTime _fim;
  Set<String> _selecionados = {};
  int _revisao = 0;
  _SituacaoParticipante _situacao = _SituacaoParticipante.ativos;
  bool _loading = true;
  bool _saving = false;
  String? _error;
  List<ColaboradorUsuarioResumo> _participantes = <ColaboradorUsuarioResumo>[];
  List<MetaColaboradorModel> _metas = <MetaColaboradorModel>[];
  DesempenhoColaboradorResumoModel _resumo =
      DesempenhoColaboradorResumoModel.empty();

  @override
  void initState() {
    super.initState();
    final DateTime now = context.read<LocaleSettingsProvider>().calendarNow;
    _inicio = DateTime(now.year, now.month);
    _fim = DateTime(now.year, now.month, now.day);
    _load();
  }

  Future<void> _load() async {
    final revisao = ++_revisao;
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final List<ColaboradorUsuarioResumo> participantes =
          await _api.listarParticipantes();
      final List<MetaColaboradorModel> metas = await _api.listarMetas();
      if (!mounted || revisao != _revisao) return;
      final visiveis =
          participantes
              .where(_situacaoPermite)
              .map((p) => p.idUnicoPessoal.trim())
              .where((id) => id.isNotEmpty)
              .toSet();
      final selecionados = _selecionados.intersection(visiveis);
      final ids = selecionados.isEmpty ? visiveis : selecionados;
      final resumo =
          ids.isEmpty
              ? DesempenhoColaboradorResumoModel.empty()
              : await _api.buscarResumo(
                dataInicio: _inicio,
                dataFim: _fim,
                idsColaboradores: ids.toList(),
              );

      if (!mounted || revisao != _revisao) return;
      setState(() {
        _selecionados = selecionados;
        _participantes = participantes;
        _metas = metas;
        _resumo = resumo;
        _loading = false;
      });
    } catch (error) {
      if (!mounted || revisao != _revisao) return;
      setState(() {
        _error = error.toString();
        _loading = false;
      });
    }
  }

  bool _situacaoPermite(ColaboradorUsuarioResumo p) => switch (_situacao) {
    _SituacaoParticipante.ativos => p.ativo,
    _SituacaoParticipante.inativos => !p.ativo,
    _SituacaoParticipante.todos => true,
  };

  List<ColaboradorUsuarioResumo> get _participantesVisiveis =>
      _participantes.where(_situacaoPermite).toList(growable: false);

  Set<String> get _idsFiltrados =>
      _selecionados.isNotEmpty
          ? _selecionados
          : _participantesVisiveis.map((p) => p.idUnicoPessoal.trim()).toSet();

  List<MetaColaboradorModel> get _metasVisiveis {
    final ids = _idsFiltrados;
    return _metas.where((meta) => ids.contains(meta.idColaborador)).toList();
  }

  List<DesempenhoColaboradorItemModel> get _resultadosVisiveis {
    final ids = _idsFiltrados;
    return _resumo.resultados
        .where((item) => ids.contains(item.idColaborador))
        .toList();
  }

  int get _totalAtivos => _participantes.where((item) => item.ativo).length;

  int get _totalInativos => _participantes.where((item) => !item.ativo).length;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tokens = WebThemeTokens.of(context);
    return SixWebPageShell.scrollable(
      child: Material(
        color: tokens.workspaceBackground,
        child: Column(
          children: <Widget>[
            SixWebPageInset(child: _buildHeader()),
            Expanded(
              child: SixWebPageBody(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 260),
                  switchInCurve: Curves.easeOutCubic,
                  switchOutCurve: Curves.easeInCubic,
                  child: _buildBody(theme),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return SixManagedWebHero(
      page: WebHeaderAssetPage.desempenho,
      icon: Icons.trending_up_rounded,
      title: SixWebOperationalTexts.title(
        context,
        WebHeaderAssetPage.desempenho,
      ),
      subtitle: SixWebOperationalTexts.subtitle(
        context,
        WebHeaderAssetPage.desempenho,
      ),
      onBack: widget.onBack,
      actions: <Widget>[
        OutlinedButton.icon(
          onPressed: _load,
          icon: const Icon(Icons.refresh_rounded),
          label: Text(SixWebOperationalTexts.action(context, 'common.refresh')),
          style: _outlinedCtaStyle(),
        ),
        FilledButton.icon(
          onPressed: _saving ? null : () => _openGoalForm(),
          icon: const Icon(Icons.add_rounded),
          label: Text(
            SixWebOperationalTexts.action(context, 'desempenho.newGoal'),
          ),
          style: _filledCtaStyle(),
        ),
      ],
    );
  }

  Widget _buildBody(ThemeData theme) {
    if (_error != null) {
      final WebThemeTokens tokens = WebThemeTokens.of(context);
      return SixWebPageInset(child: Center(
        key: const ValueKey<String>('desempenho-error'),
        child: _InfoCard(
          maxWidth: 520,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Icon(Icons.warning_amber_rounded, color: tokens.warning),
              const SizedBox(height: 10),
              Text(
                context.t('interface.naoFoiPossivelCarregarODesempenho', fallback: 'Não foi possível carregar o desempenho.'),
                style: theme.textTheme.titleMedium?.copyWith(
                  color: tokens.primaryText,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                _error!,
                textAlign: TextAlign.center,
                maxLines: 3,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.bodyMedium?.copyWith(
                  color: tokens.secondaryText,
                ),
              ),
              SixWebPageShell.sectionGap,
              FilledButton.icon(
                onPressed: _load,
                icon: const Icon(Icons.refresh_rounded),
                label: Text(context.t('interface.tentarNovamente', fallback: 'Tentar novamente')),
                style: _filledCtaStyle(),
              ),
            ],
          ),
        ),
      ));
    }

    if (_loading) {
      return Semantics(
        key: const ValueKey('desempenho-loading'),
        liveRegion: true,
        label: context.t('common.loading'),
        excludeSemantics: true,
        child: _buildDashboard(theme, loading: true),
      );
    }
    return _buildDashboard(theme, loading: false);
  }

  Widget _buildDashboard(ThemeData theme, {required bool loading}) {
    return LayoutBuilder(
      builder: (BuildContext context, BoxConstraints constraints) {
        final bool compact = SixWebPageInsets.contentWidth(context, constraints) < 1180;
        final results = loading
            ? const SixWebLoadingBlock(height: 208)
            : _buildResultados(theme);
        final goals = loading
            ? const SixWebLoadingBlock(height: 208)
            : _buildMetas(theme);
        return SixWebPageScrollArea(child: SingleChildScrollView(
          padding: SixWebPageShell.scrollPadding,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              if (!loading)
                _buildFilters(theme, compact)
              else if (MediaQuery.disableAnimationsOf(context))
                SixWebLoadingBlock(height: compact ? 128 : 80)
              else
                SixVisualAssetShimmer(height: compact ? 128 : 80),
              SixWebPageShell.sectionGap,
              _buildKpis(theme, compact, loading: loading),
              SixWebPageShell.sectionGap,
              if (compact) ...<Widget>[
                results,
                SixWebPageShell.sectionGap,
                goals,
              ] else
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Expanded(flex: 7, child: results),
                    SixWebPageShell.columnGap,
                    Expanded(flex: 4, child: goals),
                  ],
                ),
            ],
          ),
        ));
      },
    );
  }

  Widget _buildFilters(ThemeData theme, bool compact) {
    return _InfoCard(
      child: Wrap(
        spacing: 10,
        runSpacing: 10,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: <Widget>[
          _periodChip(theme, 'Mês atual', _isCurrentMonth(), () {
            final DateTime now =
                context.read<LocaleSettingsProvider>().calendarNow;
            _setPeriod(DateTime(now.year, now.month), now);
          }),
          _periodChip(theme, 'Últimos 30 dias', _isLastThirtyDays(), () {
            final DateTime now =
                context.read<LocaleSettingsProvider>().calendarNow;
            _setPeriod(now.subtract(const Duration(days: 29)), now);
          }),
          _periodChip(theme, 'Hoje', _isToday(), () {
            final DateTime now =
                context.read<LocaleSettingsProvider>().calendarNow;
            _setPeriod(now, now);
          }),
          SixWebMultiSelectField(
            width: compact ? 260 : 300,
            icon: Icons.badge_outlined,
            label: context.t('performance.mobile.participant'),
            value: _selectedParticipantName,
            options: [
              for (final p in _participantesVisiveis)
                if (p.idUnicoPessoal.trim().isNotEmpty)
                  SixWebMultiSelectOption(
                    value: p.idUnicoPessoal.trim(),
                    label: p.displayName,
                    subtitle: p.email,
                  ),
            ],
            selectedValues: _selecionados,
            allLabel: context.t('performance.mobile.allParticipants'),
            searchHint: context.t('performance.mobile.searchParticipant'),
            emptyLabel: context.t('performance.mobile.noParticipant'),
            onChanged: (ids) {
              setState(() => _selecionados = ids);
              _load();
            },
          ),
          _situacaoChip(
            theme,
            'Ativos',
            _SituacaoParticipante.ativos,
            _totalAtivos,
          ),
          _situacaoChip(
            theme,
            'Não ativos',
            _SituacaoParticipante.inativos,
            _totalInativos,
          ),
          _situacaoChip(
            theme,
            'Ambos',
            _SituacaoParticipante.todos,
            _participantes.length,
          ),
          OutlinedButton.icon(
            onPressed: _load,
            icon: const Icon(Icons.event_repeat_rounded, size: 18),
            label: Text(
              '${context.read<LocaleSettingsProvider>().formatDate(_inicio)} até ${context.read<LocaleSettingsProvider>().formatDate(_fim)}',
            ),
            style: _outlinedCtaStyle(),
          ),
        ],
      ),
    );
  }

  Widget _periodChip(
    ThemeData theme,
    String label,
    bool selected,
    VoidCallback onTap,
  ) {
    final WebThemeTokens tokens = WebThemeTokens.of(context);
    return ChoiceChip(
      selected: selected,
      label: Text(label),
      selectedColor: tokens.selectedBackground,
      backgroundColor: tokens.cardBackground,
      labelStyle: TextStyle(
        color: selected ? tokens.primaryText : tokens.secondaryText,
        fontWeight: FontWeight.w800,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(999),
        side: BorderSide(
          color: selected ? tokens.selectedBorder : tokens.cardBorder,
        ),
      ),
      onSelected: (_) => onTap(),
    );
  }

  Widget _situacaoChip(
    ThemeData theme,
    String label,
    _SituacaoParticipante value,
    int total,
  ) {
    final WebThemeTokens tokens = WebThemeTokens.of(context);
    final bool selected = _situacao == value;
    return ChoiceChip(
      selected: selected,
      label: Text('$label ($total)'),
      selectedColor: tokens.selectedBackground,
      backgroundColor: tokens.cardBackground,
      labelStyle: TextStyle(
        color: selected ? tokens.primaryText : tokens.secondaryText,
        fontWeight: FontWeight.w800,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(999),
        side: BorderSide(
          color: selected ? tokens.selectedBorder : tokens.cardBorder,
        ),
      ),
      onSelected: (_) {
        if (_situacao == value) return;
        setState(() => _situacao = value);
        _load();
      },
    );
  }

  Widget _buildKpis(ThemeData theme, bool compact, {required bool loading}) {
    final List<_KpiData> items = <_KpiData>[
      _KpiData(
        'Score médio',
        '${_resumo.scoreMedio.toStringAsFixed(0)}%',
        'Média ponderada das metas',
        Icons.speed_rounded,
      ),
      _KpiData(
        'Metas batidas',
        '${_resumo.metasBatidas}/${_resumo.totalMetas}',
        'Dentro do período filtrado',
        Icons.emoji_events_outlined,
      ),
      _KpiData(
        'Vendas',
        context.read<LocaleSettingsProvider>().formatCurrency(_resumo.valorTotalVendido),
        '${_resumo.quantidadeVendas} operações no período',
        Icons.point_of_sale_rounded,
      ),
      _KpiData(
        'Atendimentos',
        _resumo.quantidadeAtendimentos.toString(),
        'Assistências técnicas no período',
        Icons.build_circle_outlined,
      ),
    ];

    return GridView.builder(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      itemCount: items.length,
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: compact ? 2 : 4,
        crossAxisSpacing: SixWebPageShell.sectionSpacing,
        mainAxisSpacing: SixWebPageShell.sectionSpacing,
        mainAxisExtent: 112,
      ),
      itemBuilder: (context, index) => loading
          ? const SixWebLoadingBlock(height: 112)
          : _KpiCard(data: items[index]),
    );
  }

  Widget _buildResultados(ThemeData theme) {
    final resultados = _resultadosVisiveis;
    return _InfoCard(
      title: 'Meta x realizado',
      subtitle: 'Resultado calculado automaticamente pelo período selecionado.',
      action: IconButton(
        onPressed: _load,
        icon: const Icon(Icons.refresh_rounded),
        tooltip: context.t('interface.atualizar', fallback: 'Atualizar'),
        style: _iconActionStyle(),
      ),
      child:
          resultados.isEmpty
              ? const _EmptyState(
                icon: Icons.flag_outlined,
                title: 'Nenhuma meta ativa para exibir',
                subtitle:
                    'Ajuste o filtro de participantes ou cadastre uma nova meta.',
              )
              : Column(
                children: resultados
                    .map((item) => _resultTile(theme, item))
                    .toList(growable: false),
              ),
    );
  }

  Widget _resultTile(ThemeData theme, DesempenhoColaboradorItemModel item) {
    final WebThemeTokens tokens = WebThemeTokens.of(context);
    final DesempenhoIndicadorOption indicador = indicadorPorCodigo(
      item.indicador,
    );
    final Color color = _statusColor(item.status, tokens);
    final double progress =
        (item.percentualAtingido / 100).clamp(0.0, 1.0).toDouble();

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: tokens.surfaceMuted,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: tokens.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  item.nomeColaborador.isEmpty
                      ? 'Participante'
                      : item.nomeColaborador,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleSmall?.copyWith(
                    color: tokens.primaryText,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              _StatusPill(label: _statusLabel(item.status), color: color),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            indicador.label,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: tokens.secondaryText,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              minHeight: 9,
              value: progress,
              backgroundColor: tokens.cardBorder,
              valueColor: AlwaysStoppedAnimation<Color>(color),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  '${_formatValue(item.valorRealizado, indicador)} de ${_formatValue(item.valorAlvo, indicador)}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    color: tokens.primaryText,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              Text(
                '${item.percentualAtingido.toStringAsFixed(0)}%',
                style: TextStyle(color: color, fontWeight: FontWeight.w900),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMetas(ThemeData theme) {
    final metas = _metasVisiveis;
    return _InfoCard(
      title: 'Metas cadastradas',
      subtitle: 'Participantes filtrados por situação sem alterar o cálculo.',
      action: IconButton(
        onPressed: _saving ? null : () => _openGoalForm(),
        icon: const Icon(Icons.add_rounded),
        tooltip: context.t('interface.novaMeta', fallback: 'Nova meta'),
        style: _iconActionStyle(),
      ),
      child:
          metas.isEmpty
              ? const _EmptyState(
                icon: Icons.playlist_add_check_rounded,
                title: 'Sem metas cadastradas',
                subtitle: 'Crie metas para os participantes exibidos.',
              )
              : Column(
                children: metas
                    .map((meta) => _metaTile(theme, meta))
                    .toList(growable: false),
              ),
    );
  }

  Widget _metaTile(ThemeData theme, MetaColaboradorModel meta) {
    final WebThemeTokens tokens = WebThemeTokens.of(context);
    final DesempenhoIndicadorOption indicador = indicadorPorCodigo(
      meta.indicador,
    );
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => _openGoalForm(meta: meta),
        child: Container(
          margin: const EdgeInsets.only(bottom: 10),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            color: tokens.surfaceMuted,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: tokens.cardBorder),
          ),
          child: Row(
            children: <Widget>[
              Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  color: tokens.info.withValues(alpha: 0.10),
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Icon(Icons.flag_outlined, color: Theme.of(context).colorScheme.primary, size: 20,),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      meta.nomeColaborador.isEmpty
                          ? 'Participante'
                          : meta.nomeColaborador,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodyLarge?.copyWith(
                        color: tokens.primaryText,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      '${indicador.label} • ${_formatPeriod(meta.dataInicio, meta.dataFim)}',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: tokens.secondaryText,
                      ),
                    ),
                  ],
                ),
              ),
              Icon(Icons.edit_outlined, size: 18, color: tokens.secondaryText),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _openGoalForm({MetaColaboradorModel? meta}) async {
    final participantes = _participantesVisiveis;
    if (participantes.isEmpty) {
      _showSnack('Não há participantes para o filtro selecionado.');
      return;
    }

    final WebThemeTokens pageTokens = WebThemeTokens.of(context);
    final Map<String, dynamic>? payload =
        await showSixWebDialog<Map<String, dynamic>>(
          context: context,
          barrierColor: pageTokens.workspaceBackground.withValues(
            alpha:
                Theme.of(context).brightness == Brightness.dark ? 0.70 : 0.42,
          ),
          builder: (BuildContext context) {
            final WebThemeTokens tokens = WebThemeTokens.of(context);
            return Dialog(
              backgroundColor: tokens.surfaceElevated,
              surfaceTintColor: Colors.transparent,
              insetPadding: const EdgeInsets.all(24),
              clipBehavior: Clip.antiAlias,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(28),
                side: BorderSide(color: tokens.cardBorder),
              ),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 620),
                child: _GoalForm(
                  participantes: participantes,
                  inicioPadrao: _inicio,
                  fimPadrao: _fim,
                  meta: meta,
                ),
              ),
            );
          },
        );

    if (payload == null) return;
    await _saveGoal(meta, payload);
  }

  Future<void> _saveGoal(
    MetaColaboradorModel? meta,
    Map<String, dynamic> payload,
  ) async {
    setState(() => _saving = true);
    try {
      if (meta == null) {
        await _api.criarMeta(payload);
      } else {
        await _api.editarMeta(meta.id, payload);
      }
      await _load();
      if (!mounted) return;
      _showSnack(meta == null ? 'Meta cadastrada.' : 'Meta atualizada.');
    } catch (error) {
      if (!mounted) return;
      _showSnack('Não foi possível salvar a meta: $error');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _setPeriod(DateTime inicio, DateTime fim) {
    setState(() {
      _inicio = DateTime(inicio.year, inicio.month, inicio.day);
      _fim = DateTime(fim.year, fim.month, fim.day);
    });
    _load();
  }

  bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  bool _isCurrentMonth() {
    final DateTime now = context.read<LocaleSettingsProvider>().calendarNow;
    return _sameDay(_inicio, DateTime(now.year, now.month)) &&
        _sameDay(_fim, DateTime(now.year, now.month, now.day));
  }

  bool _isLastThirtyDays() {
    final DateTime now = context.read<LocaleSettingsProvider>().calendarNow;
    return _sameDay(_inicio, now.subtract(const Duration(days: 29))) &&
        _sameDay(_fim, now);
  }

  bool _isToday() {
    final DateTime now = context.read<LocaleSettingsProvider>().calendarNow;
    return _sameDay(_inicio, now) && _sameDay(_fim, now);
  }

  String get _selectedParticipantName {
    if (_selecionados.isEmpty) {
      return context.t(switch (_situacao) {
        _SituacaoParticipante.ativos => 'performance.mobile.allActive',
        _SituacaoParticipante.inativos => 'performance.mobile.allInactive',
        _SituacaoParticipante.todos => 'performance.mobile.allParticipants',
      });
    }
    if (_selecionados.length == 1) {
      return _participantes
          .firstWhere((p) => p.idUnicoPessoal.trim() == _selecionados.single)
          .displayName;
    }
    return context
        .t('agenda.web.selectedCount')
        .replaceAll('{count}', '${_selecionados.length}');
  }

  String _formatValue(double value, DesempenhoIndicadorOption indicador) {
    if (indicador.valorMonetario) return context.read<LocaleSettingsProvider>().formatCurrency(value);
    return value.toStringAsFixed(value.truncateToDouble() == value ? 0 : 1);
  }

  String _formatPeriod(DateTime? inicio, DateTime? fim) {
    if (inicio == null || fim == null) return 'sem período';
    return '${context.read<LocaleSettingsProvider>().formatDate(inicio)} a ${context.read<LocaleSettingsProvider>().formatDate(fim)}';
  }

  String _statusLabel(String status) {
    switch (status) {
      case 'ACIMA_DA_META':
        return 'Acima da meta';
      case 'EM_PROGRESSO':
        return 'Em progresso';
      case 'EM_RISCO':
        return 'Em risco';
      case 'CRITICO':
        return 'Crítico';
      default:
        return status.isEmpty ? 'Sem status' : status;
    }
  }

  Color _statusColor(String status, WebThemeTokens tokens) {
    switch (status) {
      case 'ACIMA_DA_META':
        return tokens.success;
      case 'EM_PROGRESSO':
        return tokens.info;
      case 'EM_RISCO':
        return tokens.warning;
      case 'CRITICO':
        return tokens.danger;
      default:
        return tokens.statusNeutral;
    }
  }

  void _showSnack(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
    );
  }

  ButtonStyle _outlinedCtaStyle() => SixWebActionStyles.secondary(context);

  ButtonStyle _filledCtaStyle() => SixWebActionStyles.primary(context);

  ButtonStyle _iconActionStyle() => SixWebActionStyles.icon(context);
}

class _GoalForm extends StatefulWidget {
  const _GoalForm({
    required this.participantes,
    required this.inicioPadrao,
    required this.fimPadrao,
    this.meta,
  });

  final List<ColaboradorUsuarioResumo> participantes;
  final DateTime inicioPadrao;
  final DateTime fimPadrao;
  final MetaColaboradorModel? meta;

  @override
  State<_GoalForm> createState() => _GoalFormState();
}

class _GoalFormState extends State<_GoalForm> {
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();
  late ColaboradorUsuarioResumo _participante;
  late String _indicador;
  late String _status;
  late TextEditingController _valorController;
  late TextEditingController _pesoController;
  late TextEditingController _inicioController;
  late TextEditingController _fimController;

  @override
  void initState() {
    super.initState();
    _participante = widget.participantes.firstWhere(
      (item) => item.idUnicoPessoal == widget.meta?.idColaborador,
      orElse: () => widget.participantes.first,
    );
    _indicador = widget.meta?.indicador ?? desempenhoIndicadores.first.codigo;
    _status = widget.meta?.status ?? 'ATIVA';
    _valorController = TextEditingController(
      text: widget.meta == null ? '' : _decimalToPt(widget.meta!.valorAlvo),
    );
    _pesoController = TextEditingController(
      text: widget.meta == null ? '1' : _decimalToPt(widget.meta!.peso),
    );
    _inicioController = TextEditingController(
      text: _formatDate(widget.meta?.dataInicio ?? widget.inicioPadrao),
    );
    _fimController = TextEditingController(
      text: _formatDate(widget.meta?.dataFim ?? widget.fimPadrao),
    );
  }

  @override
  void dispose() {
    _valorController.dispose();
    _pesoController.dispose();
    _inicioController.dispose();
    _fimController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tokens = WebThemeTokens.of(context);
    return Padding(
      padding: const EdgeInsets.all(18),
      child: Form(
        key: _formKey,
        child: SixWebModalBody(
          title: Text(
                      widget.meta == null ? 'Nova meta' : 'Editar meta',
                      style: theme.textTheme.titleLarge?.copyWith(
                        color: tokens.primaryText,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
          onClose: () => Navigator.of(context).maybePop(),
          body: SingleChildScrollView(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
              const SizedBox(height: 14),
              _SelectorButton(
                icon: Icons.badge_outlined,
                label: _participante.displayName,
                onTap: _selectParticipant,
              ),
              const SizedBox(height: 14),
              Text(
                context.t('interface.indicador', fallback: 'Indicador'),
                style: theme.textTheme.titleSmall?.copyWith(
                  color: tokens.primaryText,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 8),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: desempenhoIndicadores
                    .map((option) {
                      return ChoiceChip(
                        selected: _indicador == option.codigo,
                        label: Text(option.label),
                        selectedColor: tokens.selectedBackground,
                        backgroundColor: tokens.cardBackground,
                        labelStyle: TextStyle(
                          color:
                              _indicador == option.codigo
                                  ? tokens.primaryText
                                  : tokens.secondaryText,
                          fontWeight: FontWeight.w800,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(999),
                          side: BorderSide(
                            color:
                                _indicador == option.codigo
                                    ? tokens.selectedBorder
                                    : tokens.cardBorder,
                          ),
                        ),
                        onSelected:
                            (_) => setState(() => _indicador = option.codigo),
                      );
                    })
                    .toList(growable: false),
              ),
              const SizedBox(height: 14),
              Row(
                children: <Widget>[
                  Expanded(
                    child: TextFormField(
                      inputFormatters: [const LimiteEntrada(LimiteEntrada.valor)],
                      controller: _valorController,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: _inputDecoration(labelText: context.t('interface.valorAlvo', fallback: 'Valor alvo')),
                      validator: _validatePositiveNumber,
                    ),
                  ),
                  const SizedBox(width: 10),
                  SizedBox(
                    width: 120,
                    child: TextFormField(
                      inputFormatters: [const LimiteEntrada(10)],
                      controller: _pesoController,
                      keyboardType: const TextInputType.numberWithOptions(
                        decimal: true,
                      ),
                      decoration: _inputDecoration(labelText: context.t('interface.peso', fallback: 'Peso')),
                      validator: _validatePositiveNumber,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Row(
                children: <Widget>[
                  Expanded(
                    child: TextFormField(
                      inputFormatters: [const LimiteEntrada(LimiteEntrada.data)],
                      controller: _inicioController,
                      decoration: _inputDecoration(
                        labelText: context.t('interface.inicio', fallback: 'Início'),
                        hintText: context.read<LocaleSettingsProvider>().dateFormat,
                      ),
                      validator: _validateDate,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: TextFormField(
                      inputFormatters: [const LimiteEntrada(LimiteEntrada.data)],
                      controller: _fimController,
                      decoration: _inputDecoration(
                        labelText: context.t('interface.fim', fallback: 'Fim'),
                        hintText: context.read<LocaleSettingsProvider>().dateFormat,
                      ),
                      validator: _validateDate,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 14),
              Wrap(
                spacing: 8,
                children: <String>['ATIVA', 'PAUSADA', 'ENCERRADA']
                    .map((status) {
                      return ChoiceChip(
                        selected: _status == status,
                        label: Text(_statusText(status)),
                        selectedColor: tokens.selectedBackground,
                        backgroundColor: tokens.cardBackground,
                        labelStyle: TextStyle(
                          color:
                              _status == status
                                  ? tokens.primaryText
                                  : tokens.secondaryText,
                          fontWeight: FontWeight.w800,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(999),
                          side: BorderSide(
                            color:
                                _status == status
                                    ? tokens.selectedBorder
                                    : tokens.cardBorder,
                          ),
                        ),
                        onSelected: (_) => setState(() => _status = status),
                      );
                    })
                    .toList(growable: false),
              ),
              const SizedBox(height: 18),
              SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: _submit,
                  icon: const Icon(Icons.check_rounded),
                  label: Text(
                    widget.meta == null ? 'Cadastrar meta' : 'Salvar meta',
                  ),
                  style: SixWebActionStyles.primary(context),
                ),
              ),
            ],
          ),
        ),
        ),
      ),
    );
  }

  Future<void> _selectParticipant() async {
    final WebThemeTokens pageTokens = WebThemeTokens.of(context);
    final String? selected = await showSixWebDialog<String>(
      context: context,
      barrierColor: pageTokens.workspaceBackground.withValues(
        alpha: Theme.of(context).brightness == Brightness.dark ? 0.70 : 0.42,
      ),
      builder: (BuildContext context) {
        final WebThemeTokens tokens = WebThemeTokens.of(context);
        return Dialog(
          backgroundColor: tokens.surfaceElevated,
          surfaceTintColor: Colors.transparent,
          insetPadding: const EdgeInsets.all(24),
          clipBehavior: Clip.antiAlias,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(26),
            side: BorderSide(color: tokens.cardBorder),
          ),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 560, maxHeight: 620),
            child: _ParticipantSelectorDialog(
              participantes: widget.participantes,
              selectedId: _participante.idUnicoPessoal,
            ),
          ),
        );
      },
    );
    if (selected == null || !mounted) return;
    setState(() {
      _participante = widget.participantes.firstWhere(
        (item) => item.idUnicoPessoal == selected,
        orElse: () => _participante,
      );
    });
  }

  InputDecoration _inputDecoration({
    required String labelText,
    String? hintText,
  }) {
    final WebThemeTokens tokens = WebThemeTokens.of(context);
    return InputDecoration(
      labelText: labelText,
      hintText: hintText,
      filled: true,
      fillColor: tokens.inputBackground,
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: tokens.cardBorder),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: tokens.selectedBorder, width: 1.4),
      ),
      errorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: tokens.danger),
      ),
      focusedErrorBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: tokens.danger, width: 1.4),
      ),
    );
  }

  void _submit() {
    if (!(_formKey.currentState?.validate() ?? false)) return;
    final DateTime inicio = _parseDate(_inicioController.text)!;
    final DateTime fim = _parseDate(_fimController.text)!;
    if (fim.isBefore(inicio)) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(context.t('interface.aDataFinalNaoPodeSerMenorQueA', fallback: 'A data final não pode ser menor que a inicial.')),
        ),
      );
      return;
    }
    final indicador = indicadorPorCodigo(_indicador);
    Navigator.of(context).pop(<String, dynamic>{
      'idColaborador': _participante.idUnicoPessoal,
      'nomeColaborador': _participante.displayName,
      'tipoMeta': indicador.tipoMeta,
      'indicador': indicador.codigo,
      'valorAlvo': _parseNumber(_valorController.text),
      'peso': _parseNumber(_pesoController.text),
      'dataInicio': _formatApiDate(inicio),
      'dataFim': _formatApiDate(fim),
      'status': _status,
    });
  }

  String? _validatePositiveNumber(String? value) {
    if (_parseNumber(value ?? '') <= 0) {
      return 'Informe um valor maior que zero';
    }
    return null;
  }

  String? _validateDate(String? value) {
    if (_parseDate(value ?? '') == null) return 'Use ${context.read<LocaleSettingsProvider>().dateFormat}';
    return null;
  }

  DateTime? _parseDate(String value) =>
      DateFormat(context.read<LocaleSettingsProvider>().dateFormat).tryParseStrict(value.trim());

  double _parseNumber(String value) =>
      context.read<LocaleSettingsProvider>().tryParseAmount(value) ?? 0;

  String _decimalToPt(double value) =>
      context.read<LocaleSettingsProvider>().editableNumber(value);

  String _formatDate(DateTime value) =>
      context.read<LocaleSettingsProvider>().formatDate(value);

  String _formatApiDate(DateTime value) =>
      '${value.year}-${value.month.toString().padLeft(2, '0')}-${value.day.toString().padLeft(2, '0')}';

  String _statusText(String status) {
    switch (status) {
      case 'PAUSADA':
        return 'Pausada';
      case 'ENCERRADA':
        return 'Encerrada';
      default:
        return 'Ativa';
    }
  }
}

class _ParticipantSelectorDialog extends StatelessWidget {
  const _ParticipantSelectorDialog({
    required this.participantes,
    required this.selectedId,
  });

  final List<ColaboradorUsuarioResumo> participantes;
  final String? selectedId;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tokens = WebThemeTokens.of(context);
    return Padding(
      padding: const EdgeInsets.all(18),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Text(
                  context.t('interface.selecionarParticipante', fallback: 'Selecionar participante'),
                  style: theme.textTheme.titleLarge?.copyWith(
                    color: tokens.primaryText,
                    fontWeight: FontWeight.w900,
                  ),
                ),
              ),
              IconButton(
                tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
                onPressed: () => Navigator.of(context).pop(),
                icon: const Icon(Icons.close_rounded),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Flexible(
            child: ListView.builder(
              shrinkWrap: true,
              itemCount: participantes.length,
              itemBuilder: (BuildContext context, int index) {
                final item = participantes[index];
                return _SelectorTile(
                  title: item.displayName,
                  subtitle:
                      item.email.isEmpty
                          ? _statusParticipante(item)
                          : '${item.email} • ${_statusParticipante(item)}',
                  selected: item.idUnicoPessoal == selectedId,
                  icon:
                      item.ativo ? Icons.badge_outlined : Icons.block_outlined,
                  onTap: () => Navigator.of(context).pop(item.idUnicoPessoal),
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  String _statusParticipante(ColaboradorUsuarioResumo item) {
    if (item.ativo) return 'Ativo';
    if (item.status.trim().isNotEmpty) return item.status;
    return 'Não ativo';
  }
}

class _InfoCard extends StatelessWidget {
  const _InfoCard({
    required this.child,
    this.title,
    this.subtitle,
    this.action,
    this.maxWidth,
  });

  final String? title;
  final String? subtitle;
  final Widget? action;
  final Widget child;
  final double? maxWidth;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tokens = WebThemeTokens.of(context);
    final Widget card = Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: tokens.cardBackground,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: tokens.cardBorder),
        boxShadow: const <BoxShadow>[
          BoxShadow(
            color: Color(0x0F0B1F3A),
            blurRadius: 18,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          if (title != null) ...<Widget>[
            Row(
              children: <Widget>[
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        title!,
                        style: theme.textTheme.titleMedium?.copyWith(
                          color: tokens.primaryText,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      if (subtitle != null) ...<Widget>[
                        const SizedBox(height: 4),
                        Text(
                          subtitle!,
                          style: theme.textTheme.bodyMedium?.copyWith(
                            color: tokens.secondaryText,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                if (action != null) action!,
              ],
            ),
            const SizedBox(height: 14),
          ],
          child,
        ],
      ),
    );
    if (maxWidth == null) return card;
    return ConstrainedBox(
      constraints: BoxConstraints(maxWidth: maxWidth!),
      child: card,
    );
  }
}

class _KpiData {
  const _KpiData(this.title, this.value, this.subtitle, this.icon);
  final String title;
  final String value;
  final String subtitle;
  final IconData icon;
}

class _KpiCard extends StatelessWidget {
  const _KpiCard({required this.data});
  final _KpiData data;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tokens = WebThemeTokens.of(context);
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: tokens.cardBackground,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: tokens.cardBorder),
        boxShadow: const <BoxShadow>[
          BoxShadow(
            color: Color(0x0F0B1F3A),
            blurRadius: 16,
            offset: Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        children: <Widget>[
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: tokens.info.withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Icon(data.icon, color: Theme.of(context).colorScheme.primary,),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                Text(
                  data.title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: tokens.secondaryText,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  data.value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleLarge?.copyWith(
                    color: tokens.primaryText,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  data.subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: tokens.secondaryText,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SelectorButton extends StatelessWidget {
  const _SelectorButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });
  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: WebThemeTokens.of(context).inputBackground,
      borderRadius: BorderRadius.circular(16),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: onTap,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: WebThemeTokens.of(context).cardBorder),
          ),
          child: Row(
            children: <Widget>[
              Icon(icon, color: WebThemeTokens.of(context).info, size: 20),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: WebThemeTokens.of(context).primaryText,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              Icon(
                Icons.keyboard_arrow_down_rounded,
                color: WebThemeTokens.of(context).secondaryText,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SelectorTile extends StatelessWidget {
  const _SelectorTile({
    required this.title,
    required this.subtitle,
    required this.selected,
    required this.icon,
    required this.onTap,
  });

  final String title;
  final String subtitle;
  final bool selected;
  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tokens = WebThemeTokens.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: selected ? tokens.selectedBackground : tokens.cardBackground,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(
                color: selected ? tokens.selectedBorder : tokens.cardBorder,
              ),
            ),
            child: Row(
              children: <Widget>[
                Icon(
                  icon,
                  color: selected ? Theme.of(context).colorScheme.primary : tokens.secondaryText,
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
                        style: TextStyle(
                          color: tokens.primaryText,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: tokens.secondaryText,
                        ),
                      ),
                    ],
                  ),
                ),
                if (selected)
                  Icon(Icons.check_circle_rounded, color: Theme.of(context).colorScheme.primary,),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _StatusPill extends StatelessWidget {
  const _StatusPill({required this.label, required this.color});
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.11),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Text(
        label,
        style: TextStyle(
          color: color,
          fontSize: 11,
          fontWeight: FontWeight.w900,
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState({
    required this.icon,
    required this.title,
    required this.subtitle,
  });
  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tokens = WebThemeTokens.of(context);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: tokens.surfaceMuted,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: tokens.cardBorder),
      ),
      child: Column(
        children: <Widget>[
          Icon(icon, color: tokens.secondaryText),
          const SizedBox(height: 8),
          Text(
            title,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: tokens.primaryText,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium?.copyWith(
              color: tokens.secondaryText,
            ),
          ),
        ],
      ),
    );
  }
}

extension _ParticipanteDisplayName on ColaboradorUsuarioResumo {
  String get displayName {
    if (nomeDeGuerra.trim().isNotEmpty) return nomeDeGuerra.trim();
    if (nome.trim().isNotEmpty) return nome.trim();
    if (email.trim().isNotEmpty) return email.trim();
    return 'Participante';
  }
}
