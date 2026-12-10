import 'package:sixpos/providers/colaborador_autorizacoes_provider.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../providers/locale_settings_provider.dart';
import '../../data/models/subscription_billing.dart';
import '../components/six_backend_loading.dart';
import 'storage_usage_mobile_screen.dart';

import '../../design_system/themes/six_mobile_color_scheme.dart';
import '../../l10n/billing_texts.dart';
import '../../l10n/storage_texts.dart';
import '../../data/models/billing_access.dart';
import '../../core/services/billing_return_service.dart';
import '../components/mobile/six_mobile_page_shell.dart';
import '../controllers/subscription_billing_controller.dart';

class SubscriptionMobileScreen extends StatelessWidget {
  const SubscriptionMobileScreen({
    super.key,
    this.initialReturn,
    this.companyId,
    this.campaignId,
  });
  final String? companyId, campaignId;
  final BillingReturn? initialReturn;
  @override
  Widget build(BuildContext context) {
    final colors = context.sixMobileColors;
    return SixMobilePageShell(
      title: billingText(context, 'plans'),
      backgroundColor: colors.background,
      primaryColor: colors.primary,
      secondaryColor: colors.secondary,
      accentColor: colors.accent,
      bodyBuilder: (context, scroll, topInset) => ListView(
        controller: scroll,
        padding: EdgeInsets.fromLTRB(20, topInset + 20, 20, 32),
        children: [
          if (!context.watch<ColaboradorAutorizacoesProvider>().podeConsultarPlanoEConsumo)
            Text(billingText(context, 'forbidden'))
          else ...[
            SubscriptionMobilePanel(
              initialReturn: initialReturn,
              companyId: companyId,
              campaignId: campaignId,
            ),
            if (companyId == null && campaignId == null)
              ListTile(
                leading: const Icon(Icons.cloud_outlined),
                title: Text(storageText(context, 'title')),
                trailing: const Icon(Icons.chevron_right),
                onTap: () => Navigator.of(context).push(
                  MaterialPageRoute<void>(
                    builder: (_) => const StorageUsageMobileScreen(),
                  ),
                ),
              ),
          ],
        ],
      ),
    );
  }
}

class SubscriptionOfferMobileCard extends StatelessWidget {
  const SubscriptionOfferMobileCard({
    super.key,
    required this.offer,
    required this.selected,
    this.onSubscribe,
  });
  final BillingOffer offer;
  final bool selected;
  final VoidCallback? onSubscribe;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: offer.featured || selected
            ? context.sixMobileColors.softAccentSurface
            : context.sixMobileColors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: offer.featured || selected
              ? context.sixMobileColors.accent
              : context.sixMobileColors.border,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (offer.featured || selected)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Text(
                billingText(context, selected ? 'selectedPlan' : 'popular'),
                style: TextStyle(
                  color: context.sixMobileColors.accent,
                  fontWeight: FontWeight.w700,
                  fontSize: 12,
                ),
              ),
            ),
          Text(
            offer.name,
            style: Theme.of(
              context,
            ).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700),
          ),
          if (offer.description.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Text(
                offer.description,
                style: TextStyle(
                  color: context.sixMobileColors.mutedText,
                  height: 1.5,
                ),
              ),
            ),
          const SizedBox(height: 24),
          Text(
            NumberFormat.simpleCurrency(
              locale: context
                  .watch<LocaleSettingsProvider>()
                  .currentLocale
                  .toLanguageTag(),
              name: offer.currency,
            ).format(offer.amountMinor / 100),
            style: Theme.of(
              context,
            ).textTheme.headlineMedium?.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          Text(
            billingText(
              context,
              offer.interval == 'year' ? 'yearCycle' : 'monthCycle',
            ),
            style: TextStyle(
              color: context.sixMobileColors.mutedText,
              height: 1.5,
              fontSize: 13,
            ),
          ),
          if (offer.benefits.isNotEmpty) ...[
            const SizedBox(height: 20),
            for (final benefit in offer.benefits)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      Icons.check_circle_outline,
                      size: 18,
                      color: context.sixMobileColors.accent,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        benefit,
                        style: TextStyle(
                          color: context.sixMobileColors.mutedText,
                          height: 1.5,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
          ],
          const SizedBox(height: 20),
          FilledButton(
            onPressed: onSubscribe,
            child: Text(
              billingText(context, 'subscribeTo').replaceAll('{plan}', offer.name),
              textAlign: TextAlign.center,
            ),
          ),
        ],
      ),
    );
  }
}

class SubscriptionMobilePanel extends StatefulWidget {
  const SubscriptionMobilePanel({
    super.key,
    this.onAccessRestored,
    this.companyId,
    this.campaignId,
    this.initialReturn,
  });
  final String? companyId;
  final String? campaignId;
  final VoidCallback? onAccessRestored;
  final BillingReturn? initialReturn;
  @override
  State<SubscriptionMobilePanel> createState() =>
      _SubscriptionMobilePanelState();
}

class _SubscriptionMobilePanelState extends State<SubscriptionMobilePanel> {
  late final controller = SubscriptionBillingController(
    onAccessRestored: widget.onAccessRestored,
    companyId: widget.companyId,
    campaignId: widget.campaignId,
    initialReturn: widget.initialReturn,
  );
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    controller.setEffectiveLocale(
      context.watch<LocaleSettingsProvider>().currentLocale,
    );
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Material(
      color: context.sixMobileColors.softSurface,
      borderRadius: BorderRadius.circular(20),
      child: Padding(padding: const EdgeInsets.all(16), child: _content(context)),
    );
  }

  Widget _content(BuildContext context) {
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        final state = controller.value;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              billingText(context, state != null && !state.hasSubscription ? 'choosePlan' : 'subscriptionDetails'),
              style: Theme.of(context).textTheme.titleLarge?.copyWith(
                color: context.sixMobileColors.titleText,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 24),
            if (controller.busy)
              SixBackendLoading(
                title: billingText(context, 'loading'),
                subtitle: '',
                compact: true,
                backgroundColor: context.sixMobileColors.surface,
                borderColor: context.sixMobileColors.border,
              ),
            if (controller.returnMessage != null)
              Semantics(
                liveRegion: true,
                child: Padding(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  child: Text(
                    billingText(context, controller.returnMessage!),
                    style: TextStyle(color: context.sixMobileColors.accent),
                  ),
                ),
              ),
            if (controller.error != null)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Text(
                  billingText(context, controller.error!),
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ),
            if (state != null) ...[
              if (state.testMode)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Text(
                    billingText(context, 'paymentTest'),
                    style: TextStyle(color: context.sixMobileColors.accent),
                  ),
                ),
              if (state.status != null)
                Text(billingText(context, state.status!)),
              if (controller.entitlement case final BillingAccess access)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, spacing: 8,
                    children: [
                      for (final row in billingAccessDates(context, access))
                        Row(mainAxisSize: MainAxisSize.min, children: [
                          Icon(row.icon, size: 19, color: context.sixMobileColors.accent),
                          const SizedBox(width: 8),
                          Flexible(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                            Text(row.label, style: Theme.of(context).textTheme.labelMedium),
                            Text(row.value, style: Theme.of(context).textTheme.titleSmall),
                          ])),
                        ]),
                    ],
                  ),
                ),
              if (state.paidUntil != null && state.paidUntil != controller.entitlement?.blocksAt)
                Text('${billingText(context, 'until')}: ${context.watch<LocaleSettingsProvider>().formatDateTime(state.paidUntil!.toUtc())}'),
              if (state.cancelAtPeriodEnd)
                Text(billingText(context, 'cancelScheduled')),
              if (!state.available)
                Text(billingText(context, 'paymentUnavailable')),
              if (!state.canManage) Text(billingText(context, 'ownerOnly')),
              if (state.available &&
                  state.canManage &&
                  !state.hasSubscription) ...[
                const SizedBox(height: 16),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final option in controller.intervals)
                      ChoiceChip(
                        label: Text(billingText(context, option)),
                        selected: controller.selectedInterval == option,
                        onSelected: controller.busy
                            ? null
                            : (_) => controller.selectInterval(option),
                      ),
                  ],
                ),
                if (state.offers.isEmpty) Text(billingText(context, 'noPlans')),
                for (final offer in controller.visibleOffers)
                  Padding(
                    padding: const EdgeInsets.only(top: 16),
                    child: SubscriptionOfferMobileCard(
                      offer: offer,
                      selected: offer.planId == controller.selectedPlanId,
                      onSubscribe: controller.busy
                          ? null
                          : () => controller.open(offer: offer),
                    ),
                  ),
                const SizedBox(height: 16),
                Text(
                  billingText(context, 'paymentTerms'),
                  style: TextStyle(
                    color: context.sixMobileColors.mutedText,
                    height: 1.6,
                    fontSize: 12,
                  ),
                ),
              ],
              const SizedBox(height: 16),
              if (state.canManage && state.hasSubscription && state.available)
                FilledButton.icon(
                  onPressed: controller.busy ? null : () => controller.open(),
                  icon: const Icon(Icons.credit_card),
                  label: Text(billingText(context, state.needsPayment ? 'resolvePayment' : 'portal')),
                ),
              const SizedBox(height: 8),
              OutlinedButton.icon(
                onPressed: controller.busy
                    ? null
                    : () => controller.load(sync: true),
                icon: const Icon(Icons.refresh),
                label: Text(billingText(context, 'sync')),
              ),
            ] else if (!controller.busy)
              OutlinedButton(
                onPressed: () => controller.load(),
                child: Text(billingText(context, 'refresh')),
              ),
          ],
        );
      },
    );
  }
}
