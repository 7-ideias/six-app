import 'package:flutter/material.dart';

import '../../../data/models/colaborador_convite_model.dart';
import '../../../domain/services/usuario/login_company_notice.dart';
import '../../../l10n/login_company_texts.dart';

Future<void> showLoginCompanyMobileSheet(
  BuildContext context, {
  Future<List<EmpresaVinculoWebModel>> Function() load = loadLoginCompanyNotice,
}) async {
  final companies = await load();
  if (!context.mounted || companies.length < 2) return;
  await showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    isDismissible: false,
    enableDrag: false,
    builder: (context) {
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
              const SizedBox(height: 12),
              Flexible(
                child: ListView.builder(
                  shrinkWrap: true,
                  itemCount: companies.length,
                  itemBuilder: (context, index) {
                    final company = companies[index];
                    return ListTile(
                      contentPadding: EdgeInsets.zero,
                      title: Text(company.nomeFantasia),
                      subtitle: Text(texts.role(company.papel)),
                    );
                  },
                ),
              ),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: () => Navigator.pop(context),
                child: Text(texts.next),
              ),
            ],
          ),
        ),
      );
    },
  );
}
