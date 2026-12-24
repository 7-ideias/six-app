import 'package:sixpos/design_system/themes/six_mobile_palette.dart';
import 'package:flutter/material.dart';
import 'package:sixpos/data/models/cash_view.dart';
import 'package:sixpos/data/models/cash_selection.dart';
import 'package:sixpos/data/models/workspace_home_model.dart';
import 'package:sixpos/design_system/themes/six_mobile_color_scheme.dart';
import 'package:sixpos/l10n/six_i18n.dart';
import 'package:sixpos/providers/workspace_home_provider.dart';
import '../cash_atoms.dart';
import 'six_mobile_page_shell.dart';
import '../today_visuals.dart';

class CashTodayMobile extends StatelessWidget {
  const CashTodayMobile({
    super.key,
    required this.provider,
    this.onOpen,
    this.onToday,
  });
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
        final colors = ctx.sixMobileColors;
        final block = provider.block(WorkspaceHomeSection.cash);
        final v = CashView.from(block.data?.cash, provider.sessionMode);
        final available =
            !provider.retired && scope == provider.scope && v != null;
        final u = available ? CashUi(ctx, provider, v) : null;
        void open(String key, {String? group, String? id}) =>
            _sheet(ctx, CashSelection(key, group: group, id: id));
        return SixMobilePageShell(
          title: ctx.t('cashDay.overview'),
          leading: const BackButton(),
          backgroundColor: colors.background,
          primaryColor: colors.primary,
          secondaryColor: colors.secondary,
          accentColor: colors.accent,
          enableAnimatedBackground: false,
          actions: [
            if (u != null) ...[u.privacy, u.refresh],
          ],
          bodyBuilder:
              (context, controller, top) => SafeArea(
                top: false,
                child: ListView(
                  controller: controller,
                  padding: EdgeInsets.fromLTRB(14, top + 8, 14, 24),
                  children: [
                    if (u == null || v == null)
                      Text(ctx.t('homeToday.error'))
                    else ...[
                      u.period,
                      if (block.failed)
                        Text(
                          ctx.t('homeToday.error'),
                          style: TextStyle(color: colors.error),
                        ),
                      if (v.metrics.any((key) => key != 'expected'))
                        _panel(ctx, [
                          for (final k in v.metrics.where(
                            (key) => key != 'expected',
                          ))
                            u.metric(
                              k,
                              () => open(k),
                              height: 50,
                              color: colors.titleText,
                            ),
                        ]),
                      if (v.alerts.isNotEmpty)
                        _panel(ctx, [
                          u.heading('alerts'),
                          for (final alert in v.alerts) _alert(u, alert),
                        ]),
                      if (v.period != null)
                        _panel(ctx, [
                          u.heading('methods'),
                          ...u.groups(
                            'receipts',
                            (g) => open('receipts', group: g),
                          ),
                          if (v.groups('receipts').isEmpty) Text(u.t('empty')),
                        ]),
                      _panel(ctx, [u.heading('registers'), ..._registers(u)]),
                      if (v.drawer != null)
                        _panel(ctx, [
                          ...u.calculation((key) => open(key)),
                          TextButton.icon(
                            onPressed: () => open('expected'),
                            icon: const Icon(Icons.calculate_outlined),
                            label: Text(u.t('calculation')),
                          ),
                        ]),
                      if (v.closing != null || v.active.isEmpty)
                        _panel(ctx, u.closing(() => open('closing'))),
                      if (v.period != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 16),
                          child: OutlinedButton.icon(
                            onPressed: () => open('ledger'),
                            icon: const Icon(Icons.receipt_long),
                            label: Text(u.t('ledger')),
                          ),
                        ),
                    ],
                  ],
                ),
              ),
        );
      },
    ),
  );

  Widget _panel(BuildContext context, List<Widget> items) {
    final colors = context.sixMobileColors;
    return Padding(
      padding: const EdgeInsets.only(top: 12),
      child: Material(
        color: colors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(18),
          side: BorderSide(color: colors.border),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: items,
          ),
        ),
      ),
    );
  }

  Widget _alert(CashUi u, CashRow a) {
    final colors = u.context.sixMobileColors;
    return u.line(
      u.alert(a),
      u.t('check'),
      color: a['severity'] == 3 ? colors.error : colors.accent,
      tap:
          () => _sheet(
            u.context,
            CashSelection(switch (a['code']) {
              'difference' => 'closing',
              'unusual' => 'reversals',
              _ => 'ledger',
            }, id: a['session']),
          ),
    );
  }

  List<Widget> _registers(CashUi u) => [
    if (u.view.registers.isEmpty) Text(u.t('empty')),
    for (final r in u.view.registers)
      u.register(
        r,
        () => _sheet(u.context, CashSelection('ledger', id: r['id'])),
      ),
  ];

  void _sheet(BuildContext context, CashSelection s) {
    final scope = provider.scope;
    showModalBottomSheet<void>(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      showDragHandle: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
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
                final colors = c.sixMobileColors;
                final block = provider.block(WorkspaceHomeSection.cash);
                final register =
                    v.registers
                        .where((r) => s.id != null && r['id'] == s.id)
                        .firstOrNull;
                final fullSession =
                    k == 'expected' || CashView.components.contains(k);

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
                              Expanded(
                                child: Text(
                                  u.t(s.title),
                                  style: Theme.of(
                                    c,
                                  ).textTheme.titleMedium?.copyWith(
                                    color: colors.titleText,
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                              ),
                              u.privacy,
                              u.refresh,
                              const CloseButton(),
                            ],
                          ),
                          Flexible(
                            child: ListView.builder(
                              shrinkWrap: true,
                              itemCount: list.length + 1,
                              itemBuilder: (_, i) {
                                if (i > 0) {
                                  return Padding(
                                    padding: const EdgeInsets.only(bottom: 10),
                                    child: Material(
                                      color: colors.softSurface,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(14),
                                        side: BorderSide(color: colors.border),
                                      ),
                                      child: Padding(
                                        padding: const EdgeInsets.symmetric(
                                          horizontal: 12,
                                        ),
                                        child: Theme(
                                          data: Theme.of(c).copyWith(
                                            dividerColor: Colors.transparent,
                                          ),
                                          child: u.entry(list[i - 1]),
                                        ),
                                      ),
                                    ),
                                  );
                                }
                                return Column(
                                  crossAxisAlignment:
                                      CrossAxisAlignment.stretch,
                                  children: [
                                    if (block.failed)
                                      Text(
                                        c.t('homeToday.error'),
                                        style: TextStyle(color: colors.error),
                                      ),
                                    if (k != 'closing' && k != 'alerts')
                                      Container(
                                        margin: const EdgeInsets.symmetric(
                                          vertical: 10,
                                        ),
                                        padding: const EdgeInsets.all(12),
                                        decoration: BoxDecoration(
                                          color: colors.softAccentSurface,
                                          borderRadius: BorderRadius.circular(
                                            14,
                                          ),
                                        ),
                                        child: Row(
                                          children: [
                                            Icon(
                                              fullSession
                                                  ? Icons.calculate_outlined
                                                  : Icons
                                                      .calendar_today_outlined,
                                              color: colors.accent,
                                              size: 20,
                                            ),
                                            const SizedBox(width: 10),
                                            Expanded(
                                              child: Text(
                                                [
                                                  if (register != null)
                                                    register['name'],
                                                  u.t(
                                                    fullSession
                                                        ? 'full'
                                                        : v.session
                                                        ? 'current'
                                                        : 'today',
                                                  ),
                                                ].join(' · '),
                                                style: TextStyle(
                                                  color: colors.titleText,
                                                  fontWeight: FontWeight.w600,
                                                ),
                                              ),
                                            ),
                                            if (v.metrics.contains(k) &&
                                                s.group == null &&
                                                s.id == null)
                                              Flexible(
                                                child: Text(
                                                  u.value(k),
                                                  textAlign: TextAlign.end,
                                                  style: TextStyle(
                                                    color: colors.titleText,
                                                    fontWeight: FontWeight.w700,
                                                  ),
                                                ),
                                              ),
                                          ],
                                        ),
                                      ),
                                    if (!v.session &&
                                        onToday != null &&
                                        s.group == null &&
                                        [
                                          'receipts',
                                          'expenses',
                                          'sales',
                                          'reversals',
                                        ].contains(k))
                                      TextButton(
                                        onPressed: () {
                                          Navigator.pop(ctx);
                                          onToday!();
                                        },
                                        child: Text(
                                          '${c.t("caixa.operacoes.mobile.title")} · ${u.t("today")}',
                                        ),
                                      ),
                                    if (k == 'alerts') ...[
                                      if (v.alerts.isEmpty) Text(u.t('empty')),
                                      for (final a in v.alerts) _alert(u, a),
                                    ] else if (k == 'registers')
                                      ..._registers(u)
                                    else if (k == 'expected') ...[
                                      if (v.drawer != null)
                                        ...u
                                            .calculation((key) => open(key))
                                            .skip(1)
                                      else
                                        Text(u.t('empty')),
                                    ] else ...[
                                      if (k == 'closing')
                                        ...u
                                            .closing(null)
                                            .skip(v.closing == null ? 0 : 1),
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
