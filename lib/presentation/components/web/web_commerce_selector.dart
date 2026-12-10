import 'package:flutter/material.dart';

import '../../../data/models/colaborador_convite_model.dart';
import '../../../l10n/login_company_texts.dart';
import '../login_company_logo.dart';
import 'six_web_select_field.dart';

Widget? buildWebCommerceSelector({
  required BuildContext context,
  required String? id,
  required bool administrator,
  required List<EmpresaVinculoWebModel> memberships,
  required bool enabled,
  required ValueChanged<String> onSelected,
}) {
  final owned = {
    for (final c in memberships.where((c) => c.administrador))
      c.idUnicoDaEmpresa: c,
  };
  if (!administrator || !owned.containsKey(id) || owned.length < 2) return null;
  return SixWebSelectField(
    label: LoginCompanyTexts(context).selectBusiness,
    showInlineLabel: false,
    compact: true,
    width: 200,
    icon: Icons.storefront_outlined,
    value: id!,
    items: owned.keys.toList(),
    itemLabel: (key) => owned[key]!.nomeFantasia,
    leadingBuilder:
        (key, selected) => Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox.square(
              dimension: 24,
              child: FittedBox(
                child: LoginCompanyLogo(owned[key]?.logoMiniatura),
              ),
            ),
            if (selected) const Icon(Icons.check, size: 16),
          ],
        ),
    enabled: enabled,
    onSelected: (key) {
      if (key != id) onSelected(key);
    },
  );
}
