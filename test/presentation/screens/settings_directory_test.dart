import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sixpos/presentation/components/web/settings_directory.dart';

void main() {
  for (final brightness in Brightness.values) {
    for (final mostrarArmazenamento in [true, false]) {
      testWidgets(
        'diretório em $brightness, acesso a consumo: $mostrarArmazenamento',
        (tester) async {
          tester.view.devicePixelRatio = 1;
          tester.view.physicalSize = const Size(1280, 900);
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);
          final busca = TextEditingController();
          addTearDown(busca.dispose);
          SecaoConfiguracaoSix? selecionada;
          await tester.pumpWidget(
            MaterialApp(
              locale: const Locale('pt', 'BR'),
              supportedLocales: const [Locale('pt', 'BR')],
              localizationsDelegates: GlobalMaterialLocalizations.delegates,

              theme: ThemeData(brightness: brightness),
              home: Scaffold(
                body: SingleChildScrollView(
                  child: SettingsDirectory(
                    busca: busca,
                    mostrarFrenteCaixa: true,
                    mostrarArmazenamento: mostrarArmazenamento,
                    resumoRegional: 'English · Brazil',
                    onSelected: (value) => selecionada = value,
                  ),
                ),
              ),
            ),
          );
          for (final secao in SecaoConfiguracaoSix.values) {
            final item = find.byKey(ValueKey(secao));
            if (secao == SecaoConfiguracaoSix.armazenamento &&
                !mostrarArmazenamento) {
              expect(item, findsNothing);
            } else {
              expect(item, findsOneWidget);
              await tester.tap(item);
              expect(selecionada, secao);
            }
          }
          await tester.enterText(find.byType(TextField), 'receber depois');
          await tester.pump();
          expect(
            find.byKey(const ValueKey(SecaoConfiguracaoSix.frenteCaixa)),
            findsOneWidget,
          );
          expect(find.byType(Switch), findsNothing);
          await tester.enterText(find.byType(TextField), 'brazil');
          await tester.pump();
          expect(find.byType(ListTile), findsOneWidget);
          expect(
            find.byKey(const ValueKey(SecaoConfiguracaoSix.regionalizacao)),
            findsOneWidget,
          );
          await tester.enterText(find.byType(TextField), 'xyz123');
          await tester.pump();
          expect(find.byType(ListTile), findsNothing);
          final clear = find.widgetWithIcon(IconButton, Icons.close_rounded);
          expect(clear, findsOneWidget);
          await tester.tap(clear);
          await tester.pump();
          expect(busca.text, isEmpty);
          expect(clear, findsNothing);
          tester.view.physicalSize = const Size(360, 800);
          await tester.pumpAndSettle();
          expect(
            find.byType(ListTile),
            findsNWidgets(mostrarArmazenamento ? 13 : 12),
          );
          expect(tester.takeException(), isNull);
        },
      );
    }
  }
}
