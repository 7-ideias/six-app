import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:sixpos/providers/locale_settings_provider.dart';
import 'package:sixpos/core/services/admin_portal_service.dart';
import 'package:sixpos/data/models/billing_access.dart';
import 'package:sixpos/data/services/billing_access_api.dart';
import 'package:sixpos/l10n/directory_text.dart';
import 'package:sixpos/presentation/controllers/sixo_directory.dart';
import 'package:sixpos/presentation/components/directory_controls.dart';
import 'package:sixpos/presentation/components/directory_access.dart';
import 'package:sixpos/presentation/components/web/admin_accounts_table.dart';
import 'package:sixpos/presentation/components/web/directory_table.dart';
import 'package:sixpos/presentation/components/mobile/admin_account_card.dart';

class _Locale extends ChangeNotifier implements LocaleSettingsProvider {
  @override
  String formatDate(DateTime value) => value.toIso8601String().split('T').first;
  @override
  String get timeZone => 'America/Sao_Paulo';
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Api implements BillingAccessApi {
  final changes = <(String, int, bool, String)>[];
  @override
  Future<BillingAccess> release(
    BillingAccess current,
    bool enabled,
    String reason,
  ) async {
    changes.add((current.companyId, current.version, enabled, reason));
    return current;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

final mixed = DirectoryUser.fromJson({
  'nome': 'Ana',
  'email': 'ana@example.com',
  'contas': {
    'colaboradores': 1,
    'admins': [
      {'id': 'a', 'nome': 'Loja Centro', 'manual': true, 'versao': 9},
      {
        'id': 'b',
        'nome': 'Loja Norte',
        'pago': true,
        'vencimento': '2099-01-01T12:00:00Z',
        'manual': true,
        'manualAte': '2099-02-01T12:00:00Z',
      },
    ],
  },
});
final staff = DirectoryUser.fromJson({
  'nome': 'Carlos',
  'contas': {'colaboradores': 10, 'admins': []},
});
Widget wrap(Widget child, {bool dark = false}) =>
    ChangeNotifierProvider<LocaleSettingsProvider>(
      create: (_) => _Locale(),
      child: MaterialApp(
        theme: dark ? ThemeData.dark() : ThemeData.light(),
        home: Scaffold(body: child),
      ),
    );
void main() {
  test('contas mistas e filtros independentes', () {
    final d = SixoDirectory();
    expect(mixed.value('total'), 3);
    expect(mixed.indefiniteCount, 1);
    expect(mixed.paidCount, 1);
    expect(mixed.unpaidCount, 1);
    expect(staff.matches('unpaid'), false);
    for (final k in ['mixed', 'paid', 'unpaid', 'manual', 'admin']) {
      d.toggle(k);
      expect(d.results([staff, mixed], ' NORTE '), [mixed]);
    }
    d.toggle('all');
    d.toggle('admin');
    d.toggle('other');
    expect(d.results([mixed, staff], ''), [staff]);
    d.toggle('all');
    d.order('total');
    expect(d.results([staff, mixed], ''), [mixed, staff]);
    d.order('total');
    expect(d.results([staff, mixed], ''), [staff, mixed]);
    d.columns({'email', 'invalid'});
    expect(d.visible, {'name', 'email'});
    expect(d.sort, 'name');
    for (final key in {...fields, ...facets, ...directoryWords.keys}) {
      expect(directoryWords[key], hasLength(3));
    }
  });
  test('teste e pagamento evitam bloqueio até o instante de expiração', () {
    final instant = DateTime.utc(2027);
    for (final field in ['testeAte', 'vencimento']) {
      final a = AdminCommerce.fromJson({
        'id': 'a',
        'nome': 'A',
        field: instant.toIso8601String(),
      });
      expect(a.wouldBlock(instant), true);
      expect(a.wouldBlock(instant.subtract(const Duration(seconds: 1))), false);
    }
  });
  for (final dark in [true, false]) {
    testWidgets('cartões, filtros e tabelas em tema escuro=$dark', (
      tester,
    ) async {
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.binding.setSurfaceSize(const Size(360, 800));
      final d = SixoDirectory();
      await tester.pumpWidget(
        wrap(
          ListView(
            children: [
              DirectoryFilters(d, [mixed], () {}),
              for (final a in mixed.admins) AdminAccountCard(a, () async {}),
            ],
          ),
          dark: dark,
        ),
      );
      expect(find.text('Loja Centro'), findsOneWidget);
      expect(tester.takeException(), isNull);
      await tester.binding.setSurfaceSize(const Size(1440, 900));
      await tester.pumpWidget(
        wrap(
          Column(
            children: [
              AdminAccountsTable(mixed.admins, () async {}),
              Expanded(child: DirectoryTable([mixed, staff], d, (_) {}, () {})),
            ],
          ),
          dark: dark,
        ),
      );
      expect(find.text('Loja Norte'), findsOneWidget);
      expect(find.text('Ana'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  }
  testWidgets(
    'revogação que bloqueia exige confirmação e envia a versão sem motivo',
    (tester) async {
      final api = _Api();
      await tester.pumpWidget(
        wrap(AccessToggle(mixed.admins.first, () async {}, api: api)),
      );
      await tester.tap(find.byType(Switch));
      await tester.pumpAndSettle();
      expect(find.byType(AlertDialog), findsOneWidget);
      await tester.tap(find.byType(TextButton));
      await tester.pumpAndSettle();
      expect(api.changes, isEmpty);
      await tester.tap(find.byType(Switch));
      await tester.pumpAndSettle();
      await tester.tap(find.byType(FilledButton));
      await tester.pumpAndSettle();
      expect(api.changes, [('a', 9, false, '')]);
    },
  );

  testWidgets(
    'libera sem motivo e revoga sem confirmação se o plano continua válido',
    (tester) async {
      final api = _Api();
      for (final manual in [false, true]) {
        final account = AdminCommerce.fromJson({
          'id': 'loja',
          'nome': 'Loja',
          'versao': manual ? 1 : 0,
          'manual': manual,
          'pago': true,
          'vencimento': '2099-01-01T12:00:00Z',
        });
        await tester.pumpWidget(
          wrap(AccessToggle(account, () async {}, api: api)),
        );
        await tester.tap(find.byType(Switch));
        await tester.pumpAndSettle();
        expect(find.byType(AlertDialog), findsNothing);
      }
      expect(api.changes, [('loja', 0, true, ''), ('loja', 1, false, '')]);
    },
  );
}
