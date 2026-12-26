import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sixpos/data/models/caixa_models.dart';
import 'package:sixpos/domain/services/caixa/caixa_service.dart';
import 'package:sixpos/presentation/components/cash_desk_name_form.dart';

class _Service implements CaixaService {
  String? saved;

  @override
  Future<CaixaOuGuiche> editarCaixaOuGuiche({
    required String id,
    required String nome,
  }) async {
    saved = nome;
    return CaixaOuGuiche(id: id, nome: nome);
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  final field = find.byType(TextFormField);
  final save = find.byType(FilledButton);
  final limit = 'A' * 29 + '👩🏽‍🔧';

  Future<_Service> showForm(
    WidgetTester tester,
    Brightness brightness, {
    String? name,
  }) async {
    final service = _Service();
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData(brightness: brightness),
        home: Scaffold(
          body: CashDeskNameForm(
            service: service,
            existing: const [],
            current: name == null ? null : CaixaOuGuiche(id: '1', nome: name),
          ),
        ),
      ),
    );
    return service;
  }

  testWidgets('teclado só envia nome válido e sem espaços nas pontas', (
    tester,
  ) async {
    final service = await showForm(tester, Brightness.light, name: 'X' * 32);
    await tester.enterText(field, 'X' * 31);
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pump();
    expect(service.saved, isNull);
    await tester.enterText(field, '  Balcão 1  ');
    await tester.testTextInput.receiveAction(TextInputAction.done);
    await tester.pump();
    expect(service.saved, 'Balcão 1');
  });

  for (final brightness in Brightness.values) {
    testWidgets('criação limita colagem a 30 caracteres em $brightness', (
      tester,
    ) async {
      await showForm(tester, brightness);
      expect(find.text('0/30'), findsOneWidget);
      expect(tester.widget<FilledButton>(save).onPressed, isNull);
      await tester.enterText(field, '${limit}XYZ');
      await tester.pump();
      expect(
        tester.widget<EditableText>(find.byType(EditableText)).controller.text,
        limit,
      );
      expect(find.text('30/30'), findsOneWidget);
      expect(tester.widget<FilledButton>(save).onPressed, isNotNull);
    });

    testWidgets('renomear preserva nome antigo até a correção em $brightness', (
      tester,
    ) async {
      await showForm(tester, brightness, name: 'X' * 32);
      expect(find.text('32/30'), findsOneWidget);
      await tester.enterText(field, 'X' * 31);
      await tester.pump();
      expect(find.text('31/30'), findsOneWidget);
      expect(tester.widget<FilledButton>(save).onPressed, isNull);
      await tester.enterText(field, 'X' * 30);
      await tester.pump();
      expect(find.text('30/30'), findsOneWidget);
      expect(tester.widget<FilledButton>(save).onPressed, isNotNull);
    });
  }
}
