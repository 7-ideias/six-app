import 'dart:async';
import 'package:flutter/material.dart';
import '../../core/services/onboarding_inicial_service.dart';
import '../../data/models/onboarding_feature_catalog.dart';
import '../../l10n/six_i18n.dart';

/// The preference affects shortcuts only, never access permissions or records.
class OnboardingShortcuts extends StatefulWidget {
  const OnboardingShortcuts({
    super.key,
    required this.empresa,
    required this.builder,
  });
  final String? empresa;
  final Widget Function(BuildContext, Set<String>) builder;
  static final changes = ValueNotifier<String?>(null);

  static void registrar(String? empresa, String atalho) {
    if (empresa == null || !OnboardingFeatureCatalog.codes.contains(atalho))
      return;
    final service = OnboardingInicialService();
    unawaited(
      service
          .extra(empresa, 'funcionalidades/uso', body: {'atalho': atalho})
          .then<void>((_) {}, onError: (Object _) {})
          .whenComplete(service.dispose),
    );
  }

  static void atualizar(String empresa) {
    changes.value = null;
    changes.value = empresa;
  }

  @override
  State<OnboardingShortcuts> createState() => _OnboardingShortcutsState();
}

class _OnboardingShortcutsState extends State<OnboardingShortcuts> {
  final _service = OnboardingInicialService();
  Set<String> _hidden = {};
  int _request = 0;

  @override
  void initState() {
    super.initState();
    OnboardingShortcuts.changes.addListener(_changed);
    _load();
  }

  void _changed() {
    if (OnboardingShortcuts.changes.value == widget.empresa) _load();
  }

  @override
  void didUpdateWidget(OnboardingShortcuts oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.empresa != widget.empresa) {
      _hidden = {};
      _load();
    }
  }

  Future<void> _load() async {
    final id = widget.empresa;
    final request = ++_request;
    if (id == null) return;
    try {
      final data = await _service.extra(id, 'funcionalidades');
      if (mounted && request == _request && id == widget.empresa) {
        setState(
          () => _hidden = Set<String>.from(data['ocultos'] as List? ?? []),
        );
      }
    } catch (
      _
    ) {} // Fail open: navigation and existing capabilities remain accessible.
  }

  @override
  void dispose() {
    OnboardingShortcuts.changes.removeListener(_changed);
    _service.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => widget.builder(context, _hidden);
}

String shortcutText(BuildContext context, String pt, String en, String es) {
  final lang = Localizations.localeOf(context).languageCode;
  return lang == 'en'
      ? en
      : lang == 'es'
      ? es
      : pt;
}

/// The platform supplies its own visible layout and toggle. This widget only
/// manages tenant-scoped visibility and temporary expansion.
class OnboardingModuleVisibility extends StatefulWidget {
  const OnboardingModuleVisibility({
    super.key,
    required this.empresa,
    required this.builder,
  });
  final String? empresa;
  final Widget Function(BuildContext, Set<String>, bool, VoidCallback) builder;
  @override
  State<OnboardingModuleVisibility> createState() =>
      _OnboardingModuleVisibilityState();
}

class _OnboardingModuleVisibilityState
    extends State<OnboardingModuleVisibility> {
  bool showAll = false;
  @override
  void didUpdateWidget(OnboardingModuleVisibility oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.empresa != oldWidget.empresa) showAll = false;
  }

  @override
  Widget build(BuildContext context) => OnboardingShortcuts(
    empresa: widget.empresa,
    builder:
        (context, hidden) => widget.builder(
          context,
          hidden,
          showAll,
          () => setState(() => showAll = !showAll),
        ),
  );
}

String moduleLabel(BuildContext context, String code) =>
    context.t(OnboardingFeatureCatalog.labelKeys[code] ?? code);
String moduleGroupLabel(BuildContext context, String group) =>
    context.t('web.navigation.$group');
String moduleToggleLabel(BuildContext context, bool showAll) =>
    showAll
        ? shortcutText(
          context,
          'Exibir apenas escolhidos',
          'Show selected only',
          'Mostrar solo elegidos',
        )
        : shortcutText(
          context,
          'Exibir todos os módulos',
          'Show all modules',
          'Mostrar todos los módulos',
        );
String moduleHelp(BuildContext context) => shortcutText(
  context,
  'Escolha os módulos que aparecem primeiro. Os demais continuam disponíveis em Exibir todos; permissões e pendências não mudam.',
  'Choose which modules are shown first. The others remain available with Show all; permissions and pending items do not change.',
  'Elige los módulos que aparecen primero. Los demás siguen disponibles en Mostrar todos; los permisos y pendientes no cambian.',
);
String moduleSuggestion(BuildContext context) => shortcutText(
  context,
  'CIDA: não há registro de abertura deste módulo no período observado. Isso não significa ausência de operações.',
  'CIDA: no opening was recorded for this module during the observed period. This does not mean there were no operations.',
  'CIDA: no se registró la apertura de este módulo durante el periodo observado. Esto no significa que no hubo operaciones.',
);

/// Single state/API implementation for the independently composed settings pages.
class OnboardingFeatureSettingsController extends ChangeNotifier {
  OnboardingFeatureSettingsController(this.empresa);
  final String empresa;
  final _service = OnboardingInicialService();
  Set<String> hidden = {}, suggestions = {};
  bool loaded = false, busy = false, error = false, saved = false;
  bool? reminderOff;
  bool _disposed = false;

  void _changed() {
    if (!_disposed) notifyListeners();
  }

  Future<void> load() async {
    busy = true;
    error = false;
    saved = false;
    _changed();
    try {
      final data = await _service.extra(empresa, 'funcionalidades');
      final reminders = await _service.extra(empresa, 'lembretes');
      if (_disposed) return;
      hidden = Set<String>.from(data['ocultos'] as List? ?? []);
      suggestions = Set<String>.from(data['sugestoes'] as List? ?? []);
      reminderOff = reminders['desativado'] == true;
      loaded = true;
    } catch (_) {
      error = true;
    } finally {
      busy = false;
      _changed();
    }
  }

  void setVisible(String code, bool visible) {
    if (visible) {
      hidden.remove(code);
    } else {
      hidden.add(code);
    }
    saved = false;
    _changed();
  }

  void setReminder(bool enabled) {
    reminderOff = !enabled;
    saved = false;
    _changed();
  }

  void showAll() {
    hidden.clear();
    saved = false;
    _changed();
  }

  Future<void> save() async {
    if (busy || !loaded) return;
    busy = true;
    error = false;
    saved = false;
    _changed();
    try {
      await _service.extra(
        empresa,
        'funcionalidades',
        body: {'ocultos': hidden.toList()},
      );
      OnboardingShortcuts.atualizar(empresa);
      await _service.extra(
        empresa,
        'lembretes',
        body: {'desativado': reminderOff},
      );
      saved = true;
    } catch (_) {
      error = true;
    } finally {
      busy = false;
      _changed();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _service.dispose();
    super.dispose();
  }
}
