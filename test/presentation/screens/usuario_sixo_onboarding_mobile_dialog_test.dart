import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sixpos/design_system/themes/six_mobile_color_scheme.dart';
import 'package:sixpos/presentation/screens/usuario_sixo_onboarding_mobile_dialog.dart';

const _user = 'Pessoa de teste';

Future<BuildContext> _host(
  WidgetTester tester, {
  Locale locale = const Locale('pt', 'BR'),
  Brightness brightness = Brightness.light,
  double scale = 1,
  bool reduceMotion = false,
}) async {
  await tester.pumpWidget(
    MaterialApp(
      theme: ThemeData(brightness: brightness),
      locale: locale,
      supportedLocales: [locale],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      builder:
          (context, child) => MediaQuery(
            data: MediaQuery.of(context).copyWith(
              textScaler: TextScaler.linear(scale),
              disableAnimations: reduceMotion,
            ),
            child: child!,
          ),
      home: const Scaffold(),
    ),
  );
  await tester.pumpAndSettle();
  return tester.element(find.byType(Scaffold));
}

void _checkTheme(WidgetTester tester, SixMobileColorScheme colors) {
  final sheet = tester.widget<BottomSheet>(find.byType(BottomSheet));
  final button = tester.widget<FilledButton>(find.byType(FilledButton));
  expect(sheet.backgroundColor, colors.surface);
  expect(button.style!.backgroundColor!.resolve({}), colors.accent);
  expect(button.style!.foregroundColor!.resolve({}), colors.onAccent);
}

void main() {
  testWidgets('confirma o usuário, impede reenvio e aguarda a gravação', (
    tester,
  ) async {
    final operation = Completer<void>();
    final values = <bool>[];
    final context = await _host(tester);
    final changed = showUsuarioSixoOnboardingMobileDialog(
      context: context,
      nomeUsuario: _user,
      valorAtual: false,
      onConfirm: (value) {
        values.add(value);
        return operation.future;
      },
    );
    await tester.pumpAndSettle();
    _checkTheme(tester, SixMobileColorScheme.light);
    expect(find.text('Marcar onboarding como concluído?'), findsOneWidget);
    expect(find.text(_user), findsOneWidget);
    expect(values, isEmpty);

    await tester.tap(find.text('Marcar como concluído'));
    await tester.tap(find.text('Marcar como concluído'));
    await tester.pump();
    expect(values, [true]);
    expect(find.text('Atualizando onboarding...'), findsOneWidget);
    expect(find.text('Onboarding atualizado'), findsNothing);
    await tester.binding.handlePopRoute();
    await tester.pump();
    expect(find.text('Atualizando onboarding...'), findsOneWidget);

    operation.complete();
    await tester.pumpAndSettle();
    expect(find.text('Onboarding atualizado'), findsOneWidget);
    expect(find.text(_user), findsOneWidget);
    await tester.tap(find.text('Fechar'));
    await tester.pumpAndSettle();
    expect(await changed, isTrue);
  });

  testWidgets(
    'falha na reabertura preserva o usuário e permite nova tentativa',
    (tester) async {
      final context = await _host(
        tester,
        locale: const Locale('en', 'US'),
        brightness: Brightness.dark,
      );
      final values = <bool>[];
      final changed = showUsuarioSixoOnboardingMobileDialog(
        context: context,
        nomeUsuario: _user,
        valorAtual: true,
        onConfirm: (value) async {
          values.add(value);
          if (values.length == 1) throw StateError('internal');
        },
      );
      await tester.pumpAndSettle();
      _checkTheme(tester, SixMobileColorScheme.dark);
      expect(find.text('Request onboarding again?'), findsOneWidget);
      await tester.tap(find.text('Redo onboarding'));
      await tester.pumpAndSettle();
      expect(find.text('Unable to update'), findsOneWidget);
      expect(find.textContaining('internal'), findsNothing);
      expect(find.text(_user), findsOneWidget);
      expect(values, [false]);

      await tester.tap(find.text('Try again'));
      await tester.pumpAndSettle();
      expect(values, [false, false]);
      expect(find.text('Onboarding updated'), findsOneWidget);
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(await changed, isTrue);
    },
  );

  testWidgets('cancelamento sem gravação em tela estreita com texto grande', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 500);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final context = await _host(
      tester,
      locale: const Locale('es', 'ES'),
      scale: 1.8,
      reduceMotion: true,
    );
    const name = 'persona.con.nombre.largo.para.prueba@example.invalid';
    var called = false;
    final changed = showUsuarioSixoOnboardingMobileDialog(
      context: context,
      nomeUsuario: name,
      valorAtual: true,
      onConfirm: (_) async {
        called = true;
      },
    );
    await tester.pumpAndSettle();
    expect(find.text(name), findsOneWidget);
    expect(find.text('Repetir onboarding'), findsOneWidget);
    await tester.ensureVisible(find.text('Cancelar'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancelar'));
    await tester.pumpAndSettle();
    expect(await changed, isFalse);
    expect(called, isFalse);
    expect(tester.takeException(), isNull);
  });
}
