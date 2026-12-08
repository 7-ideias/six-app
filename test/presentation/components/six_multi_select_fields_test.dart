import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sixpos/presentation/components/mobile/six_mobile_selection_sheet.dart';
import 'package:sixpos/presentation/components/web/six_web_multi_select_field.dart';

void main() {
  testWidgets('multisseletor mobile aplica um ou mais vendedores', (
    WidgetTester tester,
  ) async {
    Set<String>? result;
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('pt'),
        supportedLocales: const <Locale>[Locale('pt')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        home: Builder(
          builder:
              (BuildContext context) => Scaffold(
                body: FilledButton(
                  onPressed: () async {
                    result = await showSixMobileMultiSelectionSheet<String>(
                      context: context,
                      title: 'Vendedores',
                      options: const <SixMobileSelectionOption<String>>[
                        SixMobileSelectionOption<String>(
                          value: 'ana',
                          title: 'Ana',
                        ),
                        SixMobileSelectionOption<String>(
                          value: 'bruno',
                          title: 'Bruno',
                        ),
                      ],
                      selectedValues: const <String>{},
                      allLabel: 'Todos os vendedores',
                      emptyTitle: 'Nenhum vendedor',
                    );
                  },
                  child: const Text('Abrir mobile'),
                ),
              ),
        ),
      ),
    );

    await tester.tap(find.text('Abrir mobile'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Ana'));
    await tester.tap(find.text('Bruno'));
    await tester.tap(find.text('Aplicar'));
    await tester.pumpAndSettle();

    expect(result, <String>{'ana', 'bruno'});
  });

  testWidgets('multisseletor web representa todos com selecao vazia', (
    WidgetTester tester,
  ) async {
    Set<String>? result;
    await tester.pumpWidget(
      MaterialApp(
        locale: const Locale('pt'),
        supportedLocales: const <Locale>[Locale('pt')],
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        home: Scaffold(
          body: Align(
            alignment: Alignment.topLeft,
            child: SixWebMultiSelectField(
              label: 'Vendedores',
              value: 'Ana',
              width: 240,
              options: const <SixWebMultiSelectOption>[
                SixWebMultiSelectOption(value: 'ana', label: 'Ana'),
                SixWebMultiSelectOption(value: 'bruno', label: 'Bruno', badge: 'Operador C1'),
              ],
              selectedValues: const <String>{'ana'},
              allLabel: 'Todos os vendedores',
              searchHint: 'Buscar vendedor',
              emptyLabel: 'Nenhum vendedor',
              onChanged: (Set<String> values) => result = values,
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.byType(SixWebMultiSelectField));
    await tester.pumpAndSettle();
    expect(find.text('Operador C1'), findsOneWidget);
    await tester.enterText(find.byType(TextField), 'C1');
    await tester.pump();
    expect(find.text('Bruno'), findsOneWidget);
    await tester.tap(find.text('Todos os vendedores'));
    await tester.tap(find.text('Aplicar'));
    await tester.pumpAndSettle();

    expect(result, isEmpty);
  });
  for (final brightness in Brightness.values) {
    for (final web in [true, false]) {
      testWidgets('cadastro no filtro mantém a seleção ($web, $brightness)', (
        tester,
      ) async {
        Set<String>? applied;
        var attempts = 0;
        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData(brightness: brightness),
            locale: const Locale('pt'),
            supportedLocales: const [Locale('pt')],
            localizationsDelegates: GlobalMaterialLocalizations.delegates,
            home: Scaffold(
              body: Builder(
                builder: (context) {
                  if (web) {
                    return SixWebMultiSelectField(
                      width: 260,
                      label: 'Filtrar caixas',
                      value: 'Caixa 1',
                      options: const [
                        SixWebMultiSelectOption(value: '1', label: 'Caixa 1'),
                      ],
                      selectedValues: const {'1'},
                      allLabel: 'Todos',
                      searchHint: 'Buscar',
                      emptyLabel: 'Vazio',
                      onChanged: (ids) => applied = ids,
                      createAction: (
                        label: 'Adicionar caixa',
                        create:
                            () async =>
                                ++attempts == 1
                                    ? null
                                    : const SixWebMultiSelectOption(
                                      value: '2',
                                      label: 'Caixa 2',
                                    ),
                      ),
                    );
                  }
                  return TextButton(
                    child: const Text('Filtrar caixas'),
                    onPressed: () async {
                      applied = await showSixMobileMultiSelectionSheet<String>(
                        context: context,
                        title: 'Filtrar caixas',
                        allLabel: 'Todos',
                        emptyTitle: 'Vazio',
                        options: const [
                          SixMobileSelectionOption(
                            value: '1',
                            title: 'Caixa 1',
                          ),
                        ],
                        selectedValues: const {'1'},
                        createAction: (
                          label: 'Adicionar caixa',
                          create:
                              () async =>
                                  ++attempts == 1
                                      ? null
                                      : const SixMobileSelectionOption(
                                        value: '2',
                                        title: 'Caixa 2',
                                      ),
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ),
        );
        await tester.tap(find.text('Filtrar caixas'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Adicionar caixa'));
        await tester.pumpAndSettle();
        expect(find.text('Caixa 2'), findsNothing);
        await tester.tap(find.text('Adicionar caixa'));
        await tester.pumpAndSettle();
        expect(applied, isNull);
        await tester.tap(find.text('Caixa 2'));
        await tester.tap(find.text('Aplicar'));
        await tester.pumpAndSettle();
        expect(applied, {'1', '2'});
      });
    }
  }
}
