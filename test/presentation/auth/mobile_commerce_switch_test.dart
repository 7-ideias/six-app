import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:sixpos/presentation/components/mobile/mobile_commerce_switch.dart';
import 'package:sixpos/providers/colaborador_autorizacoes_provider.dart';
import 'package:sixpos/providers/produtos_list_provider.dart';

class _Admin extends ColaboradorAutorizacoesProvider {
  @override
  bool get ehAdministrador => true;
  @override
  String get empresaIdCarregada => 'a';
}

Membership company(String id, {bool admin = true, bool active = true}) =>
    Membership(
      idUnicoDaEmpresa: id,
      nomeFantasia: 'Shop $id',
      papel: admin ? 'ADMINISTRADOR' : 'COLABORADOR',
      status: active ? 'ATIVO' : 'INATIVO',
      permissoes: const [],
    );

void main() {
  test('only multiple active owned businesses enable the shortcut', () async {
    final rows = [company('a'), company('a'), company('b', active: false)];
    final model = MobileMemberships(load: () async => rows);
    await model.refresh();
    expect(model.canSwitchProfile('a'), isFalse);
    rows.add(company('c', admin: false));
    await model.refresh();
    expect(model.canSwitchProfile('a'), isTrue);
    expect(model.choices('a', admin: true, profiles: false), isEmpty);
    rows.add(company('d'));
    await model.refresh();
    expect(model.choices('a', admin: true, profiles: false), hasLength(2));
    expect(model.choices('c', admin: false, profiles: false), isEmpty);
    expect(model.choices('c', admin: false, profiles: true), hasLength(3));
    expect(model.canSwitchProfile('b'), isFalse);
    model.dispose();
  });

  test('old catalog response cannot refill a cleared session', () async {
    final request = Completer<List<String>>();
    final products = ProdutosListProvider<String>(
      fetchFunction: (_) => request.future,
    );
    final load = products.carregar();
    products.clear();
    request.complete(['old']);
    await load;
    expect(products.listaDeProdutos, isEmpty);
    expect(products.isLoading, isFalse);
  });

  for (final brightness in Brightness.values) {
    testWidgets('mobile shortcut, confirmation and cancel $brightness', (
      tester,
    ) async {
      final model = MobileMemberships(
        load:
            () async => [
              company('a'),
              company('b'),
              company('c', admin: false),
            ],
      );
      await model.refresh();
      await tester.pumpWidget(
        MultiProvider(
          providers: [
            ChangeNotifierProvider(create: (_) => model),
            ChangeNotifierProvider<ColaboradorAutorizacoesProvider>(
              create: (_) => _Admin(),
            ),
          ],
          child: MaterialApp(
            theme: ThemeData(brightness: brightness),
            home: Scaffold(
              appBar: AppBar(
                title: const MobileCommerceTitle(fallback: 'Home'),
              ),
              body: Builder(
                builder:
                    (context) => TextButton(
                      onPressed:
                          () => showCommerceSwitch(
                            context,
                            model,
                            profiles: true,
                          ),
                      child: const Text('Profiles'),
                    ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Shop a'));
      await tester.pumpAndSettle();
      expect(find.text('Shop c'), findsNothing);
      expect(find.text('Shop b'), findsOneWidget);
      await tester.tap(find.text('Shop b'));
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsOneWidget);
      await tester.tap(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.byType(TextButton),
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text('Shop a'), findsOneWidget);
      await tester.tap(find.text('Profiles'));
      await tester.pumpAndSettle();
      expect(find.text('Shop c'), findsOneWidget);
      await tester.tap(find.text('Shop a').last);
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsNothing);
    });
  }
}
