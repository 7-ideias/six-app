import 'package:flutter/material.dart';

import '../../data/models/colaborador_convite_model.dart';
import '../../domain/services/usuario/login_company_notice.dart';
import '../../l10n/login_company_texts.dart';
import '../theme/web_theme_tokens.dart';
import 'login_company_logo.dart';
import 'web/six_web_animated_dialog.dart';
import 'web/six_web_select_field.dart';

Future<bool> showLoginCompanyWebDialog(
  BuildContext context, {
  String? currentId,
  Future<List<EmpresaVinculoWebModel>> Function() load = loadLoginCompanyNotice,
  Future<void> Function(String) select = selectLoginCompany,
}) async {
  final companies = await load();
  if (!context.mounted) return false;
  if (companies.isEmpty) return true;
  if (companies.length == 1) {
    await select(companies.single.idUnicoDaEmpresa);
    return true;
  }
  final byId = {
    for (final company in companies) company.idUnicoDaEmpresa: company,
  };
  String? selectedId = byId.containsKey(currentId) ? currentId : null;
  final chosen = await showSixWebAnimatedDialog<String>(
    padding: const EdgeInsets.all(16),
    barrierLabel: MaterialLocalizations.of(context).cancelButtonLabel,
    context: context,
    barrierDismissible: currentId != null,
    builder:
        (context) => PopScope(
          canPop: currentId != null,
          child: StatefulBuilder(
            builder: (context, setState) {
              final texts = LoginCompanyTexts(context);
              final tokens = WebThemeTokens.of(context);
              final theme = Theme.of(context);
              final title = texts.title(companies.length);
              final compact = MediaQuery.sizeOf(context).width < 480;
              final canContinue = selectedId != null && selectedId != currentId;
              return Dialog(
                insetPadding: EdgeInsets.zero,
                constraints: const BoxConstraints(maxWidth: 540),
                backgroundColor: tokens.surfaceElevated,
                elevation: 0,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(22),
                  side: BorderSide(color: tokens.cardBorder),
                ),
                child: Semantics(
                  namesRoute: true,
                  label: texts.selectBusiness,
                  child: SingleChildScrollView(
                    padding: EdgeInsets.all(compact ? 16 : 24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Row(
                          children: [
                            DecoratedBox(
                              decoration: BoxDecoration(
                                color: tokens.selectedBackground,
                                borderRadius: BorderRadius.circular(14),
                              ),
                              child: Padding(
                                padding: const EdgeInsets.all(11),
                                child: Icon(
                                  Icons.storefront_rounded,
                                  color: theme.colorScheme.primary,
                                ),
                              ),
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    companies.length > 2
                                        ? title
                                        : texts.selectBusiness,
                                    style: theme.textTheme.titleLarge?.copyWith(
                                      color: tokens.primaryText,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                  if (companies.length == 2) ...[
                                    const SizedBox(height: 4),
                                    Text(
                                      title,
                                      style: theme.textTheme.bodyMedium
                                          ?.copyWith(
                                            color: tokens.secondaryText,
                                          ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 20),
                        if (companies.length > 2)
                          SixWebSelectField(
                            label: texts.business,
                            value: selectedId ?? '',
                            displayValue:
                                selectedId == null
                                    ? texts.selectBusiness
                                    : null,
                            items: byId.keys.toList(),
                            itemLabel: (id) {
                              final company = byId[id]!;
                              return '${company.nomeFantasia} · ${texts.role(company.papel)}';
                            },
                            leadingBuilder:
                                (id, _) =>
                                    LoginCompanyLogo(byId[id]?.logoMiniatura),
                            onSelected: (id) => setState(() => selectedId = id),
                          )
                        else
                          for (final company in companies)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 8),
                              child: _CompanyOption(
                                company: company,
                                selected:
                                    selectedId == company.idUnicoDaEmpresa,
                                onTap:
                                    () => setState(
                                      () =>
                                          selectedId = company.idUnicoDaEmpresa,
                                    ),
                              ),
                            ),
                        const SizedBox(height: 12),
                        Divider(height: 1, color: tokens.divider),
                        const SizedBox(height: 16),
                        Wrap(
                          alignment: WrapAlignment.end,
                          crossAxisAlignment: WrapCrossAlignment.center,
                          spacing: 12,
                          runSpacing: 8,
                          children: [
                            TextButton(
                              onPressed: () => Navigator.pop(context),
                              child: Text(
                                MaterialLocalizations.of(
                                  context,
                                ).cancelButtonLabel,
                              ),
                            ),
                            FilledButton(
                              onPressed:
                                  canContinue
                                      ? () => Navigator.pop(context, selectedId)
                                      : null,
                              style: FilledButton.styleFrom(
                                minimumSize: const Size(120, 44),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                              child: Text(texts.next),
                            ),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
              );
            },
          ),
        ),
  );
  if (chosen == null) return false;
  await select(chosen);
  return true;
}

class _CompanyOption extends StatelessWidget {
  const _CompanyOption({
    required this.company,
    required this.selected,
    required this.onTap,
  });
  final EmpresaVinculoWebModel company;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final tokens = WebThemeTokens.of(context);
    final theme = Theme.of(context);
    final accent = theme.colorScheme.primary;
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(14),
      side: BorderSide(
        color: selected ? tokens.selectedBorder : tokens.cardBorder,
        width: selected ? 1.5 : 1,
      ),
    );
    return Material(
      color: selected ? tokens.selectedBackground : tokens.cardBackground,
      shape: shape,
      clipBehavior: Clip.antiAlias,
      animationDuration:
          MediaQuery.disableAnimationsOf(context)
              ? Duration.zero
              : WebThemeTokens.transitionDuration,
      child: ListTile(
        shape: shape.copyWith(side: BorderSide.none),
        selected: selected,
        hoverColor: tokens.hoverBackground,
        onTap: onTap,
        contentPadding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        horizontalTitleGap: 12,
        leading: LoginCompanyLogo(company.logoMiniatura),
        title: Text(
          company.nomeFantasia,
          style: theme.textTheme.titleMedium?.copyWith(
            fontWeight: FontWeight.w600,
            color: tokens.primaryText,
          ),
        ),
        subtitle: Text(
          LoginCompanyTexts(context).role(company.papel),
          style: theme.textTheme.bodySmall?.copyWith(
            color: tokens.secondaryText,
          ),
        ),
        trailing: Icon(
          selected ? Icons.check_circle_rounded : Icons.radio_button_unchecked,
          color: selected ? accent : tokens.mutedText,
        ),
      ),
    );
  }
}
