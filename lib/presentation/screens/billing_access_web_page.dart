import 'package:sixpos/presentation/layouts/six_web_page_scrollbar.dart';
import 'package:sixpos/presentation/components/web/six_web_modal_route.dart';
import 'package:sixpos/providers/colaborador_autorizacoes_provider.dart';
import 'package:provider/provider.dart';
import 'subscription_web_page.dart';

import 'package:flutter/material.dart';

import '../../core/services/billing_http_client.dart';
import '../../core/utils/browser_location.dart';
import '../../data/services/billing_access_api.dart';
import '../../l10n/billing_texts.dart';
import '../../l10n/storage_texts.dart';
import '../controllers/billing_access_controller.dart';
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
  builder: (_) => Dialog(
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
    this.campaignId,
    this.accessApi,
  });
  final BillingAccessApi? accessApi;
  final String companyId;
  final String? campaignId;
  final String companyName;
  final bool admin;
  final Future<void> Function()? onExit;
  @override
  State<BillingAccessWebPage> createState() => _BillingAccessWebPageState();
}

class _BillingAccessWebPageState extends State<BillingAccessWebPage> {
  late final controller = BillingAccessController(
    widget.companyId,
    admin: widget.admin,
    api: widget.accessApi,
  );
  final reason = TextEditingController();
  bool handoffScheduled = false;
  bool useLocalFallback = false;
  bool checkingProfile = false;
  @override
  void initState() {
    super.initState();
    controller.addListener(_changed);
    _verifyAccess();
  }

  Future<void> _verifyAccess() async {
    final permissions = context.read<ColaboradorAutorizacoesProvider>();
    final loadProfile =
        !widget.admin &&
        !permissions.podeConsultarPlanoEConsumo &&
        permissions.tipoPerfilUsuario == 'DESCONHECIDO' &&
        !permissions.loading;
    checkingProfile = loadProfile;
    final access = controller.load();
    if (loadProfile) {
      try {
        await permissions.carregarAutorizacoesDoUsuarioLogado();
      } catch (_) {
        // An unresolved profile can retry verification or sign out.
      } finally {
        if (mounted) setState(() => checkingProfile = false);
      }
    }
    await access;
  }

  void _changed() {
    if (!widget.admin &&
        !controller.busy &&
        controller.value?.allowed == true &&
        controller.error == null &&
        paymentRequiredCompany.value == widget.companyId) {
      paymentRequiredCompany.value = null;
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
    final permissions = context.watch<ColaboradorAutorizacoesProvider>();
    final canViewPlans = permissions.podeConsultarPlanoEConsumo;
    final unknownProfile =
        !canViewPlans && permissions.tipoPerfilUsuario == 'DESCONHECIDO';
    final verifying =
        controller.busy ||
        (controller.error == null &&
            (controller.value?.allowed == true ||
                (unknownProfile && (checkingProfile || permissions.loading))));
    final openStorefront =
        !widget.admin &&
        canViewPlans &&
        controller.paymentRequired &&
        widget.campaignId == null &&
        !useLocalFallback &&
        shouldOpenBlockedStorefront(Uri.base) &&
        paymentRequiredCompany.value == widget.companyId;
    if (openStorefront && !handoffScheduled) {
      handoffScheduled = true;
      final target = Uri(
        path: '/checkout',
        queryParameters: {
          'origem': 'acesso',
          'locale': Localizations.localeOf(context).toLanguageTag(),
        },
      );
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!mounted) return;
        handoffScheduled = false;
        if (!controller.paymentRequired ||
            paymentRequiredCompany.value != widget.companyId ||
            !context
                .read<ColaboradorAutorizacoesProvider>()
                .podeConsultarPlanoEConsumo) {
          return;
        }
        if (!replaceBrowserLocation(target.toString())) {
          setState(() => useLocalFallback = true);
        }
      });
    }
    if (openStorefront || (!widget.admin && verifying)) {
      return PopScope(
        canPop: false,
        child: SixWebSplashScene(
          animateEntry: false,
          subtitle: billingText(context, 'loading'),
        ),
      );
    }
    final showBlockedNotice =
        !widget.admin &&
        controller.paymentRequired &&
        !canViewPlans &&
        !unknownProfile;
    return PopScope(
      canPop: widget.admin && !controller.busy,
      child: Material(
        color: colors.workspaceBackground,
        child: Center(
          child: SixWebPageScrollArea(
            maxContentWidth: widget.admin ? 680 : 1152,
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
                        billingText(
                          context,
                          showBlockedNotice ? 'blocked' : 'title',
                        ),
                        style: Theme.of(context).textTheme.headlineSmall
                            ?.copyWith(color: colors.primaryText),
                      ),
                    ),
                    if (widget.admin)
                      IconButton(
                        tooltip: billingText(context, 'close'),
                        onPressed: controller.busy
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
                if (widget.admin) Text(billingText(context, 'adminMessage')),
                if (showBlockedNotice)
                  Text(billingText(context, 'contactAdminForAccess')),
                if (!widget.admin && unknownProfile && controller.error == null)
                  Text(billingText(context, 'error')),
                const SizedBox(height: 20),
                if (controller.busy)
                  SixBackendLoading(
                    title: billingText(context, 'loading'),
                    subtitle: '',
                    compact: true,
                  ),
                if (widget.admin &&
                    canViewPlans &&
                    controller.value != null) ...[
                  Text(
                    billingText(context, controller.value!.status),
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: controller.value!.allowed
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
                if (!widget.admin &&
                    canViewPlans &&
                    controller.paymentRequired) ...[
                  const SizedBox(height: 24),
                  SubscriptionWebPanel(
                    fromAccessGate: true,
                    companyId: widget.companyId,
                    campaignId: widget.campaignId,
                  ),
                ],
                if (widget.admin) ...[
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
                    onPressed: controller.busy || controller.value == null
                        ? null
                        : () => controller.release(reason.text),
                    child: Text(
                      billingText(
                        context,
                        controller.value?.manualRelease == true
                            ? 'revoke'
                            : 'release',
                      ),
                    ),
                  ),
                ],
                const SizedBox(height: 20),
                Wrap(
                  spacing: 12,
                  runSpacing: 12,
                  children: [
                    OutlinedButton.icon(
                      onPressed: controller.busy ? null : _verifyAccess,
                      icon: const Icon(Icons.refresh),
                      label: Text(billingText(context, 'refresh')),
                    ),
                    if (!widget.admin)
                      TextButton(
                        onPressed: widget.onExit,
                        child: Text(billingText(context, 'exit')),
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
}
