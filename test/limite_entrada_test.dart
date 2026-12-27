import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sixpos/core/utils/limite_entrada.dart';
import 'package:sixpos/design_system/components/auth/six_auth_input.dart';
import 'package:sixpos/presentation/components/mobile/sixoapp_auth_mobile_kit.dart';

void main() {
  test('conta grafemas e rejeita colagem sem alterar a seleção', () {
    const filtro = LimiteEntrada(3);
    const anterior = TextEditingValue(
      text: 'AB',
      selection: TextSelection.collapsed(offset: 1),
    );
    const valido = TextEditingValue(text: 'Ae\u0301👨‍👩‍👧‍👧');
    expect(filtro.formatEditUpdate(anterior, valido), valido);
    expect(
      filtro.formatEditUpdate(anterior, const TextEditingValue(text: 'A12B')),
      same(anterior),
    );
  });

  test('permite reduzir texto legado, sem truncar nem ampliar', () {
    const filtro = LimiteEntrada(3);
    const inicial = TextEditingValue(text: 'abcde');
    const menor = TextEditingValue(text: 'abde');
    expect(filtro.formatEditUpdate(inicial, menor), menor);
    expect(filtro.formatEditUpdate(menor, inicial), menor);
    expect(
      filtro.formatEditUpdate(menor, TextEditingValue.empty),
      TextEditingValue.empty,
    );
  });

  for (final limite in [
    LimiteEntrada.valor,
    LimiteEntrada.quantidade,
    LimiteEntrada.busca,
    LimiteEntrada.senha,
    LimiteEntrada.email,
  ]) {
    test('aceita $limite e recusa o excedente por inteiro', () {
      final filtro = LimiteEntrada(limite);
      const inicio = TextEditingValue(text: '7');
      final exato = TextEditingValue(text: '8' * limite);
      expect(filtro.formatEditUpdate(inicio, exato), exato);
      expect(
        filtro.formatEditUpdate(
          inicio,
          TextEditingValue(text: '9' * (limite + 1)),
        ),
        inicio,
      );
    });
  }

  for (final brilho in Brightness.values) {
    for (final web in [true, false]) {
      testWidgets(
        'login ${web ? "Web" : "Mobile"} respeita e-mail e senha em $brilho',
        (tester) async {
          final email = TextEditingController();
          final senha = TextEditingController();
          addTearDown(email.dispose);
          addTearDown(senha.dispose);
          Widget campo(TextEditingController c, bool oculto) {
            final tipo =
                oculto
                    ? TextInputType.visiblePassword
                    : TextInputType.emailAddress;
            return web
                ? SixAuthInput(
                  controller: c,
                  hint: '',
                  obscure: oculto,
                  keyboardType: tipo,
                )
                : SixoAppAuthField(
                  controller: c,
                  label: '',
                  hint: '',
                  icon: Icons.lock,
                  obscure: oculto,
                  keyboardType: tipo,
                );
          }

          await tester.pumpWidget(
            MaterialApp(
              theme: ThemeData(brightness: brilho),
              home: Scaffold(
                body: Column(
                  children: [campo(email, false), campo(senha, true)],
                ),
              ),
            ),
          );
          for (final (indice, ctrl, limite) in [
            (0, email, 254),
            (1, senha, 1024),
          ]) {
            final campoTexto = find.byType(EditableText).at(indice);
            await tester.enterText(campoTexto, 'a' * limite);
            await tester.enterText(campoTexto, 'b' * (limite + 1));
            await tester.pump();
            expect(ctrl.text, 'a' * limite);
          }
          expect(tester.takeException(), isNull);
        },
      );
    }
  }
}
