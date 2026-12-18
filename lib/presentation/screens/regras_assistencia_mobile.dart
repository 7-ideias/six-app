import 'package:sixpos/presentation/components/gestao_catalogo_six.dart';
import 'package:flutter/material.dart';
import '../../design_system/themes/six_mobile_palette.dart';
import '../../l10n/six_i18n.dart';
import 'regra_cliente_assistencia.dart';

class RegrasAssistenciaMobile extends StatelessWidget {
  const RegrasAssistenciaMobile({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: SixMobilePalette.background,
      appBar: AppBar(title: Text(context.t('os.rule.title'))),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
          const ConfigurarCatalogo(),
            Text(
              context.t('os.rule.section'),
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 12),
            Card(
              color: SixMobilePalette.surface,
              child: const RegraClienteAssistencia(),
            ),
          ],
        ),
      ),
    );
  }
}
