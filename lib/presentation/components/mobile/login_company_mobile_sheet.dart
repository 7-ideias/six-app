import 'package:flutter/material.dart';

import '../../../data/models/colaborador_convite_model.dart';
import '../../../domain/services/usuario/login_company_notice.dart';
import '../../../l10n/login_company_texts.dart';
import '../login_company_logo.dart';
import 'six_mobile_selection_sheet.dart';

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
  EmpresaVinculoWebModel? selected;
  final chosen = await showModalBottomSheet<String>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    isDismissible: false,
    enableDrag: false,
    builder:
        (context) => PopScope(
          canPop: false,
          child: StatefulBuilder(
            builder: (context, setState) {
              final texts = LoginCompanyTexts(context);
              return SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.all(20),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        texts.title(companies.length),
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      const SizedBox(height: 8),
                      if (companies.length > 2)
                        SixMobileSelectionField(
                          label: texts.business,
                          hint: texts.selectBusiness,
                          value: selected?.nomeFantasia,
                          helperText:
                              selected == null
                                  ? null
                                  : texts.role(selected!.papel),
                          icon: Icons.storefront_outlined,
                          leading: LoginCompanyLogo(selected?.logoMiniatura),
                          onTap: () async {
                            final choice = await showSixMobileSelectionSheet<
                              EmpresaVinculoWebModel
                            >(
                              context: context,
                              title: texts.selectBusiness,
                              searchHint: texts.searchBusiness,
                              emptyTitle: texts.noMatches,
                              selectedValue: selected,
                              options: [
                                for (final company in companies)
                                  SixMobileSelectionOption(
                                    value: company,
                                    title: company.nomeFantasia,
                                    subtitle: texts.role(company.papel),
                                    leading: LoginCompanyLogo(
                                      company.logoMiniatura,
                                    ),
                                  ),
                              ],
                            );
                            if (context.mounted && choice != null) {
                              setState(() => selected = choice);
                            }
                          },
                        )
                      else ...[
                        Text(texts.choose),
                        const SizedBox(height: 12),
                        Flexible(
                          child: ListView.builder(
                            shrinkWrap: true,
                            itemCount: companies.length,
                            itemBuilder: (context, index) {
                              final company = companies[index];
                              return ListTile(
                                leading: LoginCompanyLogo(
                                  company.logoMiniatura,
                                ),
                                selected: selected == company,
                                onTap: () => setState(() => selected = company),
                                trailing: Icon(
                                  selected == company
                                      ? Icons.radio_button_checked
                                      : Icons.radio_button_unchecked,
                                ),
                                contentPadding: EdgeInsets.zero,
                                title: Text(company.nomeFantasia),
                                subtitle: Text(texts.role(company.papel)),
                              );
                            },
                          ),
                        ),
                      ],
                      const SizedBox(height: 12),
                      FilledButton(
                        onPressed:
                            selected == null
                                ? null
                                : () => Navigator.pop(
                                  context,
                                  selected!.idUnicoDaEmpresa,
                                ),
                        child: Text(texts.next),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
  );
  if (chosen != null) await select(chosen);
}
