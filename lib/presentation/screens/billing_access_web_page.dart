import '../components/directory_access.dart';
import 'package:sixpos/presentation/layouts/six_web_page_scrollbar.dart';
import 'package:sixpos/presentation/components/web/six_web_modal_route.dart';
import 'package:sixpos/providers/colaborador_autorizacoes_provider.dart';
import 'package:provider/provider.dart';
import 'subscription_web_page.dart';

import 'package:flutter/material.dart';

import '../../core/services/billing_http_client.dart';
import '../../l10n/login_company_texts.dart';
import '../../data/services/billing_access_api.dart';
import '../../l10n/billing_texts.dart';
import '../../l10n/storage_texts.dart';
import '../controllers/billing_access_controller.dart';
import '../components/web/web_commerce_switch_dialog.dart';
import '../components/six_backend_loading.dart';
import '../components/six_web_splash_scene.dart';
import '../theme/web_theme_tokens.dart';
import '../navigation/web_billing_routes.dart';

Future<void> showBillingAccessWeb(
  BuildContext context,
  String companyId,
  String companyName,
) => showSixWebDialog<void>(
  context: context,
  barrierDismissible: false,
  builder:
      (_) => Dialog(
        clipBehavior: Clip.antiAlias,
        child: SizedBox(
          width: 680,
          height: MediaQuery.sizeOf(context).height * .8,
          child: BillingAccessWebPage(
            companyId: companyId,
            companyName: companyName,
            admin: true,
          ),
        ),
      ),
);

class BillingAccessWebPage extends StatefulWidget {
  const BillingAccessWebPage({
    super.key,
    required this.companyId,
    this.companyName = '',
    this.admin = false,
    this.onExit,
    this.onSwitch,
    this.onRestored,
    this.memberships,
    this.campaignId,
    this.accessApi,
  });
  final BillingAccessApi? accessApi;
  final String companyId;
  final String? campaignId;
  final String companyName;
  final bool admin;
  final Future<void> Function()? onExit;
  final Future<void> Function(String, bool)? onSwitch;
  final BillingMemberships? memberships;
  final VoidCallback? onRestored;
  @override
  State<BillingAccessWebPage> createState() => _BillingAccessWebPageState();
}

class _BillingAccessWebPageState extends State<BillingAccessWebPage> {
  late final controller =
      widget.admin
          ? BillingAccessController(
            widget.companyId,
            admin: true,
            api: widget.accessApi,
          )
          : BillingGateController(
            widget.companyId,
            api: widget.accessApi,
            memberships: widget.memberships,
          );
  BillingGateController get gate => controller as BillingGateController;
  final reason = TextEditingController();
  late bool showPlans =
      widget.campaignId != null || !shouldOpenBlockedStorefront(Uri.base);

  @override
  void initState() {
    super.initState();
    controller.addListener(_changed);
    if (widget.admin) {
      controller.load();
    } else {
      gate.verify();
    }
  }

  void _changed() {
    if (!widget.admin &&
        !controller.busy &&
        controller.value?.allowed == true &&
        controller.error == null &&
        paymentRequiredCompany.value == widget.companyId) {
      paymentRequiredCompany.value = null;
      widget.onRestored?.call();
    }
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    controller.removeListener(_changed);
    controller.dispose();
    reason.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = WebThemeTokens.of(context);
    if (!widget.admin) return _blocked(context);
    final canViewPlans =
        context
            .watch<ColaboradorAutorizacoesProvider>()
            .podeConsultarPlanoEConsumo;
    return PopScope(
      canPop: !controller.busy,
      child: Material(
        color: colors.workspaceBackground,
        child: Center(
          child: SixWebPageScrollArea(
            maxContentWidth: 680,
            child: ListView(
              shrinkWrap: true,
              padding: const EdgeInsets.all(28),
              children: [
                Row(
                  children: [
                    Icon(Icons.lock_outline, color: colors.info),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        billingText(context, 'title'),
                        style: Theme.of(context).textTheme.headlineSmall
                            ?.copyWith(color: colors.primaryText),
                      ),
                    ),
                    IconButton(
                      tooltip: billingText(context, 'close'),
                      onPressed:
                          controller.busy
                              ? null
                              : () => Navigator.of(context).pop(),
                      icon: const Icon(Icons.close),
                    ),
                  ],
                ),
                if (widget.companyName.isNotEmpty)
                  Padding(
                    padding: const EdgeInsets.only(top: 8),
                    child: Text(widget.companyName),
                  ),
                const SizedBox(height: 24),
                Text(billingText(context, 'adminMessage')),
                const SizedBox(height: 20),
                if (controller.busy)
                  SixBackendLoading(
                    title: billingText(context, 'loading'),
                    subtitle: '',
                    compact: true,
                  ),
                if (canViewPlans && controller.value != null) ...[
                  Text(
                    billingText(context, controller.value!.status),
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      color:
                          controller.value!.allowed
                              ? colors.success
                              : colors.danger,
                    ),
                  ),
                  if (controller.value!.validUntil != null)
                    Text(
                      '${billingText(context, 'until')}: ${storageTimestamp(context, controller.value!.validUntil!)}',
                    ),
                ],
                if (controller.error != null)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: Text(
                      billingText(context, controller.error!),
                      style: TextStyle(color: colors.danger),
                    ),
                  ),
                const SizedBox(height: 20),
                TextField(
                  controller: reason,
                  enabled: !controller.busy,
                  maxLength: 500,
                  maxLines: 3,
                  decoration: InputDecoration(
                    labelText: billingText(context, 'reason'),
                    border: const OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 12),
                FilledButton(
                  onPressed:
                      controller.busy || controller.value == null
                          ? null
                          : () async {
                            final current = controller.value;
                            if (current == null) return;
                            if (current.manualRelease &&
                                !(current.fallbackUntil?.isAfter(
                                      DateTime.now(),
                                    ) ??
                                    false) &&
                                !await confirmLoss(
                                  context,
                                  widget.companyName,
                                )) {
                              return;
                            }
                            if (mounted &&
                                identical(current, controller.value)) {
                              await controller.release(reason.text);
                            }
                          },
                  child: Text(
                    billingText(
                      context,
                      controller.value?.manualRelease == true
                          ? 'revoke'
                          : 'release',
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    OutlinedButton.icon(
                      onPressed: controller.busy ? null : controller.load,
                      icon: const Icon(Icons.refresh),
                      label: Text(billingText(context, 'refresh')),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _blocked(BuildContext context) {
    final colors = WebThemeTokens.of(context);
    if ((gate.busy && !gate.selecting) ||
        (gate.value?.allowed == true && gate.error == null)) {
      return PopScope(
        canPop: false,
        child: SixWebSplashScene(
          animateEntry: false,
          subtitle: billingText(context, 'loading'),
        ),
      );
    }
    final canSwitch = widget.onSwitch != null && gate.alternatives.isNotEmpty;
    final confirmed = gate.paymentRequired;
    final plans = confirmed && gate.owner && showPlans && !gate.selecting;
    String label(String key) => billingText(context, key);
    return PopScope(
      canPop: false,
      child: Material(
        color: colors.workspaceBackground,
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(20),
            child: ConstrainedBox(
              constraints: BoxConstraints(maxWidth: plans ? 940 : 550),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(28),
                decoration: BoxDecoration(
                  color: colors.cardBackground,
                  border: Border.all(color: colors.cardBorder),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.lock_outline_rounded, color: colors.info),
                    const SizedBox(height: 14),
                    if (gate.companyName case final name?)
                      Text(
                        name,
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                    const SizedBox(height: 6),
                    if (gate.busy) ...[
                      SixBackendLoading(
                        title: label('loading'),
                        subtitle: '',
                        compact: true,
                      ),
                    ] else if (gate.selecting) ...[
                      Text(
                        label('gateSwitch'),
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                      for (final member in gate.alternatives)
                        ListTile(
                          contentPadding: EdgeInsets.zero,
                          leading: const Icon(Icons.storefront_outlined),
                          title: Text(
                            BillingGateController.displayName(member) ??
                                label('gateBusiness'),
                          ),
                          subtitle: Text(
                            '${LoginCompanyTexts(context).role(member.papel)} · ${label(gate.availabilityKey(member.idUnicoDaEmpresa))}',
                          ),
                          trailing: const Icon(Icons.chevron_right),
                          onTap: () async {
                            final confirmed = await confirmWebCommerceSwitch(
                              context,
                              BillingGateController.displayName(member) ??
                                  label('gateBusiness'),
                            );
                            if (!confirmed || !context.mounted) return;
                            await gate.switchCompany(
                              member.idUnicoDaEmpresa,
                              widget.onSwitch!,
                            );
                          },
                        ),
                      TextButton(
                        onPressed: gate.cancelSelection,
                        child: Text(label('gateBack')),
                      ),
                    ] else ...[
                      Text(
                        label(confirmed ? gate.titleKey : 'title'),
                        style: Theme.of(
                          context,
                        ).textTheme.headlineSmall?.copyWith(
                          color: colors.primaryText,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Text(
                        label(confirmed ? gate.messageKey : 'gateCheckFailed'),
                      ),
                      if (confirmed && gate.verifiedAgain)
                        Padding(
                          padding: const EdgeInsets.only(top: 10),
                          child: Semantics(
                            liveRegion: true,
                            child: Text(label('gateStillBlocked')),
                          ),
                        ),
                      if (gate.membershipsUnavailable)
                        Padding(
                          padding: const EdgeInsets.only(top: 10),
                          child: Text(label('gateLinksFailed')),
                        ),
                      const SizedBox(height: 20),
                      if (plans)
                        SubscriptionWebPanel(
                          fromAccessGate: true,
                          companyId: widget.companyId,
                          campaignId: widget.campaignId,
                          onAccessRestored: widget.onRestored,
                        ),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        crossAxisAlignment: WrapCrossAlignment.center,
                        children: [
                          if (confirmed && gate.owner && !plans)
                            FilledButton(
                              onPressed: () async {
                                if (gate.reason == 'PAYMENT_PENDING') {
                                  await gate.openPortal();
                                } else {
                                  setState(() => showPlans = true);
                                }
                              },
                              child: Text(label(gate.ownerActionKey)),
                            ),
                          if (canSwitch && confirmed && !gate.owner)
                            FilledButton.icon(
                              onPressed: gate.chooseCompany,
                              icon: const Icon(Icons.storefront_outlined),
                              label: Text(label('gateSwitch')),
                            )
                          else if (canSwitch)
                            OutlinedButton.icon(
                              onPressed: gate.chooseCompany,
                              icon: const Icon(Icons.storefront_outlined),
                              label: Text(label('gateSwitch')),
                            ),
                          if (confirmed && (gate.owner || canSwitch))
                            OutlinedButton.icon(
                              onPressed: () => gate.verify(again: true),
                              icon: const Icon(Icons.refresh),
                              label: Text(label('refresh')),
                            )
                          else
                            FilledButton.icon(
                              onPressed: () => gate.verify(again: true),
                              icon: const Icon(Icons.refresh),
                              label: Text(label('refresh')),
                            ),
                          TextButton(
                            onPressed: widget.onExit,
                            child: Text(label('gateExit')),
                          ),
                        ],
                      ),
                    ],
                    if (gate.actionError case final message?)
                      Semantics(liveRegion: true, child: Text(label(message))),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
