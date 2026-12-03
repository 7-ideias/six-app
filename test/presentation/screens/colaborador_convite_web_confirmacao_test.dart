import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:sixpos/domain/services/regionalizacao/regionalizacao_service.dart';
import 'package:sixpos/presentation/screens/colaborador_convite_web_body.dart';
import 'package:sixpos/presentation/screens/colaboradores_usuario_web_page.dart';
import 'package:sixpos/providers/locale_settings_provider.dart';

class _RegionalizacaoService extends Fake implements RegionalizacaoService {}

void main() {
  for (final brightness in Brightness.values) {
    testWidgets('confirma o destinatário e fecha o cadastro ($brightness)', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(1440, 900));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        ChangeNotifierProvider(
          create: (_) => LocaleSettingsProvider(
            regionalizacaoService: _RegionalizacaoService(),
          ),
          child: MaterialApp(
            theme: ThemeData(brightness: brightness),
            home: Scaffold(
              body: Builder(
                builder: (context) => TextButton(
                  onPressed: () =>
                      showNovoColaboradorWebDialog(context, 'Convite'),
                  child: const Text('Abrir cadastro'),
                ),
              ),
            ),
          ),
        ),
      );

      final abrir = find.text('Abrir cadastro');
      final formulario = find.byType(ColaboradorConviteWebBody);
      await tester.tap(abrir);
      await tester.pumpAndSettle();
      Navigator.of(tester.element(formulario)).pop();
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsNothing);

      await tester.tap(abrir);
      await tester.pumpAndSettle();
      const email = 'colaborador@example.com';
      Navigator.of(tester.element(formulario)).pop(email);
      await tester.pumpAndSettle();
      expect(formulario, findsNothing);
      expect(find.text(email), findsOneWidget);
      expect(find.byType(SnackBar), findsNothing);

      await tester.tap(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.byType(FilledButton),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsNothing);
      expect(abrir.hitTestable(), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
}
