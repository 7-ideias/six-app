import 'package:flutter/material.dart';

import '../../data/models/colaborador_convite_model.dart';
import '../../domain/services/usuario/login_company_notice.dart';
import '../../l10n/login_company_texts.dart';

Future<void> showLoginCompanyWebDialog(
  BuildContext context, {
  Future<List<EmpresaVinculoWebModel>> Function() load = loadLoginCompanyNotice,
  Future<void> Function(String) select = selectLoginCompany,
}) async {
  final companies = await load();
  if (!context.mounted || companies.isEmpty) return;
  if (companies.length == 1) {
    await select(companies.single.idUnicoDaEmpresa);
    return;
  }
  String? selectedId;
  final chosen = await showDialog<String>(
    context: context,
    barrierDismissible: false,
    builder: (context) => PopScope(
      canPop: false,
      child: StatefulBuilder(builder: (context, setState) {
        final texts = LoginCompanyTexts(context);
        return AlertDialog(
          scrollable: true,
          title: Text(texts.title(companies.length)),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(texts.choose),
              for (final company in companies)
                ListTile(
                  selected: selectedId == company.idUnicoDaEmpresa,
                  onTap: () => setState(() => selectedId = company.idUnicoDaEmpresa),
                  trailing: Icon(selectedId == company.idUnicoDaEmpresa
                      ? Icons.radio_button_checked : Icons.radio_button_unchecked),
                  contentPadding: EdgeInsets.zero,
                  leading: const Icon(Icons.storefront_outlined),
                  title: Text(company.nomeFantasia),
                  subtitle: Text(texts.role(company.papel)),
                ),
            ],
          ),
          actions: [
            FilledButton(
              onPressed: selectedId == null ? null : () => Navigator.pop(context, selectedId),
              child: Text(texts.next),
            ),
          ],
        );
      }),
    ),
  );
  if (chosen != null) await select(chosen);
}
