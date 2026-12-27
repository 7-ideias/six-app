import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sixpos/core/services/connection_monitor.dart';
import 'package:sixpos/presentation/components/web/web_realtime_status.dart';
import 'package:sixpos/presentation/theme/web_theme_tokens.dart';

void main() {
  group('Web header actions theme isolation', () {
    test('acoes globais do header nao dependem visualmente de _pdvTheme', () {
      final String source =
          File('lib/pagina_principal_web.dart').readAsStringSync();

      expect(source, contains('WebRealtimeStatus('));
      final indicator =
          File(
            'lib/presentation/components/web/web_realtime_status.dart',
          ).readAsStringSync();
      expect(indicator, isNot(contains('_pdvTheme')));

      for (final String methodName in <String>[
        '_buildIAAssistente',
        '_buildUserMenuButton',
        '_buildNotificationBellButton',
      ]) {
        expect(
          _methodSource(source, methodName),
          isNot(contains('_pdvTheme')),
          reason: methodName,
        );
      }
    });

    for (final brightness in Brightness.values) {
      testWidgets('status usa cores semânticas Web em $brightness', (
        tester,
      ) async {
        final monitor = ConnectionMonitor(
          probe: () async => ProbeResult.ready,
          now: tester.binding.clock.now,
        )..start();
        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData(brightness: brightness),
            home: Scaffold(
              appBar: AppBar(
                actions: [WebRealtimeStatus(connected: true, monitor: monitor)],
              ),
            ),
          ),
        );
        final status = find.byType(WebRealtimeStatus);
        final tokens = WebThemeTokens.of(tester.element(status));
        Color? dotColor() {
          final dot = find.descendant(
            of: status,
            matching: find.byWidgetPredicate(
              (widget) =>
                  widget is DecoratedBox &&
                  widget.decoration is BoxDecoration &&
                  (widget.decoration as BoxDecoration).shape == BoxShape.circle,
            ),
          );
          return (tester.widget<DecoratedBox>(dot).decoration as BoxDecoration)
              .color;
        }

        expect(dotColor(), tokens.success);
        monitor.socket(true);
        await tester.pump(const Duration(seconds: 30));
        expect(dotColor(), tokens.warning);
        monitor.socket(false);
        await tester.pump();
        expect(dotColor(), tokens.success);
        await tester.pumpWidget(const SizedBox());
        monitor.dispose();
      });
    }
  });
}

String _methodSource(String source, String methodName) {
  final int start = source.indexOf(methodName);
  if (start == -1) {
    fail('Metodo nao encontrado: $methodName');
  }

  int braceIndex = source.indexOf('{', start);
  if (braceIndex == -1) {
    fail('Corpo nao encontrado: $methodName');
  }

  int depth = 0;
  for (int index = braceIndex; index < source.length; index++) {
    final String character = source[index];
    if (character == '{') depth++;
    if (character == '}') depth--;
    if (depth == 0) {
      return source.substring(start, index + 1);
    }
  }

  fail('Fim do corpo nao encontrado: $methodName');
}
