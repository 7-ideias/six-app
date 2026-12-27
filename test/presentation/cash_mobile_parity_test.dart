import 'package:sixpos/data/models/colaborador_convite_model.dart';
import 'package:sixpos/presentation/components/mobile/login_company_mobile_sheet.dart';
import 'package:sixpos/l10n/login_company_texts.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:sixpos/data/models/caixa_models.dart';
import 'package:sixpos/data/models/cash_view.dart';
import 'package:sixpos/data/models/workspace_home_model.dart';
import 'package:sixpos/l10n/six_i18n.dart';
import 'package:sixpos/presentation/components/mobile/cash_history_filters_mobile.dart';
import 'package:sixpos/presentation/components/mobile/cash_today_mobile.dart';
import 'package:sixpos/presentation/components/mobile/six_mobile_page_shell.dart';
import 'package:sixpos/providers/locale_settings_provider.dart';
import 'package:sixpos/providers/workspace_home_provider.dart';

class _Locale extends ChangeNotifier implements LocaleSettingsProvider {
  @override
  String formatCurrency(
    num value, {
    bool showCurrencyCode = false,
    bool showCurrencySymbol = true,
  }) => 'USD $value';
  @override
  String formatInteger(num value) => value.toString();
  @override
  String formatPercent(num value, {int decimalPlaces = 0}) => '$value%';
  @override
  DateTime instantInCompany(DateTime value) => value;
  @override
  String formatDateTime(DateTime value) => '10:30';
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _Home extends ChangeNotifier implements WorkspaceHomeProvider {
  @override
  bool hidden = false;
  @override
  bool sessionMode = false;
  @override
  String scope = 'A';
  @override
  bool get retired => false;
  @override
  bool get loading => false;
  @override
  bool get cashOnly => true;
  int reloads = 0;
  @override
  Future<void> reloadSection(WorkspaceHomeSection section) async {
    expect(section, WorkspaceHomeSection.cash);
    reloads++;
  }

  @override
  Future<void> refreshCash({bool staleOnly = false}) async {}
  @override
  Future<void> privacy() async {
    hidden = !hidden;
    notifyListeners();
  }

  @override
  void period(bool session) {
    sessionMode = session;
    notifyListeners();
  }

  void switchCompany() {
    scope = 'B';
    notifyListeners();
  }

  final periodData = <String, dynamic>{
    'receipts': 81,
    'sales': 1,
    'expenses': 12,
    'reversed': 1,
    'reversals': 7,
    'entries': [
      {
        'kind': 'VENDA',
        'income': true,
        'amount': 81,
        'description': 'Ticket 438',
        'method': 'Pix',
        'operator': 'Ana',
        'session': 'a',
        'id': '438',
        'note': 'Memo 438',
      },
      {
        'kind': 'SANGRIA',
        'income': false,
        'amount': 12,
        'method': 'Cash',
        'operator': 'Ana',
        'session': 'a',
        'id': '439',
        'cash': true,
      },
      {
        'kind': 'ESTORNO',
        'income': false,
        'amount': 7,
        'method': 'Pix',
        'operator': 'Ana',
        'session': 'a',
        'id': '440',
        'originalAt': '2025-04-01T10:30:00Z',
        'originalOperator': 'Leo',
      },
    ],
  };
  @override
  WorkspaceHomeBlock block(WorkspaceHomeSection section) => WorkspaceHomeBlock(
    updatedAt: DateTime.now(),
    data: WorkspaceHomeModel.fromJson({
      'cash': {
        'available': true,
        'dashboard': {
          'sessions': [
            {
              'name': 'Desk A',
              'operator': 'Ana',
              'id': 'a',
              'today': 81,
              'current': 95,
              'businessDays': 3,
            },
          ],
          'today': periodData,
          'current': {...periodData, 'receipts': 95},
          'alerts': [
            {'code': 'age', 'businessDays': 3, 'session': 'a', 'severity': 1},
          ],
          'closing': {
            'name': 'Old',
            'operator': 'Leo',
            'difference': 4,
            'expected': 23,
            'counted': 27,
          },
          'drawer': {'expected': 64, 'initial': 76, 'withdrawals': 12},
        },
      },
    }),
  );
  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  for (final platform in [TargetPlatform.android, TargetPlatform.iOS]) {
    for (final brightness in Brightness.values) {
      testWidgets(
        'Mandatory company selection on a short screen $platform $brightness',
        (tester) async {
          tester.view.physicalSize = const Size(320, 400);
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);
          final selected = <String>[];
          final companies = [
            for (final id in ['A', 'B'])
              EmpresaVinculoWebModel(
                idUnicoDaEmpresa: id,
                nomeFantasia: 'Comércio de assistência técnica e serviços $id',
                papel: id == 'A' ? 'ADMINISTRADOR' : 'COLABORADOR',
                status: 'ATIVO',
                permissoes: const [],
              ),
          ];
          await tester.pumpWidget(
            MaterialApp(
              theme: ThemeData(platform: platform, brightness: brightness),
              home: Scaffold(
                body: Builder(
                  builder:
                      (context) => TextButton(
                        onPressed:
                            () => showLoginCompanyMobileSheet(
                              context,
                              load: () async => companies,
                              select: (id) async {
                                selected.add(id);
                              },
                            ),
                        child: const Text('Login'),
                      ),
                ),
              ),
            ),
          );
          await tester.tap(find.text('Login'));
          await tester.pumpAndSettle();
          await tester.binding.handlePopRoute();
          await tester.pumpAndSettle();
          final button = find.byType(FilledButton);
          expect(tester.widget<FilledButton>(button).onPressed, isNull);
          final texts = LoginCompanyTexts(tester.element(button));
          expect(find.text(texts.role('ADMINISTRADOR')), findsOneWidget);
          expect(find.text(texts.role('COLABORADOR')), findsOneWidget);
          final second = find.text(companies.last.nomeFantasia);
          await tester.ensureVisible(second);
          await tester.tap(second);
          await tester.pumpAndSettle();
          expect(find.byIcon(Icons.check_circle_rounded), findsOneWidget);
          expect(selected, isEmpty);
          await tester.tap(button);
          await tester.pumpAndSettle();
          expect(selected, ['B']);
          expect(tester.takeException(), isNull);
        },
      );
      testWidgets(
        'Cash details, privacy and session isolation $platform $brightness',
        (tester) async {
          tester.view.physicalSize = const Size(360, 740);
          tester.view.devicePixelRatio = 1;
          addTearDown(tester.view.resetPhysicalSize);
          addTearDown(tester.view.resetDevicePixelRatio);
          final home = _Home();
          final locale = _Locale();
          var today = 0;
          await tester.pumpWidget(
            ChangeNotifierProvider<LocaleSettingsProvider>.value(
              value: locale,
              child: MaterialApp(
                theme: ThemeData(platform: platform, brightness: brightness),
                home: Scaffold(
                  body: SingleChildScrollView(
                    child: ListenableBuilder(
                      listenable: home,
                      builder:
                          (context, _) => CashTodayMobile(
                            provider: home,
                            onToday: () {
                              today++;
                            },
                            onOpen: () {},
                          ),
                    ),
                  ),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          final ctx = tester.element(find.byType(CashTodayMobile));
          String t(String k) => ctx.t('cashDay.$k');
          Future<void> tap(Finder f) async {
            if (f.hitTestable().evaluate().isEmpty)
              await Scrollable.ensureVisible(tester.element(f), alignment: .5);
            await tester.pumpAndSettle();
            await tester.tap(f);
            await tester.pumpAndSettle();
            expect(tester.takeException(), isNull);
          }

          await tap(find.byIcon(Icons.open_in_full));
          expect(find.byType(SixMobilePageShell), findsOneWidget);
          await tap(find.text(t('current')));
          expect(find.text('USD 95'), findsWidgets);
          await tap(find.text(t('today')));
          for (final k in ['receipts', 'sales', 'expenses', 'reversals']) {
            await tap(find.byKey(ValueKey('cash-value-$k')));
            await tap(find.byIcon(Icons.refresh).last);
            if (k == 'receipts') {
              await tap(find.text('Pix').last);
              expect(find.textContaining('Ticket 438').last, findsOneWidget);
              await tap(find.textContaining('Ticket 438').last);
              expect(find.text('Memo 438'), findsOneWidget);
              await tap(find.byIcon(Icons.visibility_outlined).last);
              expect(find.textContaining('Ticket 438'), findsNothing);
              expect(find.text('Memo 438'), findsNothing);
              await tap(find.byIcon(Icons.visibility_off_outlined).last);
              await tap(find.byType(CloseButton).last);
            }
            await tap(find.byType(CloseButton).last);
          }
          expect(home.reloads, 4);
          await tap(find.text(t('check')));
          expect(find.textContaining('Desk A ·'), findsWidgets);
          await tap(find.byType(CloseButton).last);
          await tap(find.text('Desk A · Ana'));
          expect(find.textContaining('Ticket 438'), findsWidgets);
          await tap(find.byType(CloseButton).last);
          await tester.scrollUntilVisible(
            find.text(t('calculation')),
            250,
            scrollable: find.byType(Scrollable).first,
          );
          await tester.pumpAndSettle();
          for (final k in CashView.components) {
            expect(find.text(t(k)), findsWidgets);
          }
          await tap(find.text(t('calculation')));
          await tap(find.text(t('withdrawals')).last);
          expect(find.textContaining('USD 12'), findsWidgets);
          await tap(find.byType(CloseButton).last);
          await tap(find.byType(CloseButton).last);
          await tap(find.textContaining('Old · Leo').first);
          expect(find.text('USD 27'), findsWidgets);
          await tap(find.byType(CloseButton).last);
          await tap(find.byType(BackButton));
          await tap(find.byKey(const ValueKey('cash-value-receipts')));
          await tap(
            find
                .text(
                  '${ctx.t("caixa.operacoes.mobile.title")} · ${t("today")}',
                )
                .last,
          );
          expect(today, 1);
          await tap(find.byKey(const ValueKey('cash-value-receipts')));
          home.switchCompany();
          await tester.pumpAndSettle();
          expect(find.textContaining('Ticket 438'), findsNothing);
          await tester.pumpWidget(const SizedBox.shrink());
          home.dispose();
          locale.dispose();
        },
      );
    }
  }
  testWidgets(
    'Cash filters preserve API codes and distinguish dismissal from all',
    (tester) async {
      final rows = [
        for (final incoming in [true, false])
          MovimentoCaixa.fromJson({
            'natureza': incoming ? 'ENTRADA' : 'SAIDA',
            'status': incoming ? 'CONCLUIDA' : 'CANCELADA',
            'tipoMovimento': incoming ? 'VENDA' : 'SANGRIA',
            'codigoTipoRecebimento': incoming ? 'PIX' : '',
            'descricaoTipoRecebimento': incoming ? 'Pix' : 'Dinheiro',
          }),
      ];
      String method(MovimentoCaixa r) => r.descricaoTipoRecebimento;
      final values = <CashHistoryField, String>{};
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: StatefulBuilder(
              builder:
                  (_, set) => CashHistoryFiltersMobile(
                    rows: rows,
                    filters: values,
                    enabled: true,
                    methodLabel: method,
                    label: (field, row) => field.code(row, method),
                    onChanged:
                        (field, value) => set(() {
                          if (value == null) {
                            values.remove(field);
                          } else {
                            values[field] = value;
                          }
                        }),
                  ),
            ),
          ),
        ),
      );
      for (final field in CashHistoryField.values) {
        final trigger = find.byKey(ValueKey('cash-filter-${field.name}'));
        await tester.tap(trigger);
        await tester.pumpAndSettle();
        await tester.tap(find.text(field.code(rows.first, method)).last);
        await tester.pumpAndSettle();
      }
      expect(values, {
        CashHistoryField.nature: 'entrada',
        CashHistoryField.status: 'concluida',
        CashHistoryField.operation: 'venda',
        CashHistoryField.method: 'codigo:pix',
      });
      expect(
        CashHistoryField.method.code(rows.last, method),
        'descricao:dinheiro',
      );
      final trigger = find.byKey(const ValueKey('cash-filter-method'));
      await tester.tap(trigger);
      await tester.pumpAndSettle();
      await tester.binding.handlePopRoute();
      await tester.pumpAndSettle();
      expect(values[CashHistoryField.method], 'codigo:pix');
      await tester.tap(trigger);
      await tester.pumpAndSettle();
      await tester.tap(find.text(tester.element(trigger).t('common.all')).last);
      await tester.pumpAndSettle();
      expect(values.containsKey(CashHistoryField.method), isFalse);
    },
  );
}
