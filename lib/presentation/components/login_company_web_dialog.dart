import 'package:flutter/material.dart';

import '../../data/models/colaborador_convite_model.dart';
import '../../domain/services/usuario/login_company_notice.dart';
import '../../l10n/login_company_texts.dart';

Future<void> showLoginCompanyWebDialog(
  BuildContext context, {
  Future<List<EmpresaVinculoWebModel>> Function() load = loadLoginCompanyNotice,
}) async {
  final companies = await load();
  if (!context.mounted || companies.length < 2) return;
  await showDialog<void>(
    context: context,
    barrierDismissible: false,
    builder: (context) {
      final texts = LoginCompanyTexts(context);
      return AlertDialog(
        scrollable: true,
        title: Text(texts.title(companies.length)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (final company in companies)
              ListTile(
                contentPadding: EdgeInsets.zero,
                leading: const Icon(Icons.storefront_outlined),
                title: Text(company.nomeFantasia),
                subtitle: Text(texts.role(company.papel)),
              ),
          ],
        ),
        actions: [
          FilledButton(
            onPressed: () => Navigator.pop(context),
            child: Text(texts.next),
          ),
        ],
      );
    },
  );
}
