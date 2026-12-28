class RecebimentoFormaInput {
  const RecebimentoFormaInput({
    required this.codigo,
    required this.valor,
    this.descricao,
    this.contaFinanceiraId,
    this.maquininhaId,
    this.dataPrevista,
    this.contaCaixa = false,
    this.taxa = 0,
    this.recebimentoFuturo = false,
  });

  final bool contaCaixa;
  bool get exigeSessaoCaixa => codigo.trim().toLowerCase() == 'tipo1' || contaCaixa;

  final String codigo;
  final double valor;
  final String? descricao;
  final String? contaFinanceiraId, maquininhaId, dataPrevista;
  final double taxa;
  final bool recebimentoFuturo;

  Map<String, dynamic> toJson({double troco = 0}) {
    return {
      'codigo': codigo,
      'descricao': descricao,
      'valor': valor,
      if (codigo == 'tipo1' && troco > 0) 'troco': troco,
      'contaFinanceiraId': contaFinanceiraId,
      'maquininhaId': maquininhaId,
      'dataPrevista': dataPrevista,
      'taxa': taxa,
      'recebimentoFuturo': recebimentoFuturo,
    };
  }
}
