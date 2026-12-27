import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sixpos/data/models/colaborador_convite_model.dart';
import 'package:sixpos/domain/services/usuario/login_company_notice.dart';
import 'package:sixpos/presentation/components/login_company_web_dialog.dart';
import 'package:sixpos/presentation/components/login_company_logo.dart';
import 'package:sixpos/presentation/components/web/web_commerce_selector.dart';
import 'package:sixpos/presentation/components/web/six_web_select_field.dart';
import 'package:sixpos/presentation/components/mobile/login_company_mobile_sheet.dart';

EmpresaVinculoWebModel company(String id, String name, String role,
    {String status = 'ATIVO'}) {
  return EmpresaVinculoWebModel(
    idUnicoDaEmpresa: id,
    nomeFantasia: name,
    papel: role,
    status: status,
    permissoes: const [],
  );
}

void main() {
  const logo = 'data:image/png;base64,iVBORw0KGgoAAAANSUhEUgAAAAQAAAAECAIAAAAmkwkpAAAAFElEQVR4nGM0SpnGAANMDEgANwcAOzgBNNLZ8HoAAAAASUVORK5CYII=';
  final a = EmpresaVinculoWebModel.fromJson({
    'idUnicoDaEmpresa': 'a', 'nomeFantasia': 'Michelli', 'papel': 'ADMINISTRADOR',
    'status': 'ATIVO', 'logoMiniatura': logo,
  });
  final b = company('b', 'Oficina', 'COLABORADOR');
  final companies = companiesForLoginNotice(const [], [
    b, a, a,
    company(' ', 'Inválido', 'ADMINISTRADOR'),
    company('c', 'Convite', 'COLABORADOR', status: 'PENDENTE'),
    company('d', 'Antiga', 'ADMINISTRADOR', status: 'INATIVO'),
  ]);
  test('counts distinct active memberships and preserves each role', () {
    expect(companies, [a, b]);
  });
  test('keeps both login IDs when membership details are incomplete', () {
    final rows = companiesForLoginNotice(['a', 'b', ' a ', ''], [a]);
    expect(rows.map((row) => row.idUnicoDaEmpresa), unorderedEquals(['a', 'b']));
    expect(rows.singleWhere((row) => row.idUnicoDaEmpresa == 'a'), a);
    expect(rows.singleWhere((row) => row.idUnicoDaEmpresa == 'b').papel, isEmpty);
    expect(companiesForLoginNotice(['a', 'b'], []).length, 2);
  });
  testWidgets('cancel initial web choice before selecting a commerce', (tester) async {
    bool? result;
    await tester.pumpWidget(MaterialApp(home: Scaffold(body: Builder(
      builder: (context) => TextButton(child: const Text('Login'), onPressed: () async {
        result = await showLoginCompanyWebDialog(context, load: () async => companies,
          select: (_) async => fail('Cancel must not select a commerce'));
      }),
    ))));
    await tester.tap(find.text('Login'));
    await tester.pumpAndSettle();
    await tester.tap(find.byType(TextButton).last);
    await tester.pumpAndSettle();
    expect(result, isFalse);
  });
  for (final brightness in Brightness.values) {
    testWidgets('compact web login shows the selected business: $brightness', (tester) async {
      tester.view.physicalSize = const Size(340, 480);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final longName = 'Assistência Técnica de Celulares e Computadores do Centro';
      final selected = <String>[];
      await tester.pumpWidget(MaterialApp(
        theme: ThemeData(brightness: brightness),
        home: Scaffold(body: Builder(builder: (context) => TextButton(
          onPressed: () => showLoginCompanyWebDialog(context,
              load: () async => [company('a', longName, 'ADMINISTRADOR'), b],
              select: (id) async { selected.add(id); }),
          child: const Text('Login'),
        ))),
      ));
      await tester.tap(find.text('Login'));
      await tester.pumpAndSettle();
      expect(find.byType(BackdropFilter), findsWidgets);
      expect(find.byIcon(Icons.check_circle_rounded), findsNothing);
      await tester.ensureVisible(find.text(longName));
      await tester.tap(find.text(longName));
      await tester.pumpAndSettle();
      expect(find.byIcon(Icons.check_circle_rounded), findsOneWidget);
      expect(selected, isEmpty);
      await tester.ensureVisible(find.text('Continue'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();
      expect(selected, ['a']);
      expect(tester.takeException(), isNull);
    });
    testWidgets('header only switches between owned businesses: $brightness', (tester) async {
      final c = company('c', 'Central', 'ADMINISTRADOR');
      final selected = <String>[];
      Future<void> render(String id, List<EmpresaVinculoWebModel> links, {bool admin = true}) =>
          tester.pumpWidget(MaterialApp(theme: ThemeData(brightness: brightness),
            home: Scaffold(body: Builder(builder: (context) => buildWebCommerceSelector(
              context: context, id: id, administrator: admin, memberships: links,
              enabled: true, onSelected: selected.add,
            ) ?? const Text('Fixed')))));
      await render('a', [a, b]);
      expect(find.text('Fixed'), findsOneWidget);
      await render('b', [a, b, c], admin: false);
      expect(find.text('Fixed'), findsOneWidget);
      await render('a', [a, b, c]);
      expect(tester.getSize(find.byType(SixWebSelectField)), const Size(200, 36));
      await tester.tap(find.text('Michelli'));
      await tester.pumpAndSettle();
      expect(find.text('Oficina'), findsNothing);
      await tester.tap(find.text('Central'));
      await tester.pumpAndSettle();
      expect(selected, ['c']);
    });
    testWidgets('web switch profile can cancel or change commerce: $brightness', (tester) async {
      final selected = <String>[];
      await tester.pumpWidget(MaterialApp(
        theme: ThemeData(brightness: brightness),
        home: Scaffold(body: Builder(builder: (context) => TextButton(
          onPressed: () => showLoginCompanyWebDialog(context, currentId: 'a',
              load: () async => companies, select: (id) async { selected.add(id); }),
          child: const Text('Switch profile'),
        ))),
      ));
      await tester.tap(find.text('Switch profile'));
      await tester.pumpAndSettle();
      expect(tester.widget<ListTile>(find.widgetWithText(ListTile, 'Michelli')).selected, isTrue);
      expect(tester.widget<FilledButton>(find.widgetWithText(FilledButton, 'Continue')).onPressed, isNull);
      await tester.tap(find.byType(TextButton).last);
      await tester.pumpAndSettle();
      expect(selected, isEmpty);
      await tester.tap(find.text('Switch profile'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Oficina'));
      await tester.pump();
      await tester.tap(find.text('Continue'));
      await tester.pumpAndSettle();
      expect(selected, ['b']);
    });
  }
  for (final mobile in [false, true]) {
    for (final brightness in Brightness.values) {
      testWidgets('login notice mobile=$mobile brightness=$brightness', (tester) async {
        List<EmpresaVinculoWebModel> offered = [];
        final selected = <String>[];
        await tester.pumpWidget(MaterialApp(
          theme: ThemeData(brightness: brightness),
          home: Scaffold(body: Builder(builder: (context) {
            return TextButton(
              child: const Text('Login'),
              onPressed: () {
                final show = mobile ? showLoginCompanyMobileSheet : showLoginCompanyWebDialog;
                show(context, load: () async => offered, select: (id) async { selected.add(id); });
              },
            );
          })),
        ));
        for (final count in [0, 1, 2]) {
          offered = companies.take(count).toList();
          await tester.tap(find.text('Login'));
          await tester.pumpAndSettle();
          if (count < 2) {
            expect(find.text('Continue'), findsNothing);
            continue;
          }
          expect(find.text('We found 2 businesses in your account'), findsOneWidget);
          for (final entry in {'Michelli': 'Administrator', 'Oficina': 'Staff member'}.entries) {
            expect(find.widgetWithText(ListTile, entry.key), findsOneWidget);
            expect(find.descendant(
              of: find.widgetWithText(ListTile, entry.key),
              matching: find.text(entry.value),
            ), findsOneWidget);
          }
          expect(tester.widgetList<LoginCompanyLogo>(find.byType(LoginCompanyLogo)).map((w) => w.image), [logo, null]);
          expect(tester.widget<FilledButton>(find.widgetWithText(FilledButton, 'Continue')).onPressed, isNull);
          expect(selected, ['a']); // Only the earlier single-business login.
          await tester.tap(find.text('Oficina'));
          await tester.pump();
          expect(selected, ['a']);
          await tester.tap(find.text('Continue'));
          await tester.pumpAndSettle();
          expect(find.text('Login'), findsOneWidget);
          expect(selected, ['a', 'b']);
        }

        offered = [...companies, company('c', 'Central', 'COLABORADOR')];
        await tester.tap(find.text('Login'));
        await tester.pumpAndSettle();
        expect(find.text('Michelli'), findsNothing);
        expect(tester.widget<FilledButton>(find.widgetWithText(FilledButton, 'Continue')).onPressed, isNull);
        await tester.tap(find.text('Select a business'));
        await tester.pumpAndSettle();
        expect(find.byWidgetPredicate((w) => w is LoginCompanyLogo && w.image == logo), findsOneWidget);
        await tester.tap(find.text(mobile ? 'Michelli' : 'Michelli · Administrator'));
        await tester.pumpAndSettle();
        expect(find.byWidgetPredicate((w) => w is LoginCompanyLogo && w.image == logo), findsOneWidget);
        expect(selected, ['a', 'b']);
        await tester.tap(find.text('Continue'));
        await tester.pumpAndSettle();
        expect(selected, ['a', 'b', 'a']);
      });
    }
  }
}
