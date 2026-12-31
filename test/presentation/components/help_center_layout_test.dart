import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sixpos/data/models/help_summary.dart';
import 'package:sixpos/l10n/app_localizations.dart';
import 'package:sixpos/presentation/components/ai_assistant/ai_assistant_host.dart';
import 'package:sixpos/presentation/components/ai_assistant/ai_assistant_mobile_screen.dart';
import 'package:sixpos/presentation/components/ai_assistant/ai_assistant_panel.dart';
import 'package:sixpos/presentation/components/ai_assistant/help_center.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));
  Widget support(BuildContext context) => const Text('Chat');
  for (final locale in ['pt', 'en', 'es']) {
    for (final size in [
      const Size(820, 820),
      const Size(490, 920),
      const Size(360, 844),
    ]) {
      final mobile = size.width == 360;
      testWidgets(
        'Cartões e ações alinhados em $locale, largura ${size.width}',
        (tester) async {
          await tester.binding.setSurfaceSize(size);
          addTearDown(() => tester.binding.setSurfaceSize(null));
          await tester.pumpWidget(
            MaterialApp(
              locale: Locale(locale),
              supportedLocales: AppLocalizations.supportedLocales,
              localizationsDelegates: AppLocalizations.localizationsDelegates,
              theme: locale == 'es' ? ThemeData.dark() : ThemeData.light(),
              home: Builder(
                builder: (context) => MediaQuery(
                  data: MediaQuery.of(context).copyWith(
                    textScaler: TextScaler.linear(locale == 'es' ? 1.35 : 1),
                  ),
                  child: Scaffold(
                    body: Center(
                      child: mobile
                          ? AiAssistantMobileScreen(
                              modulo: 'geral',
                              telaAtual: 'inicio',
                              supportContentBuilder: support,
                            )
                          : AiAssistantPanel(
                              modulo: 'geral',
                              telaAtual: 'inicio',
                              onClose: () {},
                              supportContentBuilder: support,
                            ),
                    ),
                  ),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          Rect rect(String key) =>
              tester.getRect(find.byKey(ValueKey('help-$key')));
          Size measured(String key) =>
              tester.getSize(find.byKey(ValueKey('help-$key')));
          final controller = HelpScope.of(
            tester.element(find.byType(HelpChoice).first),
          )!;
          final original = measured('card-ai');
          for (final status in [
            null,
            const HelpSummary(true, 0, null),
            HelpSummary(false, 7, DateTime(2026, 12, 29)),
          ]) {
            controller.summary = status;
            controller.show(HelpView.home);
            await tester.pumpAndSettle();
            final ai = rect('card-ai'), team = rect('card-team');
            final ask = rect('action-ai'), contact = rect('action-team');
            expect(measured('card-ai'), original);
            expect(measured('card-team'), original);
            expect(measured('action-ai'), measured('action-team'));
            expect(ask.height, greaterThanOrEqualTo(48));
            expect(
              ai.bottom - ask.bottom,
              closeTo(team.bottom - contact.bottom, .01),
            );
            if (size.width >= 560) {
              expect(ai.top, team.top);
              expect(ask.top, contact.top);
            } else {
              expect(ai.left, team.left);
              expect(ai.bottom, lessThan(team.top));
            }
            expect(tester.takeException(), isNull);
          }
          await tester.pumpWidget(const SizedBox());
        },
      );
    }
  }
  testWidgets('Folha mobile abre, expande no chat, volta e fecha', (
    tester,
  ) async {
    await tester.binding.setSurfaceSize(const Size(390, 844));
    addTearDown(() => tester.binding.setSurfaceSize(null));
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: AiAssistantHost(
            modulo: 'geral',
            telaAtual: 'inicio',
            supportContentBuilder: support,
            child: const SizedBox.expand(),
          ),
        ),
      ),
    );
    await tester.tap(find.byType(FloatingActionButton));
    await tester.pumpAndSettle();
    final sheet = find.byKey(const ValueKey('help-mobile-sheet'));
    final initial = tester.getRect(sheet);
    expect(initial.left, 10);
    expect(initial.bottom, 834);
    expect(find.byType(DraggableScrollableSheet), findsOneWidget);
    final action = find.byKey(const ValueKey('help-action-team'));
    await tester.ensureVisible(action);
    await tester.pumpAndSettle();
    await tester.tap(action);
    await tester.pumpAndSettle();
    expect(find.text('Chat'), findsOneWidget);
    expect(tester.getSize(sheet).height, greaterThanOrEqualTo(initial.height));
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();
    expect(find.byType(HelpChoice), findsNWidgets(2));
    await tester.tap(find.byIcon(Icons.close_rounded));
    await tester.pumpAndSettle();
    expect(sheet, findsNothing);
  });
}
