import 'package:flutter/material.dart';
import '../../../l10n/six_i18n.dart';
import '../../coordinators/fluxo_recebimento.dart';
import '../../screens/operacoes_caixa_web_page.dart';
import '../../screens/chat_suporte_web_page.dart';
import '../../theme/web_theme_tokens.dart';
import 'six_web_animated_dialog.dart';

FluxoRecebimento fluxoWeb(
  BuildContext context, {
  Future<String?> Function()? consultar,
}) => FluxoRecebimento(
  context,
  avisoRecebimentoWeb,
  (ctx) async {
    await showSixWebAnimatedDialog<void>(
      context: ctx,
      barrierDismissible: false,
      barrierLabel: MaterialLocalizations.of(ctx).modalBarrierDismissLabel,
      builder: (c) {
        void fechar() => Navigator.of(c).pop();
        return ClipRRect(
          borderRadius: BorderRadius.circular(22),
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1150, maxHeight: 810),
            child: OperacoesCaixaWebPage(
              onBack: fechar,
              onCaixaDisponivelParaVenda: fechar,
            ),
          ),
        );
      },
    );
  },
  (c) => abrirChatSuporteWeb(c),
  consultar: consultar,
);

Future<String?> avisoRecebimentoWeb(
  BuildContext context,
  String tipo,
  String titulo,
  String texto,
  List<String> acoes,
) => showSixWebAnimatedDialog<String>(
  context: context,
  barrierDismissible: false,
  barrierLabel: titulo,
  builder:
      (c) => Semantics(
        namesRoute: true,
        label: titulo,
        child: Material(
          borderRadius: BorderRadius.circular(24),
          color: WebThemeTokens.of(c).surface,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 570),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(28),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Center(child: ArteRecebimento(tipo)),
                  const SizedBox(height: 14),
                  Text(titulo, style: Theme.of(c).textTheme.headlineSmall),
                  if (texto.isNotEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 14),
                      child: SelectableText(
                        texto,
                        style: Theme.of(c).textTheme.bodyLarge,
                      ),
                    ),
                  const SizedBox(height: 24),
                  Wrap(
                    alignment: WrapAlignment.end,
                    spacing: 8,
                    runSpacing: 8,
                    children: [
                      for (final k in acoes)
                        if (k == acoes.last)
                          FilledButton(
                            onPressed: () => Navigator.of(c).pop(k),
                            child: Text(c.t('receiptFlow.$k')),
                          )
                        else
                          TextButton(
                            onPressed: () => Navigator.of(c).pop(k),
                            child: Text(c.t('receiptFlow.$k')),
                          ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
);
