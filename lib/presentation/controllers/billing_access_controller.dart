import 'package:flutter/foundation.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../data/models/colaborador_convite_model.dart';
import '../../data/services/subscription_billing_api.dart';
import '../../domain/services/usuario/usuario_service.dart';

import '../../data/models/billing_access.dart';
import '../../data/services/billing_access_api.dart';

class BillingAccessController extends ChangeNotifier {
  BillingAccessController(
    this.company, {
    this.admin = false,
    BillingAccessApi? api,
  }) : _api = api ?? BillingAccessApi();
  final String company;
  final bool admin;
  final BillingAccessApi _api;
  BillingAccess? value;
  String? error;
  bool busy = false;
  bool get paymentRequired {
    final access = value;
    return !busy &&
        error == null &&
        access != null &&
        access.companyId == company &&
        !access.allowed &&
        access.status == 'PAYMENT_REQUIRED';
  }

  bool _disposed = false;
  Future<void> load() => _run(() async {
    value = await _api.load(company, admin: admin);
  });
  Future<void> release(String reason) async {
    if (!admin || value == null || busy) return;
    if (reason.trim().length < 3 || reason.length > 500) {
      error = 'reasonError';
      notifyListeners();
      return;
    }
    await _run(() async {
      value = await _api.release(value!, !value!.manualRelease, reason);
    });
  }

  Future<void> _run(Future<void> Function() operation) async {
    if (busy) return;
    busy = true;
    error = null;
    notifyListeners();
    try {
      await operation();
    } on BillingAccessException catch (e) {
      error = e.code;
      if (e.code == 'conflict') value = null;
    } catch (_) {
      error = 'error';
    } finally {
      busy = false;
      if (!_disposed) notifyListeners();
    }
  }

  @override
  void dispose() {
    _disposed = true;
    _api.close();
    super.dispose();
  }
}

typedef BillingMemberships = Future<List<EmpresaVinculoWebModel>> Function();

class BillingGateController extends BillingAccessController {
  BillingGateController(
    super.company, {
    super.api,
    BillingMemberships? memberships,
  }) : _memberships = memberships ?? UsuarioService().listarEmpresasVinculadas;

  final BillingMemberships _memberships;
  List<EmpresaVinculoWebModel> companies = const [];
  Map<String, bool?> availability = const {};
  bool selecting = false;
  bool membershipsUnavailable = false;
  bool verifiedAgain = false;
  String? actionError;

  EmpresaVinculoWebModel? get current =>
      companies.where((c) => c.idUnicoDaEmpresa == company).firstOrNull;
  String? get companyName => displayName(current);
  static String? displayName(EmpresaVinculoWebModel? member) {
    if (member == null) return null;
    final name = member.nomeFantasia.trim();
    return name.isEmpty || name == member.idUnicoDaEmpresa ? null : name;
  }

  Iterable<EmpresaVinculoWebModel> get alternatives =>
      companies.where((c) => c.idUnicoDaEmpresa != company);
  String? get reason =>
      value?.blockedReason ??
      (current?.administrador == true
          ? 'SUBSCRIPTION_REQUIRED'
          : current?.papel == 'COLABORADOR'
          ? 'CONTACT_ADMIN'
          : null);
  bool get owner => const {
    'TRIAL_ENDED',
    'PAYMENT_PENDING',
    'SUBSCRIPTION_REQUIRED',
    'REVIEW_SUBSCRIPTION',
  }.contains(reason);
  String get titleKey => switch (reason) {
    'TRIAL_ENDED' => 'gateTrial',
    'PAYMENT_PENDING' => 'past_due',
    _ => 'gateSuspended',
  };
  String get messageKey => switch (reason) {
    'TRIAL_ENDED' || 'SUBSCRIPTION_REQUIRED' => 'gateSelectMessage',
    'PAYMENT_PENDING' => 'gatePaymentMessage',
    'CONTACT_ADMIN' => 'gateStaffMessage',
    'REVIEW_SUBSCRIPTION' => 'gateReviewMessage',
    _ => 'gateUnknown',
  };
  String get ownerActionKey => switch (reason) {
    'PAYMENT_PENDING' => 'resolvePayment',
    'REVIEW_SUBSCRIPTION' => 'subscriptionDetails',
    _ => 'gateChoose',
  };

  Future<void> verify({bool again = false}) => _run(() async {
    actionError = null;
    verifiedAgain = again;
    value = await _api.load(company);
    if (value!.allowed || _disposed) return;
    try {
      companies =
          (await _memberships().timeout(const Duration(seconds: 10)))
              .where((c) => c.ativo && c.idUnicoDaEmpresa.trim().isNotEmpty)
              .toList();
      membershipsUnavailable = false;
    } catch (_) {
      membershipsUnavailable = true;
      companies = const [];
    }
  });

  Future<void> chooseCompany() => _run(() async {
    actionError = null;
    selecting = true;
    availability = Map.fromEntries(
      await Future.wait(
        alternatives.map((c) async {
          final id = c.idUnicoDaEmpresa;
          try {
            return MapEntry(id, (await _api.load(id)).allowed);
          } catch (_) {
            return MapEntry<String, bool?>(id, null);
          }
        }),
      ),
    );
  });

  String availabilityKey(String id) => switch (availability[id]) {
    true => 'gateAvailable',
    false => 'gateUnavailable',
    null => 'gateUnconfirmed',
  };

  void cancelSelection() {
    if (busy) return;
    selecting = false;
    actionError = null;
    notifyListeners();
  }

  Future<void> switchCompany(
    String id,
    Future<void> Function(String, bool) select,
  ) => _run(() async {
    actionError = null;
    if (!alternatives.any((c) => c.idUnicoDaEmpresa == id)) return;
    try {
      final access = await _api.load(id);
      if (!_disposed) await select(id, access.allowed);
    } catch (_) {
      actionError = 'gateSwitchError';
    }
  });

  Future<void> openPortal() => _run(() async {
    if (reason != 'PAYMENT_PENDING') return;
    actionError = null;
    final billing = SubscriptionBillingApi();
    try {
      final uri = await billing.portal(company, mobile: !kIsWeb);
      if (!_disposed &&
          !await launchUrl(
            uri,
            mode: LaunchMode.externalApplication,
            webOnlyWindowName: '_self',
          )) {
        actionError = 'paymentUnavailable';
      }
    } on BillingAccessException catch (e) {
      actionError = e.code;
    } catch (_) {
      actionError = 'paymentUnavailable';
    } finally {
      billing.close();
    }
  });
}
