import '../../../core/services/connection_art.dart';
import 'dart:ui';
import 'package:flutter/material.dart';
import '../../../l10n/six_i18n.dart';
import '../../theme/web_theme_tokens.dart';

class WebConnectionPanel extends StatelessWidget {
  const WebConnectionPanel({
    super.key,
    required this.title,
    required this.message,
    required this.icon,
    required this.busy,
    required this.action,
    required this.onAction,
    this.last,
  });
  final String title, message, action;
  final String? last;
  final IconData icon;
  final bool busy;
  final VoidCallback onAction;

  @override
  Widget build(BuildContext context) {
    final colors = WebThemeTokens.of(context);
    final art = ConnectionArt.instance.bytes;
    return BackdropFilter(
      filter: ImageFilter.blur(sigmaX: 11, sigmaY: 11),
      child: ColoredBox(
        color: const Color(0x99061732),
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: TweenAnimationBuilder<double>(
              duration: Duration(
                milliseconds: MediaQuery.disableAnimationsOf(context) ? 0 : 280,
              ),
              tween: Tween(begin: 0, end: 1),
              builder:
                  (_, t, child) => Opacity(
                    opacity: t,
                    child: Transform.scale(scale: .96 + t * .04, child: child),
                  ),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 560),
                child: Material(
                  color: colors.surfaceElevated,
                  borderRadius: BorderRadius.circular(24),
                  child: Padding(
                    padding: const EdgeInsets.all(32),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        if (art != null && icon != Icons.receipt_long_rounded)
                          Image.memory(
                            art,
                            width: 144,
                            height: 96,
                            fit: BoxFit.contain,
                            excludeFromSemantics: true,
                            errorBuilder: (_, __, ___) => Icon(icon, size: 44),
                          )
                        else
                          CircleAvatar(
                            radius: 36,
                            backgroundColor: colors.surfaceMuted,
                            child: Icon(icon, size: 36, color: colors.info),
                          ),
                        const SizedBox(height: 20),
                        Text(
                          title,
                          textAlign: TextAlign.center,
                          style: Theme.of(
                            context,
                          ).textTheme.headlineSmall?.copyWith(
                            color: colors.primaryText,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 12),
                        Text(
                          message,
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: colors.secondaryText,
                            height: 1.5,
                          ),
                        ),
                        const SizedBox(height: 24),
                        FilledButton(
                          onPressed: busy ? null : onAction,
                          child: Text(
                            busy
                                ? (icon == Icons.receipt_long_rounded
                                    ? context.t('link.wait')
                                    : context.t('link.checking'))
                                : action,
                          ),
                        ),
                        if (last != null)
                          Padding(
                            padding: const EdgeInsets.only(top: 16),
                            child: Text(
                              last!,
                              style: TextStyle(color: colors.secondaryText),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
