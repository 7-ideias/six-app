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
  test('Substitui a seleção desativada sem mudar o vínculo original', () {
    final c = catalogo();
    expect(c.disponiveis.map((u) => u.codigo), ['UN', 'm']);
    expect(c.substituta('h')?.codigo, 'UN');
    expect(c.substituta('h', original: 'm')?.codigo, 'UN');
    expect(c.substituta('H', original: 'h'), isNull);
    expect(c.substituta('legada', original: 'legada'), isNull);
    expect(c.substituta('m'), isNull);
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
