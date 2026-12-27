import 'package:sixpos/core/utils/limite_entrada.dart';
import 'package:flutter/material.dart';

import '../../data/models/admin_visual_assets_models.dart';
import '../theme/web_theme_tokens.dart';

String _normalize(String value) =>
    value
        .toLowerCase()
        .replaceAll(RegExp(r'[áàâãä]'), 'a')
        .replaceAll(RegExp(r'[éèêë]'), 'e')
        .replaceAll(RegExp(r'[íìîï]'), 'i')
        .replaceAll(RegExp(r'[óòôõö]'), 'o')
        .replaceAll(RegExp(r'[úùûü]'), 'u')
        .replaceAll('ç', 'c')
        .replaceAll('ñ', 'n')
        .replaceAll(RegExp(r'\.(webp|png|jpe?g|avif)$'), '')
        .replaceAll(RegExp(r'[^a-z0-9]+'), ' ')
        .trim();

extension VisualAssetPlatform on AdminVisualAssetSlotPanel {
  bool get isSharedImage =>
      const {'ATENDIMENTO_RESUMIDO', 'ATENDIMENTO_COMPLETO'}.contains(slot);
}

class VisualAssetSearchWeb extends StatefulWidget {
  const VisualAssetSearchWeb({
    super.key,
    required this.slots,
    required this.title,
    required this.header,
    required this.results,
  });
  final List<AdminVisualAssetSlotPanel> slots;
  final String Function(AdminVisualAssetSlotPanel) title;
  final Widget header;
  final Widget Function(List<AdminVisualAssetSlotPanel>) results;

  @override
  State<VisualAssetSearchWeb> createState() => _VisualAssetSearchWebState();
}

class _VisualAssetSearchWebState extends State<VisualAssetSearchWeb> {
  final _input = TextEditingController();
  final _focus = FocusNode();
  String _platform = '';
  String _query = '';

  @override
  void dispose() {
    _focus.dispose();
    _input.dispose();
    super.dispose();
  }

  void _clear({bool reset = false}) {
    _input.clear();
    setState(() {
      _query = '';
      if (reset) _platform = '';
    });
    _focus.requestFocus();
  }

  bool _matches(AdminVisualAssetSlotPanel slot, List<String> terms) {
    final shared = slot.isSharedImage;
    if (_platform.isNotEmpty && !shared && slot.platform != _platform) {
      return false;
    }
    if (terms.isEmpty) return true;
    final fields = [
      shared ? 'web mobile' : slot.platform,
      slot.slot,
      widget.title(slot),
      slot.labelFallback,
      if (slot.slot.startsWith('PDV_FRENTE_')) 'frente de caixa',
      for (final item in [slot.current, slot.fallback, slot.next])
        if (item != null)
          Uri.tryParse(item.imageUrl)?.pathSegments.lastOrNull ?? '',
    ];
    final text = _normalize(fields.join(' '));
    return terms.every(text.contains);
  }

  @override
  Widget build(BuildContext context) {
    final tokens = WebThemeTokens.of(context);
    String pick(String pt, String en, String es) =>
        switch (Localizations.localeOf(context).languageCode) {
          'en' => en,
          'es' => es,
          _ => pt,
        };
    final normalized = _normalize(_query);
    final terms = normalized.isEmpty ? <String>[] : normalized.split(' ');
    final visible =
        widget.slots.where((slot) => _matches(slot, terms)).toList();
    final filters = Wrap(
      spacing: 6,
      runSpacing: 4,
      children: [
        for (final (value, label) in [
          ('', pick('Todas', 'All', 'Todas')),
          ('WEB', 'Web'),
          ('MOBILE', 'Mobile'),
        ])
          ChoiceChip(
            label: Text(label),
            selected: _platform == value,
            onSelected: (_) => setState(() => _platform = value),
          ),
      ],
    );
    final field = TextField(
      inputFormatters: [const LimiteEntrada(LimiteEntrada.busca)],
      controller: _input,
      focusNode: _focus,
      textInputAction: TextInputAction.search,
      onChanged: (value) => setState(() => _query = value),
      decoration: InputDecoration(
        filled: true,
        fillColor: tokens.inputBackground,
        hintText: pick(
          'Buscar por nome ou arquivo',
          'Search by name or file',
          'Buscar por nombre o archivo',
        ),
        prefixIcon: IconButton(
          tooltip: pick('Buscar', 'Search', 'Buscar'),
          icon: const Icon(Icons.search),
          onPressed: _focus.requestFocus,
        ),
        suffixIcon:
            _query.isEmpty
                ? null
                : IconButton(
                  tooltip: pick(
                    'Limpar busca',
                    'Clear search',
                    'Borrar búsqueda',
                  ),
                  icon: const Icon(Icons.close),
                  onPressed: () => _clear(),
                ),
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
      ),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        LayoutBuilder(
          builder:
              (context, size) =>
                  size.maxWidth < 760 ||
                          MediaQuery.textScalerOf(context).scale(14) > 17
                      ? Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [filters, const SizedBox(height: 8), field],
                      )
                      : Row(
                        children: [
                          filters,
                          const SizedBox(width: 16),
                          Expanded(child: field),
                        ],
                      ),
        ),
        const SizedBox(height: 16),
        Offstage(
          offstage: _platform == 'MOBILE' || terms.isNotEmpty,
          child: widget.header,
        ),
        if (visible.isEmpty)
          Center(
            child: Wrap(
              crossAxisAlignment: WrapCrossAlignment.center,
              spacing: 12,
              children: [
                Text(
                  pick(
                    'Nenhuma imagem encontrada',
                    'No images found',
                    'No se encontraron imágenes',
                  ),
                ),
                TextButton(
                  onPressed: () => _clear(reset: true),
                  child: Text(
                    pick('Limpar filtros', 'Clear filters', 'Borrar filtros'),
                  ),
                ),
              ],
            ),
          )
        else
          widget.results(visible),
      ],
    );
  }
}
