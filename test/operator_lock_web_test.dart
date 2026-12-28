@TestOn('browser')
library;

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sixpos/core/services/operator_lock.dart';
import 'package:sixpos/presentation/components/operator_lock_gate.dart';

void main() {
  for (final brightness in Brightness.values) {
    testWidgets('Web solicita senha sem gesto e preserva PIN em $brightness', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({});
      final lock = OperatorLock.instance;
      addTearDown(() {
        lock.protected = lock.enrolled = false;
      });
      for (final pin in [false, true]) {
        lock.protected = lock.enrolled = pin;
        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData(brightness: brightness),
            home: OperatorLockScreen(key: ValueKey(pin), exit: () async {}),
          ),
        );
        await tester.pumpAndSettle();
        final fields = tester.widgetList<TextField>(find.byType(TextField));
        expect(fields.length, pin ? 1 : 2);
        expect(fields.last.obscureText, isTrue);
        expect(fields.last.keyboardType == TextInputType.number, pin);
        expect(find.textContaining('2 segundos'), findsNothing);
      }
    });
  }
}
