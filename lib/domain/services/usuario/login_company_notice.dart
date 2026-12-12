import 'package:flutter/foundation.dart';

import '../../../core/services/auth_service.dart';
import '../../../core/services/billing_http_client.dart';
import '../../../data/services/billing_access_api.dart';
import '../../../data/models/colaborador_convite_model.dart';
import '../../../core/services/empresa_service.dart';
import '../../../providers/empresa_provider.dart';
import 'usuario_service.dart';

List<EmpresaVinculoWebModel> companiesForLoginNotice(
  Iterable<String> loginIds,
  Iterable<EmpresaVinculoWebModel> memberships,
) {
  final byId = <String, EmpresaVinculoWebModel>{};
  for (final rawId in loginIds) {
    final id = rawId.trim();
    if (id.isEmpty) continue;
    byId[id] = EmpresaVinculoWebModel(
      idUnicoDaEmpresa: id,
      nomeFantasia: id,
      papel: '',
      status: '',
      permissoes: const [],
    );
  }
  for (final membership in memberships) {
    final id = membership.idUnicoDaEmpresa.trim();
    if (membership.ativo && id.isNotEmpty) {
      byId[id] = membership;
    }
  }
  return byId.values.toList()..sort(
    (a, b) =>
        a.nomeFantasia.toLowerCase().compareTo(b.nomeFantasia.toLowerCase()),
  );
}

Future<List<EmpresaVinculoWebModel>> loadLoginCompanyNotice() async {
  final loginIds = await AuthService().getLoginCompanyIds();
  try {
    final memberships = await UsuarioService()
        .listarEmpresasVinculadas(incluirLogos: true)
        .timeout(const Duration(seconds: 6));
    return companiesForLoginNotice(loginIds, memberships);
  } on Exception catch (error) {
    debugPrint('Aviso de comércios indisponível: ${error.runtimeType}');
    final knownCompanies = companiesForLoginNotice(loginIds, const []);
    // A legacy login may list only the first of several memberships.
    if (knownCompanies.length < 2) rethrow;
    return knownCompanies;
  }
}

Future<void> selectLoginCompany(String id, {String? switchingFrom}) async {
  final accessApi = BillingAccessApi();
  final bool allowed;
  try {
    allowed = (await accessApi.load(id)).allowed;
  } finally {
    accessApi.close();
  }
  final auth = AuthService();
  if (switchingFrom != null && await auth.getEmpresaId() != switchingFrom) {
    throw StateError('Company changed during access check');
  }
  try {
    await auth.setEmpresaId(id);
  } catch (_) {
    if (switchingFrom != null && await auth.getEmpresaId() == id) {
      await auth.setEmpresaId(switchingFrom);
    }
    rethrow;
  }
  EmpresaProvider().clear();
  if (!allowed) {
    paymentRequiredCampaignId = null;
    paymentRequiredCompany.value = id;
    return;
  }
  if (!kIsWeb && switchingFrom == null) {
    try {
      await EmpresaService().buscarDadosDaEmpresa();
    } on Exception catch (error) {
      debugPrint(
        'Dados do comércio serão carregados sob demanda: ${error.runtimeType}',
      );
    }
  }
}
