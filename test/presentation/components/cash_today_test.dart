import 'package:sixpos/data/services/regionalizacao/regionalizacao_api_client.dart';
import 'package:sixpos/domain/services/regionalizacao/regionalizacao_service.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:sixpos/data/models/cash_view.dart';
import 'package:sixpos/data/models/workspace_home_model.dart';
import 'package:sixpos/domain/services/workspace_home/workspace_home_service.dart';
import 'package:sixpos/presentation/components/mobile/cash_today_mobile.dart';
import 'package:sixpos/presentation/components/web/cash_today_web.dart';
import 'package:sixpos/providers/locale_settings_provider.dart';
import 'package:sixpos/providers/workspace_home_provider.dart';

final dashboard = <String, dynamic>{
  'sessions': [
    {
      'id': 'abc',
      'name': 'Caixa 03',
      'operator': 'Carlos',
      'opened': '2026-12-18T11:30:00Z',
      'minutes': 7500,
      'today': 20,
      'current': 40,
    },
    {
      'id': 'other',
      'name': 'Caixa 02',
      'operator': 'João',
      'closed': '2026-12-23T11:30:00Z',
      'today': 100,
    },
  ],
  'today': {
    'receipts': 120,
    'expenses': 20,
    'sales': 7,
    'reversed': 2,
    'reversals': 10,
    'entries': [
      {
        'session': 'abc',
        'kind': 'VENDA',
        'method': 'Pix',
        'amount': 120,
        'income': true,
      },
    ],
  },
  'current': {
    'receipts': 40,
    'expenses': 0,
    'sales': 2,
    'reversed': 0,
    'entries': [],
  },
  'drawer': {
    'expected': 70,
    'initial': 30,
    'received': 40,
    'supplies': 0,
    'withdrawals': 0,
    'payments': 0,
    'reversed': 0,
  },
  'alerts': [
    {'name': 'Caixa 03', 'code': 'age', 'minutes': 7500, 'severity': 3},
  ],
};

class FakeCash implements WorkspaceHomeService {
  @override
  Future<WorkspaceHomeModel> buscarHome() async => WorkspaceHomeModel.fromJson({
    'date': '2026-12-23',
    'timeZone': 'UTC',
    'cash': {'available': true, 'open': true, 'dashboard': dashboard},
  });
}

void main() {
  test('filtering a session preserves the physical balance', () {
    final today = CashView(dashboard, false);
    final current = CashView(dashboard, true);
    expect(today.groups('receipts'), {'Pix': 120});
    expect(today.registers, hasLength(2));
    expect(current.registers, hasLength(1));
    expect(current.metrics, isNot(contains('reversals')));
    expect(current.value('expected'), today.value('expected'));
    expect(CashView({}, false).metrics, isEmpty);
  });
  for (final mobile in [false, true]) {
    for (final brightness in Brightness.values) {
      testWidgets('Cash overview $mobile $brightness', (tester) async {
        tester.view.physicalSize = Size(mobile ? 360 : 1280, 950);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final provider = WorkspaceHomeProvider(service: FakeCash());
        addTearDown(provider.dispose);
        await provider.load();
        await tester.pumpWidget(
          ChangeNotifierProvider(
            create:
                (_) => LocaleSettingsProvider(
                  regionalizacaoService: RegionalizacaoService(
                    apiClient: HttpRegionalizacaoApiClient(),
                  ),
                ),
            child: MaterialApp(
              theme: ThemeData(brightness: brightness),
              locale: const Locale('pt'),
              supportedLocales: const [Locale('pt')],
              localizationsDelegates: GlobalMaterialLocalizations.delegates,
              home: Scaffold(
                body: SingleChildScrollView(
                  child: ListenableBuilder(
                    listenable: provider,
                    builder:
                        (_, __) =>
                            mobile
                                ? CashTodayMobile(provider: provider)
                                : CashTodayWeb(provider: provider),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        expect(find.text('Estornos (2)'), findsOneWidget);
        expect(find.text('1 aberto'), findsOneWidget);
        expect(find.textContaining('Carlos'), findsOneWidget);
        expect(find.textContaining('5 dias'), findsNWidgets(2));
        expect(find.text('Ver caixa'), findsOneWidget);
        final rights = [
          'receipts',
          'expenses',
          'expected',
          'sales',
          'reversals',
        ].map(
          (k) => tester.getRect(find.byKey(ValueKey('cash-value-$k'))).right,
        );
        for (final edge in rights) {
          expect(edge, closeTo(rights.first, 0.01));
        }
        await tester.tap(find.text('1 aberto'));
        await tester.pumpAndSettle();
        expect(find.textContaining('João'), findsOneWidget);
        await tester.tap(find.byType(CloseButton).last);
        await tester.pumpAndSettle();
        await tester.tap(find.text('Sessão atual'));
        await tester.pumpAndSettle();
        expect(find.text('Estornos (2)'), findsNothing);
        await tester.tap(find.text('Hoje'));
        await tester.pumpAndSettle();
        await tester.tap(
          find.byIcon(Icons.open_in_full_rounded).evaluate().isEmpty
              ? find.byIcon(Icons.open_in_full)
              : find.byIcon(Icons.open_in_full_rounded),
        );
        await tester.pumpAndSettle();
        expect(find.text('Visão geral do caixa'), findsOneWidget);
        await tester.tap(find.byIcon(Icons.visibility_outlined).last);
        await tester.pumpAndSettle();
        expect(provider.hidden, isTrue);
        expect(find.text('••••••'), findsWidgets);
        expect(find.textContaining('120,00'), findsNothing);
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox.shrink());
      });
    }
  }
}
