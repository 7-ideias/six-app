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
        expect(retomados, same(lista));
        expect(consultas, 1);
        expect(tester.takeException(), isNull);
        await tester.pumpWidget(const SizedBox.shrink());
        imagens.dispose();
      });
    }
  }
}
