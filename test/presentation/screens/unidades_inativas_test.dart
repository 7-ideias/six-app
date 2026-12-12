import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sixpos/data/services/unidades/catalogo_unidades.dart';
import 'package:sixpos/presentation/components/web/catalogo_unidades_web.dart';
import 'package:sixpos/presentation/screens/preferencias_sub_pedidos_catalogos_sub_07_unidades_medida_mobile_screen.dart';

CatalogoUnidades catalogo() => CatalogoUnidades({
  'podeEditar': true,
  'podeConfigurar': true,
  'catalogo': {
    'empresa': 'loja',
    'padrao': 'UN',
    'unidades': [
      {
        'codigo': 'UN',
        'nome': 'Unidade',
        'categoria': 'UNIDADE',
        'ativa': true,
      },
      {'codigo': 'h', 'nome': 'Hora', 'categoria': 'TEMPO', 'ativa': false},
      {'codigo': 'm', 'nome': 'Metro', 'categoria': 'DISTANCIA', 'ativa': true},
    ],
  },
});

void main() {
  test('Limpa a seleção desativada sem mudar o vínculo original', () {
    final c = catalogo();
    expect(c.disponiveis.map((u) => u.codigo), ['UN', 'm']);
    expect(c.permite(''), isFalse);
    expect(c.permite('h'), isFalse);
    expect(c.permite('h', original: 'm'), isFalse);
    expect(c.permite('H', original: 'h'), isTrue);
    expect(c.permite('legada', original: 'legada'), isTrue);
    expect(c.permite('m'), isTrue);
  });
  for (final mobile in [true, false]) {
    for (final brightness in Brightness.values) {
      testWidgets(
        'Inativas recolhidas e editáveis mobile=$mobile $brightness',
        (tester) async {
          Future<CatalogoUnidades> carregar() async => catalogo();
          await tester.pumpWidget(
            MaterialApp(
              theme: ThemeData(brightness: brightness),
              home:
                  mobile
                      ? UnidadesMedidaMobileScreen(carregar: carregar)
                      : Scaffold(body: CatalogoUnidadesWeb(carregar: carregar)),
            ),
          );
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 500));
          expect(find.text('Unidade (UN)'), findsOneWidget);
          expect(find.text('Hora (h)'), findsNothing);
          await tester.tap(find.byType(ExpansionTile));
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 500));
          expect(find.text('Hora (h)'), findsOneWidget);
          await tester.tap(find.text('Hora (h)'));
          await tester.pump();
          await tester.pump(const Duration(milliseconds: 500));
          expect(find.byType(AlertDialog), findsOneWidget);
          expect(find.byType(SwitchListTile), findsOneWidget);
          expect(
            tester
                .widget<EditableText>(find.byType(EditableText).first)
                .controller
                .text,
            'Hora',
          );
        },
      );
    }
  }
}
