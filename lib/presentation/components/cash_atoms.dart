import 'cash_history_widgets.dart';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:sixpos/core/services/connection_client.dart';
import 'package:sixpos/data/models/cash_view.dart';
import 'package:sixpos/data/models/workspace_home_model.dart';
import 'package:sixpos/providers/workspace_home_provider.dart';
import 'package:sixpos/providers/locale_settings_provider.dart';
import 'package:sixpos/l10n/six_i18n.dart';

/// Only the topmost visible route polls. The card and its drill-downs share a provider.
class CashWatch extends StatefulWidget {
  const CashWatch(this.provider, this.child, {super.key});
  final WorkspaceHomeProvider provider;
  final Widget child;
  @override
  State<CashWatch> createState() => _CashWatchState();
}

class _CashWatchState extends State<CashWatch> with WidgetsBindingObserver {
  Timer? timer;
  DateTime? changedAt;
  bool visible = false;
  bool get foreground =>
      WidgetsBinding.instance.lifecycleState == null ||
      WidgetsBinding.instance.lifecycleState == AppLifecycleState.resumed;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    ConnectionClient.cashChanged.addListener(changed);
  }

  void changed() {
    changedAt = DateTime.now();
    if (visible && foreground) tick();
  }

  void tick() {
    timer?.cancel();
    if (!mounted || !visible || !foreground || widget.provider.retired) return;
    final last = widget.provider.block(WorkspaceHomeSection.cash).updatedAt;
    final force =
        changedAt != null && (last == null || changedAt!.isAfter(last));
    changedAt = null;
    final age =
        last == null
            ? 60
            : DateTime.now().difference(last).inSeconds.clamp(0, 60);
    if (force || age >= 60) {
      widget.provider.refreshCash(staleOnly: !force);
    }
    timer = Timer(Duration(seconds: force || age >= 60 ? 60 : 60 - age), () {
      if (mounted && visible && foreground) {
        changedAt = DateTime.now();
        tick();
      }
    });
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final next =
        (ModalRoute.isCurrentOf(context) ?? true) &&
        TickerMode.valuesOf(context).enabled;
    if (next != visible) {
      visible = next;
      if (!visible) {
        timer?.cancel();
      } else {
        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (mounted) tick();
        });
      }
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      tick();
    } else {
      timer?.cancel();
    }
  }

  @override
  void dispose() {
    timer?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    ConnectionClient.cashChanged.removeListener(changed);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

class CashUi {
  CashUi(this.context, this.provider, this.view)
    : locale = context.watch<LocaleSettingsProvider>();
  final BuildContext context;
  final CashView view;
  final WorkspaceHomeProvider provider;
  final LocaleSettingsProvider locale;
  String t(String key) => context.t('cashDay.$key');
  String money(dynamic n) =>
      n == null
          ? '—'
          : provider.hidden
          ? '••••••'
          : locale.formatCurrency(n as num);
  String date(dynamic iso) {
    final time = DateTime.tryParse('$iso');
    return time == null
        ? '—'
        : locale.formatDateTime(locale.instantInCompany(time));
  }

  String elapsed(dynamic value) {
    final m = (value as num?)?.toInt() ?? 0;
    return m >= 2880
        ? "${m ~/ 1440} ${t('days')}"
        : m >= 1440
        ? '1 d'
        : m >= 60
        ? '${m ~/ 60} h ${m % 60} min'
        : '$m min';
  }

  String age(CashRow row) => row['businessDays'] is int
      ? cashAgeLabel(context, row['businessDays'] as int, locale.formatInteger(row['businessDays'] as int))
      : "${t('age')} ${elapsed(row['minutes'])}";

  String alert(CashRow a) => [
    if ((a['name'] ?? '') != '') a['name'],
    if (a['code'] == 'age')
      age(a)
    else
      [t(a['code']), if (a['code'] == 'idle') elapsed(a['minutes'])].join(' '),
  ].join(' · ');
  String label(String k) =>
      k == 'reversals' ? "${t(k)} (${view.period?['reversed']})" : t(k);
  String value(String k) =>
      k == 'sales'
          ? locale.formatInteger(view.value(k)!.toInt())
          : money(view.value(k));
  String method(String code) => switch (code) {
    'SANGRIA' => t('withdrawals'),
    'AJUSTE' || 'PAGAMENTO_AVULSO' || 'RETIRADA_DESPESA' => t(code),
    _ => t('other'),
  };
  String get status =>
      view.active.isEmpty
          ? t('closed')
          : view.active.length == 1
          ? "1 ${t('open').toLowerCase()}"
          : "${view.active.length} ${t('openPlural')}";
  String get opened => view.active
      .map((s) => "${s['name']} · ${s['operator']} · ${date(s['opened'])}")
      .join('\n');
  Widget get privacy => IconButton(
    tooltip: t('privacy'),
    onPressed: provider.privacy,
    icon: Icon(
      provider.hidden
          ? Icons.visibility_off_outlined
          : Icons.visibility_outlined,
    ),
  );
  Widget get refresh => IconButton(
    tooltip: context.t('homeToday.refresh'),
    onPressed:
        provider.loading
            ? null
            : () => provider.reloadSection(WorkspaceHomeSection.cash),
    icon: const Icon(Icons.refresh),
  );
  Widget badge(Color color, VoidCallback open) => Tooltip(
    message: opened,
    child: TextButton(
      onPressed: open,
      style: TextButton.styleFrom(
        backgroundColor: color.withValues(alpha: .12),
        foregroundColor: color,
        padding: const EdgeInsets.symmetric(horizontal: 10),
        visualDensity: VisualDensity.compact,
      ),
      child: Text(status, style: const TextStyle(fontWeight: FontWeight.w700)),
    ),
  );
  Widget get period => SegmentedButton<bool>(
    expandedInsets: EdgeInsets.zero,
    showSelectedIcon: false,
    style: SegmentedButton.styleFrom(
      backgroundColor: Theme.of(
        context,
      ).colorScheme.primary.withValues(alpha: .08),
      selectedBackgroundColor: Theme.of(context).colorScheme.primary,
      selectedForegroundColor: Theme.of(context).colorScheme.onPrimary,
      side: BorderSide.none,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
    ),
    segments: [
      ButtonSegment(value: false, label: Text(t('today'))),
      ButtonSegment(
        value: true,
        label: Text(t('current')),
        enabled: view.active.isNotEmpty,
      ),
    ],
    selected: {view.session},
    onSelectionChanged: (v) => provider.period(v.first),
  );
  Widget metric(
    String k,
    VoidCallback tap, {
    Color? color,
    double height = 38,
  }) => InkWell(
    onTap: tap,
    child: ConstrainedBox(
      constraints: BoxConstraints(minHeight: height),
      child: Row(
        children: [
          Expanded(child: Text(label(k))),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              value(k),
              key: ValueKey("cash-value-$k"),
              textAlign: TextAlign.end,
              style: TextStyle(fontWeight: FontWeight.bold, color: color),
            ),
          ),
          const Icon(Icons.chevron_right, size: 18),
        ],
      ),
    ),
  );
  Widget heading(String k) => Padding(
    padding: const EdgeInsets.symmetric(vertical: 8),
    child: Text(
      t(k),
      style: Theme.of(
        context,
      ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
    ),
  );
  Widget line(
    String label,
    String amount, {
    VoidCallback? tap,
    String? detail,
    Color? color,
  }) => InkWell(
    onTap: tap,
    child: Padding(
      padding: const EdgeInsets.symmetric(vertical: 9),
      child: Row(
        children: [
          Expanded(
            flex: 3,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label),
                if (detail != null)
                  Text(detail, style: Theme.of(context).textTheme.bodySmall),
              ],
            ),
          ),
          const SizedBox(width: 6),
          Flexible(
            flex: 2,
            child: Text(
              amount,
              textAlign: TextAlign.end,
              style: TextStyle(fontWeight: FontWeight.bold, color: color),
            ),
          ),
          if (tap != null) const Icon(Icons.chevron_right, size: 17),
        ],
      ),
    ),
  );
  Widget register(CashRow r, void Function() tap) => Tooltip(
    message: date(r['opened']),
    child: line(
      "${r['name']} · ${r['operator']}",
      money(r[view.session ? 'current' : 'today']),
      detail:
          r['closed'] == null
              ? age(r)
              : "${t('closed')} · ${date(r['closed'])}",
      tap: view.period == null ? null : tap,
    ),
  );
  List<Widget> closing(VoidCallback? tap) {
    final c = view.closing;
    if (c == null) return [if (view.active.isEmpty) Text(t('first'))];
    final diff = c['difference'];
    return [
      heading('closing'),
      line(
        "${c['name']} · ${c['operator']}",
        '',
        detail: date(c['at']),
        tap: tap,
      ),
      if (c['period'] != null) ...[
        line(t('receipts'), money(c['period']['receipts'])),
        line(t('sales'), locale.formatInteger(c['period']['sales'])),
      ],
      if (c['expected'] != null) line(t('expected'), money(c['expected'])),
      if (c['counted'] != null) line(t('counted'), money(c['counted'])),
      if (diff != null)
        line(
          diff == 0
              ? t('matched')
              : t(c['counted'] == null ? 'totalDiff' : 'diff'),
          money(diff),
          color: diff == 0 ? null : Theme.of(context).colorScheme.error,
        ),
    ];
  }

  List<Widget> calculation(void Function(String) select) => [
    heading('expected'),
    line(t('full'), money(view.drawer?['expected'])),
    for (final k in CashView.components)
      line(
        t(k),
        money(view.drawer?[k]),
        tap: view.period == null ? null : () => select(k),
      ),
  ];
  List<Widget> groups(String key, void Function(String) select) {
    final groups = view.groups(key);
    final total = view.value(key) ?? 0;
    final colors = Theme.of(context).colorScheme;
    final palette = [
      colors.primary,
      colors.tertiary,
      colors.secondary,
      colors.outline,
    ];
    return [
      if (groups.isNotEmpty && total > 0 && !provider.hidden)
        TweenAnimationBuilder<double>(
          tween: Tween(begin: 0, end: 1),
          duration:
              MediaQuery.disableAnimationsOf(context)
                  ? Duration.zero
                  : const Duration(milliseconds: 320),
          builder:
              (_, v, __) => Align(
                alignment: Alignment.centerLeft,
                child: FractionallySizedBox(
                  widthFactor: v,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: Row(
                      children: [
                        for (final (i, g) in groups.entries.indexed)
                          if (g.value > 0)
                            Expanded(
                              flex: (10000 * g.value / total).round().clamp(
                                1,
                                10000,
                              ),
                              child: InkWell(
                                onTap: () => select(g.key),
                                child: Container(
                                  height: 14,
                                  color: palette[i % 4],
                                ),
                              ),
                            ),
                      ],
                    ),
                  ),
                ),
              ),
        ),
      for (final (i, g) in groups.entries.indexed)
        Row(
          children: [
            Icon(Icons.circle, size: 10, color: palette[i % 4]),
            const SizedBox(width: 7),
            Expanded(
              child: line(
                key == 'expenses' ? method(g.key) : g.key,
                money(g.value),
                tap: () => select(g.key),
                detail: [
                  if (key == 'expenses')
                    view
                        .entries(key)
                        .where((e) => e['kind'] == g.key)
                        .length
                        .toString(),
                  if (!provider.hidden && total > 0)
                    locale.formatPercent(
                      g.value * 100 / total,
                      decimalPlaces: 1,
                    ),
                ].join(' · '),
              ),
            ),
          ],
        ),
    ];
  }

  Widget entry(CashRow e) => ExpansionTile(
    tilePadding: EdgeInsets.zero,
    title: Text(
      "${e['kind'] == 'ESTORNO'
          ? t('reversals')
          : provider.hidden
          ? t(e['income'] == true ? 'receipts' : 'expenses')
          : e['description'] ?? e['kind']} · ${money(e['amount'])}",
    ),
    subtitle: Text(
      "${date(e['at'])} · ${e['operator'] ?? '—'} · ${e['method']}",
    ),
    children: [
      if (!provider.hidden && e['note'] != null) Text(e['note']),
      if (e['originalAt'] != null)
        line(
          t('original'),
          money(e['amount']),
          detail:
              "${date(e['originalAt'])} · ${e['originalOperator']} ${provider.hidden ? '' : e['description']}",
        ),
      SelectableText("${e['operation'] ?? e['id']}"),
    ],
  );
}
