import 'web/six_web_modal_route.dart';
import 'package:flutter/material.dart';
import '../../core/services/admin_portal_service.dart';
import '../../l10n/perfil_negocio_texts.dart';

String _tr(BuildContext context, String pt, String en, String es) {
  final lang = Localizations.localeOf(context).languageCode;
  return lang == 'en'
      ? en
      : lang == 'es'
      ? es
      : pt;
}

/// Edição explícita, sem criação ou desativação automática de segmentos.
class SuperOnboardingCatalog extends StatefulWidget {
  const SuperOnboardingCatalog({super.key, required this.service});
  final AdminPortalService service;
  @override
  State<SuperOnboardingCatalog> createState() => _CatalogState();
}

class _CatalogState extends State<SuperOnboardingCatalog> {
  List<Map<String, dynamic>> _items = [];
  List<String> _atividades = [];
  Map<String, dynamic> _sugestoes = {};
  bool _loading = true;
  bool _error = false;
  String tr(String pt, String en, String es) => _tr(context, pt, en, es);

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final r = await widget.service.onboardingCatalogo();
      if (!mounted) return;
      setState(() {
        _items =
            (r['segmentos'] as List)
                .map((e) => Map<String, dynamic>.from(e as Map))
                .toList();
        _atividades = (r['atividades'] as List).cast<String>();
        _error = false;
        _loading = false;
      });
      try {
        final sugestoes = await widget.service.onboardingCatalogoSugestoes();
        if (mounted) setState(() => _sugestoes = sugestoes);
      } catch (_) {
        /* Insights are optional; catalog remains editable. */
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _error = true;
          _loading = false;
        });
      }
    }
  }

  String _name(Map<String, dynamic> item) {
    final lang = Localizations.localeOf(context).languageCode;
    return (item['traducoes'] as Map?)?[lang]?.toString() ??
        perfilNegocioTextForLanguage(lang, 'segment.${item['codigo']}');
  }

  Future<void> _edit(int? index) async {
    final novo = await showSixWebDialog<Map<String, dynamic>>(
      context: context,
      builder:
          (_) => _SegmentEditor(
            item: index == null ? null : _items[index],
            atividades: _atividades,
            codigos: _items.map((e) => e['codigo'].toString()).toSet(),
          ),
    );
    if (novo == null || !mounted) return;
    setState(() {
      if (index == null) {
        _items.add(novo);
      } else {
        _items[index] = novo;
      }
    });
  }

  Future<void> _save() async {
    setState(() => _loading = true);
    try {
      await widget.service.configurarCatalogoOnboarding(_items);
      if (mounted) Navigator.of(context).pop();
    } catch (_) {
      if (mounted) {
        setState(() {
          _loading = false;
          _error = true;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(
      tr('Catálogo de segmentos', 'Sector catalog', 'Catálogo de sectores'),
    ),
    content: SizedBox(
      width: 520,
      height: 470,
      child:
          _loading
              ? const Center(child: CircularProgressIndicator())
              : Column(
                children: [
                  if (_error)
                    Text(
                      tr(
                        'Falha ao consultar ou salvar o catálogo.',
                        'Could not load or save the catalog.',
                        'No se pudo consultar o guardar el catálogo.',
                      ),
                    ),
                  Expanded(
                    child: ReorderableListView.builder(
                      itemCount: _items.length,
                      onReorder:
                          (a, b) => setState(() {
                            if (b > a) b--;
                            _items.insert(b, _items.removeAt(a));
                          }),
                      itemBuilder: (ctx, i) {
                        final item = _items[i];
                        return ListTile(
                          key: ValueKey(item['codigo']),
                          title: Text(_name(item)),
                          subtitle: Text(
                            _sugestoes[item['codigo']] is num
                                ? tr(
                                  'CIDA: ${_sugestoes[item['codigo']]} empresas adicionaram especialidades próprias. Revise o catálogo.',
                                  'CIDA: ${_sugestoes[item['codigo']]} companies added custom specialties. Review the catalog.',
                                  'CIDA: ${_sugestoes[item['codigo']]} empresas añadieron especialidades propias. Revisa el catálogo.',
                                )
                                : item['ativo'] == false
                                ? tr('Inativo', 'Inactive', 'Inactivo')
                                : item['destaque'] == true
                                ? tr('Destaque', 'Featured', 'Destacado')
                                : item['codigo'].toString(),
                          ),
                          leading: IconButton(
                            icon: const Icon(Icons.edit_outlined),
                            onPressed: () => _edit(i),
                          ),
                        );
                      },
                    ),
                  ),
                  TextButton.icon(
                    onPressed: () => _edit(null),
                    icon: const Icon(Icons.add),
                    label: Text(
                      tr('Novo segmento', 'New sector', 'Nuevo sector'),
                    ),
                  ),
                ],
              ),
    ),
    actions: [
      TextButton(
        onPressed: _loading ? null : () => Navigator.pop(context),
        child: Text(tr('Cancelar', 'Cancel', 'Cancelar')),
      ),
      FilledButton(
        onPressed: _loading || _items.isEmpty ? null : _save,
        child: Text(tr('Salvar', 'Save', 'Guardar')),
      ),
    ],
  );
}

class _SegmentEditor extends StatefulWidget {
  const _SegmentEditor({
    required this.item,
    required this.atividades,
    required this.codigos,
  });
  final Map<String, dynamic>? item;
  final List<String> atividades;
  final Set<String> codigos;
  @override
  State<_SegmentEditor> createState() => _SegmentState();
}

class _SegmentState extends State<_SegmentEditor> {
  static const langs = ['pt', 'en', 'es'];
  late final TextEditingController _codigo;
  final Map<String, TextEditingController> _names = {};
  final Map<String, Map<String, String>> _especialidades = {};
  final Set<String> _sugestoes = {};
  bool _ativo = true;
  bool _destaque = false;
  bool _erro = false;
  String tr(String pt, String en, String es) => _tr(context, pt, en, es);

  @override
  void initState() {
    super.initState();
    final item = widget.item;
    _codigo = TextEditingController(text: item?['codigo']?.toString() ?? '');
    for (final lang in langs) {
      _names[lang] = TextEditingController(
        text:
            (item?['traducoes'] as Map?)?[lang]?.toString() ??
            (item == null
                ? ''
                : perfilNegocioTextForLanguage(
                  lang,
                  'segment.${item['codigo']}',
                )),
      );
    }
    for (final v in (item?['subsegmentos'] as List? ?? []).cast<String>()) {
      final raw = (item?['traducoesEspecialidades'] as Map?)?[v] as Map?;
      _especialidades[v] = {
        for (final lang in langs)
          lang:
              raw?[lang]?.toString() ??
              perfilNegocioTextForLanguage(lang, 'sub.$v'),
      };
    }
    _sugestoes.addAll(
      (item?['atividadesSugeridas'] as List? ?? []).cast<String>(),
    );
    _ativo = item?['ativo'] != false;
    _destaque = item?['destaque'] == true;
  }

  @override
  void dispose() {
    _codigo.dispose();
    for (final c in _names.values) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _especialidade(String? codigo) async {
    final result =
        await showSixWebDialog<MapEntry<String, Map<String, String>>>(
          context: context,
          builder:
              (_) => _SpecialtyEdit(
                codigo: codigo,
                nomes: codigo == null ? null : _especialidades[codigo],
                codigos: _especialidades.keys.toSet(),
              ),
        );
    if (result != null && mounted) {
      setState(() => _especialidades[result.key] = result.value);
    }
  }

  void _confirm() {
    final codigo = _codigo.text.trim().toUpperCase();
    if (!RegExp(r'^[A-Z][A-Z0-9_]{1,59}$').hasMatch(codigo) ||
        (widget.item == null && widget.codigos.contains(codigo)) ||
        _names.values.any((c) => c.text.trim().isEmpty)) {
      setState(() => _erro = true);
      return;
    }
    Navigator.pop(context, <String, dynamic>{
      'codigo': codigo,
      'subsegmentos': _especialidades.keys.toList(),
      'traducoes': {for (final e in _names.entries) e.key: e.value.text.trim()},
      'traducoesEspecialidades': _especialidades,
      'atividadesSugeridas': _sugestoes.toList(),
      'ativo': _ativo,
      'destaque': _destaque,
    });
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(tr('Segmento', 'Sector', 'Sector')),
    content: SizedBox(
      width: 440,
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            TextField(
              controller: _codigo,
              readOnly: widget.item != null,
              maxLength: 60,
              decoration: InputDecoration(
                labelText: tr(
                  'Código estável',
                  'Stable code',
                  'Código estable',
                ),
              ),
            ),
            for (final e in _names.entries)
              TextField(
                controller: e.value,
                maxLength: 120,
                decoration: InputDecoration(labelText: e.key.toUpperCase()),
              ),
            SwitchListTile(
              value: _ativo,
              onChanged: (v) => setState(() => _ativo = v),
              title: Text(tr('Ativo', 'Active', 'Activo')),
            ),
            SwitchListTile(
              value: _destaque,
              onChanged: (v) => setState(() => _destaque = v),
              title: Text(tr('Destaque', 'Featured', 'Destacado')),
            ),
            Text(tr('Especialidades', 'Specialties', 'Especialidades')),
            for (final e in _especialidades.entries)
              ListTile(
                title: Text(
                  e.value[Localizations.localeOf(context).languageCode] ??
                      e.key,
                ),
                trailing: const Icon(Icons.edit_outlined),
                onTap: () => _especialidade(e.key),
              ),
            TextButton.icon(
              onPressed: () => _especialidade(null),
              icon: const Icon(Icons.add),
              label: Text(
                tr(
                  'Adicionar especialidade',
                  'Add specialty',
                  'Agregar especialidad',
                ),
              ),
            ),
            const Divider(),
            Text(
              tr(
                'Atividades sugeridas',
                'Suggested activities',
                'Actividades sugeridas',
              ),
            ),
            for (final v in widget.atividades)
              CheckboxListTile(
                value: _sugestoes.contains(v),
                title: Text(
                  perfilNegocioTextForLanguage(
                    Localizations.localeOf(context).languageCode,
                    'activity.$v',
                  ),
                ),
                onChanged:
                    (checked) => setState(
                      () =>
                          checked == true
                              ? _sugestoes.add(v)
                              : _sugestoes.remove(v),
                    ),
              ),
            if (_erro)
              Text(
                tr(
                  'Confira os campos e o código.',
                  'Check the fields and code.',
                  'Revisa los campos y el código.',
                ),
              ),
          ],
        ),
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: Text(tr('Cancelar', 'Cancel', 'Cancelar')),
      ),
      FilledButton(
        onPressed: _confirm,
        child: Text(tr('Aplicar', 'Apply', 'Aplicar')),
      ),
    ],
  );
}

class _SpecialtyEdit extends StatefulWidget {
  const _SpecialtyEdit({
    required this.codigo,
    required this.nomes,
    required this.codigos,
  });
  final String? codigo;
  final Map<String, String>? nomes;
  final Set<String> codigos;
  @override
  State<_SpecialtyEdit> createState() => _SpecialtyState();
}

class _SpecialtyState extends State<_SpecialtyEdit> {
  late final TextEditingController _codigo = TextEditingController(
    text: widget.codigo ?? '',
  );
  late final Map<String, TextEditingController> _nomes = {
    for (final lang in ['pt', 'en', 'es'])
      lang: TextEditingController(text: widget.nomes?[lang] ?? ''),
  };
  bool _erro = false;
  String tr(String pt, String en, String es) => _tr(context, pt, en, es);
  @override
  void dispose() {
    _codigo.dispose();
    for (final c in _nomes.values) {
      c.dispose();
    }
    super.dispose();
  }

  void _confirm() {
    final c = _codigo.text.trim().toUpperCase();
    if (!RegExp(r'^[A-Z][A-Z0-9_]{1,59}$').hasMatch(c) ||
        (widget.codigo == null && widget.codigos.contains(c)) ||
        _nomes.values.any((v) => v.text.trim().isEmpty)) {
      setState(() => _erro = true);
      return;
    }
    Navigator.pop(
      context,
      MapEntry(c, {for (final e in _nomes.entries) e.key: e.value.text.trim()}),
    );
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
    title: Text(tr('Especialidade', 'Specialty', 'Especialidad')),
    content: SizedBox(
      width: 320,
      child: SingleChildScrollView(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: _codigo,
              readOnly: widget.codigo != null,
              maxLength: 60,
              decoration: InputDecoration(
                labelText: tr('Código', 'Code', 'Código'),
              ),
            ),
            for (final e in _nomes.entries)
              TextField(
                controller: e.value,
                maxLength: 120,
                decoration: InputDecoration(labelText: e.key.toUpperCase()),
              ),
            if (_erro)
              Text(
                tr(
                  'Confira os campos.',
                  'Check the fields.',
                  'Revisa los campos.',
                ),
              ),
          ],
        ),
      ),
    ),
    actions: [
      TextButton(
        onPressed: () => Navigator.pop(context),
        child: Text(tr('Cancelar', 'Cancel', 'Cancelar')),
      ),
      FilledButton(
        onPressed: _confirm,
        child: Text(tr('Aplicar', 'Apply', 'Aplicar')),
      ),
    ],
  );
}
