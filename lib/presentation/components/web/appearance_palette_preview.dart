import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../data/models/web_header_assets_model.dart';
import '../../../design_system/helpers/six_theme_resolver.dart';
import '../../../design_system/themes/app_theme.dart';
import '../../../l10n/six_i18n.dart';
import '../../../domain/models/aparencia_models.dart';
import '../../../providers/locale_settings_provider.dart';
import '../../theme/six_web_action_styles.dart';
import '../../theme/web_theme_tokens.dart';
import '../web_dashboard_widgets.dart';
import 'six_managed_web_hero.dart';
import 'six_web_cash_header.dart';
import 'six_web_operational_texts.dart';

class AppearancePalettePreview extends StatefulWidget {
  const AppearancePalettePreview({
    super.key,
    required this.companyName,
    required this.palette,
  });
  final String companyName;
  final PaletaSistema palette;

  @override
  State<AppearancePalettePreview> createState() =>
      _AppearancePalettePreviewState();
}

enum _Scene {
  cash('web.navigation.cash', WebHeaderAssetPage.caixa),
  inventory('web.navigation.catalog.stock', WebHeaderAssetPage.estoque),
  services('appearanceSettings.services', WebHeaderAssetPage.assistencias);

  const _Scene(this.label, this.page);
  final String label;
  final WebHeaderAssetPage page;
}

class _AppearancePalettePreviewState extends State<AppearancePalettePreview> {
  _Scene _scene = _Scene.cash;
  Brightness? _previewMode;

  @override
  Widget build(BuildContext context) {
    final brightness = _previewMode ?? Theme.of(context).brightness;
    final dark = brightness == Brightness.dark;
    final resolver = SixThemeResolver();
    final base = AppTheme.getThemeWithScheme(
      SixThemeResolver.schemeFor(widget.palette, brightness),
      isDark: dark,
      visualDensity: resolver.visualDensity,
    );
    return Theme(
      data: WebThemeTokens.applyTo(SixWebActionStyles.apply(base)),
      child: Builder(
        builder: (context) {
          final theme = Theme.of(context);
          final tokens = WebThemeTokens.of(context);
          return Material(
            color: tokens.workspaceBackground,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(22),
              side: BorderSide(color: tokens.cardBorder),
            ),
            clipBehavior: Clip.antiAlias,
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Wrap(
                    spacing: 16,
                    runSpacing: 10,
                    alignment: WrapAlignment.spaceBetween,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      Text(
                        context.t('appearanceSettings.preview'),
                        style: theme.textTheme.titleLarge?.copyWith(
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      SegmentedButton<Brightness>(
                        showSelectedIcon: false,
                        segments: [
                          ButtonSegment(
                            value: Brightness.light,
                            label: Text(context.t('appearanceSettings.light')),
                          ),
                          ButtonSegment(
                            value: Brightness.dark,
                            label: Text(context.t('appearanceSettings.dark')),
                          ),
                        ],
                        selected: {brightness},
                        onSelectionChanged:
                            (selection) =>
                                setState(() => _previewMode = selection.single),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 4,
                    runSpacing: 4,
                    children: [
                      for (final scene in _Scene.values)
                        Semantics(
                          selected: _scene == scene,
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              border: Border(
                                bottom: BorderSide(
                                  width: 3,
                                  color:
                                      _scene == scene
                                          ? theme.colorScheme.tertiary
                                          : Colors.transparent,
                                ),
                              ),
                            ),
                            child: TextButton(
                              onPressed: () => setState(() => _scene = scene),
                              style: TextButton.styleFrom(
                                foregroundColor:
                                    _scene == scene
                                        ? tokens.primaryText
                                        : tokens.secondaryText,
                              ),
                              child: Text(context.t(scene.label)),
                            ),
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  // Render enabled production buttons. Sample controls cannot dispatch
                  // operations, take keyboard focus, or advertise actionable semantics.
                  ExcludeFocus(
                    child: IgnorePointer(
                      child: _SampleScreen(
                        scene: _scene,
                        companyName: widget.companyName,
                      ),
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    context.t('appearanceSettings.sampleData'),
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: tokens.secondaryText,
                    ),
                  ),
                ],
              ),
            ),
          );
        },
      ),
    );
  }
}

class _SampleScreen extends StatelessWidget {
  const _SampleScreen({required this.scene, required this.companyName});
  final _Scene scene;
  final String companyName;
  static void _sampleAction() {}

  @override
  Widget build(BuildContext context) {
    final locale = context.watch<LocaleSettingsProvider>();
    final tokens = WebThemeTokens.of(context);
    final cash = scene == _Scene.cash;
    final inventory = scene == _Scene.inventory;
    final header =
        cash
            ? SixWebCashHeader(
              subtitle: [
                if (companyName.trim().isNotEmpty) companyName.trim(),
                context.t('homeToday.cashOpen'),
              ].join(' • '),
              showSessionActions: true,
              showClosingPanel: false,
              onAdd: _sampleAction,
              onPrepare: _sampleAction,
              onRefresh: _sampleAction,
            )
            : SixManagedWebHero(
              page: scene.page,
              title: SixWebOperationalTexts.title(context, scene.page),
              subtitle: SixWebOperationalTexts.subtitle(context, scene.page),
              icon:
                  inventory
                      ? Icons.warehouse_outlined
                      : Icons.fact_check_outlined,
              actions: [
                FilledButton.icon(
                  onPressed: _sampleAction,
                  icon: const Icon(Icons.add_rounded),
                  label: Text(
                    context.t(
                      inventory
                          ? 'appearanceSettings.stockEntry'
                          : 'appearanceSettings.newService',
                    ),
                  ),
                ),
                OutlinedButton.icon(
                  onPressed: _sampleAction,
                  icon: const Icon(Icons.refresh_rounded),
                  label: Text(context.t('common.refresh')),
                ),
              ],
            );
    final metrics = switch (scene) {
      _Scene.cash => [
        ('appearanceSettings.inflows', 180.0, Icons.south_west_rounded),
        ('appearanceSettings.outflows', 45.0, Icons.north_east_rounded),
      ],
      _Scene.inventory => [
        ('catalogHub.modules.products', 24.0, Icons.inventory_2_outlined),
        ('homeToday.belowMinimum', 2.0, Icons.warning_amber_rounded),
      ],
      _Scene.services => [
        ('appearanceSettings.services', 8.0, Icons.build_outlined),
        ('collaboratorHome.services.inProgress', 3.0, Icons.schedule_rounded),
      ],
    };
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        header,
        if (cash) ...[
          const SizedBox(height: 12),
          SixWebCashSessionBar(
            filter: SixWebCashFilterLabel(
              context
                  .t('appearanceSettings.cashSample')
                  .replaceAll('{n}', locale.formatInteger(1)),
            ),
            onClose: _sampleAction,
          ),
        ],
        const SizedBox(height: 12),
        LayoutBuilder(
          builder: (context, box) {
            final width =
                box.maxWidth < 440 ? box.maxWidth : (box.maxWidth - 12) / 2;
            return Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                for (final (label, value, icon) in metrics)
                  SizedBox(
                    width: width,
                    child: SixWebKpiCard(
                      icon: icon,
                      label: context.t(label),
                      value: value,
                      formatter:
                          (n) =>
                              cash
                                  ? locale.formatCurrency(n)
                                  : locale.formatInteger(n.round()),
                    ),
                  ),
              ],
            );
          },
        ),
        if (cash) ...[
          const SizedBox(height: 12),
          SixWebSectionCard(
            title: context.t('appearanceSettings.recentMovements'),
            icon: Icons.receipt_long_outlined,
            child: Column(
              children: [
                for (final (label, amount) in [
                  ('appearanceSettings.saleReceipt', 180.0),
                  ('appearanceSettings.supplierPayment', -45.0),
                ])
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 6),
                    child: Row(
                      children: [
                        Expanded(child: Text(context.t(label))),
                        const SizedBox(width: 8),
                        Text(
                          locale.formatCurrency(amount),
                          style: TextStyle(
                            fontWeight: FontWeight.w700,
                            color:
                                amount > 0
                                    ? tokens.financialPositive
                                    : tokens.financialNegative,
                          ),
                        ),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ],
        if (inventory) ...[
          const SizedBox(height: 12),
          Row(
            children: [
              Icon(Icons.warning_amber_rounded, color: tokens.warning),
              const SizedBox(width: 8),
              Expanded(child: Text(context.t('appearanceSettings.stockAlert'))),
            ],
          ),
        ],
      ],
    );
  }
}
