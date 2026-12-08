import 'web/six_web_select_field.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/services/agenda_financeira_acoes_financeiras.dart';
import '../../providers/locale_settings_provider.dart';
import '../../l10n/six_i18n.dart';
import 'estorno_recebimento.dart';
import 'web/six_web_cash_movement_cancel_dialog.dart';

Future<bool> revisarEstornoWeb(
  BuildContext context,
  String movimento,
  String venda, {
  AgendaFinanceiraAcoesFinanceiras? service,
}) async {
  final api = service ?? AgendaFinanceiraAcoesFinanceiras();
  try {
    final revisao = await api.revisarEstorno(movimento);
    if (!context.mounted) return false;
    final moeda = context.read<LocaleSettingsProvider>().formatCurrency(
      revisao.valor,
    );
    return await showSixWebCashMovementCancelDialog(
      context: context,
      operationLabel: [
        venda,
        revisao.caixa,
      ].where((v) => v.isNotEmpty).join(' · '),
      paymentMethodLabel: revisao.formas.join(' + '),
      amountLabel: moeda,
      efeitoEstorno: efeitoEstorno(context, revisao),
      onConfirm: () => api.estornarRecebimento(movimento, revisao),
      errorMessageBuilder: (erro) => mensagemErroEstorno(context, erro),
    );
  } catch (erro) {
    if (context.mounted) {
      await showDialog<void>(
        context: context,
        builder:
            (ctx) => AlertDialog(
              title: Text(ctx.t('receipt.reverse')),
              content: Text(mensagemErroEstorno(ctx, erro)),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: Text(ctx.t('common.close')),
                ),
              ],
            ),
      );
    }
    return false;
  }
}

class SeletorEstornoWeb extends StatelessWidget {
  const SeletorEstornoWeb({
    super.key,
    required this.opcoes,
    required this.escolher,
    required this.onSelected,
  });
  final Map<String, String> opcoes;
  final String escolher;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) => SixWebSelectField(
    width: 280,
    value: '',
    label: escolher,
    displayValue: escolher,
    showInlineLabel: false,
    icon: Icons.receipt_long_outlined,
    items: opcoes.keys.toList(),
    itemLabel: (id) => opcoes[id]!,
    onSelected: (id) => onSelected(id),
  );
}
