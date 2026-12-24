import 'cash_today_mobile.dart';
import 'package:sixpos/presentation/components/today_actions.dart';
import '../../screens/operational_procedure_analytics_mobile_screen.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:sixpos/data/models/operational_procedure_persistence_models.dart';
import 'package:sixpos/data/models/workspace_home_model.dart';
import 'package:sixpos/data/models/workspace_home_insights.dart';
import 'package:sixpos/design_system/themes/six_mobile_color_scheme.dart';
import 'package:sixpos/l10n/six_i18n.dart';
import 'package:sixpos/providers/locale_settings_provider.dart';
import 'package:sixpos/providers/workspace_home_provider.dart';
import '../six_backend_loading.dart';
import '../procedure_completion_ring.dart';
import '../workspace_refresh_status.dart';

class WorkspaceTodayMobile extends StatelessWidget {
  const WorkspaceTodayMobile({
    super.key,
    required this.provider,
    required this.companyName,
    this.onMetric,
    required this.onOpen,
    required this.onSale,
    required this.onService,
    required this.onReceive,
  });
  final WorkspaceHomeProvider provider;
  final String companyName;
  final void Function(WorkspaceHomeSection, String)? onMetric;
  final ValueChanged<WorkspaceHomeSection> onOpen;
  final VoidCallback onSale;
  final VoidCallback onService;
  final VoidCallback onReceive;

  @override
  Widget build(BuildContext context) => AnimatedBuilder(
    animation: provider,
    builder: (context, _) {
      final colors = context.sixMobileColors;
      final summary = provider.procedureSummary(
        Localizations.localeOf(context).toLanguageTag(),
      );
      return Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  context.t('homeToday.title'),
                  style: TextStyle(
                    fontSize: 23,
                    fontWeight: FontWeight.w800,
                    color: colors.titleText,
                  ),
                ),
              ),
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
          Text(
            '${context.t('homeToday.company')}: $companyName',
            style: TextStyle(color: colors.mutedText),
          ),
          const SizedBox(height: 12),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: [
              ActionChip(
                avatar: const Icon(Icons.add_shopping_cart, size: 18),
                label: Text(context.t('homeToday.sale')),
                onPressed: onSale,
              ),
              ActionChip(
                avatar: const Icon(Icons.build_outlined, size: 18),
                label: Text(context.t('homeToday.service')),
                onPressed: onService,
              ),
              ActionChip(
                avatar: const Icon(Icons.south_west, size: 18),
                label: Text(context.t('homeToday.receive')),
                onPressed: onReceive,
              ),
            ],
          ),
          const SizedBox(height: 14),
          for (final section in WorkspaceHomeSection.values)
            if (provider.block(section).data == null ||
                provider.block(section).available(section))
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: _MobileBlock(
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
  );
}

class _CardHeader extends StatelessWidget {
  const _CardHeader({
    required this.title,
    required this.onReload,
    this.subtitle,
  });

  final String title;
  final String? subtitle;
  final VoidCallback? onReload;

  @override
  Widget build(BuildContext context) {
    final colors = context.sixMobileColors;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Padding(
            padding: EdgeInsets.only(top: subtitle == null ? 10 : 0),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                    color: colors.titleText,
                  ),
                ),
                if (subtitle != null)
                  Text(
                    subtitle!,
                    style: Theme.of(
                      context,
                    ).textTheme.bodySmall?.copyWith(color: colors.mutedText),
                  ),
              ],
            ),
          ),
        ),
        IconButton(
          tooltip: '${context.t('homeToday.refresh')} · $title',
          onPressed: onReload,
          color: colors.titleText,
          icon: const Icon(Icons.refresh_rounded),
        ),
      ],
    );
  }
}

class _MobileBlock extends StatelessWidget {
  final WorkspaceHomeProvider provider;
  const _MobileBlock({
    required this.provider,
    super.key,
    required this.section,
    required this.state,
    required this.onMetric,
    required this.onReload,
    this.onOpen,
  });
  final WorkspaceHomeSection section;
  final WorkspaceHomeBlock state;
  final ValueChanged<String>? onMetric;
  final VoidCallback? onReload;
  final VoidCallback? onOpen;

  @override
  Widget build(BuildContext context) {
    final colors = context.sixMobileColors;
    final locale = context.watch<LocaleSettingsProvider>();
    final home = state.data;
    if (section == WorkspaceHomeSection.cash && home?.cash.dashboard != null) {
      return CashTodayMobile(provider: provider, onOpen: onOpen);
    }
    final financial = section == WorkspaceHomeSection.financial;
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: colors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _CardHeader(
            title: context.t('homeToday.${section.jsonKey}'),
            onReload: state.loading ? null : onReload,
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
              Row(
                children: [
                  Icon(Icons.point_of_sale, color: colors.primary),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      context.t(
                        home.cash.open == true
                            ? 'homeToday.cashOpen'
                            : home.cash.open == false
                            ? 'homeToday.cashClosed'
                            : 'homeToday.unknown',
                      ),
                      style: TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w600,
                        color: colors.titleText,
                      ),
                    ),
                  ),
                ],
              ),
            LayoutBuilder(
              builder: (context, constraints) {
                final twoColumns =
                    financial &&
                    constraints.maxWidth >= 300 &&
                    MediaQuery.textScalerOf(context).scale(1) <= 1.3;
                return Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    for (final metric in workspaceHomeInsights(section, home))
                      SizedBox(
                        width:
                            twoColumns
                                ? (constraints.maxWidth - 12) / 2
                                : constraints.maxWidth,
                        child: TodayMetricAction(
                          metric: metric,
                          onOpen: onMetric,
                          child: Container(
                            padding: EdgeInsets.all(financial ? 12 : 0),
                            decoration:
                                financial
                                    ? BoxDecoration(
                                      color: colors.softSurface,
                                      borderRadius: BorderRadius.circular(14),
                                    )
                                    : null,
                            child:
                                financial
                                    ? Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          context.t('homeToday.${metric.key}'),
                                          style: TextStyle(
                                            fontSize: 12,
                                            color: colors.mutedText,
                                          ),
                                        ),
                                        const SizedBox(height: 6),
                                        _value(context, metric, locale),
                                      ],
                                    )
                                    : Row(
                                      children: [
                                        Expanded(
                                          child: Text(
                                            context.t(
                                              'homeToday.${metric.key}',
                                            ),
                                            style: TextStyle(
                                              color: colors.mutedText,
                                            ),
                                          ),
                                        ),
                                        const SizedBox(width: 16),
                                        _value(context, metric, locale),
                                      ],
                                    ),
                          ),
                        ),
                      ),
                  ],
                );
              },
            ),
          ],
          if (state.failed) ...[
            const SizedBox(height: 10),
            Text(
              context.t('homeToday.error'),
              style: TextStyle(color: colors.error),
            ),
            if (home != null)
              Text(
                context.t('homeToday.retained'),
                style: TextStyle(color: colors.mutedText),
              ),
            TextButton.icon(
              onPressed: state.loading ? null : onReload,
              icon: const Icon(Icons.refresh),
              label: Text(context.t('homeToday.retry')),
            ),
          ],
          if (state.updatedAt != null || (state.loading && home != null))
            Padding(
              padding: const EdgeInsets.only(top: 10),
              child: WorkspaceRefreshStatus(
                loading: state.loading,
                lastUpdate:
                    state.updatedAt == null
                        ? null
                        : locale.formatTime(state.updatedAt!),
                style: TextStyle(fontSize: 11, color: colors.mutedText),
              ),
            ),
          if (onOpen != null && home != null) ...[
            const SizedBox(height: 8),
            TextButton(
              onPressed: onOpen,
              child: Text(
                context.t(
                  'homeToday.${switch (section) {
                    WorkspaceHomeSection.financial => 'openFinancial',
                    WorkspaceHomeSection.technicalServices => 'openServices',
                    WorkspaceHomeSection.stock => 'openStock',
                    WorkspaceHomeSection.cash => 'openCash',
                    WorkspaceHomeSection.reservations => 'openReservations',
                  }}',
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _value(
    BuildContext context,
    WorkspaceHomeInsight metric,
    LocaleSettingsProvider locale,
  ) => TweenAnimationBuilder<double>(
    key: ValueKey(metric.key),
    tween: Tween<double>(begin: 0, end: metric.value?.toDouble() ?? 0),
    duration:
        MediaQuery.disableAnimationsOf(context) ||
                MediaQuery.accessibleNavigationOf(context)
            ? Duration.zero
            : const Duration(milliseconds: 350),
    builder:
        (context, value, _) => Text(
          metric.value == null
              ? '—'
              : metric.money
              ? provider.hidden
                  ? '••••••'
                  : locale.formatCurrency(value)
              : locale.formatInteger(value.round()),
          style: TextStyle(
            fontSize: metric.money ? 18 : 20,
            fontWeight: FontWeight.w700,
            color:
                metric.attention && (metric.value ?? 0) > 0
                    ? context.sixMobileColors.error
                    : context.sixMobileColors.titleText,
          ),
        ),
  );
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
    final colors = context.sixMobileColors;
    final locale = context.watch<LocaleSettingsProvider>();
    final theme = Theme.of(context).textTheme;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: colors.surface,
        border: Border.all(color: colors.border),
        borderRadius: BorderRadius.circular(22),
      ),
      child: ProcedureSummaryBody(
        summary: summary,
        headerBuilder:
            (done) => _CardHeader(
              title: context.t('procedimentos.title'),
              subtitle: context.t('caixa.operacoes.historyPeriodLast30Days'),
              onReload: done ? onReload : null,
            ),
        onOpen:
            () => Navigator.of(context).push<void>(
              MaterialPageRoute<void>(
                builder:
                    (_) => const OperationalProcedureAnalyticsMobileScreen(),
              ),
            ),
        builder: (data) {
          final ring = ProcedureCompletionRing(
            rate: data.completionRate,
            color: colors.primary,
            track: colors.border,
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
        },
      ),
    );
  }
}
