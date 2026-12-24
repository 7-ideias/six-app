import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sixpos/data/models/cash_history.dart';
import 'package:sixpos/presentation/components/cash_history_widgets.dart';

void main() {
  const zone = 'America/Sao_Paulo';
  test('cash dates cross midnight in the company zone, including weekends', () {
    final now = DateTime.utc(2026, 12, 24, 12, 51);
    expect(cashDays(cashInstant('2026-12-09T20:30:00')!, now, zone), 15);
    expect(cashDays(cashInstant('2026-12-23T23:59:00-03:00')!, now, zone), 1);
    expect(cashDays(DateTime.utc(2026, 12, 24, 3), now, zone), 0);
    expect(cashDays(now.add(const Duration(days: 1)), now, zone), 0);
    expect(cashInstant(''), isNull);
  });

  test('session has no lower date limit or residual filters', () {
    const session = CashHistoryQuery(['desk3'], zone);
    expect(session.toJson(), {
      'sessoes': ['desk3'],
      'pagina': 0,
    });
    expect(
      const CashHistoryQuery(['desk3'], zone, page: 3).toJson()['pagina'],
      3,
    );
  });

  test('inclusive civil range covers 23 and 25 hour days', () {
    for (final item in [
      (DateTime(2026, 3, 8), 23),
      (DateTime(2026, 11, 1), 25),
    ]) {
      final q = CashHistoryQuery(
        ['a'],
        'America/New_York',
        start: item.$1,
        end: item.$1,
      ).toJson();
      expect(
        DateTime.parse(
          q['fimExclusivo'],
        ).difference(DateTime.parse(q['inicio'])).inHours,
        item.$2,
      );
    }
  });

  test('empty filtered page keeps session totals', () {
    final page = CashHistoryPage.fromJson({
      'movimento': [],
      'opcoes': [],
      'total': 0,
      'totalSessao': 301,
      'formas': {'tipo1': 99.50},
      'resumo': {'saldoEsperado': 99.50},
    });
    expect(page.sessionTotal, 301);
    expect(page.rows, isEmpty);
    expect(page.summary.saldoEsperado, 99.50);
    expect(page.methods.tipo1, 99.50);
  });

  for (final brightness in Brightness.values) {
    testWidgets('age, reset and pagination in $brightness', (tester) async {
      int page = 0;
      bool reset = false;
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(brightness: brightness),
          home: Scaffold(
            body: SizedBox(
              width: 300,
              child: Column(
                children: [
                  const CashAge(15, '15'),
                  CashEmpty(151, '151', true, () => reset = true),
                  CashPages(0, 151, (value) => page = value),
                ],
              ),
            ),
          ),
        ),
      );
      expect(find.text('Open for 15 days'), findsOneWidget);
      expect(find.text('1 / 4'), findsOneWidget);
      await tester.tap(find.byIcon(Icons.chevron_right));
      expect(page, 1);
      await tester.tap(find.text('View all transactions'));
      expect(reset, isTrue);
      expect(tester.takeException(), isNull);
    });
  }
}
