import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sixpos/data/services/caixa/venda_nao_liquidada_api_client.dart';
import 'package:sixpos/presentation/components/cancelamento_venda_feedback.dart';
import 'package:sixpos/providers/colaborador_autorizacoes_provider.dart';

class _Permissoes extends Fake implements ColaboradorAutorizacoesProvider {
  @override
  bool get ehAdministrador => false;
  @override
  bool get podeReceberNoCaixa => true;
  @override
  String get idUnicoDoUsuarioCarregado => 'operador';
}

void main() {
  CancelamentoVendaBloqueado conflito(
    String situacao,
    int saldo,
    String operador,
  ) {
    return VendaNaoLiquidadaApiException(
      statusCode: 409,
      body: jsonEncode({
        'code': 'AGF_010',
        'cancelamento': {
          'situacao': situacao,
          'nomeCaixa': 'Caixa 02',
          'idOperador': operador,
          'idMovimento': 'movimento',
          'idCaixa': 'caixa',
          'saldo': saldo,
          'valorRecebido': 100 - saldo,
        },
      }),
    ).bloqueio!;
  }

  test(
    'Movimentação exige caixa aberto elegível e acesso ao caixa do operador',
    () {
      final permissoes = _Permissoes();
      expect(
        podeAbrirMovimentoDaVenda(
          conflito('ABERTO', 60, 'operador'),
          permissoes,
        ),
        isTrue,
      );
      expect(
        podeAbrirMovimentoDaVenda(conflito('ABERTO', 60, 'outro'), permissoes),
        isFalse,
      );
      for (final situacao in ['FECHADO', 'HISTORICO']) {
        expect(
          podeAbrirMovimentoDaVenda(
            conflito(situacao, 0, 'operador'),
            permissoes,
          ),
          isFalse,
        );
      }
    },
  );

  testWidgets('Caixa fechado informa saldo parcial e diferencia quitação', (
    tester,
  ) async {
    for (final saldo in [60, 0]) {
      await tester.pumpWidget(
        MaterialApp(
          home: Builder(
            builder:
                (context) => Text(
                  mensagemCancelamentoVenda(
                    context,
                    conflito('FECHADO', saldo, 'operador'),
                    (v) => v.toStringAsFixed(2),
                  ),
                ),
          ),
        ),
      );
      expect(
        find.textContaining('register for this payment has closed'),
        findsOneWidget,
      );
      expect(find.textContaining('Caixa 02'), findsOneWidget);
      expect(
        find.textContaining('Outstanding: ${saldo.toStringAsFixed(2)}'),
        findsOneWidget,
      );
      expect(
        find.textContaining('Sale paid in full'),
        saldo == 0 ? findsOneWidget : findsNothing,
      );
    }
  });
}
