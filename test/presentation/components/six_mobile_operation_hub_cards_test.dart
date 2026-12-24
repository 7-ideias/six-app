import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sixpos/presentation/screens/opcoes_venda_mobile_screen.dart';
import 'package:sixpos/providers/colaborador_autorizacoes_provider.dart';

import '../../support/pdv_permissoes_teste.dart';

void main() {
  for (final brightness in Brightness.values) {
    testWidgets(
      'menu de vendas respeita permissões independentes em $brightness',
      (tester) async {
        SharedPreferences.setMockInitialValues({});
        for (final receber in [true, false]) {
          for (final consultar in [true, false]) {
            await tester.pumpWidget(
              ChangeNotifierProvider<ColaboradorAutorizacoesProvider>(
                key: ValueKey((receber, consultar)),
                create:
                    (_) => PermissoesPdvTeste(
                      receber: receber,
                      consultar: consultar,
                    ),
                child: MaterialApp(
                  theme: ThemeData(brightness: brightness),
                  home: const OpcoesVendaMobileScreen(),
                ),
              ),
            );
            await tester.pump();
            await tester.pump(const Duration(milliseconds: 700));
            Finder card(String action) =>
                find.byKey(ValueKey('nova-venda-action-$action'));
            expect(card('new-sale'), findsOneWidget);
            expect(card('receive'), receber ? findsOneWidget : findsNothing);
            expect(card('history'), consultar ? findsOneWidget : findsNothing);
            expect(tester.takeException(), isNull);
          }
        }
      },
    );
  }
}
