import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sixpos/presentation/components/web/six_web_modal_route.dart';
import 'package:sixpos/presentation/components/web/six_web_sale_cancellation_blocked_dialog.dart';

void main() {
  for (final brightness in Brightness.values) {
    testWidgets('Aviso de caixa fechado em janela compacta, $brightness', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(360, 520));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(brightness: brightness),
          home: Scaffold(
            body: Builder(
              builder:
                  (context) => TextButton(
                    onPressed:
                        () => showSixWebDialog<void>(
                          context: context,
                          builder:
                              (ctx) => SixWebSaleCancellationBlockedDialog(
                                closed: true,
                                sale: '1796742338546',
                                desk: 'Caixa 1',
                                received: 'R\$ 33,00',
                                outstanding: 'R\$ 67,00',
                                message: 'Caixa encerrado',
                                actions: [
                                  FilledButton(
                                    onPressed: () => Navigator.pop(ctx),
                                    child: const Text('Ver histórico'),
                                  ),
                                ],
                              ),
                        ),
                    child: const Text('Abrir'),
                  ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Abrir'));
      await tester.pumpAndSettle();
      for (final text in [
        'Caixa 1',
        'R\$ 33,00',
        'R\$ 67,00',
        'Ver histórico',
      ]) {
        expect(find.text(text), findsOneWidget);
      }
      expect(find.byIcon(Icons.lock_outline_rounded), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.sendKeyEvent(LogicalKeyboardKey.escape);
      await tester.pumpAndSettle();
      expect(find.text('Ver histórico'), findsNothing);
    });
  }
}
