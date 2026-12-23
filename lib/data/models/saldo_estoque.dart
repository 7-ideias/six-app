import 'produto_model.dart';

enum SituacaoEstoque {
  naoAplicavel,
  emEstoque,
  estoqueBaixo,
  semEstoque,
  estoqueNegativo,
}

/// Espelha o BigDecimal do EstoqueDashboardService: soma antes de arredondar
/// e aplica HALF_UP a duas casas, inclusive para saldos negativos.
double somarQuantidades(Iterable<double> valores) {
  var total = BigInt.zero;
  var escala = 2;
  for (final valor in valores) {
    if (valor == 0) continue;
    final partes = valor.toString().split('e');
    final mantissa = partes.first;
    final ponto = mantissa.indexOf('.');
    final casas = ponto < 0 ? 0 : mantissa.length - ponto - 1;
    final expoente = partes.length == 1 ? 0 : int.parse(partes.last);
    final escalaAtual = casas - expoente;
    if (escalaAtual > escala) {
      total *= BigInt.from(10).pow(escalaAtual - escala);
      escala = escalaAtual;
    }
    total +=
        BigInt.parse(mantissa.replaceFirst('.', '')) *
        BigInt.from(10).pow(escala - escalaAtual);
  }
  if (escala > 2) {
    final divisor = BigInt.from(10).pow(escala - 2);
    final magnitude = (total.abs() + (divisor >> 1)) ~/ divisor;
    total = total.isNegative ? -magnitude : magnitude;
  }
  return total.toDouble() / 100;
}

extension SaldoEstoque on ProdutoModel {
  double get saldoEstoque => somarQuantidades(
    objEntradaSaidaProduto?.map((item) => item.quantidade) ?? const <double>[],
  );

  double get minimoEstoque =>
      somarQuantidades([limiteMinimo ?? estoqueMinimo.toDouble()]);

  SituacaoEstoque get situacaoEstoque {
    final saldo = saldoEstoque;
    if (saldo < 0) return SituacaoEstoque.estoqueNegativo;
    if (saldo == 0) return SituacaoEstoque.semEstoque;
    if (saldo <= minimoEstoque) return SituacaoEstoque.estoqueBaixo;
    return SituacaoEstoque.emEstoque;
  }
}
