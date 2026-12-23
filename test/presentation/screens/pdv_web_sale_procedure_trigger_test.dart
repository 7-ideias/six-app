import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  final source = File('lib/pagina_principal_web.dart').readAsStringSync();

  String method(String name) {
    final start = source.indexOf('Future<void> $name(');
    expect(start, isNonNegative, reason: name);
    return source
        .substring(start, source.indexOf('\n  }', start))
        .replaceAll(RegExp(r'\s+'), ' ');
  }

  test('abrir a venda web ainda não dispara o procedimento', () {
    final start = method('_iniciarVenda');
    expect(start, contains('_moduloAtual = ModuloCentralPDV.vendas'));
    expect(start, isNot(contains('_procedureCoordinator.execute')));
    expect(start, isNot(contains('_executarProcedimentoAposPrimeiroItem')));
  });

  test('leitura de código e seleção em lote usam a mesma inclusão no PDV', () {
    final scan = method('_lerCodigoProduto');
    for (final item in ['produto', 's']) {
      expect(
        scan,
        contains('await _adicionarProdutoSelecionado($item, lote: lote)'),
      );
    }
    expect(
      method('_abrirSelecaoProdutoWeb'),
      stringContainsInOrder([
        'for (final item in result)',
        'await _adicionarProdutoSelecionado(item.produto, lote: item.quantidade)',
      ]),
    );
  });

  test(
    'PDV avalia o carrinho antes da inclusão e dispara após o primeiro item',
    () {
      expect(
        source.replaceAll(RegExp(r'\s+'), ' '),
        contains(
          'bool get _deveExecutarProcedimentoNaPrimeiraInclusaoNoCarrinho { '
          'return _vendaNaoLiquidadaEmConsulta == null && '
          '!_procedimentoVendaWebJaAvaliado && _produtosSelecionados.isEmpty;',
        ),
      );
      expect(
        method('_adicionarProdutoSelecionado'),
        stringContainsInOrder([
          'deveExecutarProcedimento = _deveExecutarProcedimentoNaPrimeiraInclusaoNoCarrinho',
          '_adicionarProdutoNaListaSemSetState(',
          'await _executarProcedimentoAposPrimeiroItemSeNecessario( deveExecutarProcedimento',
        ]),
      );
      expect(
        method('_executarProcedimentoAposPrimeiroItemSeNecessario'),
        stringContainsInOrder([
          'if (!deveExecutarProcedimento || !mounted) { return;',
          'await _procedureCoordinator.execute(',
          'operationPoint: ProcedureOperationPoint.saleStartBefore',
          'if (result.shouldContinue)',
          '_procedimentoVendaWebJaAvaliado = true',
        ]),
      );
    },
  );
}
