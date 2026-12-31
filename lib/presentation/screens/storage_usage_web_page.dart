import 'package:sixpos/presentation/layouts/six_web_page_scrollbar.dart';
import 'package:sixpos/presentation/components/web/six_web_modal_route.dart';
import '../../design_system/helpers/six_color_contrast.dart';
import '../../data/models/storage_plan.dart';
import '../../providers/locale_settings_provider.dart';
import 'storage_plans_web_page.dart';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../l10n/storage_texts.dart';
import '../../providers/empresa_provider.dart';
import '../controllers/storage_usage_controller.dart';
import '../components/six_visual_asset_shimmer.dart';
import '../components/web_dashboard_widgets.dart';
import '../theme/web_theme_tokens.dart';

Future<void> showStorageUsageWeb(
  BuildContext context, {
  String? companyId,
  String? companyLabel,
}) {
  return showSixWebDialog<void>(
    context: context,
    builder:
        (dialogContext) => Dialog(
          clipBehavior: Clip.antiAlias,
          child: SizedBox(
            width: 880,
            height: MediaQuery.sizeOf(dialogContext).height * .8,
            child: StorageUsageWebPage(
              adminCompanyId: companyId,
              companyLabel: companyLabel,
              onClose: () => Navigator.of(dialogContext).pop(),
            ),
          ),
        ),
  );
}

class StorageUsageWebPage extends StatefulWidget {
  const StorageUsageWebPage({
    super.key,
    this.scrollWithParent = false,
    this.adminCompanyId,
    this.companyLabel,
    this.onClose,
  });
  final bool scrollWithParent;
  final String? adminCompanyId;
  final String? companyLabel;
  final VoidCallback? onClose;
  @override
  State<StorageUsageWebPage> createState() => _StorageUsageWebPageState();
}

class _StorageUsageWebPageState extends State<StorageUsageWebPage> {
  late StorageUsageController _controller;
  Object? _company;
  bool _started = false;
  @override
  void initState() {
    super.initState();
    _controller = StorageUsageController(adminCompanyId: widget.adminCompanyId);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final company =
        widget.adminCompanyId == null
            ? context.watch<EmpresaProvider>().empresa
            : widget.adminCompanyId;
    if (!_started || !identical(company, _company)) {
      _started = true;
      _company = company;
      _controller.load(reset: true);
    }
  }

  @override
  void didUpdateWidget(covariant StorageUsageWebPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.adminCompanyId != widget.adminCompanyId) {
      _controller.dispose();
      _controller = StorageUsageController(
        adminCompanyId: widget.adminCompanyId,
      )..load(reset: true);
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final tokens = WebThemeTokens.of(context);
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, _) {
        final usage = _controller.usage;
        final details = Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            if (_controller.loading)
              _loadingSkeleton(context)
            else ...[
              Text(
                '${storageText(context, 'plan')}: ${usage == null
                    ? storageText(context, 'noMeasurement')
                    : usage.plan.planId == null
                    ? storageText(context, 'noPlan')
                    : usage.plan.name(Localizations.localeOf(context).toLanguageTag())}',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              if (widget.adminCompanyId != null)
                Align(
                  alignment: Alignment.centerLeft,
                  child: OutlinedButton.icon(
                    onPressed: () async {
                      await showStoragePlansWeb(
                        context,
                        companyId: widget.adminCompanyId,
                      );
                      if (mounted) await _controller.load();
                    },
                    icon: const Icon(Icons.tune),
                    label: Text(storageText(context, 'managePlans')),
                  ),
                ),
              const SizedBox(height: 16),
              LayoutBuilder(
                builder: (context, constraints) {
                  final width =
                      constraints.maxWidth < 600
                          ? constraints.maxWidth
                          : (constraints.maxWidth - 16) / 2;
                  return Wrap(
                    spacing: 16,
                    runSpacing: 16,
                    children: [
                      SizedBox(
                        width: width,
                        child: _metric(
                          context,
                          Icons.storage_outlined,
                          'database',
                          usage?.databaseBytes,
                        ),
                      ),
                      SizedBox(
                        width: width,
                        child: _metric(
                          context,
                          Icons.folder_outlined,
                          'files',
                          usage?.fileBytes,
                        ),
                      ),
                    ],
                  );
                },
              ),
              const SizedBox(height: 18),
              Semantics(
                liveRegion: true,
                child: Text(
                  _controller.error != null
                      ? storageText(context, _controller.error!)
                      : usage == null
                      ? storageText(context, 'pending')
                      : storageText(context, storageStatusKey(usage.status)),
                  style: TextStyle(
                    color:
                        _controller.error != null || usage?.status == 'ERRO'
                            ? tokens.danger
                            : tokens.secondaryText,
                  ),
                ),
              ),
              if (usage?.measuredAt != null)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Text(
                    '${storageText(context, 'measuredAt')}: ${storageTimestamp(context, usage!.measuredAt!)}',
                    style: TextStyle(color: tokens.secondaryText),
                  ),
                ),
              if (usage?.plan.limits.maxUploadBytes != null)
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Text(
                    '${storageText(context, 'uploadConfigured')}: ${storageBytes(context, usage!.plan.limits.maxUploadBytes!)}',
                  ),
                ),
              if (usage?.status == 'PARCIAL')
                Padding(
                  padding: const EdgeInsets.only(top: 12),
                  child: Text(storageText(context, 'partialQuota')),
                ),
            ],
            const SizedBox(height: 24),
            Text(
              storageText(context, 'scope'),
              style: TextStyle(color: tokens.secondaryText),
            ),
            const SizedBox(height: 12),
            Text(
              storageText(context, 'informational'),
              style: TextStyle(color: tokens.secondaryText),
            ),
          ],
        );
        return Material(
          color: tokens.workspaceBackground,
          child: Column(
            children: [
              SixWebDashboardHeader(
                icon: Icons.cloud_outlined,
                title: storageText(context, 'title'),
                subtitle:
                    widget.companyLabel ?? storageText(context, 'subtitle'),
                actions: [
                  OutlinedButton.icon(
                    onPressed:
                        _controller.loading ? null : () => _controller.load(),
                    icon: const Icon(Icons.refresh),
                    label: Text(storageText(context, 'refresh')),
                  ),
                  if (widget.onClose != null)
                    IconButton(
                      onPressed: widget.onClose,
                      icon: const Icon(Icons.close),
                      tooltip: storageText(context, 'close'),
                    ),
                ],
              ),
              if (widget.scrollWithParent)
                Padding(padding: const EdgeInsets.all(20), child: details)
              else
                Expanded(
                  child: SixWebPageScrollArea(child: SingleChildScrollView(
                    padding: const EdgeInsets.all(24),
                    child: details,
                  )),
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _loadingSkeleton(BuildContext context) {
    return Semantics(
      label: storageText(context, 'pending'),
      liveRegion: true,
      child: ExcludeSemantics(
        child: TickerMode(
          enabled: !MediaQuery.disableAnimationsOf(context),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const FractionallySizedBox(
                alignment: Alignment.centerLeft,
                widthFactor: .45,
                child: SixVisualAssetShimmer(height: 22, borderRadius: 8),
              ),
              if (widget.adminCompanyId != null) ...[
                const SizedBox(height: 8),
                const FractionallySizedBox(
                  alignment: Alignment.centerLeft,
                  widthFactor: .55,
                  child: SixVisualAssetShimmer(height: 44, borderRadius: 14),
                ),
              ],
              const SizedBox(height: 16),
              LayoutBuilder(
                builder: (context, constraints) {
                  final width =
                      constraints.maxWidth < 600
                          ? constraints.maxWidth
                          : (constraints.maxWidth - 16) / 2;
                  return Wrap(
                    spacing: 16,
                    runSpacing: 16,
                    children: List.generate(
                      2,
                      (_) => SizedBox(
                        width: width,
                        child: const Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            SixVisualAssetShimmer(height: 88, borderRadius: 22),
                            SizedBox(height: 10),
                            FractionallySizedBox(
                              alignment: Alignment.centerLeft,
                              widthFactor: .65,
                              child: SixVisualAssetShimmer(
                                height: 16,
                                borderRadius: 6,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                  );
                },
              ),
              const SizedBox(height: 18),
              const FractionallySizedBox(
                alignment: Alignment.centerLeft,
                widthFactor: .3,
                child: SixVisualAssetShimmer(height: 16, borderRadius: 6),
              ),
              const SizedBox(height: 8),
              const FractionallySizedBox(
                alignment: Alignment.centerLeft,
                widthFactor: .55,
                child: SixVisualAssetShimmer(height: 16, borderRadius: 6),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _metric(
    BuildContext context,
    IconData icon,
    String label,
    int? bytes,
  ) {
    final limits = _controller.usage?.plan.limits;
    final limit =
        label == 'database'
            ? limits?.databaseLimitBytes
            : limits?.fileLimitBytes;
    final status = storageQuotaStatus(bytes, limit);
    final tokens = WebThemeTokens.of(context);
    final (tone, alertIcon) = switch (status) {
      'quotaNear' => (tokens.warning, Icons.warning_amber_rounded),
      'quotaReached' || 'quotaExceeded' => (tokens.danger, Icons.error_outline),
      _ => (tokens.info, null),
    };
    final color =
        alertIcon == null
            ? tone
            : SixColorContrast.ensureForeground(
              tone,
              tokens.workspaceBackground,
            );
    final message = storageText(context, status);
    final ratio = bytes == null || limit == null ? null : bytes / limit;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _metricValue(context, icon, label, bytes),
        const SizedBox(height: 10),
        if (limit != null)
          Text(
            '${bytes == null ? storageText(context, 'noMeasurement') : storageBytes(context, bytes)} ${storageText(context, 'of')} ${storageBytes(context, limit)}',
          ),
        if (ratio != null)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: LinearProgressIndicator(
              value: ratio.clamp(0.0, 1.0).toDouble(),
              color: color,
              backgroundColor: tokens.surfaceMuted,
              semanticsLabel: storageText(context, label),
              semanticsValue: context
                  .read<LocaleSettingsProvider>()
                  .formatPercent(ratio * 100),
            ),
          ),
        if (ratio != null)
          Text(
            context.read<LocaleSettingsProvider>().formatPercent(ratio * 100),
            style: TextStyle(color: tokens.secondaryText),
          ),
        if (alertIcon == null)
          Text(message, style: TextStyle(color: color))
        else
          Semantics(
            container: true,
            liveRegion: true,
            excludeSemantics: true,
            label: '${storageText(context, label)}. $message',
            child: Row(
              children: [
                Icon(alertIcon, color: color, size: 18),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    message,
                    style: TextStyle(color: color, fontWeight: FontWeight.w600),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _metricValue(
    BuildContext context,
    IconData icon,
    String label,
    int? bytes,
  ) {
    if (bytes != null)
      return SixWebKpiCard(
        icon: icon,
        label: storageText(context, label),
        value: bytes.toDouble(),
        formatter: (value) => storageBytes(context, value),
      );
    final tokens = WebThemeTokens.of(context);
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: tokens.cardBackground,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(color: tokens.cardBorder),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: tokens.info),
          const SizedBox(height: 12),
          Text(storageText(context, label)),
          const SizedBox(height: 8),
          Text(
            storageText(context, 'noMeasurement'),
            style: TextStyle(color: tokens.secondaryText),
          ),
        ],
      ),
    );
  }
}
