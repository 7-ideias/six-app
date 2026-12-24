import 'package:flutter/material.dart';
import '../../../data/models/caixa_models.dart';
import '../../../l10n/six_i18n.dart';
import 'six_mobile_selection_sheet.dart';

enum CashHistoryField {
  nature('historyNature', Icons.compare_arrows_rounded),
  status('historyStatus', Icons.flag_outlined),
  operation('historyOperation', Icons.receipt_long_outlined),
  method('historyMethod', Icons.payments_outlined);

  const CashHistoryField(this.label, this.icon);
  final String label;
  final IconData icon;

  String code(MovimentoCaixa row, String Function(MovimentoCaixa) methodLabel) {
    String normalize(String value) => value.trim().toLowerCase();
    switch (this) {
      case nature:
        return normalize(row.natureza);
      case status:
        return normalize(row.status);
      case operation:
        return normalize(row.tipoMovimento);
      case method:
        final id = normalize(row.codigoTipoRecebimento);
        if (id.isNotEmpty) return 'codigo:$id';
        final description = normalize(methodLabel(row));
        return description.isEmpty ? '' : 'descricao:$description';
    }
  }
}

class CashHistoryFiltersMobile extends StatelessWidget {
  const CashHistoryFiltersMobile({
    super.key,
    required this.rows,
    required this.filters,
    required this.label,
    required this.methodLabel,
    required this.onChanged,
    required this.enabled,
  });
  final List<MovimentoCaixa> rows;
  final Map<CashHistoryField, String> filters;
  final String Function(CashHistoryField, MovimentoCaixa) label;
  final String Function(MovimentoCaixa) methodLabel;
  final void Function(CashHistoryField, String?) onChanged;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final fields = <Widget>[];
    for (final field in CashHistoryField.values) {
      final options = <String, String>{};
      for (final row in rows) {
        final code = field.code(row, methodLabel);
        if (code.isNotEmpty) options.putIfAbsent(code, () => label(field, row));
      }
      final current = filters[field];
      if (options.length < 2 && current == null) continue;
      final title = context.t('caixa.operacoes.${field.label}');
      final all = context.t('common.all');
      final ordered =
          options.entries.toList()..sort((a, b) => a.value.compareTo(b.value));
      fields.add(
        Padding(
          padding: const EdgeInsets.only(bottom: 8),
          child: SixMobileSelectionField(
            key: ValueKey('cash-filter-${field.name}'),
            label: title,
            icon: field.icon,
            enabled: enabled,
            value:
                current == null
                    ? all
                    : options[current] ?? context.t('common.noResults'),
            onTap: () async {
              final value = await showSixMobileSelectionSheet<String>(
                context: context,
                title: title,
                selectedValue: current ?? '',
                emptyTitle: context.t('common.noResults'),
                searchHint: context.t('common.search'),
                options: [
                  SixMobileSelectionOption(
                    value: '',
                    title: all,
                    icon: Icons.all_inclusive,
                  ),
                  for (final item in ordered)
                    SixMobileSelectionOption(
                      value: item.key,
                      title: item.value,
                      icon: field.icon,
                    ),
                ],
              );
              if (context.mounted && value != null) {
                onChanged(field, value.isEmpty ? null : value);
              }
            },
          ),
        ),
      );
    }
    if (fields.isEmpty) return const SizedBox.shrink();
    return LayoutBuilder(
      builder:
          (_, box) => Wrap(
            spacing: 8,
            children: [
              for (final field in fields)
                SizedBox(
                  width:
                      box.maxWidth < 480
                          ? box.maxWidth
                          : (box.maxWidth - 8) / 2,
                  child: field,
                ),
            ],
          ),
    );
  }
}
