import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/services/agenda_financeira_acoes_financeiras.dart';
import '../../core/services/agenda_financeira_lancamento_service.dart';
import '../../providers/locale_settings_provider.dart';
import '../../l10n/six_i18n.dart';

bool sessaoDaBaixaFechada(Map<String, dynamic> baixa) =>
    baixa['statusSessaoCaixa']?.toString().trim().toUpperCase() == 'FECHADA';

String mensagemErroEstorno(BuildContext context, Object erro) {
  if (erro is AgendaFinanceiraLancamentoApiException) {
    if (erro.statusCode == 403) return context.t('receipt.denied');
    if (erro.body.contains('ESTORNO_CAIXA_FECHADO') || erro.statusCode == 423)
      return context.t('receipt.closed');
  }
  return context.t('receipt.unavailable');
}

String efeitoEstorno(BuildContext context, RevisaoEstorno revisao) {
  final moeda = context.read<LocaleSettingsProvider>().formatCurrency;
  return context
      .t('receipt.effect')
      .replaceAll(
        '{paid}',
        '${moeda(revisao.recebidoAntes)} → ${moeda(revisao.recebidoDepois)}',
      )
      .replaceAll(
        '{due}',
        '${moeda(revisao.saldoAntes)} → ${moeda(revisao.saldoDepois)}',
      );
}
