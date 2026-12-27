import 'package:provider/provider.dart';
import 'package:sixpos/providers/locale_settings_provider.dart';
import 'package:flutter/material.dart';

import '../../domain/services/atendimento_tecnico/rascunhos_atendimento.dart';
import '../../l10n/six_i18n.dart';

class RascunhosAtendimentoLista extends StatelessWidget {
  const RascunhosAtendimentoLista({
    super.key,
    required this.itens,
    this.nomesClientes = const {},
    required this.retomar,
    required this.novo,
  });

  final List<RascunhoAtendimento> itens;
  final Map<String, String> nomesClientes;
  final ValueChanged<RascunhoAtendimento> retomar;
  final VoidCallback novo;

  @override
  Widget build(BuildContext context) {
    final formatos = context.watch<LocaleSettingsProvider>();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(context.t('os.draft.resume'), style: Theme.of(context).textTheme.titleLarge),
        for (final item in itens)
          ListTile(
            leading: const Icon(Icons.edit_note),
            title: Text(item.nomeClienteAtual(nomesClientes) ?? context.t('os.draft.unnamed')),
            subtitle: Text([
              '${context.t('os.draft.step')} ${(item.dados['etapa'] as int) + 1}/5',
              formatos.formatDateTime(DateTime.parse(item.atualizadoEm)),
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
