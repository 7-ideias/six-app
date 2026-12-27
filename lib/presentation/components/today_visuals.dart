import 'package:flutter/material.dart';
import 'package:sixpos/data/models/workspace_home_model.dart';
import 'package:sixpos/l10n/six_i18n.dart';
import 'workspace_refresh_status.dart';

// Visual order only. The request queue and the access rules stay independent.
Iterable<WorkspaceHomeSection> get todayDisplayOrder sync* {
  yield WorkspaceHomeSection.cash;
  yield* WorkspaceHomeSection.values.where(
    (s) => s != WorkspaceHomeSection.cash,
  );
}

IconData todayIcon(WorkspaceHomeSection section) => switch (section) {
  WorkspaceHomeSection.financial => Icons.account_balance_wallet_outlined,
  WorkspaceHomeSection.technicalServices => Icons.handyman_outlined,
  WorkspaceHomeSection.cash => Icons.point_of_sale_outlined,
  WorkspaceHomeSection.stock => Icons.inventory_2_outlined,
  WorkspaceHomeSection.reservations => Icons.shopping_bag_outlined,
};

class TodayIcon extends StatelessWidget {
  const TodayIcon(this.icon, {super.key, this.color});
  final IconData icon;
  final Color? color;
  @override
  Widget build(BuildContext context) {
    final tint = color ?? Theme.of(context).colorScheme.primary;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: tint.withValues(alpha: .11),
        borderRadius: BorderRadius.circular(10),
      ),
      child: Padding(
        padding: const EdgeInsets.all(8),
        child: Icon(icon, size: 20, color: tint),
      ),
    );
  }
}

class TodayFooter extends StatelessWidget {
  const TodayFooter({
    super.key,
    required this.loading,
    required this.updated,
    required this.label,
    required this.onOpen,
    required this.muted,
  });
  final bool loading;
  final String? updated;
  final String label;
  final VoidCallback? onOpen;
  final Color muted;
  @override
  Widget build(BuildContext context) {
    final status = WorkspaceRefreshStatus(
      loading: loading,
      lastUpdate: updated,
      style: Theme.of(context).textTheme.bodySmall?.copyWith(color: muted),
    );
    final action = TextButton.icon(
      onPressed: onOpen,
      style: TextButton.styleFrom(
        padding: const EdgeInsets.symmetric(horizontal: 4),
      ),
      iconAlignment: IconAlignment.end,
      icon: const Icon(Icons.arrow_forward_rounded, size: 17),
      label: Text(label, textAlign: TextAlign.end),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Divider(height: 14),
        LayoutBuilder(
          builder:
              (_, box) =>
                  box.maxWidth < MediaQuery.textScalerOf(context).scale(275)
                      ? Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          status,
                          Align(
                            alignment: Alignment.centerRight,
                            child: action,
                          ),
                        ],
                      )
                      : Row(
                        children: [
                          Expanded(child: status),
                          const SizedBox(width: 6),
                          Flexible(
                            child: Align(
                              alignment: Alignment.centerRight,
                              child: action,
                            ),
                          ),
                        ],
                      ),
        ),
      ],
    );
  }
}

class TodayAlert extends StatelessWidget {
  const TodayAlert({
    super.key,
    required this.label,
    required this.tone,
    required this.more,
    required this.onTap,
  });
  final String label;
  final Color tone;
  final bool more;
  final VoidCallback onTap;
  @override
  Widget build(BuildContext context) => Material(
    color: tone.withValues(alpha: .09),
    borderRadius: BorderRadius.circular(10),
    child: InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(10),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 9),
        child: Row(
          children: [
            Icon(Icons.warning_amber_rounded, color: tone, size: 18),
            const SizedBox(width: 7),
            Expanded(
              flex: 3,
              child: Text(
                label,
                style: TextStyle(color: tone, fontWeight: FontWeight.w700),
              ),
            ),
            if (more) ...[
              const SizedBox(width: 5),
              Flexible(
                child: Text(
                  context.t('cashDay.all'),
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.primary,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ],
            const Icon(Icons.chevron_right_rounded, size: 18),
          ],
        ),
      ),
    ),
  );
}
