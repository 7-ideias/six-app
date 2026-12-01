import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sixpos/presentation/components/web_dashboard_widgets.dart';

void main() {
  for (final width in <double>[480, 1600]) {
    testWidgets('close stays at the right edge at width $width', (tester) async {
      await tester.binding.setSurfaceSize(Size(width, 800));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      var closed = false;
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: SixWebDashboardHeader(
              icon: Icons.receipt,
              title: 'Vendas a receber',
              subtitle: 'Recebimentos pendentes',
              actions: const [Text('Atualizar')],
              onBack: () => closed = true,
            ),
          ),
        ),
      );

      final close = find.byType(IconButton);
      final bounds = tester.getRect(close);
      expect(width - bounds.right, closeTo(24, 1));
      if (width < 780) {
        expect(bounds.center.dy, lessThan(tester.getCenter(find.text('Atualizar')).dy));
      }
      await tester.tap(close);
      expect(closed, isTrue);
    });
  }
}
