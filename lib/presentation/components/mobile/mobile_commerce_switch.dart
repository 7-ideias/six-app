import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../core/services/auth_service.dart';
import '../../../core/services/operator_lock.dart';
import '../../../core/services/websocket_service.dart';
import '../../../data/models/colaborador_convite_model.dart';
import '../../../data/models/produto_model.dart';
import '../../../data/services/billing_access_api.dart';
import '../../../domain/services/usuario/login_company_notice.dart';
import '../../../domain/services/usuario/usuario_service.dart';
import '../../../l10n/billing_texts.dart';
import '../../../l10n/login_company_texts.dart';
import '../../../providers/colaborador_autorizacoes_provider.dart';
import '../../../providers/empresa_provider.dart';
import '../../../providers/onboarding_inicial_provider.dart';
import '../../../providers/produtos_list_provider.dart';
import '../../screens/auth_gate_mobile.dart';
import '../login_company_logo.dart';
import '../six_visual_asset_shimmer.dart';
import 'six_mobile_selection_sheet.dart';

typedef Membership = EmpresaVinculoWebModel;

/// One list per authenticated shell. The account panel shares it across routes.
class MobileMemberships extends ChangeNotifier {
  MobileMemberships({Future<List<Membership>> Function()? load})
    : _load = load;
  final Future<List<Membership>> Function()? _load;
  List<Membership> _active = const [];
  bool _busy = false;
  int _request = 0;

  Future<bool> refresh({bool force = false}) async {
    final request = ++_request;
    try {
      final result = await (_load?.call() ?? UsuarioService().listarEmpresasVinculadas(incluirLogos: true, force: force)).timeout(const Duration(seconds: 10));
      if (request != _request) return false;
      _active = companiesForLoginNotice(const [], result);
      notifyListeners();
      return true;
    } on Exception catch (error) {
      debugPrint('Mobile memberships: ${error.runtimeType}');
      return false;
    }
  }

  @override
  void dispose() {
    _request++;
    super.dispose();
  }

  bool canSwitchProfile(String? id) =>
      _active.length > 1 && _active.any((c) => c.idUnicoDaEmpresa == id);

  List<Membership> choices(String? id) =>
      canSwitchProfile(id) ? List.unmodifiable(_active) : const [];

  String nameFor(String? id) {
    for (final c in _active) {
      if (c.idUnicoDaEmpresa == id) return c.nomeFantasia.trim();
    }
    return '';
  }
}

String mobileCommerceName(BuildContext context, {String? fallback}) {
  final company =
      context.watch<EmpresaProvider?>()?.empresa ?? EmpresaProvider().empresa;
  final current =
      context.watch<ColaboradorAutorizacoesProvider?>()?.empresaIdCarregada;
  final linked = context.watch<MobileMemberships?>()?.nameFor(current);
  return [company?.nomeFantasia, company?.nomeEmpresa, linked]
      .whereType<String>()
      .map((s) => s.trim())
      .firstWhere(
        (s) => s.isNotEmpty,
        orElse: () => fallback ?? LoginCompanyTexts(context).business,
      );
}

Future<void> showCommerceSwitch(
  BuildContext context,
  MobileMemberships memberships, {
  String? pushTarget,
}) async {
  if (memberships._busy) return;
  final permissions = context.read<ColaboradorAutorizacoesProvider>();
  final current = permissions.empresaIdCarregada;
  if (current == null) return;
  final options = memberships.choices(current);
  if (options.isEmpty) return;
  memberships._busy = true;
  try {
    final texts = LoginCompanyTexts(context);
    final target = pushTarget ?? await showSixMobileSelectionSheet<String>(
      context: context,
      title: texts.switchProfile,
      subtitle: texts.choose,
      searchHint: texts.searchBusiness,
      emptyTitle: texts.noMatches,
      selectedValue: current,
      options: [
        for (final c in options)
          SixMobileSelectionOption(
            value: c.idUnicoDaEmpresa,
            title: c.nomeFantasia,
            subtitle: texts.role(c.papel),
            leading: LoginCompanyLogo(c.logoMiniatura),
          ),
      ],
    );
    if (target == null || target == current || !context.mounted) return;
    if (!options.any((c) => c.idUnicoDaEmpresa == target) ||
        OperatorLock.instance.blocked) {
      return;
    }
    final name = memberships.nameFor(target);
    final confirmed = await showDialog<bool>(
      context: context,
      builder:
          (dialog) => AlertDialog(
            icon: const Icon(Icons.storefront_outlined),
            title: Text(texts.confirmBusiness(name)),
            content: Text(
              texts.currentBusiness(memberships.nameFor(current)),
              textAlign: TextAlign.center,
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialog),
                child: Text(MaterialLocalizations.of(dialog).cancelButtonLabel),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(dialog, true),
                child: Text(texts.switchBusiness),
              ),
            ],
          ),
    );
    if (confirmed != true || !context.mounted || OperatorLock.instance.blocked ||
        (pushTarget != null && ModalRoute.of(context)?.isCurrent != true)) {
      return;
    }
    await _activate(context, memberships, current, target);
  } finally {
    memberships._busy = false;
  }
}

Future<void> _activate(
  BuildContext context,
  MobileMemberships memberships,
  String current,
  String target,
) async {
  final navigator = Navigator.of(context, rootNavigator: true);
  final permissions = context.read<ColaboradorAutorizacoesProvider>();
  final onboarding = context.read<OnboardingInicialProvider>();
  final products = context.read<ProdutosListProvider<ProdutoModel>?>();
  final progress = PageRouteBuilder<void>(
    transitionDuration: Duration.zero,
    pageBuilder:
        (ctx, _, __) => PopScope(
          canPop: false,
          child: Scaffold(
            body: SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: ListView(
                  children: [
                    Text(
                      billingText(ctx, 'loading'),
                      textAlign: TextAlign.center,
                    ),
                    for (final h in [68.0, 120.0, 88.0])
                      Padding(
                        padding: const EdgeInsets.only(top: 16),
                        child: SixVisualAssetShimmer(
                          height: h,
                          width: double.infinity,
                        ),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
  );
  navigator.push(progress);
  var stage = 'memberships';
  try {
    final refreshed = await memberships.refresh(force: true);
    if (!refreshed) throw StateError('Membership refresh failed');
    stage = 'destination';
    final choices = memberships.choices(current);
    if (!choices.any((c) => c.idUnicoDaEmpresa == target)) {
      throw StateError('Membership no longer available');
    }
    stage = 'session';
    if (await AuthService().getEmpresaId() != current || !progress.isCurrent || OperatorLock.instance.blocked) {
      throw StateError('Session or route changed');
    }
    stage = 'access';
    // AuthGate reloads company data, permissions, onboarding and locale before Home.
    await selectLoginCompany(target, switchingFrom: current);
  } catch (error) {
    final reason =
        error is BillingAccessException ? error.code : error.runtimeType;
    debugPrint('[MobileCommerceSwitch] stage=$stage reason=$reason');
    final wasCurrent = progress.isCurrent;
    if (progress.isActive) navigator.removeRoute(progress);
    if (!wasCurrent || !context.mounted) return;
    await showDialog<void>(
      context: context,
      builder:
          (dialog) => AlertDialog(
            icon: const Icon(Icons.storefront_outlined),
            title: Text(LoginCompanyTexts(dialog).switchBusiness),
            content: Text(billingText(dialog, 'gateSwitchError')),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(dialog),
                child: Text(MaterialLocalizations.of(dialog).okButtonLabel),
              ),
            ],
          ),
    );
    return;
  }
  disconnectStomp();
  permissions.limpar();
  onboarding.limpar();
  products?.clear();
  if (!navigator.mounted) return;
  navigator.pushAndRemoveUntil<void>(
    PageRouteBuilder<void>(
      transitionDuration: Duration.zero,
      pageBuilder:
          (_, __, ___) =>
              AuthGateMobile(companySwitch: (from: current, to: target)),
    ),
    (_) => false,
  );
}
