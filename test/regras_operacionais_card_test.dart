import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sixpos/presentation/components/web/card_regra_operacional.dart';
import 'package:sixpos/presentation/components/web/six_web_cadastro_size.dart';
import 'package:sixpos/presentation/theme/web_theme_tokens.dart';

void main() {
  testWidgets(
    'cadastros usam a dimensão do fornecedor e respeitam telas menores',
    (tester) async {
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      for (final largura in [1920.0, 1024.0]) {
        tester.view.physicalSize = Size(largura, 960);
        await tester.pumpWidget(
          const MaterialApp(
            home: Dialog(
              insetPadding: EdgeInsets.all(24),
              child: SixWebCadastroSize(child: Placeholder()),
            ),
          ),
        );
        await tester.pumpAndSettle();
        final size = tester.getSize(find.byType(SixWebCadastroSize));
        expect(size.width, largura > 1368 ? 1368 : largura - 48);
        expect(size.height, closeTo(960 * .84, .01));
      }
    },
  );
  for (final dark in [true, false]) {
    testWidgets(
      'mantém campos e recolhe cada grupo de forma independente, escuro=$dark',
      (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            theme: WebThemeTokens.applyTo(
              dark ? ThemeData.dark() : ThemeData.light(),
            ),
            home: const Scaffold(
              body: SingleChildScrollView(
                child: Column(
                  children: [
                    CardRegraOperacional(
                      title: 'Fluxo do atendimento técnico',
                      subtitle: 'Cliente e status',
                      icon: Icons.build_outlined,
                      child: TextField(),
                    ),
                    CardRegraOperacional(
                      title: 'Caixas',
                      subtitle: 'Guichês',
                      icon: Icons.point_of_sale,
                      trailing: Text('Novo caixa'),
                      child: Text('Caixa 1'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
        final fluxo = find.text('Fluxo do atendimento técnico');
        expect(find.byType(TextField), findsNothing);
        expect(find.text('Novo caixa'), findsNothing);
        await tester.tap(fluxo);
        await tester.pumpAndSettle();
        await tester.enterText(find.byType(TextField), 'Recebido');
        await tester.tap(find.text('Caixas'));
        await tester.pumpAndSettle();
        expect(find.text('Novo caixa'), findsOneWidget);
        expect(find.text('Recebido'), findsOneWidget);
        await tester.tap(fluxo);
        await tester.pumpAndSettle();
        expect(find.byType(TextField), findsNothing);
        expect(find.text('Caixa 1'), findsOneWidget);
        await tester.tap(fluxo);
        await tester.pumpAndSettle();
        expect(find.text('Recebido'), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );
  }
}
