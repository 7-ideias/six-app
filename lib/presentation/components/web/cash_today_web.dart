import '../pendencias_recebimento.dart';
import 'six_web_recebimento_caixa_dialog.dart';
import 'dart:ui';
import 'package:flutter/material.dart';
import 'package:sixpos/data/models/cash_view.dart';
import 'package:sixpos/data/models/cash_selection.dart';
import 'package:sixpos/data/models/workspace_home_model.dart';
import 'package:sixpos/l10n/six_i18n.dart';
import 'package:sixpos/providers/workspace_home_provider.dart';
import '../../theme/web_theme_tokens.dart';
import '../cash_atoms.dart';
import '../today_visuals.dart';

class CashTodayWeb extends StatelessWidget {
  const CashTodayWeb({super.key, required this.provider, this.onOpen, this.onToday});
  final WorkspaceHomeProvider provider;
  final VoidCallback? onOpen;
  final VoidCallback? onToday;
  @override
  Widget build(BuildContext context) {
    final block = provider.block(WorkspaceHomeSection.cash);
    final v = CashView.from(block.data?.cash, provider.sessionMode);
    if (v == null) {
      return block.failed
          ? IconButton(
            onPressed: () => provider.refreshCash(),
            icon: const Icon(Icons.refresh),
          )
          : const SizedBox.shrink();
    }
    final u = CashUi(context, provider, v);
    final theme = WebThemeTokens.of(context);
    void show(String key, {String? id, String? group}) {
      final selection = CashSelection(key, id: id, group: group);
      final scope = provider.scope;
      showDialog<void>(
        context: context,
        barrierColor: theme.workspaceBackground.withValues(alpha: .65),
        builder:
            (ctx) => BackdropFilter(
              filter: ImageFilter.blur(sigmaX: 11, sigmaY: 11),
              child: Dialog(
                backgroundColor: theme.surface,
                insetPadding: const EdgeInsets.all(18),
                child: ConstrainedBox(
                  constraints: BoxConstraints(
                    maxWidth: key == 'overview' ? 1080 : 620,
                    maxHeight: MediaQuery.sizeOf(ctx).height * .88,
                  ),
                  child: CashWatch(
                    provider,
                    ListenableBuilder(
                      listenable: provider,
                      builder: (c, _) {
                        final fresh = CashView.from(
                          provider.block(WorkspaceHomeSection.cash).data?.cash,
                          provider.sessionMode,
                        );
                        if (provider.retired ||
                            provider.scope != scope ||
                            fresh == null) {
                          return const CloseButton();
                        }
                        final ui = CashUi(c, provider, fresh);
                        return Padding(
                          padding: const EdgeInsets.all(20),
                          child: Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      ui.t(selection.title),
                                      style: Theme.of(c).textTheme.titleLarge,
                                    ),
                                  ),
                                  ui.privacy,
                                  ui.refresh,
                                  const CloseButton(),
                                ],
                              ),
                              if (!fresh.session && onToday != null && selection.group == null &&
                                  ['receipts', 'expenses', 'sales', 'reversals'].contains(key))
                                TextButton(
                                  onPressed: () { Navigator.pop(ctx); onToday!(); },
                                  child: Text('${c.t("web.navigation.operations.cash")} · ${ui.t("today")}'),
                                ),
                              const Divider(),
                              Flexible(
                                child:
                                    key == 'overview'
                                        ? _overview(ui, show, theme)
                                        : _detail(ui, selection, show),
                              ),
                            ],
                          ),
                        );
                      },
                    ),
                  ),
                ),
              ),
            ),
      );
    }

    final alert = v.alerts.firstOrNull;
    final oldest = v.active.firstOrNull;
    return CashWatch(
      provider,
      Card(
        margin: EdgeInsets.zero,
        color: theme.cardBackground,
        shape: RoundedRectangleBorder(
          side: BorderSide(color: theme.cardBorder),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 9),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
            PendenciasRecebimento((c)=>fluxoWeb(c)),
              Row(
                children: [
                  TodayIcon(
                    Icons.point_of_sale_outlined,
                    color: Theme.of(context).colorScheme.primary,
                  ),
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
                          oldest == null ? theme.mutedText : theme.success,
                          () => show('registers'),
                        ),
                      ],
                    ),
                  ),
                  if (provider.cashOnly) u.privacy,
                  IconButton(
                    tooltip: u.t('overview'),
                    icon: const Icon(Icons.open_in_full_rounded, size: 20),
                    onPressed: () => show('overview'),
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
                    onTap: () => show('registers'),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 6),
                      child: Row(
                        children: [
                          Icon(
                            Icons.person_outline,
                            size: 16,
                            color: theme.mutedText,
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              "${oldest['operator']} · ${u.age(oldest)}",
                              style: Theme.of(context).textTheme.bodySmall
                                  ?.copyWith(color: theme.mutedText),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              if (oldest != null || v.closing != null)
                for (final k in v.metrics)
                  u.metric(
                    k,
                    () => show(k),
                    height: 32,
                    color:
                        k == 'receipts'
                            ? theme.success
                            : k == 'reversals'
                            ? theme.warning
                            : theme.primaryText,
                  ),
              if (oldest == null) ...[
                if (v.closing != null)
                  u.line(
                    u.t('closing'),
                    u.money(v.closing?['difference']),
                    detail:
                        "${v.closing?['operator']} · ${u.date(v.closing?['at'])}",
                    tap: () => show('closing'),
                  )
                else
                  Text(u.t('first')),
              ],
              if (alert != null)
                TodayAlert(
                  label: u.alert(alert),
                  tone:
                      alert['severity'] == 3
                          ? theme.danger
                          : alert['severity'] == 0
                          ? theme.mutedText
                          : theme.warning,
                  more: v.alerts.length > 1,
                  onTap: () => show('alerts'),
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
                muted: theme.mutedText,
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _overview(CashUi u, _Open show, WebThemeTokens theme) {
    final v = u.view;
    final left = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (v.period != null) ...[
          u.heading('methods'),
          ...u.groups('receipts', (g) => show('receipts', group: g)),
        ],
        u.heading('registers'),
        for (final r in v.registers)
          u.register(r, () => show('ledger', id: r['id'])),
      ],
    );
    final right = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (v.drawer != null) ...u.calculation((k) => show(k)),
        ...u.closing(() => show('closing')),
      ],
    );
    return ListView(
      shrinkWrap: true,
      children: [
        Align(alignment: Alignment.centerLeft, child: u.period),
        Wrap(
          spacing: 18,
          children: [
            for (final k in v.metrics.where((k) => k != 'expected'))
              TextButton(
                onPressed: () => show(k),
                child: Column(
                  children: [
                    Text(u.label(k)),
                    Text(
                      u.value(k),
                      style: Theme.of(u.context).textTheme.titleLarge,
                    ),
                  ],
                ),
              ),
          ],
        ),
        for (final a in v.alerts)
          u.line(
            u.alert(a),
            u.t('check'),
            color: a['severity'] == 3 ? theme.danger : theme.warning,
            tap:
                () => show(
                  a['code'] == 'difference'
                      ? 'closing'
                      : a['code'] == 'unusual'
                      ? 'reversals'
                      : 'ledger',
                  id: a['session'],
                ),
          ),
        LayoutBuilder(
          builder:
              (_, box) =>
                  box.maxWidth < 680
                      ? Column(children: [left, right])
                      : Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(child: left),
                          const SizedBox(width: 32),
                          Expanded(child: right),
                        ],
                      ),
        ),
        if (v.period != null)
          OutlinedButton.icon(
            onPressed: () => show('ledger'),
            icon: const Icon(Icons.swap_horiz),
            label: Text(u.t('ledger')),
          ),
      ],
    );
  }

  Widget _detail(CashUi u, CashSelection s, _Open show) {
    final v = u.view;
    final key = s.key;
    final rows = s.rows(v);
    if (key == 'alerts') {
      return ListView(
        shrinkWrap: true,
        children: [
          for (final a in v.alerts)
            u.line(
              u.alert(a),
              u.t('check'),
              tap:
                  () => show(
                    a['code'] == 'difference'
                        ? 'closing'
                        : a['code'] == 'unusual'
                        ? 'reversals'
                        : 'ledger',
                    id: a['session'],
                  ),
            ),
        ],
      );
    }
    if (key == 'registers') {
      return ListView(
        shrinkWrap: true,
        children: [
          for (final r in v.registers)
            u.register(r, () => show('ledger', id: r['id'])),
        ],
      );
    }
    if (key == 'expected') {
      return ListView(
        shrinkWrap: true,
        children: u.calculation((k) => show(k)),
      );
    }
    return ListView.builder(
      shrinkWrap: true,
      itemCount: rows.length + 1,
      itemBuilder:
          (_, i) =>
              i > 0
                  ? u.entry(rows[i - 1])
                  : Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      if (key == 'closing') ...u.closing(null),
                      if (s.group == null &&
                          ['receipts', 'expenses'].contains(key))
                        ...u.groups(key, (g) => show(key, group: g)),
                      if (s.group != null)
                        Text(key == 'expenses' ? u.method(s.group!) : s.group!),
                      if (rows.isEmpty)
                        Text(u.t('empty'))
                      else
                        u.heading('ledger'),
                    ],
                  ),
    );
  }
}

typedef _Open = void Function(String key, {String? id, String? group});
