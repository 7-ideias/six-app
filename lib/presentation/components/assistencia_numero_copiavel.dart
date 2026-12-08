import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../l10n/six_i18n.dart';

class AssistenciaNumeroCopiavel extends StatelessWidget {
  const AssistenciaNumeroCopiavel(this.numero, {super.key, this.cor});

  final String numero;
  final Color? cor;

  @override
  Widget build(BuildContext context) {
    if (numero.isEmpty) return const SizedBox.shrink();
    return Tooltip(
      message: context.t('assist.copy'),
      child: TextButton.icon(
        style: TextButton.styleFrom(foregroundColor: cor),
        onPressed: () async {
          await Clipboard.setData(ClipboardData(text: numero));
          if (context.mounted) {
            ScaffoldMessenger.maybeOf(context)?.showSnackBar(
              SnackBar(content: Text(context.t('assist.copied'))),
            );
          }
        },
        icon: const Icon(Icons.copy_outlined, size: 16),
        label: Text('#$numero'),
      ),
    );
  }
}
