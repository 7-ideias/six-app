import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sixpos/presentation/components/web_dashboard_widgets.dart';

void main() {
  group('SixWebDashboardHeader', () {
    testWidgets('título e descrição quebram linha com zoom em painel estreito', (
      tester,
    ) async {
      const title = 'Resumo das operações e dos atendimentos do comércio';
      const subtitle =
          'Consulte as ordens de serviço abertas e os valores dos atendimentos agendados.';
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('pt', 'BR'),
          supportedLocales: const [Locale('pt', 'BR')],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,

          home: Scaffold(
            body: MediaQuery(
              data: const MediaQueryData(textScaler: TextScaler.linear(1.8)),
              child: SingleChildScrollView(
                child: SizedBox(
                  width: 360,
                  child: SixWebDashboardHeader(
                    icon: Icons.inventory_2_outlined,
                    title: title,
                    subtitle: subtitle,
                    actions: const [],
                  ),
                ),
              ),
            ),
          ),
        ),
      );
      expect(tester.widget<Text>(find.text(title)).maxLines, isNull);
      expect(tester.widget<Text>(find.text(subtitle)).maxLines, isNull);
      expect(tester.takeException(), isNull);
    });

    testWidgets('nao renderiza acao de fechar quando onBack nao existe', (
      WidgetTester tester,
    ) async {
      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('pt', 'BR'),
          supportedLocales: const [Locale('pt', 'BR')],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,

          home: Scaffold(
            body: SixWebDashboardHeader(
              icon: Icons.inventory_2_outlined,
              title: 'Produtos',
              subtitle: 'Resumo do catalogo.',
              actions: const <Widget>[],
            ),
          ),
        ),
      );

      expect(find.byIcon(Icons.close_rounded), findsNothing);
      expect(find.byTooltip('Fechar'), findsNothing);
    });

    testWidgets('mantem acao de fechar quando onBack existe', (
      WidgetTester tester,
    ) async {
      var closed = false;

      await tester.pumpWidget(
        MaterialApp(
          locale: const Locale('pt', 'BR'),
          supportedLocales: const [Locale('pt', 'BR')],
          localizationsDelegates: GlobalMaterialLocalizations.delegates,

          home: Scaffold(
            body: SixWebDashboardHeader(
              icon: Icons.inventory_2_outlined,
              title: 'Produtos',
              subtitle: 'Resumo do catalogo.',
              actions: const <Widget>[],
              onBack: () => closed = true,
            ),
          ),
        ),
      );

      expect(find.byTooltip('Fechar'), findsOneWidget);

      await tester.tap(find.byTooltip('Fechar'));
      await tester.pump();

      expect(closed, isTrue);
    });
  });
}
