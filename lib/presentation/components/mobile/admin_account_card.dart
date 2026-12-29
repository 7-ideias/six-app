import 'package:flutter/material.dart';
import '../../../core/services/admin_portal_service.dart';
import '../../../design_system/themes/six_mobile_color_scheme.dart';
import '../../../l10n/directory_text.dart';
import '../directory_access.dart';
import '../directory_controls.dart';

class AdminAccountCard extends StatelessWidget {
  const AdminAccountCard(this.a, this.refresh, {super.key});
  final AdminCommerce a;
  final Future<void> Function() refresh;
  @override
  Widget build(BuildContext c) {
    final t = c.sixMobileColors;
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
                  a.paid ? t.accent : t.error,
                ),
                DirectoryBadge(accessLabel(c, a), t.primary),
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
                AccessToggle(a, refresh),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
