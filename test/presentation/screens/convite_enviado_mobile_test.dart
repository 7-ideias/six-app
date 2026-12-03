import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sixpos/presentation/components/mobile/convite_enviado_mobile.dart';

void main() {
  for (final brightness in Brightness.values) {
    testWidgets('convite enviado em tela compacta ($brightness)', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(320, 560));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      bool closed = false;
      const email = 'colaborador.com.nome.longo@example.com';
      await tester.pumpWidget(
        MaterialApp(
          theme: ThemeData(brightness: brightness),
          home: MediaQuery(
            data: const MediaQueryData(
              size: Size(320, 560),
              textScaler: TextScaler.linear(1.4),
            ),
            child: ConviteEnviadoMobile(
              nome: 'Joana Silva',
              email: email,
              onClose: () => closed = true,
            ),
          ),
        ),
      );
      expect(find.bySemanticsLabel(email), findsOneWidget);
      expect(find.text('Joana Silva'), findsOneWidget);
      final cta = find.byType(FilledButton);
      await tester.scrollUntilVisible(cta, 120);
      await tester.tap(cta);
      expect(closed, isTrue);
      expect(tester.takeException(), isNull);
    });
  }
}
