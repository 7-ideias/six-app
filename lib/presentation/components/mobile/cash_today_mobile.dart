import 'package:sixpos/design_system/themes/six_mobile_palette.dart';
import 'package:flutter/material.dart';
import 'package:sixpos/data/models/cash_view.dart';
import 'package:sixpos/data/models/cash_selection.dart';
import 'package:sixpos/data/models/workspace_home_model.dart';
import 'package:sixpos/design_system/themes/six_mobile_color_scheme.dart';
import 'package:sixpos/l10n/six_i18n.dart';
import 'package:sixpos/providers/workspace_home_provider.dart';
import '../cash_atoms.dart';
import '../today_visuals.dart';

class CashTodayMobile extends StatelessWidget {
  const CashTodayMobile({super.key, required this.provider, this.onOpen, this.onToday});
  final WorkspaceHomeProvider provider;
  final VoidCallback? onOpen;
  final VoidCallback? onToday;
  @override
  Widget build(BuildContext context) {
    final block = provider.block(WorkspaceHomeSection.cash);
    final view = CashView.from(block.data?.cash, provider.sessionMode);
    if (view == null) {
      return block.failed
          ? IconButton(
            onPressed: () => provider.refreshCash(),
            icon: const Icon(Icons.refresh),
          )
          : const SizedBox.shrink();
    }
    final colors = context.sixMobileColors;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final warning =
        dark ? SixMobilePalette.warningDark : SixMobilePalette.warningLight;
    final success =
        dark ? SixMobilePalette.successDark : SixMobilePalette.successLight;
    final u = CashUi(context, provider, view);
    final oldest = view.active.firstOrNull;
    final alert = view.alerts.firstOrNull;
    void open(String key) => _sheet(context, CashSelection(key));
    final scope = provider.scope;
    return CashWatch(
      provider,
      Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: colors.surface,
          border: Border.all(color: colors.border),
          borderRadius: BorderRadius.circular(22),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                TodayIcon(Icons.point_of_sale_outlined, color: colors.accent),
                const SizedBox(width: 8),
                Expanded(
                  child: Wrap(
                    crossAxisAlignment: WrapCrossAlignment.center,
                    spacing: 8,
                    children: [
                      Text(
                        context.t('homeToday.cash'),
                        style: Theme.of(context).textTheme.titleMedium
                            ?.copyWith(fontWeight: FontWeight.w700),
                      ),
                      u.badge(
                        oldest == null ? colors.mutedText : success,
                        () => open('registers'),
                      ),
                    ],
                  ),
                ),
                if (provider.cashOnly) u.privacy,
                IconButton(
                  tooltip: u.t('overview'),
                  icon: const Icon(Icons.open_in_full, size: 20),
                  onPressed:
                      () => Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (ctx) => _page(ctx, scope),
                        ),
                      ),
                ),
                u.refresh,
              ],
            ),
            const SizedBox(height: 6),
            SizedBox(width: double.infinity, child: u.period),
            if (oldest != null)
              Tooltip(
                message: u.opened,
                child: InkWell(
                  onTap: () => open('registers'),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Row(
                      children: [
                        Icon(
                          Icons.person_outline,
                          size: 16,
                          color: colors.mutedText,
                        ),
                        const SizedBox(width: 4),
                        Expanded(
                          child: Text(
                            "${oldest['operator']} · ${u.age(oldest)}",
                            style: Theme.of(context).textTheme.bodySmall
                                ?.copyWith(color: colors.mutedText),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            if (oldest != null || view.closing != null)
              for (final k in view.metrics)
                u.metric(
                  k,
                  () => open(k),
                  height: 44,
                  color:
                      k == 'receipts'
                          ? success
                          : k == 'reversals'
                          ? warning
                          : colors.titleText,
                ),
            if (oldest == null) ...[
              if (view.closing != null)
                u.line(
                  u.t('closing'),
                  u.money(view.closing?['difference']),
                  detail:
                      "${view.closing?['operator']} · ${u.date(view.closing?['at'])}",
                  tap: () => open('closing'),
                )
              else
                Text(u.t('first')),
            ],
            if (alert != null)
              TodayAlert(
                label: u.alert(alert),
                tone:
                    alert['severity'] == 3
                        ? colors.error
                        : alert['severity'] == 0
                        ? colors.mutedText
                        : warning,
                more: view.alerts.length > 1,
                onTap: () => open('alerts'),
              ),
            if (block.failed) Text(context.t('homeToday.error')),
            TodayFooter(
              loading: block.loading,
              updated:
                  block.updatedAt == null
                      ? null
                      : u.date(block.updatedAt!.toUtc().toIso8601String()),
              label:
                  oldest == null
                      ? context.t('homeToday.openCash')
                      : u.t('view'),
              onOpen: onOpen,
              muted: colors.mutedText,
            ),
          ],
        ),
      ),
    );
  }

  Widget _page(BuildContext context, String? scope) => CashWatch(
    provider,
    ListenableBuilder(
      listenable: provider,
      builder: (ctx, _) {
        final v = CashView.from(
          provider.block(WorkspaceHomeSection.cash).data?.cash,
          provider.sessionMode,
        );
        if (provider.retired || scope != provider.scope || v == null) {
          return Scaffold(appBar: AppBar());
        }
        final u = CashUi(ctx, provider, v);
        final colors = ctx.sixMobileColors;
        void open(String key, {String? group, String? id}) =>
            _sheet(ctx, CashSelection(key, group: group, id: id));
        Widget section(List<Widget> items) => Card(
          color: colors.surface,
          margin: const EdgeInsets.only(top: 12),
          child: Padding(
            padding: const EdgeInsets.all(14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: items,
            ),
          ),
        );
        return Scaffold(
          backgroundColor: colors.background,
          appBar: AppBar(
            title: Text(u.t('overview')),
            actions: [u.privacy, u.refresh],
          ),
          body: SafeArea(
            child: ListView(
              padding: const EdgeInsets.all(14),
              children: [
                u.period,
                LayoutBuilder(
                  builder:
                      (_, size) => Wrap(
                        spacing: 8,
                        children: [
                          for (final k in v.metrics.where(
                            (k) => k != 'expected',
                          ))
                            SizedBox(
                              width:
                                  size.maxWidth < 290
                                      ? size.maxWidth
                                      : (size.maxWidth - 8) / 2,
                              child: section([
                                InkWell(
                                  onTap: () => open(k),
                                  child: Column(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.start,
                                    children: [
                                      Text(u.label(k)),
                                      Text(
                                        u.value(k),
                                        style:
                                            Theme.of(ctx).textTheme.titleLarge,
                                      ),
                                    ],
                                  ),
                                ),
                              ]),
                            ),
                        ],
                      ),
                ),
                for (final a in v.alerts)
                  u.line(
                    u.alert(a),
                    u.t('check'),
                    color: a['severity'] == 3 ? colors.error : colors.primary,
                    tap:
                        () => open(
                          a['code'] == 'difference'
                              ? 'closing'
                              : a['code'] == 'unusual'
                              ? 'reversals'
                              : 'ledger',
                          id: a['session'],
                        ),
                  ),
                if (v.period != null)
                  section([
                    u.heading('methods'),
                    ...u.groups('receipts', (g) => open('receipts', group: g)),
                  ]),
                section([
                  u.heading('registers'),
                  for (final r in v.registers)
                    u.register(r, () => open('ledger', id: r['id'])),
                ]),
                if (v.drawer != null)
                  section([
                    u.line(
                      u.t('expected'),
                      u.money(v.drawer?['expected']),
                      detail: u.t('full'),
                    ),
                    TextButton(
                      onPressed: () => open('expected'),
                      child: Text(u.t('calculation')),
                    ),
                  ]),
                if (v.closing != null)
                  section(u.closing(() => open('closing'))),
                if (v.period != null)
                  OutlinedButton.icon(
                    onPressed: () => open('ledger'),
                    icon: const Icon(Icons.receipt_long),
                    label: Text(u.t('ledger')),
                  ),
              ],
            ),
          ),
        );
      },
    ),
  );

  void _sheet(BuildContext context, CashSelection s) {
    final scope = provider.scope;
    showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: context.sixMobileColors.surface,
      builder:
          (ctx) => CashWatch(
            provider,
            ListenableBuilder(
              listenable: provider,
              builder: (c, _) {
                final v = CashView.from(
                  provider.block(WorkspaceHomeSection.cash).data?.cash,
                  provider.sessionMode,
                );
                if (provider.retired || scope != provider.scope || v == null) {
                  return const SafeArea(child: CloseButton());
                }
                final u = CashUi(c, provider, v);
                final k = s.key;
                void open(String key, {String? group, String? id}) =>
                    _sheet(c, CashSelection(key, group: group, id: id));
                final list =
                    ['alerts', 'registers', 'expected'].contains(k)
                        ? <CashRow>[]
                        : s.rows(v);
                return SafeArea(
                  child: ConstrainedBox(
                    constraints: BoxConstraints(
                      maxHeight: MediaQuery.sizeOf(c).height * .78,
                    ),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 18),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Row(
                            children: [
                              Expanded(child: u.heading(k)),
                              u.privacy,
                              const CloseButton(),
                            ],
                          ),
                          Flexible(
                            child: ListView.builder(
                              shrinkWrap: true,
                              itemCount: list.length + 1,
                              itemBuilder: (_, i) {
                                if (i > 0) return u.entry(list[i - 1]);
                                return Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    if (!v.session && onToday != null && s.group == null &&
                                        ['receipts', 'expenses', 'sales', 'reversals'].contains(k))
                                      TextButton(
                                        onPressed: () { Navigator.pop(ctx); onToday!(); },
                                        child: Text('${c.t("caixa.operacoes.mobile.title")} · ${u.t("today")}'),
                                      ),
                                    if (k == 'alerts')
                                      for (final a in v.alerts)
                                        u.line(
                                          u.alert(a),
                                          u.t('check'),
                                          tap:
                                              () => open(
                                                a['code'] == 'difference'
                                                    ? 'closing'
                                                    : a['code'] == 'unusual'
                                                    ? 'reversals'
                                                    : 'ledger',
                                                id: a['session'],
                                              ),
                                        )
                                    else if (k == 'registers')
                                      for (final r in v.registers)
                                        u.register(
                                          r,
                                          () => open('ledger', id: r['id']),
                                        )
                                    else if (k == 'expected')
                                      ...u.calculation((key) => open(key))
                                    else ...[
                                      if (k == 'closing') ...u.closing(null),
                                      if (s.group == null &&
                                          ['receipts', 'expenses'].contains(k))
                                        ...u.groups(
                                          k,
                                          (g) => open(k, group: g),
                                        ),
                                      if (s.group != null)
                                        Text(
                                          k == 'expenses'
                                              ? u.method(s.group!)
                                              : s.group!,
                                        ),
                                      if (list.isEmpty)
                                        Text(u.t('empty'))
                                      else
                                        u.heading('ledger'),
                                    ],
                                    const SizedBox(height: 18),
                                  ],
                                );
                              },
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                );
              },
            ),
          ),
    );
  }
}
