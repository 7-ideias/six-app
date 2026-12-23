import 'package:flutter/material.dart';
import 'package:sixpos/l10n/six_i18n.dart';

class WorkspaceRefreshStatus extends StatelessWidget {
  const WorkspaceRefreshStatus({
    super.key,
    required this.loading,
    required this.lastUpdate,
    required this.style,
  });

  final bool loading;
  final String? lastUpdate;
  final TextStyle? style;

  @override
  Widget build(BuildContext context) {
    // Reserve both text heights even when the localized timestamp wraps.
    return IndexedStack(
      index: loading ? 1 : 0,
      alignment: AlignmentDirectional.topStart,
      children: [
        Text(
          lastUpdate == null ? '' : '${context.t('homeToday.updated')}: $lastUpdate',
          style: style,
        ),
        Text(context.t('homeToday.updating'), style: style),
      ],
    );
  }
}
