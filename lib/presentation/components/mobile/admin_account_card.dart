import 'package:flutter/material.dart';
import '../../../core/services/admin_portal_service.dart';
import '../../../design_system/themes/six_mobile_color_scheme.dart';
import '../../../design_system/themes/six_mobile_palette.dart';
import '../../../l10n/billing_texts.dart';
import '../../../l10n/directory_text.dart';
import '../../../l10n/storage_texts.dart';
import '../directory_access.dart';
import '../directory_controls.dart';

class AdminAccountCard extends StatelessWidget {
  const AdminAccountCard(
    this.a,
    this.refresh, {
    super.key,
    this.onBilling,
    this.onStorage,
  });
  final AdminCommerce a;
  final Future<void> Function() refresh;
  final ValueChanged<AdminCommerce>? onBilling;
  final ValueChanged<AdminCommerce>? onStorage;

  @override
  Widget build(BuildContext c) {
    final t = c.sixMobileColors;
    final dark = Theme.of(c).brightness == Brightness.dark;
    final success =
        dark ? SixMobilePalette.successDark : SixMobilePalette.successLight;
    final warning =
        dark ? SixMobilePalette.warningDark : SixMobilePalette.warningLight;
    final hasId = a.id.trim().isNotEmpty;
    final dates = {
      'registered': directoryDate(c, a.registered),
      'payment': directoryDate(c, a.paidAt),
      'expires': untilDate(c, a.expires),
    };
    return Card(
      color: t.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: t.border),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              a.name,
              style: Theme.of(
                c,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
            ),
            Text(planLabel(c, a), style: TextStyle(color: t.mutedText)),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 6,
              children: [
                DirectoryBadge(
                  directoryText(c, a.paid ? 'paid' : 'unpaid'),
                  a.paid ? success : t.error,
                ),
                DirectoryBadge(
                  accessLabel(c, a),
                  a.manual
                      ? t.accent
                      : a.paid
                      ? success
                      : a.trial
                      ? warning
                      : t.error,
                ),
              ],
            ),
            const Divider(height: 24),
            for (final entry in dates.entries)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        directoryText(c, entry.key),
                        style: TextStyle(color: t.mutedText),
                      ),
                    ),
                    Flexible(
                      child: Text(entry.value, textAlign: TextAlign.end),
                    ),
                  ],
                ),
              ),
            const Divider(height: 24),
            Row(
              children: [
                Expanded(child: Text(directoryText(c, 'grant'))),
                if (hasId)
                  AccessToggle(a, refresh)
                else
                  Switch.adaptive(value: a.indefinite, onChanged: null),
              ],
            ),
            if (hasId) ...[
              if (onBilling case final billing?)
                _shortcut(
                  c,
                  'billing',
                  Icons.lock_open_outlined,
                  billingText(c, 'title'),
                  billing,
                ),
              if (onStorage case final storage?)
                _shortcut(
                  c,
                  'storage',
                  Icons.cloud_outlined,
                  storageText(c, 'view'),
                  storage,
                ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _shortcut(
    BuildContext context,
    String action,
    IconData icon,
    String label,
    ValueChanged<AdminCommerce> open,
  ) {
    final colors = context.sixMobileColors;
    final company = a.name.trim().isEmpty ? a.id : a.name;
    return Padding(
      padding: const EdgeInsets.only(top: 8),
      child: OutlinedButton.icon(
        key: ValueKey('admin-account-$action-${a.id}'),
        onPressed: () => open(a),
        style: OutlinedButton.styleFrom(
          minimumSize: const Size.fromHeight(48),
          foregroundColor: colors.accent,
          backgroundColor: colors.softAccentSurface,
          side: BorderSide(color: colors.border),
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        ),
        icon: Icon(icon, size: 20),
        label: Text(
          label,
          semanticsLabel: '$label · $company',
          textAlign: TextAlign.center,
        ),
      ),
    );
  }
}
