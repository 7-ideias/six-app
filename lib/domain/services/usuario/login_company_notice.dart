import 'package:flutter/foundation.dart';

import '../../../core/services/auth_service.dart';
import '../../../data/models/colaborador_convite_model.dart';
import 'usuario_service.dart';

List<EmpresaVinculoWebModel> distinctActiveCompanies(
  Iterable<EmpresaVinculoWebModel> memberships,
) {
  final byId = <String, EmpresaVinculoWebModel>{};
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
  try {
    if (await AuthService().hasRealmRole('SUPER_USER')) return const [];
    final memberships = await UsuarioService()
        .listarEmpresasVinculadas()
        .timeout(const Duration(seconds: 6));
    return distinctActiveCompanies(memberships);
  } on Exception catch (error) {
    debugPrint('Aviso de comércios indisponível: ${error.runtimeType}');
    return const [];
  }
}
