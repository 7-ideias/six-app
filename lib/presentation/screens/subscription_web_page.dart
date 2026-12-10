import 'package:sixpos/presentation/layouts/six_web_page_scrollbar.dart';
import 'package:sixpos/presentation/components/web/six_web_modal_route.dart';
import 'package:sixpos/providers/colaborador_autorizacoes_provider.dart';
import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';

import '../../core/utils/browser_location.dart';
import '../../core/services/billing_http_client.dart';
import '../../data/models/public_checkout_selection.dart';
import '../../providers/locale_settings_provider.dart';
import '../../data/models/subscription_billing.dart';
import '../components/six_backend_loading.dart';
import '../components/web_dashboard_widgets.dart' show SixWebEntry;
import '../theme/web_theme_tokens.dart';
import 'storage_usage_web_page.dart';

import '../../l10n/billing_texts.dart';
import '../../data/models/billing_access.dart';
import '../controllers/subscription_billing_controller.dart';

Future<void> showSubscriptionWebDialog(BuildContext context) =>
    showSixWebDialog<void>(
      context: context,
      builder:
          (context) => Dialog(
            clipBehavior: Clip.antiAlias,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 980, maxHeight: 780),
              child: const SubscriptionWebPage(),
            ),
          ),
    );

class SubscriptionWebPage extends StatelessWidget {
  const SubscriptionWebPage({super.key, this.selection});
  final Uri? selection;

  @override
  Widget build(BuildContext context) {
    final tokens = WebThemeTokens.of(context);
    final isDialog = ModalRoute.of(context) is PopupRoute;
    final companyId = selection?.queryParameters['companyId'];
    final campaignId = selection?.queryParameters['campaignId'];
    return Scaffold(
      backgroundColor: tokens.workspaceBackground,
      appBar: AppBar(
        backgroundColor: tokens.headerBackground,
        foregroundColor: tokens.primaryText,
        automaticallyImplyLeading: false,
        actions: [if (isDialog) const CloseButton()],
        leading: isDialog ? null : BackButton(
          onPressed: () {
            final navigator = Navigator.of(context);
            if (navigator.canPop()) {
              navigator.pop();
            } else {
              navigator.pushReplacementNamed('/app');
            }
          },
        ),
        title: Text(billingText(context, 'plans')),
      ),
      body:
          !context
                  .watch<ColaboradorAutorizacoesProvider>()
                  .podeConsultarPlanoEConsumo
              ? Center(child: Text(billingText(context, 'forbidden')))
              : Align(
                alignment: Alignment.topCenter,
                child: SixWebPageScrollArea(
                  maxContentWidth: 1100,
                  child: SingleChildScrollView(
                    padding: EdgeInsets.all(
                      MediaQuery.sizeOf(context).width < 600 ? 12 : 24,
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        SubscriptionWebPanel(
                          selection: selection,
                          companyId: companyId,
                          campaignId: campaignId,
                        ),
                        if (companyId == null && campaignId == null &&
                            selection?.queryParameters['plan'] == null) ...[
                          const SizedBox(height: 16),
                          const StorageUsageWebPage(scrollWithParent: true),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
    );
  }
}

class SubscriptionOfferWebCard extends StatelessWidget {
  const SubscriptionOfferWebCard({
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
    final tokens = WebThemeTokens.of(context);
    final highlighted = offer.featured || selected;
    return Container(
      padding: const EdgeInsets.all(28),
      decoration: BoxDecoration(
        color: highlighted ? tokens.selectedBackground : tokens.cardBackground,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: highlighted ? tokens.info : tokens.cardBorder,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (offer.featured || selected) ...[
            Text(
              billingText(context, selected ? 'selectedPlan' : 'popular'),
              style: TextStyle(
                color: tokens.info,
                fontSize: 12,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 16),
          ],
          Text(
            offer.name,
            style: Theme.of(context).textTheme.titleLarge?.copyWith(
              color: tokens.primaryText,
              fontWeight: FontWeight.w700,
            ),
          ),
          if (offer.description.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text(
              offer.description,
              style: TextStyle(color: tokens.secondaryText, height: 1.5),
            ),
          ],
          const SizedBox(height: 28),
          Text(
            NumberFormat.simpleCurrency(
              locale:
                  context
                      .watch<LocaleSettingsProvider>()
                      .currentLocale
                      .toLanguageTag(),
              name: offer.currency,
            ).format(offer.amountMinor / 100),
            style: Theme.of(context).textTheme.headlineLarge?.copyWith(
              color: tokens.primaryText,
              fontWeight: FontWeight.w800,
              letterSpacing: -1,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            billingText(
              context,
              offer.interval == 'year' ? 'yearCycle' : 'monthCycle',
            ),
            style: TextStyle(
              color: tokens.secondaryText,
              height: 1.5,
              fontSize: 13,
            ),
          ),
          if (offer.benefits.isNotEmpty) ...[
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 20),
              child: Divider(color: tokens.cardBorder),
            ),
            for (final benefit in offer.benefits)
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(Icons.check, size: 18, color: tokens.info),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        benefit,
                        style: TextStyle(
                          color: tokens.secondaryText,
                          height: 1.5,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
          ],
          const SizedBox(height: 24),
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

class SubscriptionWebPanel extends StatefulWidget {
  const SubscriptionWebPanel({
    super.key,
    this.onAccessRestored,
    this.companyId,
    this.selection,
    this.campaignId,
    this.fromAccessGate = false,
  });
  final bool fromAccessGate;
  final String? campaignId;
  final VoidCallback? onAccessRestored;
  final Uri? selection;
  final String? companyId;
  @override
  State<SubscriptionWebPanel> createState() => _SubscriptionWebPanelState();
}

class _SubscriptionWebPanelState extends State<SubscriptionWebPanel> {
  bool forwarding = false;
  String? selectionNotice;
  Uri get destination => widget.selection ?? Uri.base;
  late PublicCheckoutSelection? pending = widget.campaignId == null &&
          (widget.fromAccessGate || widget.companyId == null)
      ? PublicCheckoutSelection.match(publicCheckoutSelection(), destination)
      : null;

  Future<void> resumeCheckout() async {
    if (!mounted || forwarding || pending == null || controller.busy) return;
    final summary = controller.value;
    if (summary == null) return;
    final blockedCompany = paymentRequiredCompany.value;
    if (widget.fromAccessGate ? blockedCompany != summary.companyId : blockedCompany != null) return;
    final intent = PublicCheckoutSelection.match(publicCheckoutSelection(), destination);
    if (intent != null) publicCheckoutSelection(consume: true);
    setState(() => pending = null);
    if (intent == null || !summary.canManage || !summary.available) return;
    BillingOffer? offer;
    if (summary.hasSubscription) {
      if (!summary.needsPayment) return;
    } else {
      offer = intent.findOffer(summary.offers);
      if (offer == null || offer.amountMinor != intent.amountMinor) {
        setState(() => selectionNotice = offer == null ? 'selectedPlanUnavailable' : 'reviewNewPrice');
        return;
      }
    }
    setState(() => forwarding = true);
    await controller.open(offer: offer);
    if (!mounted) return;
    if (controller.error == 'priceChanged') {
      await controller.load();
      if (!mounted) return;
      selectionNotice = 'reviewNewPrice';
    }
    setState(() => forwarding = false);
  }
  late final controller = SubscriptionBillingController(
    onAccessRestored: widget.onAccessRestored,
    companyId: widget.companyId,
    campaignId: widget.campaignId,
    selection: widget.selection,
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
    final tokens = WebThemeTokens.of(context);
    return DecoratedBox(
      decoration: BoxDecoration(
        color: tokens.cardBackground,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: tokens.cardBorder),
      ),
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: _content(context),
      ),
    );
  }

  Widget _content(BuildContext context) {
    final tokens = WebThemeTokens.of(context);
    return AnimatedBuilder(
      animation: controller,
      builder: (context, _) {
        final state = controller.value;
        final openingCheckout =
            forwarding ||
            (pending != null &&
                (controller.error == null ||
                    controller.error == 'selectedPlanUnavailable'));
        final reducedMotion =
            MediaQuery.disableAnimationsOf(context) ||
            MediaQuery.accessibleNavigationOf(context);
        if (openingCheckout || (state == null && controller.error == null)) {
          if (openingCheckout &&
              !forwarding &&
              !controller.busy &&
              state != null) {
            WidgetsBinding.instance.addPostFrameCallback(
              (_) => resumeCheckout(),
            );
          }
          final paymentReturn = const {
            'stripe',
            'sucesso',
          }.contains(destination.queryParameters['retorno']);
          final status = openingCheckout
              ? 'openingCheckout'
              : paymentReturn
              ? 'paymentConfirming'
              : 'loading';
          return Semantics(
            liveRegion: true,
            child: TickerMode(
              enabled: !reducedMotion,
              child: SixBackendLoading(
                title: billingText(context, status),
                subtitle: '',
                compact: true,
              ),
            ),
          );
        }
        final details = Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              billingText(context, state != null && !state.hasSubscription ? 'choosePlan' : 'subscriptionDetails'),
              style: Theme.of(context).textTheme.headlineMedium?.copyWith(
                color: tokens.primaryText,
                fontWeight: FontWeight.w800,
                letterSpacing: -0.8,
              ),
            ),
            const SizedBox(height: 8),
            const SizedBox(height: 24),
            if (controller.busy)
              SixBackendLoading(
                title: billingText(context, 'loading'),
                subtitle: '',
                compact: true,
                backgroundColor: tokens.cardBackground,
                borderColor: tokens.cardBorder,
              ),
            if (selectionNotice == 'selectedPlanUnavailable')
              TextButton(
                onPressed: () => assignBrowserLocation(Uri(
                  path: '/checkout',
                  queryParameters: {'locale': controller.locale},
                ).toString()),
                child: Text(billingText(context, 'comparePlans')),
              ),
            if (selectionNotice != null && selectionNotice != controller.error)
              Text(billingText(context, selectionNotice!)),
            if (controller.error != null)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Text(
                  billingText(context, controller.error!),
                  style: TextStyle(color: Theme.of(context).colorScheme.error),
                ),
              ),
            if (state != null) ...[
              if (controller.selectedPlanId != null)
                Padding(
                  padding: const EdgeInsets.only(bottom: 12),
                  child: Text(billingText(context, 'billingCompany').replaceAll(
                    '{company}', state.companyLabel,
                  )),
                ),
              if (state.testMode)
                Chip(
                  avatar: const Icon(Icons.science_outlined, size: 18),
                  label: Text(billingText(context, 'paymentTest')),
                ),
              if (state.status != null)
                Text(billingText(context, state.status!)),
              if (controller.entitlement case final BillingAccess access)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 12),
                  child: Wrap(spacing: 24, runSpacing: 8,
                    children: [
                      for (final row in billingAccessDates(context, access))
                        Row(mainAxisSize: MainAxisSize.min, children: [
                          Icon(row.icon, size: 19, color: tokens.info),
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
              if (state.available && state.canManage && !state.hasSubscription) ...[
                const SizedBox(height: 16),
                Wrap(
                  spacing: 12,
                  runSpacing: 8,
                  children: [
                    for (final option in controller.intervals)
                      ChoiceChip(
                        label: Text(billingText(context, option)),
                        labelStyle: TextStyle(color: tokens.primaryText),
                        selectedColor: tokens.selectedBackground,
                        selected: controller.selectedInterval == option,
                        onSelected:
                            controller.busy
                                ? null
                                : (_) => controller.selectInterval(option),
                      ),
                  ],
                ),
                const SizedBox(height: 16),
                if (state.offers.isEmpty) Text(billingText(context, 'noPlans')),
                LayoutBuilder(
                  builder: (context, constraints) {
                    final columns =
                        constraints.maxWidth >= 960
                            ? 3
                            : constraints.maxWidth >= 600
                            ? 2
                            : 1;
                    final width =
                        (constraints.maxWidth - (columns - 1) * 20) / columns;
                    return Wrap(
                      spacing: 20,
                      runSpacing: 20,
                      children: [
                        for (final offer in controller.visibleOffers)
                          SizedBox(
                            width: width,
                            child: SubscriptionOfferWebCard(
                              offer: offer,
                              selected:
                                  offer.planId == controller.selectedPlanId,
                              onSubscribe:
                                  controller.busy
                                      ? null
                                      : () => controller.open(offer: offer),
                            ),
                          ),
                      ],
                    );
                  },
                ),
                const SizedBox(height: 16),
                Text(
                  billingText(context, 'paymentTerms'),
                  style: TextStyle(
                    color: tokens.secondaryText,
                    height: 1.6,
                    fontSize: 12,
                  ),
                ),
              ],
              const SizedBox(height: 16),
              Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  if (state.canManage &&
                      state.hasSubscription &&
                      state.available)
                    FilledButton.icon(
                      onPressed:
                          controller.busy ? null : () => controller.open(),
                      icon: const Icon(Icons.credit_card),
                      label: Text(billingText(context, state.needsPayment ? 'resolvePayment' : 'portal')),
                    ),
                  if (!widget.fromAccessGate && widget.companyId == null &&
                      widget.campaignId == null && state.available && state.canManage && !state.hasSubscription)
                    TextButton.icon(
                      icon: const Icon(Icons.compare_arrows),
                      label: Text(billingText(context, 'comparePlans')),
                      onPressed: controller.busy ? null : () => assignBrowserLocation(
                        Uri(path: '/checkout', queryParameters: {'locale': controller.locale}).toString(),
                      ),
                    ),
                  OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      foregroundColor: tokens.primaryText,
                      backgroundColor: tokens.cardBackground,
                      side: BorderSide(color: tokens.cardBorder),
                    ),
                    onPressed:
                        controller.busy
                            ? null
                            : () => controller.load(sync: true),
                    icon: const Icon(Icons.refresh),
                    label: Text(billingText(context, 'sync')),
                  ),
                ],
              ),
            ] else if (!controller.busy)
              OutlinedButton(
                onPressed: () => controller.load(),
                child: Text(billingText(context, 'refresh')),
              ),
          ],
        );
        if (reducedMotion) return details;
        return SixWebEntry(
          duration: const Duration(milliseconds: 200),
          child: details,
        );
      },
    );
  }
}
