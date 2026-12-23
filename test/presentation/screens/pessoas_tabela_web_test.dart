import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sixpos/presentation/components/web/pessoas_tabela_web.dart';

void main() {
  const ana = {
    'nome': 'Ana Silva',
    'documento': '123',
    'id': '1',
    'ativo': true,
    'telefone': '1234',
    'email': 'ana@example.com',
    'tipoPessoa': 'PF',
    'permiteCompraFiado': true,
    'limiteFiado': 200,
  };
  Map<String, dynamic> data(String page) => {
    'page': int.parse(page),
    'total': 32,
    'items': [ana],
    'approve': true,
    'counts': {'all': 32, 'pending': 1},
    'review': {'1': 'pending'},
  };
  for (final list in ['clientes', 'colaboradores', 'fornecedores']) {
    testWidgets('layout responsivo e detalhes $list', (tester) async {
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetDevicePixelRatio);
      addTearDown(tester.view.resetPhysicalSize);
      tester.view.physicalSize = const Size(1440, 950);
      var edits = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: PessoasTabelaWeb(
            lista: list,
            embedded: false,
            consulta: (q) async => data(q['page']!),
            edit: (_) => edits++,
            create: () {},
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Ana Silva'));
      await tester.pumpAndSettle();
      expect(find.byType(Dialog), findsOneWidget);
      expect(edits, 0);
      await tester.tap(find.widgetWithText(FilledButton, 'Edit'));
      await tester.pumpAndSettle();
      expect(edits, 1);
      for (final width in [1100, 760, 390, 320]) {
        tester.view.physicalSize = Size(width.toDouble(), 1100);
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
      }
    });
  }
  testWidgets('busca, paginação, ordem, filtros e resposta fora de ordem', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(1440, 960));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    final calls = <Map<String, String>>[];
    final slow = Completer<Map<String, dynamic>>();
    await tester.pumpWidget(
      MaterialApp(
        home: PessoasTabelaWeb(
          lista: 'clientes',
          embedded: false,
          consulta: (q) async {
            calls.add(q);
            if (q['search'] == 'slow') return slow.future;
            return data(q['page']!);
          },
        ),
      ),
    );
    await tester.pumpAndSettle();
    expect(calls.single['size'], '25');
    await tester.tap(find.text('2'));
    await tester.pumpAndSettle();
    expect(calls.last['page'], '2');
    await tester.tap(find.text('Customer'));
    await tester.pumpAndSettle();
    expect(calls.last['desc'], 'true');
    expect(calls.last['page'], '1');
    await tester.tap(find.byKey(const Key('metric-pending')));
    await tester.pumpAndSettle();
    expect(calls.last['review'], 'pending');
    await tester.enterText(find.byType(TextField), 'slow');
    await tester.pump(const Duration(milliseconds: 349));
    expect(calls.last['search'], '');
    await tester.pump(const Duration(milliseconds: 1));
    expect(calls.last['search'], 'slow');
    await tester.enterText(find.byType(TextField), 'ana');
    await tester.pump(const Duration(milliseconds: 360));
    slow.complete({'page': 1, 'total': 0, 'items': []});
    await tester.pumpAndSettle();
    expect(calls.last['review'], 'pending');
    expect(find.text('Ana Silva'), findsOneWidget);
  });
}
