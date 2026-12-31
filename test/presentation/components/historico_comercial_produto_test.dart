import 'package:flutter_test/flutter_test.dart';
import 'package:sixpos/presentation/components/historico_comercial_produto.dart';

void main() {
  test('histórico comercial respeita o custo e lista alterações recentes primeiro', () {
    final eventos = [
      {'campo': 'precoVenda', 'antes': '10', 'depois': '20'},
      {'campo': 'custoReferencia', 'antes': '2', 'depois': '4'},
      {'campo': 'detalhes', 'antes': 'restrito'},
      {'campo': 'precoVenda', 'antes': '20', 'depois': '25'},
    ];
    expect(eventosComerciaisProduto(eventos, verCusto: false).map((e) => e['depois']),
      ['25', '20']);
    expect(eventosComerciaisProduto(eventos, verCusto: true).map((e) => e['depois']),
      ['25', '4', '20']);
  });
}
