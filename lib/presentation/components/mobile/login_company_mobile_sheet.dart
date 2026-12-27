import 'package:flutter/material.dart';

import '../../../design_system/themes/six_mobile_color_scheme.dart';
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
    backgroundColor: context.sixMobileColors.surface,
    shape: const RoundedRectangleBorder(
      borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
    ),
    builder:
        (context) => PopScope(
          canPop: false,
          child: StatefulBuilder(
            builder: (context, setState) {
              final texts = LoginCompanyTexts(context);
              final colors = context.sixMobileColors;
              final theme = Theme.of(context);
              return SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(18, 20, 18, 16),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Flexible(
                        child: SingleChildScrollView(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Row(
                                children: [
                                  Container(
                                    padding: const EdgeInsets.all(11),
                                    decoration: BoxDecoration(
                                      color: colors.softAccentSurface,
                                      borderRadius: BorderRadius.circular(15),
                                    ),
                                    child: Icon(
                                      Icons.storefront_rounded,
                                      color: colors.accent,
                                    ),
                                  ),
                                  const SizedBox(width: 12),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          companies.length == 2
                                              ? texts.selectBusiness
                                              : texts.title(companies.length),
                                          style: theme.textTheme.titleLarge
                                              ?.copyWith(
                                                fontWeight: FontWeight.w700,
                                                color: colors.titleText,
                                              ),
                                        ),
                                        if (companies.length == 2) ...[
                                          const SizedBox(height: 4),
                                          Text(
                                            texts.title(companies.length),
                                            style: theme.textTheme.bodyMedium
                                                ?.copyWith(
                                                  color: colors.mutedText,
                                                ),
                                          ),
                                        ],
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 18),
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
                                  leading: LoginCompanyLogo(
                                    selected?.logoMiniatura,
                                  ),
                                  onTap: () async {
                                    final choice =
                                        await showSixMobileSelectionSheet<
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
                                                subtitle: texts.role(
                                                  company.papel,
                                                ),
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
                              else
                                for (final company in companies)
                                  Padding(
                                    padding: const EdgeInsets.only(bottom: 10),
                                    child: Material(
                                      color:
                                          selected == company
                                              ? colors.softAccentSurface
                                              : colors.softSurface,
                                      shape: RoundedRectangleBorder(
                                        borderRadius: BorderRadius.circular(16),
                                        side: BorderSide(
                                          color:
                                              selected == company
                                                  ? colors.accent
                                                  : colors.border,
                                          width: selected == company ? 1.5 : 1,
                                        ),
                                      ),
                                      clipBehavior: Clip.antiAlias,
                                      animationDuration:
                                          MediaQuery.disableAnimationsOf(
                                                context,
                                              )
                                              ? Duration.zero
                                              : const Duration(
                                                milliseconds: 180,
                                              ),
                                      child: ListTile(
                                        contentPadding:
                                            const EdgeInsets.symmetric(
                                              horizontal: 12,
                                              vertical: 6,
                                            ),
                                        horizontalTitleGap: 12,
                                        leading: LoginCompanyLogo(
                                          company.logoMiniatura,
                                        ),
                                        selected: selected == company,
                                        onTap:
                                            () => setState(
                                              () => selected = company,
                                            ),
                                        title: Text(
                                          company.nomeFantasia,
                                          style: theme.textTheme.titleMedium
                                              ?.copyWith(
                                                color: colors.titleText,
                                                fontWeight: FontWeight.w600,
                                              ),
                                        ),
                                        subtitle: Text(
                                          texts.role(company.papel),
                                          style: theme.textTheme.bodyMedium
                                              ?.copyWith(
                                                color: colors.mutedText,
                                              ),
                                        ),
                                        trailing: Icon(
                                          selected == company
                                              ? Icons.check_circle_rounded
                                              : Icons
                                                  .radio_button_unchecked_rounded,
                                          color:
                                              selected == company
                                                  ? colors.accent
                                                  : colors.mutedText,
                                        ),
                                      ),
                                    ),
                                  ),
                            ],
                          ),
                        ),
                      ),
                      const SizedBox(height: 12),
                      FilledButton(
                        style: FilledButton.styleFrom(
                          backgroundColor: colors.accent,
                          foregroundColor: colors.onAccent,
                          minimumSize: const Size.fromHeight(50),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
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
