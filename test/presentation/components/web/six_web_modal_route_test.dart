import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sixpos/presentation/components/web/six_web_modal_route.dart';

void main() {
  testWidgets('nested sheet and dialog keep independent barriers and results', (
    tester,
  ) async {
    int? result;
    String? selection;
    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: Builder(builder: (pageContext) => TextButton(
          onPressed: () async {
            result = await showSixWebDialog<int>(
              context: pageContext,
              barrierDismissible: false,
              builder: (dialogContext) => AlertDialog(
                actions: [
                  TextButton(
                    onPressed: () async {
                      selection = await showSixWebModalSheet<String>(
                        context: dialogContext,
                        builder: (sheetContext) => TextButton(
                          onPressed: () => Navigator.pop(sheetContext, 'Ana'),
                          child: const Text('Ana'),
                        ),
                      );
                    },
                    child: const Text('Participante'),
                  ),
                  TextButton(
                    onPressed: () => Navigator.pop(dialogContext, 42),
                    child: const Text('Salvar'),
                  ),
                ],
              ),
            );
          },
          child: const Text('Nova meta'),
        )),
      ),
    ));
    await tester.tap(find.text('Nova meta'));
    await tester.pumpAndSettle();
    expect(find.byType(BackdropFilter), findsOneWidget);
    await tester.tapAt(const Offset(2, 2));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Participante'));
    await tester.pumpAndSettle();
    expect(find.byType(BackdropFilter), findsNWidgets(2));
    await tester.tap(find.text('Ana'));
    await tester.pumpAndSettle();
    expect(selection, 'Ana');
    expect(find.byType(BackdropFilter), findsOneWidget);
    await tester.tap(find.text('Salvar'));
    await tester.pumpAndSettle();
    expect(result, 42);
    expect(find.byType(BackdropFilter), findsNothing);
  }, skip: !kIsWeb);
}
