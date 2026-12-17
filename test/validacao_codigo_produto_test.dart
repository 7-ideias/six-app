import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:sixpos/core/services/produto_service.dart';
import 'package:sixpos/presentation/components/validacao_codigo_produto.dart';

void main() {
  test('interpreta nome em UTF-8 e aceita conflito sem corpo', () {
    final resposta = http.Response.bytes(
      utf8.encode('{"nomeProduto":"Película"}'),
      409,
    );
    expect(CodigoProdutoDuplicado.fromResponse(resposta).nomeProduto, 'Película');
    expect(CodigoProdutoDuplicado.fromResponse(http.Response('', 409)).nomeProduto,
        isNull);
  });

  for (final brilho in Brightness.values) {
    testWidgets('exibe conflito ao sair e limpa ao digitar em $brilho', (tester) async {
      final api = _Api();
      await tester.pumpWidget(MaterialApp(
        theme: ThemeData(brightness: brilho),
        home: _Formulario(api),
      ));
      final campo = find.byType(TextFormField);
      await tester.enterText(campo, ' 001 ');
      await tester.tap(find.byType(TextButton));
      await tester.pump();
      expect(api.codigos, ['001']);
      api.resposta.complete(const CodigoProdutoDuplicado('Película'));
      await tester.pumpAndSettle();
      expect(find.textContaining('Película'), findsOneWidget);
      await tester.enterText(campo, '002');
      await tester.pumpAndSettle();
      expect(find.textContaining('Película'), findsNothing);
    });
  }

  testWidgets('ignora resposta atrasada para outro código', (tester) async {
    final api = _Api();
    await tester.pumpWidget(MaterialApp(home: _Formulario(api)));
    final campo = find.byType(TextFormField);
    await tester.enterText(campo, '001');
    await tester.tap(find.byType(TextButton));
    await tester.pump();
    await tester.enterText(campo, '002');
    api.resposta.complete(const CodigoProdutoDuplicado('Película'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Película'), findsNothing);
  });
}

class _Api extends ProdutoService {
  final codigos = <String>[];
  final resposta = Completer<CodigoProdutoDuplicado?>();

  @override
  Future<CodigoProdutoDuplicado?> consultarCodigo(String codigo, String tipo) {
    codigos.add(codigo);
    return resposta.future;
  }
}

class _Formulario extends StatefulWidget {
  const _Formulario(this.api);
  final _Api api;

  @override
  State<_Formulario> createState() => _Estado();
}

class _Estado extends State<_Formulario> with ValidacaoCodigoProduto<_Formulario> {
  @override
  final campoCodigo = TextEditingController();
  @override
  ProdutoService get servicoCodigo => widget.api;
  @override
  String get tipoCodigo => 'PRODUTO';
  @override
  String? get codigoOriginal => null;
  @override
  void voltarAoCodigo() {}
  @override
  Future<void> mostrarConflito(String mensagem) async {}

  @override
  void dispose() {
    campoCodigo.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: Column(children: [
      TextFormField(
        controller: campoCodigo,
        focusNode: focoCodigo,
        onChanged: codigoAlterado,
        decoration: InputDecoration(errorText: erroCodigo),
      ),
      TextButton(onPressed: focoCodigo.unfocus, child: const Text('OK')),
    ]),
  );
}
