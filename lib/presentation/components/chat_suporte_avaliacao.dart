import 'package:flutter/material.dart';
import '../../l10n/six_i18n.dart';

class ChatSuporteAvaliacao extends StatefulWidget {
  const ChatSuporteAvaliacao({
    super.key,
    required this.nota,
    required this.onAvaliar,
  });
  final int? nota;
  final void Function(int, String)? onAvaliar;
  @override
  State<ChatSuporteAvaliacao> createState() => _AvaliacaoState();
}

class _AvaliacaoState extends State<ChatSuporteAvaliacao> {
  String comentario = '';
  int? get nota => widget.nota;

  @override
  Widget build(BuildContext context) {
    const faces = [1, 2, 3, 4, 5];
    const labels = [
      'Muito insatisfeito',
      'Insatisfeito',
      'Regular',
      'Satisfeito',
      'Muito satisfeito',
    ];
    return Material(
      color: Theme.of(context).colorScheme.surfaceContainerLow,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(
              nota == null
                  ? context.t(
                    'chatSupport.rating.prompt',
                    fallback: 'Atendimento encerrado. Como foi o atendimento?',
                  )
                  : context
                      .t(
                        'chatSupport.rating.thanks',
                        fallback: 'Sua avaliação: {score}/5',
                      )
                      .replaceAll('{score}', nota.toString()),
              textAlign: TextAlign.center,
            ),
            if (nota == null)
              TextField(
                maxLength: 500,
                onChanged: (v) => comentario = v,
                decoration: InputDecoration(
                  isDense: true,
                  counterText: '',
                  hintText: context.t('supportDesk.comment'),
                ),
              ),
            if (nota == null)
              Wrap(
                alignment: WrapAlignment.center,
                children: [
                  for (var i = 0; i < faces.length; i++)
                    IconButton(
                      tooltip: context.t(
                        'chatSupport.rating.${i + 1}',
                        fallback: labels[i],
                      ),
                      onPressed:
                          widget.onAvaliar == null
                              ? null
                              : () =>
                                  widget.onAvaliar!(i + 1, comentario.trim()),
                      icon: const Icon(Icons.star_rounded),
                    ),
                ],
              ),
          ],
        ),
      ),
    );
  }
}
