import 'package:flutter/material.dart';

import '../../design_system/themes/app_theme.dart';
import '../../design_system/helpers/six_color_contrast.dart';
import 'web_theme_tokens.dart';

/// Uses the same appearance palette and state rules as the application theme.
/// Page-local themes must not turn informational/status colors into CTA colors.
abstract final class SixWebActionStyles {
  static ThemeData _canonical(ThemeData theme) => AppTheme.getThemeWithScheme(
    theme.colorScheme,
    isDark: theme.brightness == Brightness.dark,
    visualDensity: theme.visualDensity,
  );

  static ButtonStyle primary(BuildContext context) =>
      _canonical(Theme.of(context)).filledButtonTheme.style!;

  static ButtonStyle secondary(BuildContext context) => _secondary(
    Theme.of(context),
    _canonical(Theme.of(context)).outlinedButtonTheme.style!,
  );

  static ButtonStyle dangerSecondary(BuildContext context) {
    final theme = Theme.of(context);
    return _secondary(
      theme,
      _canonical(theme).outlinedButtonTheme.style!,
      danger: true,
    );
  }

  static ButtonStyle _secondary(
    ThemeData theme,
    ButtonStyle base, {
    bool danger = false,
  }) {
    final tokens =
        theme.extension<WebThemeTokens>() ?? WebThemeTokens.resolve(theme);
    final scheme = theme.colorScheme;
    final dark = theme.brightness == Brightness.dark;
    final tint = danger ? tokens.danger : scheme.secondaryContainer;
    final background = Color.alphaBlend(
      tint.withValues(
        alpha:
            danger
                ? 0.12
                : dark
                ? 0.42
                : 0.20,
      ),
      tokens.surface,
    );
    final foreground = SixColorContrast.ensureForeground(
      danger ? tokens.danger : tokens.primaryText,
      background,
    );
    final border = SixColorContrast.ensureForeground(
      Color.lerp(background, tint, 0.42)!,
      tokens.surface,
      minimumRatio: SixColorContrast.minimumComponentRatio,
    );
    return base.copyWith(
      backgroundColor: WidgetStateProperty.resolveWith(
        (states) =>
            states.contains(WidgetState.disabled)
                ? tokens.disabledBackground
                : background,
      ),
      foregroundColor: WidgetStateProperty.resolveWith(
        (states) =>
            states.contains(WidgetState.disabled)
                ? tokens.disabledForeground
                : foreground,
      ),
      overlayColor: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.disabled)) return null;
        if (states.contains(WidgetState.pressed)) {
          return foreground.withValues(alpha: 0.10);
        }
        if (states.contains(WidgetState.hovered)) {
          return foreground.withValues(alpha: 0.05);
        }
        return null;
      }),
      side: WidgetStateProperty.resolveWith((states) {
        if (states.contains(WidgetState.disabled)) {
          return BorderSide(color: tokens.cardBorder);
        }
        if (states.contains(WidgetState.focused)) {
          return BorderSide(color: foreground, width: 2);
        }
        return BorderSide(color: border);
      }),
    );
  }

  static ButtonStyle text(BuildContext context) =>
      _canonical(Theme.of(context)).textButtonTheme.style!;

  static ButtonStyle icon(BuildContext context) =>
      _canonical(Theme.of(context)).iconButtonTheme.style!;

  static ButtonStyle danger(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final base = primary(context);
    return base.copyWith(
      backgroundColor: WidgetStateProperty.resolveWith(
        (states) =>
            states.contains(WidgetState.disabled)
                ? base.backgroundColor?.resolve(states)
                : scheme.errorContainer,
      ),
      foregroundColor: WidgetStateProperty.resolveWith(
        (states) =>
            states.contains(WidgetState.disabled)
                ? base.foregroundColor?.resolve(states)
                : scheme.onErrorContainer,
      ),
      overlayColor: WidgetStateProperty.resolveWith(
        (states) =>
            states.contains(WidgetState.disabled)
                ? null
                : scheme.onErrorContainer.withValues(alpha: 0.12),
      ),
    );
  }

  static ButtonStyle dangerText(BuildContext context) {
    final base = text(context);
    final color = Theme.of(context).colorScheme.error;
    return base.copyWith(
      foregroundColor: WidgetStateProperty.resolveWith(
        (states) =>
            states.contains(WidgetState.disabled)
                ? base.foregroundColor?.resolve(states)
                : color,
      ),
      overlayColor: WidgetStateProperty.resolveWith(
        (states) =>
            states.contains(WidgetState.disabled)
                ? null
                : color.withValues(alpha: 0.12),
      ),
    );
  }

  static ThemeData apply(ThemeData theme) {
    final canonical = _canonical(theme);
    return theme.copyWith(
      filledButtonTheme: canonical.filledButtonTheme,
      elevatedButtonTheme: ElevatedButtonThemeData(
        style: canonical.filledButtonTheme.style,
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: _secondary(theme, canonical.outlinedButtonTheme.style!),
      ),
      textButtonTheme: canonical.textButtonTheme,
      iconButtonTheme: canonical.iconButtonTheme,
      segmentedButtonTheme: canonical.segmentedButtonTheme,
    );
  }
}
