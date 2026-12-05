import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:sixpos/data/models/operational_procedure_persistence_models.dart';
import 'package:sixpos/l10n/six_i18n.dart';
import 'package:sixpos/providers/locale_settings_provider.dart';

import 'six_backend_loading.dart';

class ProcedureSummaryBody extends StatelessWidget {
  const ProcedureSummaryBody({
    super.key,
    required this.summary,
    required this.builder,
  });
  final Future<OperationalProcedureAnalytics> summary;
  final Widget Function(OperationalProcedureAnalytics) builder;

  @override
  Widget build(BuildContext context) =>
      FutureBuilder<OperationalProcedureAnalytics>(
        key: ObjectKey(summary),
        future: summary,
        builder: (context, snapshot) {
          if (snapshot.hasError) return Text(context.t('homeToday.error'));
          final data = snapshot.data;
          if (data == null) {
            return SixBackendLoading(
              title: context.t('homeToday.loading'),
              subtitle: context.t('homeToday.loadingHint'),
              compact: true,
              animation: SixBackendLoadingAnimation.skeletonPulse,
            );
          }
          if (data.totalExecutions == 0) {
            return Text(context.t('procedimentos.analyticsEmpty'));
          }
          return builder(data);
        },
      );
}

class ProcedureCompletionRing extends StatelessWidget {
  const ProcedureCompletionRing({
    super.key,
    required this.rate,
    required this.color,
    required this.track,
  });
  final double rate;
  final Color color;
  final Color track;

  @override
  Widget build(BuildContext context) {
    final locale = context.watch<LocaleSettingsProvider>();
    final label = context.t('procedimentos.analyticsCompletion');
    final percent = locale.formatPercent(rate);
    return Tooltip(
      message: '$label · $percent',
      child: Semantics(
        label: label,
        value: percent,
        child: ExcludeSemantics(
          child: SizedBox.square(
            dimension: 76,
            child: TweenAnimationBuilder<double>(
              tween: Tween(begin: 0, end: rate.clamp(0, 100).toDouble() / 100),
              duration:
                  MediaQuery.disableAnimationsOf(context)
                      ? Duration.zero
                      : const Duration(milliseconds: 420),
              curve: Curves.easeOut,
              builder:
                  (context, value, _) => Stack(
                    fit: StackFit.expand,
                    children: [
                      CircularProgressIndicator(
                        value: value,
                        strokeWidth: 6,
                        color: color,
                        backgroundColor: track,
                      ),
                      Padding(
                        padding: const EdgeInsets.all(10),
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          child: Text(
                            locale.formatPercent(value * 100),
                            style: Theme.of(context).textTheme.titleLarge
                                ?.copyWith(fontWeight: FontWeight.w700),
                          ),
                        ),
                      ),
                    ],
                  ),
            ),
          ),
        ),
      ),
    );
  }
}
