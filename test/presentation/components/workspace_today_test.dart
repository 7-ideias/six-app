import 'dart:async';
import 'package:sixpos/presentation/components/today_actions.dart';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:provider/provider.dart';
import 'package:sixpos/data/models/operational_procedure_persistence_models.dart';
import 'package:sixpos/data/models/workspace_home_model.dart';
import 'package:sixpos/data/services/regionalizacao/regionalizacao_api_client.dart';
import 'package:sixpos/domain/services/regionalizacao/regionalizacao_service.dart';
import 'package:sixpos/domain/services/workspace_home/workspace_home_service.dart';
import 'package:sixpos/presentation/components/mobile/workspace_today_mobile.dart';
import 'package:sixpos/presentation/components/web/workspace_today_web.dart';
import 'package:sixpos/providers/locale_settings_provider.dart';
import 'package:sixpos/providers/workspace_home_provider.dart';

void main() {
  for (final mobile in [true, false]) {
    for (final brightness in Brightness.values) {
      for (final scale in [1.0, 2.0]) {
        testWidgets(
          '${mobile ? 'mobile' : 'web'} $brightness text scale $scale',
          (tester) async {
            tester.view.physicalSize = Size(mobile ? 360 : 1280, 1100);
            tester.view.devicePixelRatio = 1;
            addTearDown(tester.view.resetPhysicalSize);
            addTearDown(tester.view.resetDevicePixelRatio);
            final opened = <String>[];
            final service = _HomeService();
            final provider = _TodayProvider(service);
            final locale = LocaleSettingsProvider(
              regionalizacaoService: RegionalizacaoService(
                apiClient: HttpRegionalizacaoApiClient(),
              ),
            );
            addTearDown(provider.dispose);
            addTearDown(locale.dispose);
            await provider.load();
            await tester.pumpWidget(
              ChangeNotifierProvider.value(
                value: locale,
                child: MaterialApp(
                  theme: ThemeData(brightness: brightness),
                  locale: const Locale('pt', 'BR'),
                  supportedLocales: const [Locale('pt', 'BR')],
                  localizationsDelegates: GlobalMaterialLocalizations.delegates,
                  home: Builder(
                    builder:
                        (context) => MediaQuery(
                          data: MediaQuery.of(context).copyWith(
                            textScaler: TextScaler.linear(scale),
                            disableAnimations: true,
                          ),
                          child: Scaffold(
                            body: SingleChildScrollView(
                              child: Padding(
                                padding: const EdgeInsets.all(16),
                                child:
                                    mobile
                                        ? WorkspaceTodayMobile(
                                          provider: provider,
                                          companyName: 'Oficina Michelli',
                                          onMetric:
                                              (section, key) => opened.add(key),
                                          onOpen: (_) {},
                                          onSale: () {},
                                          onService: () {},
                                          onReceive: () {},
                                        )
                                        : WorkspaceTodayWeb(
                                          provider: provider,
                                          companyName: 'Oficina Michelli',
                                          onMetric:
                                              (section, key) => opened.add(key),
                                          onOpen: (_) {},
                                        ),
                              ),
                            ),
                          ),
                        ),
                  ),
                ),
              ),
            );
            await tester.pumpAndSettle();
            expect(find.text('Meu dia'), findsOneWidget);
            final order = tester
                .widgetList<Widget>(
                  find.byWidgetPredicate(
                    (w) => w.key is ValueKey<WorkspaceHomeSection>,
                  ),
                )
                .map((w) => (w.key as ValueKey<WorkspaceHomeSection>).value);
            expect(order, [
              WorkspaceHomeSection.cash,
              WorkspaceHomeSection.financial,
              WorkspaceHomeSection.technicalServices,
              WorkspaceHomeSection.stock,
              WorkspaceHomeSection.reservations,
            ]);
            if (mobile) {
              expect(find.byType(ActionChip), findsNWidgets(3));
            }
            expect(find.text('A receber hoje'), findsOneWidget);
            expect(find.text('Recebimentos atrasados'), findsOneWidget);
            expect(find.text('Caixa aberto'), findsOneWidget);
            expect(find.text('Serviços ativos'), findsOneWidget);
            expect(find.byType(TodayMetricAction), findsNWidgets(13));
            for (final action
                in tester
                    .widgetList<TodayMetricAction>(
                      find.byType(TodayMetricAction),
                    )
                    .toList()) {
              final target = find.byWidgetPredicate(
                (w) =>
                    w is TodayMetricAction && w.metric.key == action.metric.key,
              );
              final before = opened.length;
              await tester.ensureVisible(target);
              await tester.pumpAndSettle();
              await tester.tap(target, warnIfMissed: false);
              await tester.pumpAndSettle();
              if (action.metric.value == 0) {
                expect(opened.length, before);
              } else {
                expect(opened.last, action.metric.key);
              }
            }
            expect(opened.length, 11);
            final procedures = find.byKey(const ValueKey('today-procedures'));
            final buttons = find.byIcon(Icons.refresh_rounded);
            expect(buttons, findsNWidgets(7));
            Finder reloadFor(Finder card) =>
                find.descendant(of: card, matching: buttons);
            final widths = mobile ? [360.0] : [1280.0, 800.0, 400.0];
            for (final width in widths) {
              tester.view.physicalSize = Size(width, 1100);
              await tester.pumpAndSettle();
              Rect valueRect(String key) =>
                  tester.getRect(find.byKey(ValueKey(key)));

              // Zero rows reserve the arrow slot without creating a tap target.
              if (mobile) {
                expect(
                  valueRect('negative').right,
                  valueRect('withoutStock').right,
                );
              } else {
                expect(
                  valueRect('negative').left,
                  valueRect('withoutStock').left,
                );
                expect(
                  valueRect('overduePayable').left,
                  valueRect('payableToday').left,
                );
              }
              final reference = tester.getSize(
                find.byKey(const ValueKey(WorkspaceHomeSection.financial)),
              );
              for (final card in [
                for (final section in WorkspaceHomeSection.values)
                  find.byKey(ValueKey(section)),
                procedures,
              ]) {
                final size = tester.getSize(card);
                expect(size.width, closeTo(reference.width, 0.01));
                if (!mobile) {
                  expect(size.height, closeTo(reference.height, 0.01));
                }
                final rect = tester.getRect(card);
                final center = tester.getCenter(reloadFor(card));
                expect(rect.right - center.dx, inInclusiveRange(20, 60));
                expect(center.dy - rect.top, inInclusiveRange(20, 60));
              }
              expect(tester.takeException(), isNull);
            }
            Future<void> tapReload(Finder button) async {
              await tester.ensureVisible(button);
              await tester.pumpAndSettle();
              await tester.tap(button);
              await tester.pumpAndSettle();
            }

            for (final section in WorkspaceHomeSection.values) {
              final card = find.byKey(ValueKey(section));
              final button = reloadFor(card);
              final status = find.descendant(
                of: card,
                matching: find.byType(IndexedStack),
              );
              final gate = Completer<void>();
              service.pending = gate.future;
              await tester.ensureVisible(button);
              await tester.pumpAndSettle();
              final before = tester.getRect(card);
              final statusBefore = tester.getRect(status);
              expect(tester.widget<IndexedStack>(status).index, 0);
              await tester.tap(button);
              await tester.pump();
              expect(tester.widget<IndexedStack>(status).index, 1);
              expect(tester.getRect(card), before);
              expect(tester.getRect(status), statusBefore);
              gate.complete();
              await tester.pumpAndSettle();
              expect(tester.widget<IndexedStack>(status).index, 0);
              expect(tester.getRect(card), before);
              expect(provider.sections, [section]);
              provider.sections.clear();
            }
            expect(provider.summaryReloads, 0);
            expect(provider.generalReloads, 0);
            await tapReload(reloadFor(procedures));
            expect(provider.summaryReloads, 1);
            await tapReload(buttons.first);
            expect(provider.generalReloads, 1);
            expect(provider.sections, isEmpty);
            expect(tester.takeException(), isNull);
          },
        );
      }
    }
  }
}

class _TodayProvider extends WorkspaceHomeProvider {
  _TodayProvider(_HomeService service) : super(service: service);

  final sections = <WorkspaceHomeSection>[];
  int generalReloads = 0;
  int summaryReloads = 0;

  @override
  Future<void> reloadSection(WorkspaceHomeSection section) async {
    sections.add(section);
    await super.reloadSection(section);
  }

  @override
  Future<void> reload() async {
    generalReloads++;
    await super.reload();
  }

  final _summary = Future.value(
    OperationalProcedureAnalytics.fromJson({'totalExecucoes': 38}),
  );

  @override
  Future<OperationalProcedureAnalytics> procedureSummary(String locale) =>
      _summary;

  @override
  void reloadProcedureSummary() {
    summaryReloads++;
  }
}

class _HomeService implements WorkspaceHomeService {
  Future<void>? pending;

  @override
  Future<WorkspaceHomeModel> buscarHome() async {
    await pending;
    return _data();
  }

  WorkspaceHomeModel _data() => WorkspaceHomeModel.fromJson({
    'date': '2026-11-16',
    'timeZone': 'America/Sao_Paulo',
    'cash': {'available': true, 'open': true},
    'financial': {
      'available': true,
      'receivableToday': {'count': 7, 'amount': 1234567.89},
      'payableToday': {'count': 2, 'amount': 100},
      'overdueReceivable': {'count': 1, 'amount': 10},
      'overduePayable': {'count': 0, 'amount': 0},
    },
    'technicalServices': {
      'available': true,
      'active': 8,
      'late': 2,
      'waitingApproval': 3,
      'readyForPickup': 1,
    },
    'stock': {
      'available': true,
      'belowMinimum': 2,
      'negative': 0,
      'withoutStock': 1,
    },
    'reservations': {'available': true, 'received': 2, 'inReview': 1},
  });
}
