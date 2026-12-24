import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sixpos/core/utils/produto_cadastro_form_utils.dart';
import 'package:sixpos/presentation/components/produto_markup.dart';

void main() {
  testWidgets('recalcula o markup ao editar custo e venda', (tester) async {
    final custo = TextEditingController(text: '50,50');
    final venda = TextEditingController(text: '101,00');
    final padrao = TextEditingController(text: '25,25');
    addTearDown(custo.dispose);
    addTearDown(venda.dispose);
    addTearDown(padrao.dispose);

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ProdutoMarkup(
            custo: custo,
            venda: venda,
            vendaPadrao: padrao,
            formato: const ProdutoCadastroNumberFormat(
              decimalSeparator: ',',
              thousandSeparator: '.',
            ),
          ),
        ),
      ),
    );
    expect(find.textContaining('100%'), findsOneWidget);

    venda.clear();
    await tester.pump();
    expect(find.textContaining('-50%'), findsOneWidget);

    venda.text = '0';
    await tester.pump();
    expect(find.textContaining('-100%'), findsOneWidget);

    custo.text = '0';
    await tester.pump();
    expect(find.textContaining('Markup'), findsNothing);
    expect(find.textContaining('%'), findsNothing);
  });
}
