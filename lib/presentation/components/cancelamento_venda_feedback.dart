import 'package:flutter/widgets.dart';

import '../../data/services/caixa/venda_nao_liquidada_api_client.dart';
import '../../l10n/six_i18n.dart';
import '../../providers/colaborador_autorizacoes_provider.dart';

bool podeAbrirMovimentoDaVenda(
  CancelamentoVendaBloqueado? bloqueio,
  ColaboradorAutorizacoesProvider permissoes,
) =>
    bloqueio?.situacao == 'ABERTO' &&
    bloqueio?.idCaixa != null &&
    bloqueio?.idMovimento != null &&
    (permissoes.ehAdministrador ||
        (permissoes.podeReceberNoCaixa &&
            bloqueio?.idOperador != null &&
            permissoes.idUnicoDoUsuarioCarregado == bloqueio?.idOperador));

String mensagemCancelamentoVenda(
  BuildContext context,
  CancelamentoVendaBloqueado? bloqueio,
  String Function(double) formatarValor,
) {
  final linhas = [
    if (bloqueio?.saldo == 0 && (bloqueio?.recebido ?? 0) > 0)
      context.t('sale.settled'),
    context.t(switch (bloqueio?.situacao) {
      'ESTORNAVEL' => 'receipt.active',
      'FECHADO' => 'sale.closed',
      'ABERTO' => 'sale.open',
      null => 'vendasAReceber.checkSale',
      _ => 'sale.linked',
    }),
    if (bloqueio != null && bloqueio.nomeCaixa.isNotEmpty)
      context.t('sale.desk').replaceAll('{name}', bloqueio.nomeCaixa),
    if (bloqueio?.recebido != null && bloqueio?.saldo != null)
      context
          .t('sale.balance')
          .replaceAll('{paid}', formatarValor(bloqueio!.recebido!))
          .replaceAll('{due}', formatarValor(bloqueio.saldo!)),
  ];
  return linhas.join('\n\n');
}
