import 'package:flutter/foundation.dart';

import '../../../core/services/auth_service.dart';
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
  return byId.values.toList()
    ..sort((a, b) => a.nomeFantasia.toLowerCase().compareTo(
      b.nomeFantasia.toLowerCase(),
    ));
}

Future<List<EmpresaVinculoWebModel>> loadLoginCompanyNotice() async {
  final loginIds = await AuthService().getLoginCompanyIds();
  try {
    final memberships = await UsuarioService()
        .listarEmpresasVinculadas()
        .timeout(const Duration(seconds: 6));
    return companiesForLoginNotice(loginIds, memberships);
  } on Exception catch (error) {
    debugPrint('Aviso de comércios indisponível: ${error.runtimeType}');
    return companiesForLoginNotice(loginIds, const []);
  }
}

Future<void> selectLoginCompany(String id) async {
  await AuthService().setEmpresaId(id);
  EmpresaProvider().clear();
  if (!kIsWeb) {
    try {
      await EmpresaService().buscarDadosDaEmpresa();
    } on Exception catch (error) {
      debugPrint('Dados do comércio serão carregados sob demanda: ${error.runtimeType}');
    }
  }
}
