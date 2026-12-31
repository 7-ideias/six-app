import 'package:flutter/material.dart';
import '../../../data/models/onboarding_feature_catalog.dart';
import '../onboarding_shortcuts.dart';
import '../six_backend_loading.dart';
import '../../theme/web_theme_tokens.dart';

class OnboardingFeatureSettingsWeb extends StatefulWidget {
  const OnboardingFeatureSettingsWeb({super.key, required this.empresa});
  final String empresa;
  @override
  State<OnboardingFeatureSettingsWeb> createState() =>
      _OnboardingFeatureSettingsWebState();
}

class _OnboardingFeatureSettingsWebState
    extends State<OnboardingFeatureSettingsWeb> {
  late final state = OnboardingFeatureSettingsController(widget.empresa)
    ..load();
  @override
  void dispose() {
    state.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ListenableBuilder(
    listenable: state,
    builder: (context, _) {
      final tokens = WebThemeTokens.of(context);
      String tr(String pt, String en, String es) =>
          shortcutText(context, pt, en, es);
      return SizedBox(
        width: 640,
        child: ConstrainedBox(
          constraints: BoxConstraints(
            maxHeight: MediaQuery.sizeOf(context).height * .65,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(moduleHelp(context)),
              const SizedBox(height: 8),
              if (!state.loaded && state.busy)
                SixBackendLoading(
                  compact: true,
                  title: tr(
                    'Carregando preferências',
                    'Loading preferences',
                    'Cargando preferencias',
                  ),
                  subtitle: '',
                ),
              if (state.loaded)
                Flexible(
                  child: ListView(
                    shrinkWrap: true,
                    children: [
                      for (final group
                          in OnboardingFeatureCatalog.groups.entries)
                        Card(
                          color: tokens.surfaceElevated,
                          child: Padding(
                            padding: const EdgeInsets.all(12),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  moduleGroupLabel(context, group.key),
                                  style:
                                      Theme.of(context).textTheme.titleMedium,
                                ),
                                for (final code in group.value)
                                  SwitchListTile(
                                    dense: true,
                                    value: !state.hidden.contains(code),
                                    onChanged:
                                        state.busy
                                            ? null
                                            : (value) =>
                                                state.setVisible(code, value),
                                    title: Text(moduleLabel(context, code)),
                                    subtitle:
                                        state.suggestions.contains(code)
                                            ? Text(moduleSuggestion(context))
                                            : null,
                                  ),
                              ],
                            ),
                          ),
                        ),
                      SwitchListTile(
                        value: state.reminderOff == false,
                        onChanged: state.busy ? null : state.setReminder,
                        title: Text(
                          tr(
                            'Lembretes da configuração inicial',
                            'Initial setup reminders',
                            'Recordatorios de configuración inicial',
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              if (state.busy && state.loaded) const LinearProgressIndicator(),
              if (state.error)
                TextButton(
                  onPressed: state.busy ? null : state.load,
                  child: Text(
                    tr(
                      'Falha. Recarregar',
                      'Failed. Reload',
                      'Error. Recargar',
                    ),
                  ),
                ),
              if (state.saved)
                Text(
                  tr(
                    'Preferências salvas',
                    'Preferences saved',
                    'Preferencias guardadas',
                  ),
                ),
              if (state.loaded)
                Wrap(
                  alignment: WrapAlignment.end,
                  spacing: 8,
                  children: [
                    TextButton(
                      onPressed: state.busy ? null : state.showAll,
                      child: Text(
                        tr('Restaurar todos', 'Restore all', 'Restaurar todos'),
                      ),
                    ),
                    FilledButton(
                      onPressed: state.busy ? null : state.save,
                      child: Text(
                        tr(
                          'Salvar preferências',
                          'Save preferences',
                          'Guardar preferencias',
                        ),
                      ),
                    ),
                  ],
                ),
            ],
          ),
        ),
      );
    },
  );
}
