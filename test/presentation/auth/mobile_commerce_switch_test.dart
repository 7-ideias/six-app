import 'package:sixpos/presentation/screens/mobile_main_shell.dart';
import 'package:sixpos/providers/onboarding_inicial_provider.dart';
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

Widget profileAction(MobileMemberships model) => Builder(
  builder:
      (context) => TextButton(
        onPressed: () => showCommerceSwitch(context, model),
        child: const Text('Profiles'),
      ),
);

void main() {
  test('profile switch includes all active roles once', () async {
    final rows = [company('a'), company('a'), company('b', active: false)];
    final model = MobileMemberships(load: () async => rows);
    await model.refresh();
    expect(model.canSwitchProfile('a'), isFalse);
    rows.add(company('c', admin: false));
    await model.refresh();
    expect(model.canSwitchProfile('a'), isTrue);
    rows.add(company('d'));
    await model.refresh();
    expect(model.choices('c'), hasLength(3));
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

  testWidgets('retained tabs do not duplicate snackbar heroes on navigation', (
    tester,
  ) async {
    final navigator = GlobalKey<NavigatorState>();
    await tester.pumpWidget(
      MaterialApp(
        navigatorKey: navigator,
        home: const MobileTabStack(
          selected: 1,
          pages: [
            Scaffold(body: Text('Inactive')),
            Scaffold(body: Text('Visible')),
          ],
        ),
      ),
    );
    ScaffoldMessenger.of(
      tester.element(find.text('Visible')),
    ).showSnackBar(const SnackBar(content: Text('Switch failed')));
    await tester.pump(const Duration(milliseconds: 300));
    navigator.currentState!.push(
      MaterialPageRoute<void>(builder: (_) => const Scaffold()),
    );
    await tester.pumpAndSettle();
    expect(tester.takeException(), isNull);
  });

  for (final brightness in Brightness.values) {
    testWidgets(
      'revoked membership reports a single error and keeps current tab $brightness',
      (tester) async {
        var active = true;
        final model = MobileMemberships(
          load: () async => [company('a'), company('b', active: active)],
        );
        await model.refresh();
        await tester.pumpWidget(
          MultiProvider(
            providers: [
              ChangeNotifierProvider(create: (_) => model),
              ChangeNotifierProvider(
                create: (_) => OnboardingInicialProvider(),
              ),
              ChangeNotifierProvider<ColaboradorAutorizacoesProvider>(
                create: (_) => _Admin(),
              ),
            ],
            child: MaterialApp(
              theme: ThemeData(brightness: brightness),
              home: MobileTabStack(
                selected: 0,
                pages: [
                  Scaffold(body: profileAction(model)),
                  Scaffold(body: Text('Inactive')),
                ],
              ),
            ),
          ),
        );
        await tester.tap(find.text('Profiles'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('Shop b'));
        await tester.pumpAndSettle();
        active = false;
        await tester.tap(find.byType(FilledButton));
        await tester.pumpAndSettle();
        expect(find.byType(SnackBar, skipOffstage: false), findsNothing);
        expect(find.byType(AlertDialog), findsOneWidget);
        await tester.tap(
          find.descendant(
            of: find.byType(AlertDialog),
            matching: find.byType(TextButton),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Profiles'), findsOneWidget);
        expect(find.byType(AlertDialog), findsNothing);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets('profile switch, confirmation and cancel $brightness', (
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
            home: Scaffold(body: profileAction(model)),
          ),
        ),
      );
      await tester.tap(find.text('Profiles'));
      await tester.pumpAndSettle();
      expect(find.text('Shop c'), findsOneWidget);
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
      expect(find.text('Profiles'), findsOneWidget);
      await tester.tap(find.text('Profiles'));
      await tester.pumpAndSettle();
      expect(find.text('Shop c'), findsOneWidget);
      await tester.tap(find.text('Shop a').last);
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsNothing);

      // A notification already identifies its target. Only confirm the switch.
      final context = tester.element(find.text('Profiles'));
      final pending = showCommerceSwitch(context, model, pushTarget: 'b');
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsOneWidget);
      expect(find.textContaining('Shop b'), findsOneWidget);
      await tester.tap(
        find.descendant(
          of: find.byType(AlertDialog),
          matching: find.byType(TextButton),
        ),
      );
      await tester.pumpAndSettle();
      await pending;
      expect(find.text('Profiles'), findsOneWidget);
      if (!context.mounted) fail('Missing profile');
      await showCommerceSwitch(context, model, pushTarget: 'revoked');
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsNothing);
    });
  }
}
