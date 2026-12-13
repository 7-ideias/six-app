import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../providers/colaborador_autorizacoes_provider.dart';
import 'regra_cliente_assistencia.dart';

class RegrasAssistenciaWeb extends StatelessWidget {
  const RegrasAssistenciaWeb({super.key});

  @override
  Widget build(BuildContext context) {
    if (context.watch<ColaboradorAutorizacoesProvider?>()?.ehAdministrador !=
        true) {
      return const SizedBox.shrink();
    }
    return const RegraClienteAssistencia();
  }
}
