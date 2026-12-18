import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:sixpos/design_system/themes/six_mobile_color_scheme.dart';
import 'package:sixpos/l10n/six_i18n.dart';
import '../theme/web_theme_tokens.dart';
import 'catalog_dialog.dart';
import 'web/six_web_catalog_dialog.dart';

IconData _icon(String option) => switch (option) {
  'free' => Icons.card_giftcard_outlined,
  'saleOnly' => Icons.shopping_cart_outlined,
  'permanent' => Icons.edit_outlined,
  _ => Icons.fact_check_outlined,
};

Future<String?> escolherPreco(
  BuildContext context, {
  required String nome,
  required String codigo,
  required int quantidade,
  required List<String> opcoes,
}) {
  final resumo = [
    if (codigo.trim().isNotEmpty) codigo,
    '${context.t("six.quantity")} · $quantidade',
  ].join('   •   ');

  if (!kIsWeb) {
    final colors = context.sixMobileColors;
    return showModalBottomSheet<String>(
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      showDragHandle: true,
      backgroundColor: colors.surfaceElevated,
      builder: (ctx) => SafeArea(
        top: false,
        child: ListView(
          shrinkWrap: true,
          padding: const EdgeInsets.fromLTRB(8, 0, 8, 12),
          children: [
            ListTile(
              title: Text(ctx.t('six.noPrice'), style: Theme.of(ctx).textTheme.titleLarge),
              subtitle: Text('$nome\n$resumo'),
            ),
            Divider(color: colors.border),
            for (final key in opcoes)
              ListTile(
                leading: Icon(_icon(key), color: colors.primary),
                title: Text(ctx.t('six.$key')),
                subtitle: Text(ctx.t('six.priceHelp.$key')),
                onTap: () => Navigator.pop(ctx, key),
              ),
            TextButton(onPressed: () => Navigator.pop(ctx), child: Text(ctx.t('six.cancel'))),
          ],
        ),
      ),
    );
  }

  return showCatalogDialog<String>(context: context, builder: (ctx) {
    final colors = WebThemeTokens.of(ctx);
    final theme = Theme.of(ctx).textTheme;
    return SixWebCatalogDialog(
      width: 600,
      icon: const Icon(Icons.sell_outlined),
      title: Text(ctx.t('six.noPrice')),
      content: Column(mainAxisSize: MainAxisSize.min, children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: colors.surfaceMuted,
            borderRadius: BorderRadius.circular(14),
          ),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(nome, style: theme.titleMedium?.copyWith(color: colors.primaryText, fontWeight: FontWeight.w700)),
            const SizedBox(height: 4),
            Text(resumo, style: theme.bodyMedium?.copyWith(color: colors.secondaryText)),
          ]),
        ),
        for (final key in opcoes) ...[
          const SizedBox(height: 12),
          Material(
            color: colors.cardBackground,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
              side: BorderSide(color: colors.cardBorder),
            ),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              hoverColor: colors.hoverBackground,
              focusColor: colors.selectedBackground,
              onTap: () => Navigator.pop(ctx, key),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Row(children: [
                  CircleAvatar(
                    backgroundColor: colors.selectedBackground,
                    foregroundColor: colors.info,
                    child: Icon(_icon(key), size: 21),
                  ),
                  const SizedBox(width: 12),
                  Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(ctx.t('six.$key'), style: theme.titleMedium?.copyWith(
                      color: colors.primaryText, fontWeight: FontWeight.w700,
                    )),
                    const SizedBox(height: 3),
                    Text(ctx.t('six.priceHelp.$key'), style: theme.bodyMedium?.copyWith(color: colors.secondaryText)),
                  ])),
                  Icon(Icons.chevron_right, color: colors.mutedText),
                ]),
              ),
            ),
          ),
        ],
      ]),
      actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: Text(ctx.t('six.cancel')))],
    );
  });
}
