import '../../../core/services/connection_art.dart';
import 'package:flutter/material.dart';
import '../../../design_system/themes/six_mobile_color_scheme.dart';
import '../../../l10n/six_i18n.dart';

class MobileConnectionPanel extends StatelessWidget {
  const MobileConnectionPanel({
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
    final c = context.sixMobileColors;
    final art = ConnectionArt.instance.bytes;
    return ColoredBox(
      color: const Color(0xAA061732),
      child: SafeArea(
        child: Align(
          alignment: Alignment.bottomCenter,
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(12),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 500),
              child: Material(
                color: c.surface,
                borderRadius: BorderRadius.circular(24),
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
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
                        Align(
                          alignment: Alignment.centerLeft,
                          child: CircleAvatar(
                            radius: 26,
                            backgroundColor: c.softAccentSurface,
                            child: Icon(icon, color: c.accent),
                          ),
                        ),
                      const SizedBox(height: 18),
                      Text(
                        title,
                        style: Theme.of(context).textTheme.titleLarge?.copyWith(
                          color: c.titleText,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        message,
                        style: TextStyle(color: c.mutedText, height: 1.45),
                      ),
                      if (last != null)
                        Padding(
                          padding: const EdgeInsets.only(top: 14),
                          child: Text(
                            last!,
                            style: TextStyle(color: c.mutedText),
                          ),
                        ),
                      const SizedBox(height: 24),
                      FilledButton(
                        style: FilledButton.styleFrom(
                          minimumSize: const Size(48, 50),
                          backgroundColor: c.accent,
                          foregroundColor: c.onAccent,
                        ),
                        onPressed: busy ? null : onAction,
                        child: Text(
                          busy
                              ? (icon == Icons.receipt_long_rounded
                                  ? context.t('link.wait')
                                  : context.t('link.checking'))
                              : action,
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
    );
  }
}
