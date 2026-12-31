import 'package:flutter/material.dart';

import '../../../core/services/admin_portal_service.dart';
import '../../../design_system/themes/six_mobile_color_scheme.dart';
import '../../../l10n/directory_text.dart';
import '../directory_access.dart';

/// Comparação somente para leitura. As ações permanecem nos cartões abaixo.
class DirectoryComparison extends StatelessWidget {
  const DirectoryComparison(this.accounts, {super.key});

  final List<AdminCommerce> accounts;

  @override
  Widget build(BuildContext context) {
    final colors = context.sixMobileColors;
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(16),
      side: BorderSide(color: colors.border),
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Material(
        color: colors.surface,
        shape: shape,
        clipBehavior: Clip.antiAlias,
        child: ExpansionTile(
          key: const ValueKey('directory-compare'),
          leading: Icon(Icons.compare_arrows_rounded, color: colors.accent),
          title: Text(directoryText(context, 'compare')),
          textColor: colors.titleText,
          collapsedTextColor: colors.titleText,
          shape: const Border(),
          collapsedShape: const Border(),
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
              child: Row(
                children: [
                  Icon(Icons.swipe_rounded, size: 18, color: colors.mutedText),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      directoryText(context, 'compareHint'),
                      style: TextStyle(fontSize: 12, color: colors.mutedText),
                    ),
                  ),
                ],
              ),
            ),
            SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              primary: false,
              child: DataTable(
                headingRowColor: WidgetStatePropertyAll(colors.softSurface),
                horizontalMargin: 14,
                columnSpacing: 18,
                dataRowMinHeight: 64,
                dataRowMaxHeight: double.infinity,
                columns: [
                  for (final field in [
                    'company',
                    'plan',
                    'financial',
                    'access',
                    'expires',
                    'payment',
                    'registered',
                  ])
                    DataColumn(label: Text(directoryText(context, field))),
                ],
                rows: [
                  for (final a in accounts)
                    DataRow(
                      cells: [
                        DataCell(
                          ConstrainedBox(
                            constraints: const BoxConstraints(maxWidth: 160),
                            child: Text(
                              a.name,
                              style: TextStyle(
                                color: colors.titleText,
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                        ),
                        DataCell(Text(planLabel(context, a))),
                        DataCell(
                          Text(
                            directoryText(context, a.paid ? 'paid' : 'unpaid'),
                          ),
                        ),
                        DataCell(Text(accessLabel(context, a))),
                        DataCell(Text(untilDate(context, a.expires))),
                        DataCell(Text(directoryDate(context, a.paidAt))),
                        DataCell(Text(directoryDate(context, a.registered))),
                      ],
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
