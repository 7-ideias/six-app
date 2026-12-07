import 'package:flutter/material.dart';

import '../../domain/services/atendimento_tecnico/rascunhos_atendimento.dart';
import '../../l10n/six_i18n.dart';

class RascunhosAtendimentoLista extends StatelessWidget {
  const RascunhosAtendimentoLista({
    super.key,
    required this.itens,
    required this.retomar,
    required this.novo,
  });

  final List<RascunhoAtendimento> itens;
  final ValueChanged<RascunhoAtendimento> retomar;
  final VoidCallback novo;

  @override
  Widget build(BuildContext context) {
    final formatos = MaterialLocalizations.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(context.t('os.draft.resume'), style: Theme.of(context).textTheme.titleLarge),
        for (final item in itens)
          ListTile(
            leading: const Icon(Icons.edit_note),
            title: Text(item.dados['nomeCliente'] as String? ?? context.t('os.draft.unnamed')),
            subtitle: Text([
              '${context.t('os.draft.step')} ${(item.dados['etapa'] as int) + 1}/5',
              formatos.formatCompactDate(DateTime.parse(item.atualizadoEm).toLocal()),
              formatos.formatTimeOfDay(TimeOfDay.fromDateTime(DateTime.parse(item.atualizadoEm).toLocal())),
            ].join(' • ')),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => retomar(item),
          ),
        OutlinedButton.icon(
          onPressed: novo,
          icon: const Icon(Icons.add),
          label: Text(context.t('os.draft.new')),
        ),
      ],
    );
  }
}
