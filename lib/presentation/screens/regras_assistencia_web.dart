import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../l10n/six_i18n.dart';
import '../../providers/colaborador_autorizacoes_provider.dart';
import '../theme/web_theme_tokens.dart';
import 'regra_cliente_assistencia.dart';

class RegrasAssistenciaWeb extends StatelessWidget {
  const RegrasAssistenciaWeb({super.key});

  @override
  Widget build(BuildContext context) {
    if (context.watch<ColaboradorAutorizacoesProvider?>()?.ehAdministrador !=
        true) {
      return const SizedBox.shrink();
    }
    final tokens = WebThemeTokens.of(context);
    return Card(
      margin: const EdgeInsets.only(top: 18),
      color: tokens.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: tokens.cardBorder),
      ),
      child: Column(
        children: [
          ListTile(
            leading: Icon(Icons.build_outlined, color: tokens.info),
            title: Text(
              context.t('os.rule.section'),
              style: Theme.of(context).textTheme.titleMedium,
            ),
          ),
          const RegraClienteAssistencia(),
        ],
      ),
    );
  }
}
