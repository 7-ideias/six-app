import 'package:flutter_localizations/flutter_localizations.dart';
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sixpos/presentation/screens/usuario_sixo_onboarding_web_dialog.dart';

void main() {
  testWidgets('confirma, processa e conclui a alteração do onboarding', (
    WidgetTester tester,
  ) async {
    final Completer<void> operation = Completer<void>();
    bool? receivedValue;
    var calls = 0;

    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('pt', 'BR'),
        supportedLocales: const [Locale('pt', 'BR')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,

        home: Builder(
          builder: (BuildContext context) {
            return Scaffold(
              body: FilledButton(
                onPressed: () async {
                  await showUsuarioSixoOnboardingWebDialog(
                    context: context,
                    nomeUsuario: 'Maria Silva',
                    valorAtual: true,
                    onConfirm: (bool value) {
                      calls++;
                      receivedValue = value;
                      return operation.future;
                    },
                  );
                },
                child: const Text('Abrir'),
              ),
            );
          },
        ),
      ),
    );

    await tester.tap(find.text('Abrir'));
    await tester.pumpAndSettle();
    expect(find.text('Solicitar novo onboarding?'), findsOneWidget);

    expect(find.text('Maria Silva'), findsOneWidget);
    await tester.tap(find.text('Refazer onboarding'));
    await tester.tap(find.text('Refazer onboarding'));
    await tester.pump();
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pump(const Duration(milliseconds: 240));
    expect(calls, 1);
    expect(receivedValue, isFalse);
    expect(find.text('Atualizando onboarding...'), findsOneWidget);

    operation.complete();
    await tester.pumpAndSettle();
    expect(find.text('Onboarding atualizado'), findsOneWidget);
  });

  testWidgets('web mantém o nome ao falhar e permite sair com Esc', (
    tester,
  ) async {
    var calls = 0;
    await tester.pumpWidget(
      MaterialApp(
        theme: ThemeData.dark(),
        locale: const Locale('en'),
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        home: const Scaffold(),
      ),
    );
    final context = tester.element(find.byType(Scaffold));
    final result = showUsuarioSixoOnboardingWebDialog(
      context: context,
      nomeUsuario: 'Alex',
      valorAtual: false,
      onConfirm: (_) async {
        calls++;
        throw StateError('internal');
      },
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Mark as completed'));
    await tester.pumpAndSettle();
    expect(find.text('Alex'), findsOneWidget);
    expect(find.text('Try again'), findsOneWidget);
    expect(find.textContaining('internal'), findsNothing);
    await tester.sendKeyEvent(LogicalKeyboardKey.escape);
    await tester.pumpAndSettle();
    expect(find.text('Alex'), findsNothing);
    expect(await result, isFalse);
    expect(calls, 1);
  });
}
