import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../domain/models/aparencia_models.dart';
import '../../../l10n/six_i18n.dart';
import '../../../providers/theme_provider.dart';

/// The current mode comes from the same provider used by the avatar menu.
class AppearanceThemeSelector extends StatelessWidget {
  const AppearanceThemeSelector({super.key, required this.onEdited});

  final VoidCallback onEdited;

  @override
  Widget build(BuildContext context) {
    final mode = context.select<ThemeProvider, ThemeMode>((p) => p.themeMode);
    final isDark = mode == ThemeMode.dark ||
        (mode == ThemeMode.system &&
            MediaQuery.platformBrightnessOf(context) == Brightness.dark);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(context.t('appearanceSettings.theme'),
            style: Theme.of(context).textTheme.labelMedium),
        const SizedBox(height: 4),
        SegmentedButton<TemaSistema>(
          showSelectedIcon: false,
          segments: [
            ButtonSegment(
              value: TemaSistema.claro,
              label: Text(context.t('appearanceSettings.light')),
              icon: const Icon(Icons.light_mode_outlined, size: 17),
            ),
            ButtonSegment(
              value: TemaSistema.escuro,
              label: Text(context.t('appearanceSettings.dark')),
              icon: const Icon(Icons.dark_mode_outlined, size: 17),
            ),
          ],
          selected: {isDark ? TemaSistema.escuro : TemaSistema.claro},
          onSelectionChanged: (values) {
            context.read<ThemeProvider>().setTheme(values.single);
            onEdited();
          },
        ),
      ],
    );
  }
}
