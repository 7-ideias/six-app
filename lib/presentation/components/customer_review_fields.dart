import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/locale_settings_provider.dart';
import '../../core/services/customer_review_service.dart';
import '../../l10n/customer_review.dart';

String reviewDate(BuildContext context, Object? raw) {
  final value = raw?.toString() ?? '';
  final date =
      DateTime.tryParse(
        RegExp(r'(Z|[+-]\d\d:\d\d)$').hasMatch(value) ? value : '${value}Z',
      );
  if (date == null) return '—';
  final company = context.watch<LocaleSettingsProvider?>();
  if (company != null) return company.formatDateTime(date);
  final locale = MaterialLocalizations.of(context);
  return '${locale.formatShortDate(date)} · ${locale.formatTimeOfDay(TimeOfDay.fromDateTime(date))}';
}

class ReviewChange extends StatelessWidget {
  const ReviewChange(this.field, this.diff, {super.key});
  final String field;
  final ReviewData diff;
  @override
  Widget build(BuildContext context) {
    String value(String key) =>
        diff[key]?.toString().isNotEmpty == true ? diff[key].toString() : '—';
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(context.review(field), style: theme.textTheme.labelMedium),
          const SizedBox(height: 4),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: Text(value('before'))),
              const Padding(
                padding: EdgeInsets.symmetric(horizontal: 8),
                child: Icon(Icons.arrow_forward_rounded, size: 18),
              ),
              Expanded(
                child: Text(
                  value('after'),
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class ReviewEvent extends StatelessWidget {
  const ReviewEvent(this.entry, {super.key});
  final ReviewData entry;
  @override
  Widget build(BuildContext context) {
    final actor = entry['actor'] as String? ?? '';
    final details = (entry['changes'] as Map? ?? {}).entries;
    final title = Text(
      context.review(entry['action']),
      style: const TextStyle(fontWeight: FontWeight.w600),
    );
    final subtitle = Text(
      [
        reviewDate(context, entry['at']),
        context.review(entry['mode']),
        if (actor.isNotEmpty) actor,
      ].join(' · '),
    );
    final icon = Icon(switch (entry['action']) {
      'APPROVED' || 'UPDATED' || 'CONFIRMED' => Icons.check_circle_outline,
      'REJECTED' || 'REVOKED' => Icons.block_outlined,
      _ => Icons.history_rounded,
    }, size: 20);
    if (details.isEmpty) {
      return ListTile(
        contentPadding: EdgeInsets.zero,
        leading: icon,
        title: title,
        subtitle: subtitle,
      );
    }
    return ExpansionTile(
      tilePadding: EdgeInsets.zero,
      leading: icon,
      title: title,
      subtitle: subtitle,
      children: [
        for (final item in details) ReviewChange(item.key, item.value),
      ],
    );
  }
}
