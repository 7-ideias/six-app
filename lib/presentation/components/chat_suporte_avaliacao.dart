import 'package:flutter/material.dart';
import '../../l10n/six_i18n.dart';

class ChatSuporteAvaliacao extends StatelessWidget {
  const ChatSuporteAvaliacao({super.key, required this.nota, required this.onAvaliar});
  final int? nota;
  final ValueChanged<int>? onAvaliar;

  @override
  Widget build(BuildContext context) {
    const faces = ['😞', '🙁', '😐', '🙂', '😄'];
    const labels = ['Muito insatisfeito', 'Insatisfeito', 'Regular', 'Satisfeito', 'Muito satisfeito'];
    return Material(
      color: Theme.of(context).colorScheme.surfaceContainerLow,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Text(nota == null
              ? context.t('chatSupport.rating.prompt', fallback: 'Atendimento encerrado. Como foi o atendimento?')
              : context.t('chatSupport.rating.thanks', fallback: 'Sua avaliação: {score}/5')
                  .replaceAll('{score}', nota.toString()), textAlign: TextAlign.center),
          if (nota == null)
            Wrap(alignment: WrapAlignment.center, children: [
              for (var i = 0; i < faces.length; i++)
                IconButton(
                  tooltip: context.t('chatSupport.rating.${i + 1}', fallback: labels[i]),
                  onPressed: onAvaliar == null ? null : () => onAvaliar!(i + 1),
                  icon: ExcludeSemantics(child: Text(faces[i], style: const TextStyle(fontSize: 23))),
                ),
            ]),
        ]),
      ),
    );
  }
}
