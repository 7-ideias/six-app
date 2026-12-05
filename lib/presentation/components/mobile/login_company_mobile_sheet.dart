import 'package:flutter/material.dart';

import '../../../data/models/colaborador_convite_model.dart';
import '../../../domain/services/usuario/login_company_notice.dart';
import '../../../l10n/login_company_texts.dart';

Future<void> showLoginCompanyMobileSheet(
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
  final chosen = await showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    isDismissible: false,
    enableDrag: false,
    builder: (context) => PopScope(
      canPop: false,
      child: StatefulBuilder(builder: (context, setState) {
        final texts = LoginCompanyTexts(context);
        return SafeArea(
          top: false,
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Text(texts.title(companies.length),
                    style: Theme.of(context).textTheme.titleLarge),
                const SizedBox(height: 8),
                Text(texts.choose),
                const SizedBox(height: 12),
                Flexible(
                  child: ListView.builder(
                    shrinkWrap: true,
                    itemCount: companies.length,
                    itemBuilder: (context, index) {
                      final company = companies[index];
                      return ListTile(
                        selected: selectedId == company.idUnicoDaEmpresa,
                        onTap: () => setState(() => selectedId = company.idUnicoDaEmpresa),
                        trailing: Icon(selectedId == company.idUnicoDaEmpresa
                            ? Icons.radio_button_checked : Icons.radio_button_unchecked),
                        contentPadding: EdgeInsets.zero,
                        title: Text(company.nomeFantasia),
                        subtitle: Text(texts.role(company.papel)),
                      );
                    },
                  ),
                ),
                const SizedBox(height: 12),
                FilledButton(
                  onPressed: selectedId == null ? null : () => Navigator.pop(context, selectedId),
                  child: Text(texts.next),
                ),
              ],
            ),
          ),
        );
      }),
    ),
  );
  if (chosen != null) await select(chosen);
}
