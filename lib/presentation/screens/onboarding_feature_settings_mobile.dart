import 'package:flutter/material.dart';
import '../../data/models/onboarding_feature_catalog.dart';
import '../../design_system/themes/six_mobile_color_scheme.dart';
import '../components/mobile/six_mobile_page_shell.dart';
import '../components/onboarding_shortcuts.dart';
import '../components/six_backend_loading.dart';

class OnboardingFeatureSettingsMobile extends StatefulWidget {
  const OnboardingFeatureSettingsMobile({super.key, required this.empresa});
  final String empresa;
  @override
  State<OnboardingFeatureSettingsMobile> createState() =>
      _OnboardingFeatureSettingsMobileState();
}

class _OnboardingFeatureSettingsMobileState
    extends State<OnboardingFeatureSettingsMobile> {
  late final state = OnboardingFeatureSettingsController(widget.empresa)
    ..load();
  @override
  void dispose() {
    state.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.sixMobileColors;
    String tr(String pt, String en, String es) =>
        shortcutText(context, pt, en, es);
    return SixMobilePageShell(
      title: tr('Funcionalidades', 'Features', 'Funcionalidades'),
      backgroundColor: colors.background,
      primaryColor: colors.primary,
      secondaryColor: colors.secondary,
      accentColor: colors.accent,
      bodyBuilder:
          (context, controller, topInset) => ListenableBuilder(
            listenable: state,
            builder:
                (context, _) => ListView(
                  controller: controller,
                  padding: EdgeInsets.fromLTRB(16, topInset + 12, 16, 24),
                  children: [
                    Text(moduleHelp(context)),
                    const SizedBox(height: 12),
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
                    if (state.loaded) ...[
                      for (final group
                          in OnboardingFeatureCatalog.groups.entries) ...[
                        Text(
                          moduleGroupLabel(context, group.key),
                          style: Theme.of(context).textTheme.titleMedium,
                        ),
                        const SizedBox(height: 6),
                        Card(
                          color: colors.surface,
                          child: Column(
                            children: [
                              for (final code in group.value)
                                SwitchListTile(
                                  value: !state.hidden.contains(code),
                                  onChanged:
                                      state.busy
                                          ? null
                                          : (v) => state.setVisible(code, v),
                                  title: Text(moduleLabel(context, code)),
                                  subtitle:
                                      state.suggestions.contains(code)
                                          ? Text(moduleSuggestion(context))
                                          : null,
                                ),
                            ],
                          ),
                        ),
                        const SizedBox(height: 12),
                      ],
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
                      if (state.busy) const LinearProgressIndicator(),
                      if (state.saved)
                        Text(
                          tr(
                            'Preferências salvas',
                            'Preferences saved',
                            'Preferencias guardadas',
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
                      TextButton(
                        onPressed: state.busy ? null : state.showAll,
                        child: Text(
                          tr(
                            'Restaurar todos',
                            'Restore all',
                            'Restaurar todos',
                          ),
                        ),
                      ),
                    ],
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
                  ],
                ),
          ),
    );
  }
}
