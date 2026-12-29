import 'package:flutter/material.dart';
import '../../../core/services/admin_portal_service.dart';
import '../../../l10n/directory_text.dart';
import '../../theme/web_theme_tokens.dart';
import '../directory_access.dart';
import '../directory_controls.dart';

class AdminAccountsTable extends StatelessWidget {
  const AdminAccountsTable(this.accounts, this.refresh, {super.key});
  final List<AdminCommerce> accounts;
  final Future<void> Function() refresh;
  @override
  Widget build(BuildContext c) {
    final t = WebThemeTokens.of(c);
    if (accounts.isEmpty) return Text(directoryText(c, 'noBusiness'));
    return Material(
      color: t.cardBackground,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(20),
        side: BorderSide(color: t.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Padding(
            padding: const EdgeInsets.all(20),
            child: Text(
              '${directoryText(c, "businesses")} · ${accounts.length}',
              style: Theme.of(
                c,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
            ),
          ),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: DataTable(
              columnSpacing: 22,
              horizontalMargin: 18,
              dataRowMinHeight: 76,
              dataRowMaxHeight: double.infinity,
              headingRowColor: WidgetStatePropertyAll(t.surfaceMuted),
              columns: [
                for (final key in [
                  'businesses',
                  'registered',
                  'payment',
                  'expires',
                  'financial',
                  'access',
                  'grant',
                ])
                  DataColumn(label: Text(directoryText(c, key))),
              ],
              rows: [
                for (final a in accounts)
                  DataRow(
                    key: ValueKey(a.id),
                    cells: [
                      DataCell(
                        SizedBox(
                          width: 200,
                          child: Padding(
                            padding: const EdgeInsets.symmetric(vertical: 12),
                            child: Column(
                              mainAxisSize: MainAxisSize.min,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  a.name,
                                  style: const TextStyle(
                                    fontWeight: FontWeight.w700,
                                  ),
                                ),
                                Text(
                                  planLabel(c, a),
                                  style: TextStyle(color: t.secondaryText),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                      DataCell(Text(directoryDate(c, a.registered))),
                      DataCell(Text(directoryDate(c, a.paidAt))),
                      DataCell(Text(untilDate(c, a.expires))),
                      DataCell(
                        DirectoryBadge(
                          directoryText(c, a.paid ? 'paid' : 'unpaid'),
                          a.paid ? t.success : t.danger,
                        ),
                      ),
                      DataCell(
                        DirectoryBadge(
                          accessLabel(c, a),
                          a.manual
                              ? t.info
                              : a.paid
                              ? t.success
                              : a.trial
                              ? t.warning
                              : t.danger,
                        ),
                      ),
                      DataCell(Center(child: AccessToggle(a, refresh))),
                    ],
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
