import '../components/directory_access.dart';
import 'package:sixpos/providers/colaborador_autorizacoes_provider.dart';
import 'package:provider/provider.dart';
import 'subscription_mobile_screen.dart';
import '../../data/services/billing_access_api.dart';

import 'package:flutter/material.dart';

import '../../core/services/billing_http_client.dart';
import '../../l10n/login_company_texts.dart';
import '../../design_system/themes/six_mobile_color_scheme.dart';
import '../../l10n/billing_texts.dart';
import '../../l10n/storage_texts.dart';
import '../components/mobile/six_mobile_page_shell.dart';
import '../components/six_backend_loading.dart';
import '../controllers/billing_access_controller.dart';

class BillingAccessMobileScreen extends StatefulWidget {
  const BillingAccessMobileScreen({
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
  State<BillingAccessMobileScreen> createState() =>
      _BillingAccessMobileScreenState();
}

class _BillingAccessMobileScreenState extends State<BillingAccessMobileScreen> {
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
  late bool showPlans = widget.campaignId != null;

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
    if (!widget.admin) return _blocked(context);
    final colors = context.sixMobileColors;
    final canViewPlans =
        context
            .watch<ColaboradorAutorizacoesProvider>()
            .podeConsultarPlanoEConsumo;
    return PopScope(
      canPop: !controller.busy,
      child: SixMobilePageShell(
        title: billingText(context, 'title'),
        automaticallyImplyLeading: true,
        backgroundColor: colors.background,
        primaryColor: colors.primary,
        secondaryColor: colors.secondary,
        accentColor: colors.accent,
        bodyBuilder:
            (context, scroll, topInset) => ListView(
              controller: scroll,
              padding: EdgeInsets.fromLTRB(20, topInset + 20, 20, 32),
              children: [
                Icon(Icons.lock_outline, size: 36, color: colors.accent),
                const SizedBox(height: 16),
                Text(
                  widget.companyName.isEmpty
                      ? billingText(context, 'title')
                      : widget.companyName,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                const SizedBox(height: 12),
                Text(billingText(context, 'adminMessage')),
                const SizedBox(height: 20),
                if (controller.busy)
                  SixBackendLoading(
                    title: billingText(context, 'loading'),
                    subtitle: '',
                    compact: true,
                  ),
                if (canViewPlans && controller.value != null)
                  Container(
                    padding: const EdgeInsets.all(16),
                    decoration: BoxDecoration(
                      color: colors.surface,
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: colors.border),
                    ),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          billingText(context, controller.value!.status),
                          style: TextStyle(
                            fontWeight: FontWeight.w600,
                            color:
                                controller.value!.allowed
                                    ? colors.accent
                                    : colors.error,
                          ),
                        ),
                        if (controller.value!.validUntil != null)
                          Padding(
                            padding: const EdgeInsets.only(top: 8),
                            child: Text(
                              '${billingText(context, 'until')}: ${storageTimestamp(context, controller.value!.validUntil!)}',
                            ),
                          ),
                      ],
                    ),
                  ),
                if (controller.error != null)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: Text(
                      billingText(context, controller.error!),
                      style: TextStyle(color: colors.error),
                    ),
                  ),
                const SizedBox(height: 20),
                TextField(
                  controller: reason,
                  enabled: !controller.busy,
                  maxLength: 500,
                  minLines: 2,
                  maxLines: 4,
                  decoration: InputDecoration(
                    labelText: billingText(context, 'reason'),
                    filled: true,
                    fillColor: colors.surface,
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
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
                  child: Padding(
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    child: Text(
                      billingText(
                        context,
                        controller.value?.manualRelease == true
                            ? 'revoke'
                            : 'release',
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                OutlinedButton.icon(
                  onPressed: controller.busy ? null : controller.load,
                  icon: const Icon(Icons.refresh),
                  label: Text(billingText(context, 'refresh')),
                ),
              ],
            ),
      ),
    );
  }

  Widget _blocked(BuildContext context) {
    final colors = context.sixMobileColors;
    final canSwitch = widget.onSwitch != null && gate.alternatives.isNotEmpty;
    final confirmed = gate.paymentRequired;
    final plans = confirmed && gate.owner && showPlans && !gate.selecting;
    String label(String key) => billingText(context, key);
    return PopScope(
      canPop: false,
      child: SixMobilePageShell(
        title: label('title'),
        automaticallyImplyLeading: false,
        enableAnimatedBackground: false,
        enableAppBarBlur: false,
        backgroundColor: colors.background,
        primaryColor: colors.primary,
        secondaryColor: colors.secondary,
        accentColor: colors.accent,
        bodyBuilder:
            (context, scroll, topInset) => ListView(
              controller: scroll,
              padding: EdgeInsets.fromLTRB(20, topInset + 20, 20, 28),
              children: [
                Container(
                  padding: const EdgeInsets.all(20),
                  decoration: BoxDecoration(
                    color: colors.surface,
                    border: Border.all(color: colors.border),
                    borderRadius: BorderRadius.circular(18),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Align(
                        alignment: AlignmentDirectional.centerStart,
                        child: Icon(
                          Icons.lock_outline_rounded,
                          color: colors.accent,
                        ),
                      ),
                      const SizedBox(height: 12),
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
                            onTap:
                                () => gate.switchCompany(
                                  member.idUnicoDaEmpresa,
                                  widget.onSwitch!,
                                ),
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
                            color: colors.titleText,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        const SizedBox(height: 10),
                        Text(
                          label(
                            confirmed ? gate.messageKey : 'gateCheckFailed',
                          ),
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
                          SubscriptionMobilePanel(
                            companyId: widget.companyId,
                            campaignId: widget.campaignId,
                            onAccessRestored: widget.onRestored,
                          ),
                        if (confirmed && gate.owner && !plans)
                          FilledButton(
                            onPressed: () async {
                              if (gate.reason == 'PAYMENT_PENDING') {
                                await gate.openPortal();
                                if (mounted && gate.actionError == null) {
                                  setState(() => showPlans = true);
                                }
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
                      if (gate.actionError case final message?)
                        Semantics(
                          liveRegion: true,
                          child: Text(label(message)),
                        ),
                    ],
                  ),
                ),
              ],
            ),
      ),
    );
  }
}
