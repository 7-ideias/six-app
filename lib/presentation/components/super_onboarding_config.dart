import 'web/six_web_modal_route.dart';
import 'super_onboarding_catalog.dart';
import 'package:flutter/material.dart';
import '../../core/utils/onboarding_input.dart';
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
        builder:
            (_) => _Config(
              service: service ?? AdminPortalService(),
              openCatalog: _openWebCatalog,
            ),
      ),
);

Future<void> _openWebCatalog(
  BuildContext context,
  AdminPortalService service,
) => showSixWebDialog<void>(
  context: context,
  builder: (_) => SuperOnboardingCatalog(service: service),
);

Future<void> _openMobileCatalog(
  BuildContext context,
  AdminPortalService service,
) => showDialog<void>(
  context: context,
  builder: (_) => SuperOnboardingCatalog(service: service),
);

Widget superOnboardingMobileButton(
  BuildContext context, {
  AdminPortalService? service,
}) => OutlinedButton.icon(
  icon: const Icon(Icons.rocket_launch_outlined),
  label: Text(_text(context, 'Onboarding', 'Onboarding', 'Onboarding')),
  onPressed:
      () => showDialog<void>(
        context: context,
        builder:
            (_) => _Config(
              service: service ?? AdminPortalService(),
              openCatalog: _openMobileCatalog,
            ),
      ),
);

class _Config extends StatefulWidget {
  const _Config({required this.service, required this.openCatalog});
  final Future<void> Function(BuildContext, AdminPortalService) openCatalog;
  final AdminPortalService service;
  @override
  State<_Config> createState() => _ConfigState();
}

class _ConfigState extends State<_Config> {
  bool _loading = true;
  bool _error = false;
  bool _ativo = false;
  bool _lembretes = false;
  int _intervalo = 48;
  int _maximo = 2;
  int _percentual = 0;
  final _piloto = TextEditingController();
  final Set<String> _pilotos = {};
  @override
  void dispose() {
    _piloto.dispose();
    super.dispose();
  }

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
      final reminders = await widget.service.onboardingLembretes();
      if (!mounted) return;
      setState(() {
        _ativo = policy['ativo'] == true;
        _pilotos
          ..clear()
          ..addAll(
            (policy['empresasPiloto'] as List? ?? []).whereType<String>(),
          );
        _lembretes = reminders['ativo'] == true;
        _intervalo = (reminders['intervaloHoras'] as num).toInt();
        _maximo = (reminders['maximo'] as num).toInt();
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
      await widget.service.configurarOnboardingLembretes(
        _lembretes,
        _intervalo,
        _maximo,
      );
      await widget.service.configurarOnboarding(
        _ativo,
        _percentual,
        empresasPiloto: _pilotos.toList(),
      );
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
                    Text(
                      tr(
                        'Empresas-piloto (opcional)',
                        'Pilot companies (optional)',
                        'Empresas piloto (opcional)',
                      ),
                    ),
                    Text(
                      tr(
                        'Ative a jornada com 0% para liberar apenas os IDs abaixo.',
                        'Enable the journey with 0% to allow only the IDs below.',
                        'Active el recorrido con 0% para habilitar solo los ID siguientes.',
                      ),
                    ),
                    TextField(
                      controller: _piloto,
                      maxLength: OnboardingInput.piloto,
                      inputFormatters: [
                        OnboardingInput.formatter(OnboardingInput.piloto),
                      ],
                      onChanged: (_) => setState(() {}),
                      decoration: InputDecoration(
                        labelText: tr(
                          'ID da empresa',
                          'Company ID',
                          'ID de empresa',
                        ),
                      ),
                    ),
                    OutlinedButton(
                      onPressed:
                          _pilotos.length < 50 &&
                                  RegExp(
                                    r'^\S{1,100}$',
                                  ).hasMatch(_piloto.text.trim())
                              ? () => setState(() {
                                _pilotos.add(_piloto.text.trim());
                                _piloto.clear();
                              })
                              : null,
                      child: Text(
                        tr(
                          'Adicionar empresa',
                          'Add company',
                          'Añadir empresa',
                        ),
                      ),
                    ),
                    Wrap(
                      spacing: 4,
                      children: [
                        for (final id in _pilotos)
                          InputChip(
                            label: Text(id, overflow: TextOverflow.ellipsis),
                            onDeleted:
                                () => setState(() => _pilotos.remove(id)),
                          ),
                      ],
                    ),
                    const Divider(),
                    SwitchListTile(
                      value: _lembretes,
                      onChanged: (v) => setState(() => _lembretes = v),
                      title: Text(
                        tr(
                          'Lembretes da CIDA',
                          'CIDA reminders',
                          'Recordatorios de CIDA',
                        ),
                      ),
                    ),
                    if (_lembretes) ...[
                      Text(
                        tr(
                          'Intervalo: $_intervalo horas',
                          'Interval: $_intervalo hours',
                          'Intervalo: $_intervalo horas',
                        ),
                      ),
                      Slider(
                        value: _intervalo.toDouble(),
                        min: 24,
                        max: 168,
                        divisions: 144,
                        onChanged:
                            (v) => setState(() => _intervalo = v.round()),
                      ),
                      Text(
                        tr(
                          'Máximo: $_maximo lembretes',
                          'Maximum: $_maximo reminders',
                          'Máximo: $_maximo recordatorios',
                        ),
                      ),
                      Slider(
                        value: _maximo.toDouble(),
                        min: 1,
                        max: 3,
                        divisions: 2,
                        onChanged: (v) => setState(() => _maximo = v.round()),
                      ),
                    ],
                    OutlinedButton.icon(
                      onPressed:
                          () => widget.openCatalog(context, widget.service),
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
                    if (_metricas.entries
                        .where(
                          (e) =>
                              !e.key.startsWith('funnel.') &&
                              e.key != 'success',
                        )
                        .any((e) => e.value is num && e.value >= 5))
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(12),
                          child: Text(
                            tr(
                              'CIDA: há etapas com 5 ou mais rascunhos em aberto. Revise os campos e o catálogo dessas etapas antes de alterar a jornada.',
                              'CIDA: some steps have 5 or more open drafts. Review their fields and catalog before changing the journey.',
                              'CIDA: hay etapas con 5 o más borradores abiertos. Revisa sus campos y catálogo antes de modificar el recorrido.',
                            ),
                          ),
                        ),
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
