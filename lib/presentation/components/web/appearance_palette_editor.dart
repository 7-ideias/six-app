import 'package:flutter/material.dart';
import '../../../domain/models/aparencia_models.dart';
import '../../../design_system/helpers/six_color_contrast.dart';
import '../../../l10n/six_i18n.dart';
import '../../theme/web_theme_tokens.dart';
import 'six_web_select_field.dart';

class AppearancePaletteEditor extends StatelessWidget {
  const AppearancePaletteEditor({
    super.key,
    required this.palette,
    required this.onChanged,
  });
  final PaletaSistema palette;
  final ValueChanged<PaletaSistema> onChanged;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final tokens = WebThemeTokens.of(context);
    return Material(
      color: tokens.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
        side: BorderSide(color: tokens.cardBorder),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              context.t('appearanceSettings.palette'),
              style: theme.textTheme.titleMedium?.copyWith(
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 8),
            _buildColorSelector(
              context,
              role: 'primary',
              color: palette.primaria,
              onColorSelected:
                  (value) =>
                      onChanged(palette.withBrandColors(primaria: value)),
            ),
            const SizedBox(height: 8),
            _buildColorSelector(
              context,
              role: 'secondary',
              color: palette.secundaria,
              onColorSelected:
                  (value) =>
                      onChanged(palette.withBrandColors(secundaria: value)),
            ),
            const SizedBox(height: 8),
            _buildColorSelector(
              context,
              role: 'accent',
              color: palette.destaque,
              onColorSelected:
                  (value) =>
                      onChanged(palette.withBrandColors(destaque: value)),
            ),
            const SizedBox(height: 8),
            _buildColorSelector(
              context,
              role: 'alert',
              color: palette.alerta,
              onColorSelected:
                  (value) => onChanged(palette.withBrandColors(alerta: value)),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildColorSelector(
    BuildContext context, {
    required String role,
    required Color color,
    required ValueChanged<Color> onColorSelected,
  }) {
    final tokens = WebThemeTokens.of(context);
    const choices = {
      'royal': Color(0xFF2563EB),
      'emerald': Color(0xFF10B981),
      'blue': Color(0xFF1F3C88),
      'periwinkle': Color(0xFF5E81F4),
      'green': Color(0xFF0FA958),
      'amber': Color(0xFFF59E0B),
      'purple': Color(0xFF7C3AED),
      'red': Color(0xFFEF4444),
      'sky': Color(0xFF0EA5E9),
      'graphite': Color(0xFF111827),
    };
    final label = context.t('appearanceSettings.$role');
    final description = context.t('appearanceSettings.role.$role');
    final colors = {
      for (final entry in choices.entries)
        context.t('appearanceSettings.swatch.${entry.key}'): entry.value,
    };
    final hex =
        '#${color.toARGB32().toRadixString(16).padLeft(8, '0').substring(2).toUpperCase()}';
    final current =
        colors.entries
            .where((entry) => entry.value == color)
            .firstOrNull
            ?.key ??
        hex;
    colors.putIfAbsent(current, () => color);
    return SixWebSelectField(
      label: label,
      value: current,
      displayValue: description,
      items: colors.keys.toList(),
      tooltip: '$label · $description · $current ($hex)',
      leadingBuilder: (name, selected) {
        final value = colors[name]!;
        return Container(
          width: 28,
          height: 28,
          decoration: BoxDecoration(
            color: value,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: tokens.cardBorder),
          ),
          child:
              selected
                  ? Icon(
                    Icons.check_rounded,
                    size: 18,
                    color: SixColorContrast.onColor(value),
                  )
                  : null,
        );
      },
      onSelected: (name) => onColorSelected(colors[name]!),
    );
  }
}
