import 'dart:async';
import 'package:flutter/material.dart';
import '../../core/services/onboarding_inicial_service.dart';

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
    if (empresa == null) return;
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

class OnboardingShortcutSettings extends StatefulWidget {
  const OnboardingShortcutSettings({super.key, required this.empresa});
  final String empresa;

  @override
  State<OnboardingShortcutSettings> createState() =>
      _OnboardingShortcutSettingsState();
}

class _OnboardingShortcutSettingsState
    extends State<OnboardingShortcutSettings> {
  final _service = OnboardingInicialService();
  Set<String> _hidden = {}, _suggestions = {};
  bool _loaded = false, _busy = false, _error = false;
  bool? _reminderOff;

  String tr(String pt, String en, String es) =>
      shortcutText(context, pt, en, es);

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _busy = true;
      _error = false;
    });
    try {
      final data = await _service.extra(widget.empresa, 'funcionalidades');
      final reminders = await _service.extra(widget.empresa, 'lembretes');
      if (mounted)
        setState(() {
          _hidden = Set<String>.from(data['ocultos'] as List? ?? []);
          _suggestions = Set<String>.from(data['sugestoes'] as List? ?? []);
          _reminderOff = reminders['desativado'] == true;
          _loaded = true;
        });
    } catch (_) {
      if (mounted) setState(() => _error = true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _save() async {
    setState(() {
      _busy = true;
      _error = false;
    });
    try {
      await _service.extra(
        widget.empresa,
        'funcionalidades',
        body: {'ocultos': _hidden.toList()},
      );
      OnboardingShortcuts.atualizar(widget.empresa);
      await _service.extra(
        widget.empresa,
        'lembretes',
        body: {'desativado': _reminderOff},
      );
      if (mounted)
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(
              tr(
                'Preferências salvas',
                'Preferences saved',
                'Preferencias guardadas',
              ),
            ),
          ),
        );
    } catch (_) {
      if (mounted) setState(() => _error = true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  void dispose() {
    _service.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Text(
        tr(
          'Atalhos da página inicial',
          'Home shortcuts',
          'Accesos directos de inicio',
        ),
        style: Theme.of(context).textTheme.titleMedium,
      ),
      Text(
        tr(
          'As operações, permissões e pendências continuam disponíveis.',
          'Operations, permissions and pending items remain accessible.',
          'Las operaciones, permisos y pendientes siguen disponibles.',
        ),
      ),
      if (_busy) const LinearProgressIndicator(),
      if (_error)
        TextButton(
          onPressed: _busy ? null : _load,
          child: Text(
            tr('Falha. Recarregar', 'Failed. Reload', 'Error. Recargar'),
          ),
        ),
      if (_loaded) ...[
        for (final item
            in {
              'VENDA': tr('Nova venda', 'New sale', 'Nueva venta'),
              'ASSISTENCIA': tr(
                'Nova assistência',
                'New repair',
                'Nueva reparación',
              ),
            }.entries)
          SwitchListTile(
            value: !_hidden.contains(item.key),
            onChanged:
                _busy
                    ? null
                    : (v) => setState(() {
                      if (v) {
                        _hidden.remove(item.key);
                      } else {
                        _hidden.add(item.key);
                      }
                    }),
            title: Text(item.value),
            subtitle:
                _suggestions.contains(item.key)
                    ? Text(
                      tr(
                        'CIDA: este atalho não foi aberto no período observado. Você pode ocultá-lo.',
                        'CIDA: this shortcut was not opened during the observed period. You can hide it.',
                        'CIDA: este acceso no se abrió durante el período observado. Puedes ocultarlo.',
                      ),
                    )
                    : null,
          ),
        SwitchListTile(
          value: _reminderOff == false,
          onChanged: _busy ? null : (v) => setState(() => _reminderOff = !v),
          title: Text(
            tr(
              'Lembretes da configuração inicial',
              'Initial setup reminders',
              'Recordatorios de configuración inicial',
            ),
          ),
        ),
        FilledButton(
          onPressed: _busy ? null : _save,
          child: Text(
            tr(
              'Salvar preferências',
              'Save preferences',
              'Guardar preferencias',
            ),
          ),
        ),
      ],
    ],
  );
}
