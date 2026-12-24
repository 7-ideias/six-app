import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sixpos/presentation/components/modo_catalogo.dart';
import 'package:sixpos/presentation/controllers/pdv_selecao_imagens_controller.dart';

class _Imagens extends ChangeNotifier implements PdvSelecaoImagensController {
  @override
  String? url(String tipo) => null;

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

void main() {
  for (final quantidade in [0, 2]) {
    for (final compacta in [false, true]) {
      testWidgets('Mobile ocupa a altura com $quantidade rascunhos, '
          'tela compacta=$compacta', (tester) async {
        final altura = compacta ? 380.0 : 880.0;
        tester.view.devicePixelRatio = 1;
        tester.view.physicalSize = Size(compacta ? 288 : 380, altura);
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        final imagens = _Imagens();
        final scroll = ScrollController();
        addTearDown(imagens.dispose);
        addTearDown(scroll.dispose);
        String? escolha;
        int? abertos;
        await tester.pumpWidget(MaterialApp(
          theme: compacta ? ThemeData.dark() : ThemeData.light(),
          home: Scaffold(
            body: MediaQuery(
              data: MediaQueryData(
                textScaler: TextScaler.linear(compacta ? 1.6 : 1),
                disableAnimations: compacta,
              ),
              child: SingleChildScrollView(
                controller: scroll,
                child: EscolhaCadastroProduto(
                  web: false,
                  alturaDisponivelMobile: altura,
                  imagens: imagens,
                  selecionado: null,
                  escolher: (modo) => escolha = modo,
                  listar: () async => List.generate(quantidade, (i) => i),
                  abrir: (itens) => abertos = itens.length,
                ),
              ),
            ),
          ),
        ));
        await tester.pumpAndSettle();
        final rapido = find.byKey(const ValueKey('produto-RESUMIDO'));
        final completo = find.byKey(const ValueKey('produto-COMPLETO'));
        final drafts = find.byKey(const ValueKey('produto-rascunhos'));
        expect(tester.getSize(rapido), tester.getSize(completo));
        expect(drafts, quantidade == 0 ? findsNothing : findsOneWidget);
        if (compacta) {
          expect(scroll.position.maxScrollExtent, greaterThan(0));
        } else {
          expect(scroll.position.maxScrollExtent, 0);
          final ultimo = quantidade == 0 ? completo : drafts;
          expect(tester.getBottomLeft(ultimo).dy, closeTo(altura, 0.1));
        }
        await tester.ensureVisible(completo);
        await tester.pumpAndSettle();
        await tester.tapAt(tester.getTopLeft(completo) + const Offset(30, 25));
        expect(escolha, 'COMPLETO');
        if (quantidade > 0) {
          await tester.ensureVisible(drafts);
          await tester.pumpAndSettle();
          await tester.tap(drafts);
          expect(abertos, quantidade);
        }
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox.shrink());
      });
    }
  }

  for (final web in [true, false]) {
    for (final tema in Brightness.values) {
      testWidgets('Opções e rascunhos web=$web tema=$tema', (tester) async {
        String? escolha;
        List<dynamic>? retomados;
        final imagens = _Imagens();
        final lista = [{'nome': 'A'}, {'nome': 'B'}];
        var consultas = 0;
        await tester.pumpWidget(MaterialApp(
          theme: ThemeData(brightness: tema),
          home: Scaffold(
            body: SingleChildScrollView(
              child: SizedBox(
                width: web ? 760 : 300,
                child: EscolhaCadastroProduto(
                  web: web,
                  imagens: imagens,
                  selecionado: null,
                  escolher: (modo) => escolha = modo,
                  listar: () async {
                    consultas++;
                    return lista;
                  },
                  abrir: (itens) => retomados = itens,
                ),
              ),
            ),
          ),
        ));
        await tester.pumpAndSettle();
        final rapido = find.byKey(const ValueKey('produto-RESUMIDO'));
        final completo = find.byKey(const ValueKey('produto-COMPLETO'));
        final primeiro = tester.getTopLeft(rapido);
        final segundo = tester.getTopLeft(completo);
        expect(web ? primeiro.dy == segundo.dy : primeiro.dy < segundo.dy, isTrue);
        await tester.tap(rapido);
        expect(escolha, 'RESUMIDO');
        await tester.tap(completo);
        expect(escolha, 'COMPLETO');
        final drafts = find.byKey(const ValueKey('produto-rascunhos'));
        expect(find.descendant(of: drafts, matching: find.textContaining('(2)')),
            findsOneWidget);
        await tester.ensureVisible(drafts);
        await tester.tap(drafts);
        expect(retomados, orderedEquals(lista));
        expect(consultas, 1);
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox.shrink());
        imagens.dispose();
      });
    }
  }
}
