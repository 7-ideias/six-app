import 'package:flutter/material.dart';
import 'package:sixpos/l10n/six_i18n.dart';

class EstadoAcessoAssistenciaMobile extends StatelessWidget {
  const EstadoAcessoAssistenciaMobile({
    super.key,
    required this.titulo,
    required this.carregando,
    this.tentarNovamente,
  });

  final String titulo;
  final bool carregando;
  final VoidCallback? tentarNovamente;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(titulo)),
      body: SafeArea(
        child: Center(
          child: carregando
              ? CircularProgressIndicator(semanticsLabel: context.t('common.loading'))
              : tentarNovamente != null
                  ? TextButton.icon(
                      onPressed: tentarNovamente,
                      icon: const Icon(Icons.refresh),
                      label: Text(context.t('space.retry')),
                    )
                  : Text(context.t('staff.os.nenhuma')),
        ),
      ),
    );
  }
}
