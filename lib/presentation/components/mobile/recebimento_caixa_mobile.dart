import 'package:flutter/material.dart';
import '../../../l10n/six_i18n.dart';
import '../../../design_system/themes/six_mobile_color_scheme.dart';
import '../../coordinators/fluxo_recebimento.dart';
import '../../screens/operacoes_caixa_mobile_screen.dart';
import '../../screens/chat_suporte_mobile_screen.dart';

FluxoRecebimento fluxoMobile(
  BuildContext context, {
  Future<String?> Function()? consultar,
}) => FluxoRecebimento(
  context,
  avisoRecebimentoMobile,
  (c) async {
    await Navigator.of(c).push(
      MaterialPageRoute<void>(
        builder:
            (_) => const OperacoesCaixaMobileScreen(aberturaParaVenda: true),
      ),
    );
  },
  (c) async {
    await Navigator.of(c).push(
      MaterialPageRoute<void>(builder: (_) => const ChatSuporteMobileScreen()),
    );
  },
  consultar: consultar,
);

Future<String?> avisoRecebimentoMobile(
  BuildContext context,
  String tipo,
  String titulo,
  String texto,
  List<String> acoes,
) => showModalBottomSheet<String>(
  context: context,
  isScrollControlled: true,
  useSafeArea: true,
  isDismissible: false,
  enableDrag: false,
  backgroundColor: context.sixMobileColors.surface,
  shape: const RoundedRectangleBorder(
    borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
  ),
  builder:
      (c) => SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Center(child: ArteRecebimento(tipo)),
              Text(
                titulo,
                textAlign: TextAlign.center,
                style: Theme.of(c).textTheme.titleLarge?.copyWith(
                  color: c.sixMobileColors.titleText,
                ),
              ),
              if (texto.isNotEmpty)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 16),
                  child: SelectableText(
                    texto,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      color: c.sixMobileColors.titleText,
                      height: 1.55,
                    ),
                  ),
                ),
              for (final k in acoes.reversed)
                if (k == acoes.last)
                  FilledButton(
                    onPressed: () => Navigator.pop(c, k),
                    child: Text(c.t('receiptFlow.$k')),
                  )
                else
                  TextButton(
                    onPressed: () => Navigator.pop(c, k),
                    child: Text(c.t('receiptFlow.$k')),
                  ),
            ],
          ),
        ),
      ),
);
