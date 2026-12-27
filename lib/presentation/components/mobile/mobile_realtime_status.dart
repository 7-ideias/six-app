import 'package:flutter/material.dart';

import '../../../core/services/connection_monitor.dart';
import '../../../l10n/six_i18n.dart';

class MobileRealtimeStatus extends StatelessWidget {
  const MobileRealtimeStatus({super.key, this.monitor});

  final ConnectionMonitor? monitor;

  @override
  Widget build(BuildContext context) {
    final source = monitor ?? ConnectionMonitor.instance;
    return ListenableBuilder(
      listenable: source,
      builder: (context, _) {
        if (source.state != LinkState.limited) return const SizedBox.shrink();
        return Tooltip(
          message: context.t('link.limitedShort'),
          child: const Padding(
            padding: EdgeInsets.symmetric(horizontal: 8),
            child: Icon(Icons.sync_disabled_rounded, size: 18),
          ),
        );
      },
    );
  }
}
