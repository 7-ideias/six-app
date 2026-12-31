import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sixpos/presentation/components/saida_cadastro_produto.dart';

void main() {
  for (final web in [false, true]) {
    final plataforma = web ? 'web' : 'mobile';

    Future<void> abrir(
      WidgetTester tester, {
      String nome = 'Tela OLED',
      bool direto = false,
      Future<void> Function(String)? salvar,
      Future<void> Function()? descartar,
    }) async {
      tester.view.devicePixelRatio = 1;
      tester.view.physicalSize = web ? const Size(1024, 700) : const Size(340, 660);
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      await tester.pumpWidget(MaterialApp(
        theme: web ? ThemeData.dark() : ThemeData.light(),
        home: Scaffold(body: Builder(builder: (context) => TextButton(
          onPressed: () async {
            final sair = await confirmarSaidaProduto(
              context: context,
              web: web,
              nome: nome,
              etapa: 'Review',
              rotuloNome: 'Product name',
              direto: direto,
              salvar: salvar,
              descartar: descartar,
            );
            if (context.mounted && sair) {
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('closed')),
              );
            }
          },
          child: const Text('open'),
        ))),
      ));
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
    }

    testWidgets('$plataforma: uma gravação e saída só após confirmação', (tester) async {
      final envio = Completer<void>();
      var chamadas = 0;
      await abrir(tester, salvar: (nome) {
        chamadas++;
        return envio.future;
      });
      expect(find.text('Tela OLED · Review'), findsOneWidget);
      if (web) expect(find.byType(BackdropFilter), findsWidgets);
      final salvar = find.text('Save draft and exit');
      await tester.tap(salvar);
      await tester.tap(salvar);
      await tester.pump();
      expect(chamadas, 1);
      await tester.binding.handlePopRoute();
      await tester.pump();
      expect(find.text('Saving draft…'), findsOneWidget);
      envio.complete();
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
      expect(find.text('Draft saved'), findsOneWidget);
      await tester.pump(const Duration(milliseconds: 850));
      await tester.pumpAndSettle();
      expect(find.text('closed'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('$plataforma: nome obrigatório, falha e nova tentativa', (tester) async {
      final nomes = <String>[];
      await abrir(tester, nome: '', salvar: (nome) async {
        nomes.add(nome);
        if (nomes.length == 1) throw Exception('offline');
      });
      final salvar = find.widgetWithText(FilledButton, 'Save draft and exit');
      expect(tester.widget<FilledButton>(salvar).onPressed, isNull);
      await tester.enterText(find.byType(TextField), '  Tela  ');
      await tester.pumpAndSettle();
      await tester.ensureVisible(salvar);
      await tester.tap(salvar);
      await tester.pumpAndSettle();
      expect(find.text('Could not save draft'), findsOneWidget);
      expect(find.text('closed'), findsNothing);
      await tester.ensureVisible(salvar);
      await tester.tap(salvar);
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      await tester.pumpAndSettle();
      expect(nomes, ['Tela', 'Tela']);
      expect(find.text('closed'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('$plataforma: edição sem rascunho e retorno', (tester) async {
      await abrir(tester);
      expect(find.text('Save draft and exit'), findsNothing);
      await tester.tap(find.text('Keep editing'));
      await tester.pumpAndSettle();
      expect(find.text('closed'), findsNothing);
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Exit without saving'));
      await tester.pumpAndSettle();
      expect(find.text('closed'), findsOneWidget);
    });

    testWidgets('$plataforma: descarte aguarda exclusão do rascunho automático', (tester) async {
      final exclusao = Completer<void>();
      var chamadas = 0;
      await abrir(tester, descartar: () {
        chamadas++;
        return exclusao.future;
      });
      await tester.tap(find.text('Exit without saving'));
      await tester.pump();
      expect(chamadas, 1);
      expect(find.text('closed'), findsNothing);
      exclusao.complete();
      await tester.pumpAndSettle();
      expect(find.text('closed'), findsOneWidget);
    });

    testWidgets('$plataforma: rodapé salva diretamente e permite voltar se falhar', (tester) async {
      var chamadas = 0;
      await abrir(tester, direto: true, salvar: (nome) async {
        chamadas++;
        throw Exception('offline');
      });
      expect(chamadas, 1);
      expect(find.text('Could not save draft'), findsOneWidget);
      await tester.tap(find.text('Keep editing'));
      await tester.pumpAndSettle();
      expect(find.text('closed'), findsNothing);
    });
  }
}
