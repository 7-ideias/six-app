import 'package:flutter/material.dart';

import '../../../core/services/connection_monitor.dart';
import '../../../l10n/six_i18n.dart';
import '../../theme/web_theme_tokens.dart';

class WebRealtimeStatus extends StatelessWidget {
  const WebRealtimeStatus({super.key, required this.connected, this.monitor});

  final bool connected;
  final ConnectionMonitor? monitor;

  @override
  Widget build(BuildContext context) {
    final source = monitor ?? ConnectionMonitor.instance;
    return ListenableBuilder(
      listenable: source,
      builder: (context, _) {
        final limited = source.state == LinkState.limited;
        if (!limited && (!connected || source.paused)) {
          return const SizedBox.shrink();
        }
        final theme = Theme.of(context);
        final tokens = WebThemeTokens.of(context);
        final corStatus = limited ? tokens.warning : tokens.success;
        return Container(
          key: const Key('web-header-backend-status'),
          height: 36,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          decoration: BoxDecoration(
            color: tokens.surfaceMuted,
            borderRadius: BorderRadius.circular(999),
            border: Border.all(color: tokens.cardBorder),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Container(
                width: 10,
                height: 10,
                decoration: BoxDecoration(
                  color: corStatus,
                  shape: BoxShape.circle,
                  boxShadow: <BoxShadow>[
                    BoxShadow(
                      color: corStatus.withValues(alpha: 0.30),
                      blurRadius: 8,
                      offset: const Offset(0, 2),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 8),
              Text(
                limited
                    ? context.t('link.limitedShort')
                    : context.t('common.online'),
                style: theme.textTheme.labelMedium?.copyWith(
                  color: tokens.primaryText,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
