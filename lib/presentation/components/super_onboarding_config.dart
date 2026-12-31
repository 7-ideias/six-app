import 'web/six_web_modal_route.dart';
import 'super_onboarding_catalog.dart';
import 'package:flutter/material.dart';
import '../../core/services/admin_portal_service.dart';

String _text(BuildContext context, String pt, String en, String es) {
  final lang = Localizations.localeOf(context).languageCode;
  return lang == 'en'
      ? en
      : lang == 'es'
      ? es
      : pt;
}

Widget superOnboardingButton(
  BuildContext context, {
  AdminPortalService? service,
}) => OutlinedButton.icon(
  icon: const Icon(Icons.rocket_launch_outlined),
  label: Text(_text(context, 'Onboarding', 'Onboarding', 'Onboarding')),
  onPressed:
      () => showSixWebDialog<void>(
        context: context,
        builder: (_) => _Config(service: service ?? AdminPortalService()),
      ),
);

class _Config extends StatefulWidget {
  const _Config({required this.service});
  final AdminPortalService service;
  @override
  State<_Config> createState() => _ConfigState();
}

class _ConfigState extends State<_Config> {
  bool _loading = true;
  bool _error = false;
  bool _ativo = false;
  int _percentual = 0;
  Map<String, dynamic> _metricas = {};
  String tr(String pt, String en, String es) => _text(context, pt, en, es);

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final policy = await widget.service.onboardingPolitica();
      final metrics = await widget.service.onboardingMetricas();
      if (!mounted) return;
      setState(() {
        _ativo = policy['ativo'] == true;
        _percentual =
            (policy['percentual'] as num).toInt().clamp(0, 100).toInt();
        _metricas = metrics;
        _loading = false;
        _error = false;
      });
    } catch (_) {
      if (mounted) {
        setState(() {
          _loading = false;
          _error = true;
        });
      }
    }
  }

  Future<void> _save() async {
    setState(() {
      _loading = true;
      _error = false;
    });
    try {
      await widget.service.configurarOnboarding(_ativo, _percentual);
      if (!mounted) return;
      Navigator.of(context).pop();
    } catch (_) {
      if (mounted) {
        setState(() {
          _loading = false;
          _error = true;
        });
      }
    }
  }

  String _stage(String key) => switch (key) {
    'language' => tr('Idioma', 'Language', 'Idioma'),
    'identity' => tr('Identificação', 'Identity', 'Identificación'),
    'business' => tr('Empresa', 'Business', 'Empresa'),
    'activities' => tr('Atividades', 'Activities', 'Actividades'),
    'region' => tr('Região', 'Region', 'Región'),
    'review' => tr('Revisão', 'Review', 'Revisión'),
    'success' => tr('Concluídos', 'Completed', 'Finalizados'),
    _ => key,
  };

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(
      tr(
        'Onboarding progressivo',
        'Progressive onboarding',
        'Onboarding progresivo',
      ),
    ),
    content: SizedBox(
      width: 420,
      child:
          _loading
              ? const Center(child: CircularProgressIndicator())
              : _error
              ? Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    tr(
                      'Não foi possível acessar a configuração.',
                      'Could not access settings.',
                      'No se pudo acceder a la configuración.',
                    ),
                  ),
                  TextButton(
                    onPressed: () {
                      setState(() => _loading = true);
                      _load();
                    },
                    child: Text(
                      tr('Tentar novamente', 'Try again', 'Reintentar'),
                    ),
                  ),
                ],
              )
              : SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SwitchListTile(
                      value: _ativo,
                      onChanged: (v) => setState(() => _ativo = v),
                      title: Text(
                        tr(
                          'Ativar nova jornada',
                          'Enable new journey',
                          'Activar nuevo recorrido',
                        ),
                      ),
                    ),
                    Text(
                      tr(
                        'Percentual de empresas elegíveis: $_percentual%',
                        'Eligible companies: $_percentual%',
                        'Empresas elegibles: $_percentual%',
                      ),
                    ),
                    Slider(
                      value: _percentual.toDouble(),
                      min: 0,
                      max: 100,
                      divisions: 20,
                      onChanged:
                          _ativo
                              ? (v) => setState(() => _percentual = v.round())
                              : null,
                    ),
                    Text(
                      tr(
                        'Desativar mantém os dados já gravados.',
                        'Disabling keeps saved data.',
                        'Desactivar conserva los datos guardados.',
                      ),
                    ),
                    OutlinedButton.icon(
                      onPressed:
                          () => showSixWebDialog<void>(
                            context: context,
                            builder:
                                (_) => SuperOnboardingCatalog(
                                  service: widget.service,
                                ),
                          ),
                      icon: const Icon(Icons.list_alt),
                      label: Text(
                        tr(
                          'Editar catálogo',
                          'Edit catalog',
                          'Editar catálogo',
                        ),
                      ),
                    ),
                    const Divider(),
                    Text(
                      tr(
                        'Rascunhos por etapa',
                        'Drafts by stage',
                        'Borradores por etapa',
                      ),
                    ),
                    for (final item in _metricas.entries.where(
                      (e) => !e.key.startsWith('funnel.'),
                    ))
                      ListTile(
                        dense: true,
                        title: Text(_stage(item.key)),
                        trailing: Text(item.value.toString()),
                      ),
                    const Divider(),
                    Text(
                      tr(
                        'Etapas visitadas',
                        'Stages reached',
                        'Etapas visitadas',
                      ),
                    ),
                    for (final item in _metricas.entries.where(
                      (e) => e.key.startsWith('funnel.'),
                    ))
                      ListTile(
                        dense: true,
                        title: Text(_stage(item.key.substring(7))),
                        trailing: Text(item.value.toString()),
                      ),
                  ],
                ),
              ),
    ),
    actions: [
      TextButton(
        onPressed: _loading ? null : () => Navigator.of(context).pop(),
        child: Text(tr('Cancelar', 'Cancel', 'Cancelar')),
      ),
      FilledButton(
        onPressed: _loading || _error ? null : _save,
        child: Text(tr('Salvar', 'Save', 'Guardar')),
      ),
    ],
  );
}
