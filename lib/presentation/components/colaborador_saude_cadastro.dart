import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../data/models/colaborador_usuario_model.dart';
import '../../l10n/six_i18n.dart';
import '../../providers/locale_settings_provider.dart';

class ColaboradorSaudeCadastro extends StatelessWidget {
  const ColaboradorSaudeCadastro({
    super.key,
    required this.equipe,
    required this.cor,
  });
  final List<ColaboradorUsuarioResumo> equipe;
  final Color cor;

  @override
  Widget build(BuildContext context) {
    final ativos = equipe.where((pessoa) => pessoa.ativo);
    final total = ativos.length;
    final completos = ativos.where((pessoa) => pessoa.cadastroCompleto).length;
    final locale = context.watch<LocaleSettingsProvider>();
    final resumo =
        total == 0
            ? context.t('staff.directory.noActive')
            : context
                .t('staff.directory.complete')
                .replaceAll('{n}', locale.formatInteger(completos))
                .replaceAll('{total}', locale.formatInteger(total));
    return Row(
      children: [
        if (total > 0) ...[
          SizedBox.square(
            dimension: 62,
            child: TweenAnimationBuilder<double>(
              duration:
                  MediaQuery.disableAnimationsOf(context)
                      ? Duration.zero
                      : const Duration(milliseconds: 320),
              tween: Tween(begin: 0, end: completos / total),
              builder:
                  (context, value, _) => Stack(
                    alignment: Alignment.center,
                    children: [
                      Positioned.fill(
                        child: CircularProgressIndicator(
                          value: value,
                          strokeWidth: 5,
                          color: cor,
                          backgroundColor: cor.withValues(alpha: 0.14),
                        ),
                      ),
                      Text(
                        locale.formatPercent(value * 100),
                        style: Theme.of(context).textTheme.labelLarge,
                      ),
                    ],
                  ),
            ),
          ),
          const SizedBox(width: 18),
        ],
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                context.t('staff.directory.health'),
                style: Theme.of(context).textTheme.titleMedium,
              ),
              Text(resumo),
            ],
          ),
        ),
      ],
    );
  }
}
