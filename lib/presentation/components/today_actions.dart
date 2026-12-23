import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:sixpos/data/models/today_query.dart';
import 'package:sixpos/data/models/workspace_home_insights.dart';
import 'package:sixpos/l10n/six_i18n.dart';
import 'package:sixpos/providers/locale_settings_provider.dart';

class TodayMetricAction extends StatelessWidget {
  const TodayMetricAction({
    super.key,
    required this.metric,
    required this.onOpen,
    required this.child,
  });
  final WorkspaceHomeInsight metric;
  final ValueChanged<String>? onOpen;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    if (onOpen == null || (metric.value ?? 0) <= 0) return child;
    return Material(
      type: MaterialType.transparency,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => onOpen!(metric.key),
        child: Row(
          children: [
            Expanded(child: child),
            const Icon(Icons.chevron_right_rounded, size: 18),
          ],
        ),
      ),
    );
  }
}

class TodayFilterBar extends StatelessWidget {
  const TodayFilterBar({super.key, required this.query, required this.clear});
  final TodayQuery query;
  final VoidCallback clear;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: query,
    builder: (context, _) {
      final locale = context.watch<LocaleSettingsProvider>();
      return Row(
        children: [
          const BackButton(),
          Expanded(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: [
                  if (query.indicator != null)
                    InputChip(
                      label: Text(context.t('homeToday.${query.indicator}')),
                      onDeleted: () => query.remove(),
                    )
                  else
                    Text(context.t('homeToday.${query.section.jsonKey}')),
                  if (query.count != null)
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      child: Text(
                        '${context.t("homeToday.results")} · ${locale.formatInteger(query.count!)}',
                      ),
                    ),
                ],
              ),
            ),
          ),
          IconButton(
            tooltip: context.t('homeToday.clear'),
            onPressed: clear,
            icon: const Icon(Icons.filter_alt_off_outlined),
          ),
        ],
      );
    },
  );
}
