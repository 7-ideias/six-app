import 'package:flutter/widgets.dart';

import '../../data/models/venda_nao_liquidada_models.dart';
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
  String Function(double) formatarValor, {
  bool incluirResumo = true,
}) {
  final linhas = [
    if (bloqueio?.saldo == 0 && (bloqueio?.recebido ?? 0) > 0)
      context.t('sale.settled'),
    context.t(switch (bloqueio?.situacao) {
      'ESTORNAVEL' when bloqueio!.estornos.length > 1 =>
        'receipt.activeMultiple',
      'ESTORNAVEL' => 'receipt.active',
      'FECHADO' => incluirResumo ? 'sale.closed' : 'sale.closedCancellation',
      'ABERTO' => 'sale.open',
      null => 'vendasAReceber.checkSale',
      _ => 'sale.linked',
    }),
    if (incluirResumo && bloqueio != null && bloqueio.nomeCaixa.isNotEmpty)
      context.t('sale.desk').replaceAll('{name}', bloqueio.nomeCaixa),
    if (incluirResumo && bloqueio?.recebido != null && bloqueio?.saldo != null)
      context
          .t('sale.balance')
          .replaceAll('{paid}', formatarValor(bloqueio!.recebido!))
          .replaceAll('{due}', formatarValor(bloqueio.saldo!)),
  ];
  return linhas.join('\n\n');
}

Map<String, String> rotulosParaEstorno(
  CancelamentoVendaBloqueado bloqueio,
  VendaNaoLiquidadaModel venda,
  String Function(double) moeda,
  String Function(DateTime) data,
) {
  final rotulos = <String, String>{};
  for (final opcao in bloqueio.estornos) {
    final item =
        venda.recebimentos
            .where((r) => r.idMovimentoEstornavel == opcao.movimento)
            .firstOrNull;
    final forma =
        item?.descricaoTipoRecebimento ??
        venda.recebimentos
            .where((r) => r.codigoTipoRecebimento == opcao.forma)
            .firstOrNull
            ?.descricaoTipoRecebimento ??
        opcao.forma;
    final instante = item?.registradoEm ?? item?.dataLiquidacao;
    rotulos[opcao.movimento] = [
      moeda(opcao.valor),
      if (forma.isNotEmpty) forma,
      if (instante != null) data(instante),
    ].join(' · ');
  }
  final vistos = <String>{};
  final repetidos = rotulos.values.where((valor) => !vistos.add(valor)).toSet();
  return rotulos.map(
    (id, rotulo) => MapEntry(
      id,
      repetidos.contains(rotulo) ? '$rotulo · #${id.split('-').first}' : rotulo,
    ),
  );
}
