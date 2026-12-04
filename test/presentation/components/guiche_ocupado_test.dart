import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sixpos/data/models/caixa_models.dart';
import 'package:sixpos/presentation/components/mobile/six_mobile_selection_sheet.dart';
import 'package:sixpos/presentation/components/web/six_web_select_field.dart';

void main() {
  test('disponibilidade usa os IDs do comércio e aceita respostas antigas', () {
    expect(
      InformacoesBasicasCaixaResponse.fromJson({}).idsGuichesOcupados,
      isEmpty,
    );
    final info = InformacoesBasicasCaixaResponse.fromJson({
      'idsGuichesOcupados': ['g1'],
    });
    expect(info.idsGuichesOcupados, {'g1'});
  });

  for (final mobile in [false, true]) {
    for (final brilho in Brightness.values) {
      testWidgets(
        'bloqueia guichê ocupado e permite livre (mobile=$mobile, ${brilho.name})',
        (tester) async {
          String? escolhido;
          await tester.pumpWidget(
            MaterialApp(
              theme: ThemeData(brightness: brilho),
              home: Scaffold(
                body: Builder(
                  builder: (context) {
                    if (mobile) {
                      return TextButton(
                        onPressed: () async {
                          escolhido = await showSixMobileSelectionSheet<String>(
                            context: context,
                            title: 'Guichês',
                            selectedValue: null,
                            emptyTitle: 'Nenhum caixa',
                            options: const [
                              SixMobileSelectionOption(
                                value: '1',
                                title: 'Caixa 1 · Ocupado',
                                enabled: false,
                              ),
                              SixMobileSelectionOption(
                                value: '2',
                                title: 'Caixa 2',
                              ),
                            ],
                          );
                        },
                        child: const Text('Guichês'),
                      );
                    }
                    return SixWebSelectField(
                      label: 'Guichês',
                      value: '',
                      displayValue: 'Guichês',
                      showInlineLabel: false,
                      items: const ['1', '2'],
                      itemLabel:
                          (id) => id == '1' ? 'Caixa 1 · Ocupado' : 'Caixa 2',
                      itemEnabled: (id) => id != '1',
                      onSelected: (id) => escolhido = id,
                    );
                  },
                ),
              ),
            ),
          );
          await tester.tap(find.text('Guichês'));
          await tester.pumpAndSettle();
          await tester.tap(find.text('Caixa 1 · Ocupado'));
          await tester.pumpAndSettle();
          expect(escolhido, isNull);
          expect(find.text('Caixa 2'), findsOneWidget);
          await tester.tap(find.text('Caixa 2'));
          await tester.pumpAndSettle();
          expect(escolhido, '2');
        },
      );
    }
  }
}
