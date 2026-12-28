import 'package:flutter/material.dart';
import 'package:sixpos/core/services/auth_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sixpos/data/models/ai_assistant_models.dart';
import 'package:sixpos/l10n/app_localizations_pt.dart';
import 'package:sixpos/l10n/app_localizations_es.dart';
import 'package:sixpos/l10n/app_localizations_en.dart';
import 'package:sixpos/presentation/components/ai_assistant/ai_assistant_panel.dart';
import 'package:sixpos/presentation/components/ai_assistant/ai_assistant_mobile_screen.dart';
import 'package:sixpos/presentation/components/ai_assistant/help_center.dart';
import 'package:sixpos/presentation/components/ai_assistant/idle_keyboard.dart';

void main() {
  setUp(() => SharedPreferences.setMockInitialValues({}));
  test('CIDA e títulos de guias nos três idiomas', () {
    for (final t in [
      AppLocalizationsPt(),
      AppLocalizationsEs(),
      AppLocalizationsEn(),
    ]) {
      expect(t.aiAssistantWelcomeTitle, contains('CIDA'));
      expect(guideTitle(t, 'pt-BR/clientes.md'), t.helpGuideClients);
      expect(guideTitle(t, 'pt-BR/novo-topico.md'), isNot(contains('.md')));
    }
  });
  testWidgets('cinco segundos desde a última edição, sem perder seleção', (
    tester,
  ) async {
    final keyboard = IdleKeyboard();
    final controller = TextEditingController();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: TextField(
            controller: controller,
            focusNode: keyboard,
            onTap: keyboard.restart,
            onChanged: (_) => keyboard.restart(),
          ),
        ),
      ),
    );
    final field = find.byType(TextField);
    await tester.tap(field);
    await tester.pump();
    await tester.pump(const Duration(seconds: 4));
    await tester.enterText(field, 'teste');
    controller.selection = const TextSelection.collapsed(offset: 2);
    await tester.pump(const Duration(seconds: 4));
    expect(tester.testTextInput.isVisible, isTrue);
    await tester.pump(const Duration(seconds: 1));
    expect(tester.testTextInput.isVisible, isFalse);
    expect(controller.selection.baseOffset, 2);
    expect(controller.text, 'teste');
    await tester.tap(field);
    await tester.pump();
    expect(tester.testTextInput.isVisible, isTrue);
    await tester.pumpWidget(const SizedBox());
    keyboard.dispose();
    controller.dispose();
  });
  testWidgets('compartilhamento só preenche rascunho mediante toque', (
    tester,
  ) async {
    final center = HelpController(false)..record(
      'PDF?',
      AiAssistantResponseModel(
        resposta: 'Abra o pedido',
        exemplos: [],
        acoes: [],
        fontes: [],
        confianca: '',
      ),
    );
    final draft = TextEditingController();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: HelpScope(controller: center, child: IncludeCida(draft)),
        ),
      ),
    );
    expect(draft.text, isEmpty);
    await tester.tap(find.byType(TextButton));
    await tester.pump();
    expect(draft.text, contains('CIDA: Abra o pedido'));
    expect(find.byType(TextButton), findsNothing);
    await tester.pumpWidget(const SizedBox());
    center.dispose();
    draft.dispose();
  });
  testWidgets('troca de comércio descarta pergunta, rascunho e histórico', (
    tester,
  ) async {
    AuthService.operatorScope.value = ('operador', 'loja1');
    addTearDown(() => AuthService.operatorScope.value = null);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: AiAssistantPanel(modulo: 'x', telaAtual: 'y', onClose: () {}),
        ),
      ),
    );
    expect(find.text('Falar com a equipe'), findsNothing);
    await tester.tap(find.text('Perguntar à CIDA'));
    await tester.pump();
    await tester.enterText(find.byType(TextField), 'rascunho privado');
    final center =
        HelpScope.of(tester.element(find.byType(AiAssistantConversationBody)))!;
    center.record(
      'minha pergunta',
      AiAssistantResponseModel(
        resposta: 'resposta',
        exemplos: [],
        acoes: [],
        fontes: [],
        confianca: '',
      ),
    );
    final again = HelpController(false);
    expect(again.recent.single.question, 'minha pergunta');
    AuthService.operatorScope.value = ('operador', 'loja2');
    await tester.pump();
    expect(again.recent, isEmpty);
    again.dispose();
    expect(find.text('minha pergunta'), findsNothing);
    await tester.tap(find.text('Perguntar à CIDA'));
    await tester.pump();
    expect(find.text('rascunho privado'), findsNothing);
    await tester.pumpWidget(const SizedBox());
  });
  for (final mobile in [true, false]) {
    for (final dark in [true, false]) {
      testWidgets(
        'central mobile=$mobile dark=$dark preserva rascunho e acesso direto',
        (tester) async {
          await tester.binding.setSurfaceSize(
            mobile ? const Size(360, 740) : const Size(820, 740),
          );
          addTearDown(() => tester.binding.setSurfaceSize(null));
          Widget support(BuildContext context) => const Text('Atendimento');
          await tester.pumpWidget(
            MaterialApp(
              theme: dark ? ThemeData.dark() : ThemeData.light(),
              home: Scaffold(
                body:
                    mobile
                        ? AiAssistantMobileScreen(
                          modulo: 'x',
                          telaAtual: 'y',
                          supportContentBuilder: support,
                        )
                        : AiAssistantPanel(
                          modulo: 'x',
                          telaAtual: 'y',
                          onClose: () {},
                          supportContentBuilder: support,
                        ),
              ),
            ),
          );
          await tester.pump();
          expect(find.text('Central de ajuda'), findsOneWidget);
          await tester.tap(find.text('Falar com a equipe'));
          await tester.pump();
          expect(find.text('Atendimento'), findsOneWidget);
          await tester.tap(find.text('CIDA · IA'));
          await tester.pump();
          await tester.enterText(find.byType(TextField), 'minha pergunta');
          await tester.tap(find.text('Suporte humano'));
          await tester.pump();
          await tester.tap(find.text('CIDA · IA'));
          await tester.pump();
          expect(find.text('minha pergunta'), findsOneWidget);
          await tester.pumpWidget(const SizedBox());
        },
      );
    }
  }
}
