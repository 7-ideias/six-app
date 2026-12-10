import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sixpos/data/models/colaborador_convite_model.dart';
import 'package:sixpos/domain/services/usuario/login_company_notice.dart';
import 'package:sixpos/presentation/components/login_company_web_dialog.dart';
import 'package:sixpos/presentation/components/login_company_logo.dart';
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
