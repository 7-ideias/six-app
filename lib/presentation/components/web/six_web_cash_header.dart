import 'package:flutter/material.dart';

import '../../../data/models/web_header_assets_model.dart';
import '../../../l10n/six_i18n.dart';
import '../../theme/web_theme_tokens.dart';
import 'six_managed_web_hero.dart';
import 'six_web_operational_texts.dart';

class SixWebCashHeader extends StatelessWidget {
  const SixWebCashHeader({
    super.key,
    required this.subtitle,
    required this.showSessionActions,
    required this.showClosingPanel,
    this.onBack,
    this.onAdd,
    this.onPrepare,
    this.onRefresh,
  });

  final String subtitle;
  final bool showSessionActions;
  final bool showClosingPanel;
  final VoidCallback? onBack;
  final VoidCallback? onAdd;
  final VoidCallback? onPrepare;
  final VoidCallback? onRefresh;

  @override
  Widget build(BuildContext context) => SixManagedWebHero(
    page: WebHeaderAssetPage.caixa,
    icon: Icons.point_of_sale_rounded,
    title: SixWebOperationalTexts.title(context, WebHeaderAssetPage.caixa),
    subtitle: subtitle,
    onBack: onBack,
    actions: [
      if (showSessionActions) ...[
        FilledButton.icon(
          onPressed: onAdd,
          icon: const Icon(Icons.add_rounded),
          label: Text(context.t('caixa.operacoes.addEntryAction')),
        ),
        OutlinedButton.icon(
          onPressed: onPrepare,
          icon: const Icon(Icons.rule_folder_outlined),
          label: Text(
            context.t(
              showClosingPanel
                  ? 'caixa.operacoes.hideClosing'
                  : 'caixa.operacoes.prepareClosing',
            ),
          ),
        ),
      ],
      OutlinedButton.icon(
        onPressed: onRefresh,
        icon: const Icon(Icons.refresh_rounded),
        label: Text(context.t('common.refresh')),
      ),
    ],
  );
}

class SixWebCashSessionBar extends StatelessWidget {
  const SixWebCashSessionBar({super.key, this.filter, this.onClose});
  final Widget? filter;
  final VoidCallback? onClose;

  @override
  Widget build(BuildContext context) => SizedBox(
    width: double.infinity,
    child: Wrap(
      alignment: filter == null
          ? WrapAlignment.end
          : WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      runSpacing: 8,
      spacing: 12,
      children: [
        if (filter != null) filter!,
        if (onClose != null)
          OutlinedButton.icon(
            onPressed: onClose,
            icon: const Icon(Icons.power_settings_new_rounded),
            label: Text(context.t('caixa.operacoes.closeSessionAction')),
          ),
      ],
    ),
  );
}

class SixWebCashFilterLabel extends StatelessWidget {
  const SixWebCashFilterLabel(this.label, {super.key});
  final String label;

  @override
  Widget build(BuildContext context) {
    final tokens = WebThemeTokens.of(context);
    return Container(
      constraints: const BoxConstraints(minWidth: 180, maxWidth: 260),
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
      decoration: BoxDecoration(
        color: tokens.inputBackground,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: tokens.cardBorder),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.filter_alt_outlined,
            size: 18,
            color: tokens.secondaryText,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                color: tokens.primaryText,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          const SizedBox(width: 8),
          Icon(
            Icons.expand_more_rounded,
            size: 18,
            color: tokens.secondaryText,
          ),
        ],
      ),
    );
  }
}
