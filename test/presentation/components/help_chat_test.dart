import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sixpos/data/models/ai_assistant_models.dart';
import 'package:sixpos/presentation/components/ai_assistant/ai_assistant_panel.dart';
import 'package:sixpos/presentation/components/ai_assistant/idle_keyboard.dart';
import 'package:sixpos/presentation/components/chat_composer.dart';
import 'package:sixpos/presentation/components/support_message_bubble.dart';

void main() {
  for (final mobile in [true, false]) {
    testWidgets('CIDA sem fontes e com nova pergunta, mobile=$mobile', (
      tester,
    ) async {
      final key = GlobalKey<AiAssistantConversationBodyState>();
      await tester.pumpWidget(
        MaterialApp(
          theme: mobile ? ThemeData.light() : ThemeData.dark(),
          home: Scaffold(
            body: SizedBox(
              width: mobile ? 340 : 760,
              child: AiAssistantConversationBody(
                key: key,
                modulo: 'geral',
                telaAtual: 'inicio',
                isMobile: mobile,
              ),
            ),
          ),
        ),
      );
      key.currentState!.resume((
        question: 'Olá',
        time: DateTime(2026),
        answer: AiAssistantResponseModel(
          resposta: 'Resposta',
          exemplos: [],
          acoes: [],
          fontes: ['pt-BR/clientes.md'],
          confianca: 'alta',
        ),
      ));
      await tester.pumpAndSettle();
      expect(find.text('Resposta'), findsOneWidget);
      expect(find.text('Fontes'), findsNothing);
      expect(find.byType(Chip), findsNothing);
      expect(find.byIcon(Icons.add_circle_outline_rounded), findsNothing);
      await tester.tap(find.byIcon(Icons.edit_outlined));
      await tester.pumpAndSettle();
      expect(find.text('Resposta'), findsNothing);
    });

    testWidgets(
      'Balão compacto e exclusão conforme permissão, mobile=$mobile',
      (tester) async {
        var copied = false;
        final colors =
            (mobile ? ThemeData.dark() : ThemeData.light()).colorScheme;
        await tester.pumpWidget(
          MaterialApp(
            theme: ThemeData(colorScheme: colors),
            home: Scaffold(
              body: SizedBox(
                width: mobile ? 320 : 740,
                child: SupportMessageBubble(
                  mine: true,
                  read: true,
                  time: '14:15',
                  sender: null,
                  text: 'Olá',
                  images: const [],
                  foreground: colors.onPrimaryContainer,
                  background: colors.primaryContainer,
                  muted: colors.onSurfaceVariant,
                  accent: colors.primary,
                  selectable: !mobile,
                  deletedLabel: 'Apagada',
                  copyLabel: 'Copiar',
                  deleteLabel: 'Apagar',
                  onCopy: () => copied = true,
                  onDelete: mobile ? null : () {},
                ),
              ),
            ),
          ),
        );
        expect(
          tester.getSize(find.byType(SupportMessageBubble)).height,
          lessThan(70),
        );
        expect(find.byIcon(Icons.done_all_rounded), findsOneWidget);
        await tester.tap(find.byIcon(Icons.keyboard_arrow_down_rounded));
        await tester.pumpAndSettle();
        expect(find.text('Apagar'), mobile ? findsNothing : findsOneWidget);
        await tester.tap(find.text('Copiar'));
        await tester.pumpAndSettle();
        expect(copied, isTrue);
      },
    );
  }

  testWidgets('Clipe abre anexos e imagem sem texto pode ser enviada', (
    tester,
  ) async {
    final keyboard = IdleKeyboard();
    final controller = TextEditingController();
    addTearDown(keyboard.dispose);
    addTearDown(controller.dispose);
    var attached = false;
    var sent = 0;
    Widget composer() => MaterialApp(
      home: Scaffold(
        body: SizedBox(
          width: 320,
          child: ChatComposer(
            controller: controller,
            keyboard: keyboard,
            hint: 'Mensagem',
            sendLabel: 'Enviar',
            attachLabel: 'Anexar',
            onAttach: () => attached = true,
            onSend: () => sent++,
            limit: 4000,
            busy: false,
            hasImages: attached,
            fill: Colors.white,
            border: Colors.grey,
            accent: Colors.indigo,
            onAccent: Colors.white,
          ),
        ),
      ),
    );
    await tester.pumpWidget(composer());
    await tester.tap(find.byIcon(Icons.send_rounded));
    expect(sent, 0);
    await tester.tap(find.byIcon(Icons.attach_file_rounded));
    await tester.pumpWidget(composer());
    await tester.tap(find.byIcon(Icons.send_rounded));
    expect(sent, 1);
    await tester.pumpWidget(const SizedBox());
  });
}
