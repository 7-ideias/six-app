import 'package:sixpos/l10n/six_i18n.dart';
import 'package:flutter/material.dart';
import 'package:sixpos/design_system/themes/six_mobile_color_scheme.dart';

class CertezaMobileScreen extends StatelessWidget {
  const CertezaMobileScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final SixMobileColorScheme colors = context.sixMobileColors;

    return Scaffold(
      backgroundColor: colors.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        foregroundColor: colors.titleText,
        surfaceTintColor: Colors.transparent,
        elevation: 0,
        leading: const SizedBox(), // Oculta o botão voltar
        actions: [
          IconButton(
            icon: const Icon(Icons.close),
            tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
            onPressed: () => Navigator.pop(context),
          ),
        ],
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(Icons.warning_amber_rounded, size: 100, color: colors.error),
              const SizedBox(height: 24),
              Text(
                context.t('interface.issoEIrreversivel', fallback: 'Isso é irreversível'),
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 12),
              Text(
                context.t('interface.confirme', fallback: 'Confirme.'),
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 14),
              ),
              const SizedBox(height: 32),
              TextButton(
                onPressed: () {
                  // TODO: Ação de exclusão definitiva
                },
                child: Text(
                  context.t('interface.confirmeIsso', fallback: 'Confirme isso'),
                  style: TextStyle(
                    color: colors.error,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
      bottomNavigationBar: Padding(
        padding: const EdgeInsets.all(16),
        child: SizedBox(
          height: 48,
          child: ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: Theme.of(context).colorScheme.primaryContainer,
              foregroundColor: Theme.of(context).colorScheme.onPrimaryContainer,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(8),
              ),
            ),
            onPressed: () => Navigator.pop(context),
            child: Text(context.t('interface.voltarAlternativo', fallback: 'VOLTAR')),
          ),
        ),
      ),
    );
  }
}
