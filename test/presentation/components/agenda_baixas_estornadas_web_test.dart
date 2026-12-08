import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sixpos/presentation/components/web/agenda_baixas_estornadas_web.dart';

void main() {
  const baixas = [
    (valor: 'R\$ 50,00', data: '08/12/2026', forma: 'Dinheiro'),
    (valor: 'R\$ 2,00', data: '08/12/2026', forma: 'Pix'),
  ];
  for (final width in [320.0, 900.0]) {
    for (final brightness in Brightness.values) {
      testWidgets('Exibe apenas uma baixa expandida em $width, $brightness', (
        tester,
      ) async {
        await tester.binding.setSurfaceSize(Size(width, 700));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        Future<void> abrir(int quantidade) => tester.pumpWidget(
          MaterialApp(
            theme: ThemeData(brightness: brightness),
            home: Scaffold(
              body: AgendaBaixasEstornadasWeb(
                resumos: baixas.take(quantidade).toList(),
                detalhes: (_, i) => Text('Detalhes $i'),
              ),
            ),
          ),
        );
        await abrir(2);
        expect(find.textContaining('Detalhes'), findsNothing);
        await tester.tap(find.text(baixas.first.valor));
        await tester.pumpAndSettle();
        expect(find.text('Detalhes 0'), findsOneWidget);
        await tester.tap(find.text(baixas.last.valor));
        await tester.pumpAndSettle();
        expect(find.text('Detalhes 0'), findsNothing);
        expect(find.text('Detalhes 1'), findsOneWidget);
        await tester.tap(find.text(baixas.last.valor));
        await tester.pumpAndSettle();
        expect(find.textContaining('Detalhes'), findsNothing);
        await abrir(1);
        expect(find.text('Detalhes 0'), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }
  }
}
