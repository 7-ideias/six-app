import 'package:flutter/material.dart';
import 'package:sixpos/data/models/workspace_home_insights.dart';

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
    if (onOpen == null) return child;
    const arrowSize = 18.0;
    if ((metric.value ?? 0) <= 0) {
      return Padding(
        padding: const EdgeInsetsDirectional.only(end: arrowSize),
        child: child,
      );
    }
    return Material(
      type: MaterialType.transparency,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => onOpen!(metric.key),
        child: Row(
          children: [
            Expanded(child: child),
            const Icon(Icons.chevron_right_rounded, size: arrowSize),
          ],
        ),
      ),
    );
  }
}
