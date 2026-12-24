import 'cash_today_web.dart';
import 'package:sixpos/presentation/components/today_actions.dart';
import '../../screens/operational_procedures_web_content.dart';
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:provider/provider.dart';
import 'package:sixpos/data/models/operational_procedure_persistence_models.dart';
import 'package:sixpos/data/models/workspace_home_model.dart';
import 'package:sixpos/data/models/workspace_home_insights.dart';
import 'package:sixpos/l10n/six_i18n.dart';
import 'package:sixpos/providers/locale_settings_provider.dart';
import 'package:sixpos/providers/workspace_home_provider.dart';
import '../../theme/web_theme_tokens.dart';
import '../six_backend_loading.dart';
import '../procedure_completion_ring.dart';
import '../today_visuals.dart';

class WorkspaceTodayWeb extends StatelessWidget {
  const WorkspaceTodayWeb({
    super.key,
    required this.provider,
    required this.companyName,
    this.onMetric,
    this.viewSwitch,
    required this.onOpen,
  });
  final Widget? viewSwitch;
  final WorkspaceHomeProvider provider;
  final String companyName;
  final void Function(WorkspaceHomeSection, String)? onMetric;
  final ValueChanged<WorkspaceHomeSection> onOpen;

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: provider,
    builder:
        (context, _) => Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            LayoutBuilder(
              builder: (context, box) {
                final wide =
                    box.maxWidth >= MediaQuery.textScalerOf(context).scale(820);
                return Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                context.t('homeToday.title'),
                                style: Theme.of(context).textTheme.headlineSmall
                                    ?.copyWith(fontWeight: FontWeight.w700),
                              ),
                              Text(
                                '${context.t('homeToday.company')}: $companyName',
                                style: Theme.of(context).textTheme.titleSmall,
                              ),
                              const SizedBox(height: 6),
                              Text(context.t('homeToday.subtitle')),
                            ],
                          ),
                        ),
                        if (wide && viewSwitch != null) viewSwitch!,
                        IconButton(
                          tooltip: context.t('cashDay.privacy'),
                          onPressed: provider.privacy,
                          icon: Icon(
                            provider.hidden
                                ? Icons.visibility_off_outlined
                                : Icons.visibility_outlined,
                          ),
                        ),
                        IconButton(
                          tooltip: context.t('homeToday.refresh'),
                          onPressed: provider.loading ? null : provider.reload,
                          icon: const Icon(Icons.refresh_rounded),
                        ),
                      ],
                    ),
                    if (!wide && viewSwitch != null)
                      SingleChildScrollView(
                        scrollDirection: Axis.horizontal,
                        child: viewSwitch!,
                      ),
                  ],
                );
              },
            ),
            const SizedBox(height: 18),
            LayoutBuilder(
              builder: (context, constraints) {
                final columns =
                    constraints.maxWidth >= 1100
                        ? 3
                        : constraints.maxWidth >= 650
                        ? 2
                        : 1;
                final summary = provider.procedureSummary(
                  Localizations.localeOf(context).toLanguageTag(),
                );
                return _TodayGrid(
                  columns: columns,
                  children: [
                    for (final section in todayDisplayOrder)
                      if (provider.block(section).data == null ||
                          provider.block(section).available(section))
                        _TodayCard(
                          provider: provider,
                          key: ValueKey(section),
                          onMetric:
                              onMetric == null
                                  ? null
                                  : (key) => onMetric!(section, key),
                          section: section,
                          state: provider.block(section),
                          onReload:
                              provider.loading
                                  ? null
                                  : () => provider.reloadSection(section),
                          onOpen: () => onOpen(section),
                        ),
                    if (summary != null)
                      _ProcedureSummaryCard(
                        key: const ValueKey('today-procedures'),
                        summary: summary,
                        onReload: provider.reloadProcedureSummary,
                      ),
                  ],
                );
              },
            ),
          ],
        ),
  );
}

class _TodayGrid extends MultiChildRenderObjectWidget {
  const _TodayGrid({required this.columns, required super.children});

  final int columns;

  @override
  _RenderTodayGrid createRenderObject(BuildContext context) =>
      _RenderTodayGrid(columns);

  @override
  void updateRenderObject(BuildContext context, _RenderTodayGrid renderObject) {
    renderObject.columns = columns;
  }
}

class _TodayParentData extends ContainerBoxParentData<RenderBox> {}

class _RenderTodayGrid extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, _TodayParentData>,
        RenderBoxContainerDefaultsMixin<RenderBox, _TodayParentData> {
  _RenderTodayGrid(this._columns);

  int _columns;
  set columns(int value) {
    if (_columns == value) return;
    _columns = value;
    markNeedsLayout();
  }

  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! _TodayParentData) {
      child.parentData = _TodayParentData();
    }
  }

  @override
  void performLayout() {
    const gap = 16.0;
    final width = (constraints.maxWidth - gap * (_columns - 1)) / _columns;
    final measure = BoxConstraints.tightFor(width: width);
    final cards = getChildrenAsList();
    // Measure actual content, including wrapped translations and loading states.
    var height = 0.0;
    for (final card in cards) {
      card.layout(measure, parentUsesSize: true);
      if (card.size.height > height) height = card.size.height;
    }
    // Keep height loose so asynchronous content can invalidate the whole grid.
    final cell = measure.copyWith(maxHeight: height);
    for (var i = 0; i < cards.length; i++) {
      final card = cards[i];
      card.layout(cell, parentUsesSize: true);
      final data = card.parentData! as _TodayParentData;
      data.offset = Offset(
        (i % _columns) * (width + gap),
        (i ~/ _columns) * (height + gap),
      );
    }
    final rows = (cards.length + _columns - 1) ~/ _columns;
    size = constraints.constrain(
      Size(constraints.maxWidth, rows == 0 ? 0 : rows * (height + gap) - gap),
    );
  }

  @override
  void paint(PaintingContext context, Offset offset) =>
      defaultPaint(context, offset);

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) =>
      defaultHitTestChildren(result, position: position);
}

// Takes no space during measurement and fills spare height in the final pass.
class _CardGap extends StatelessWidget {
  const _CardGap();

  @override
  Widget build(BuildContext context) => const Flexible(child: Align());
}

class _TodayCard extends StatefulWidget {
  final WorkspaceHomeProvider provider;
  const _TodayCard({
    required this.provider,
    super.key,
    required this.section,
    required this.state,
    required this.onMetric,
    required this.onReload,
    required this.onOpen,
  });
  final WorkspaceHomeSection section;
  final WorkspaceHomeBlock state;
  final VoidCallback? onReload;
  final ValueChanged<String>? onMetric;
  final VoidCallback onOpen;
  @override
  State<_TodayCard> createState() => _TodayCardState();
}

class _TodayCardState extends State<_TodayCard> {
  String _openingTime(
    BuildContext context,
    LocaleSettingsProvider locale,
    WorkspaceHomeModel home,
  ) {
    final opened = locale.dateTimeForDisplay(home.cash.openedAt!);
    final sameDay = DateUtils.isSameDay(opened, home.date);
    return context
        .t(
          sameDay
              ? 'workspaceHome.cash.openedAt'
              : 'workspaceHome.cash.openedAtWithDate',
        )
        .replaceAll('{date}', locale.formatDate(opened))
        .replaceAll('{time}', locale.formatTime(opened));
  }

  bool _hover = false;
  @override
  Widget build(BuildContext context) {
    final tokens = WebThemeTokens.of(context);
    final locale = context.watch<LocaleSettingsProvider>();
    final state = widget.state;
    final section = widget.section;
    final home = state.data;
    if (section == WorkspaceHomeSection.cash && home?.cash.dashboard != null) {
      return CashTodayWeb(
        provider: widget.provider,
        onOpen: widget.onOpen,
        onToday: widget.onMetric == null
            ? null
            : () => widget.onMetric!('today'),
      );
    }
    final title = context.t('homeToday.${section.jsonKey}');
    final icon = todayIcon(section);
    final action = switch (section) {
      WorkspaceHomeSection.financial => 'openFinancial',
      WorkspaceHomeSection.technicalServices => 'openServices',
      WorkspaceHomeSection.cash => 'openCash',
      WorkspaceHomeSection.stock => 'openStock',
      WorkspaceHomeSection.reservations => 'openReservations',
    };
    return MouseRegion(
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: Card(
        margin: EdgeInsets.zero,
        color: tokens.cardBackground,
        elevation: _hover ? 5 : 1,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: BorderSide(color: tokens.cardBorder),
        ),
        child: Padding(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Padding(
                      padding: const EdgeInsets.only(top: 5),
                      child: Row(
                        children: [
                          TodayIcon(icon),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              title,
                              style: Theme.of(context).textTheme.titleMedium
                                  ?.copyWith(fontWeight: FontWeight.w700),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  IconButton(
                    tooltip: '${context.t('homeToday.refresh')} · $title',
                    onPressed: state.loading ? null : widget.onReload,
                    icon: const Icon(Icons.refresh_rounded),
                  ),
                ],
              ),
              const SizedBox(height: 6),
              if (home == null && !state.failed)
                SixBackendLoading(
                  title: context.t('homeToday.loading'),
                  subtitle: context.t('homeToday.loadingHint'),
                  animation: SixBackendLoadingAnimation.skeletonPulse,
                  compact: true,
                )
              else if (home != null) ...[
                if (section == WorkspaceHomeSection.cash)
                  Text(
                    context.t(
                      home.cash.open == true
                          ? 'homeToday.cashOpen'
                          : home.cash.open == false
                          ? 'homeToday.cashClosed'
                          : 'homeToday.unknown',
                    ),
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                if (section == WorkspaceHomeSection.cash &&
                    home.cash.open == true) ...[
                  if (home.cash.openedAt != null)
                    Text(
                      _openingTime(context, locale, home),
                      style: TextStyle(color: tokens.secondaryText),
                    ),
                  if (home.cash.responsibleName?.trim().isNotEmpty == true)
                    Text(
                      context
                          .t('workspaceHome.cash.responsible')
                          .replaceAll(
                            '{name}',
                            home.cash.responsibleName!.trim(),
                          ),
                      style: TextStyle(color: tokens.secondaryText),
                    ),
                ],
                for (final (index, metric)
                    in workspaceHomeInsights(section, home).indexed) ...[
                  if (index > 0) Divider(height: 1, color: tokens.divider),
                  TodayMetricAction(
                    metric: metric,
                    onOpen: widget.onMetric,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Text(
                              context.t('homeToday.${metric.key}'),
                              style: TextStyle(color: tokens.secondaryText),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: TweenAnimationBuilder<double>(
                              key: ValueKey(metric.key),
                              tween: Tween<double>(
                                begin: 0,
                                end: metric.value?.toDouble() ?? 0,
                              ),
                              duration:
                                  MediaQuery.disableAnimationsOf(context) ||
                                          MediaQuery.accessibleNavigationOf(
                                            context,
                                          )
                                      ? Duration.zero
                                      : const Duration(milliseconds: 350),
                              builder:
                                  (context, value, _) => Text(
                                    metric.value == null
                                        ? '—'
                                        : metric.money
                                        ? widget.provider.hidden
                                            ? '••••••'
                                            : locale.formatCurrency(value)
                                        : locale.formatInteger(value.round()),
                                    textAlign: TextAlign.end,
                                    style: TextStyle(
                                      fontWeight: FontWeight.w700,
                                      fontSize: 17,
                                      color:
                                          metric.attention &&
                                                  (metric.value ?? 0) > 0
                                              ? tokens.danger
                                              : tokens.primaryText,
                                    ),
                                  ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ],
              if (state.failed) ...[
                const SizedBox(height: 10),
                Text(
                  context.t('homeToday.error'),
                  style: TextStyle(color: tokens.danger),
                ),
                if (home != null)
                  Text(
                    context.t('homeToday.retained'),
                    style: TextStyle(color: tokens.secondaryText),
                  ),
                TextButton.icon(
                  onPressed: state.loading ? null : widget.onReload,
                  icon: const Icon(Icons.refresh),
                  label: Text(context.t('homeToday.retry')),
                ),
              ],
              const _CardGap(),
              if (home != null)
                TodayFooter(
                  loading: state.loading,
                  updated:
                      state.updatedAt == null
                          ? null
                          : locale.formatDateTime(state.updatedAt!),
                  label: context.t('homeToday.$action'),
                  onOpen: widget.onOpen,
                  muted: tokens.mutedText,
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ProcedureSummaryCard extends StatelessWidget {
  const _ProcedureSummaryCard({
    super.key,
    required this.summary,
    required this.onReload,
  });
  final VoidCallback onReload;
  final Future<OperationalProcedureAnalytics> summary;

  @override
  Widget build(BuildContext context) {
    final colors = WebThemeTokens.of(context);
    final locale = context.watch<LocaleSettingsProvider>();
    final theme = Theme.of(context).textTheme;
    return Card(
      margin: EdgeInsets.zero,
      color: colors.cardBackground,
      elevation: 1,
      shape: RoundedRectangleBorder(
        side: BorderSide(color: colors.cardBorder),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: FutureBuilder<OperationalProcedureAnalytics>(
          key: ObjectKey(summary),
          future: summary,
          builder: (context, snapshot) {
            final data = snapshot.data;
            final done = snapshot.connectionState == ConnectionState.done;
            return Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const TodayIcon(Icons.bar_chart_rounded),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            context.t('procedimentos.title'),
                            style: theme.titleMedium?.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Text(
                            context.t(
                              'caixa.operacoes.historyPeriodLast30Days',
                            ),
                            style: theme.bodySmall?.copyWith(
                              color: colors.mutedText,
                            ),
                          ),
                        ],
                      ),
                    ),
                    IconButton(
                      tooltip: context.t('homeToday.refresh'),
                      onPressed: done ? onReload : null,
                      icon: const Icon(Icons.refresh_rounded),
                    ),
                  ],
                ),
                const _CardGap(),
                const SizedBox(height: 16),
                if (!done)
                  SixBackendLoading(
                    title: context.t('homeToday.loading'),
                    subtitle: context.t('homeToday.loadingHint'),
                    compact: true,
                    animation: SixBackendLoadingAnimation.skeletonPulse,
                  )
                else if (snapshot.hasError || data == null)
                  Text(context.t('homeToday.error'))
                else if (data.totalExecutions == 0)
                  Text(context.t('procedimentos.analyticsEmpty'))
                else
                  _metrics(context, data, colors, locale, theme),
                const _CardGap(),
                const Divider(height: 14),
                Align(
                  alignment: Alignment.centerRight,
                  child: TextButton.icon(
                    iconAlignment: IconAlignment.end,
                    onPressed:
                        () => Navigator.of(context).push<void>(
                          MaterialPageRoute<void>(
                            builder:
                                (_) =>
                                    const OperationalProcedureAnalyticsWebScreen(),
                          ),
                        ),
                    icon: const Icon(Icons.arrow_forward_rounded, size: 18),
                    label: Text(context.t('procedimentos.analyticsTitle')),
                  ),
                ),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _metrics(
    BuildContext context,
    OperationalProcedureAnalytics data,
    WebThemeTokens colors,
    LocaleSettingsProvider locale,
    TextTheme theme,
  ) {
    final ring = ProcedureCompletionRing(
      rate: data.completionRate,
      color: colors.info,
      track: colors.cardBorder,
    );
    return Row(
      children: [
        ring,
        const SizedBox(width: 16),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                context.t('procedimentos.analyticsCompletion'),
                style: theme.titleSmall,
              ),
              const SizedBox(height: 6),
              Text(
                '${context.t('procedimentos.analyticsExecutions')} · ${locale.formatInteger(data.totalExecutions)}',
              ),
              Text(
                '${context.t('procedimentos.analyticsNegative')} · ${locale.formatInteger(data.negativeResponses)}',
              ),
              Text(
                '${context.t('procedimentos.analyticsAverageTime')} · ${locale.formatInteger(data.averageDurationSeconds)} s',
              ),
            ],
          ),
        ),
      ],
    );
  }
}
