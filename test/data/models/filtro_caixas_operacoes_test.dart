import 'package:flutter_test/flutter_test.dart';
import 'package:sixpos/data/models/caixa_models.dart';

void main() {
  final caixas = [
    CaixaOuGuiche(id: '1', nome: 'Balcão'),
    CaixaOuGuiche(id: '2', nome: 'Recepção'),
    CaixaOuGuiche(id: '3', nome: 'Reserva'),
  ];
  final sessoes = [
    for (final caixa in caixas.take(2))
      CaixaSessao.fromJson({
        'idCaixaOuGuiche': caixa.id,
        'nomeCaixa': 'Balcão',
      }),
    CaixaSessao.fromJson({'nomeCaixa': ' RECEPÇÃO '}),
  ];

  test('todos inclui cada sessão disponível', () {
    expect(sessoesDoFiltroCaixa(sessoes, {}, caixas), sessoes);
  });
  test('um caixa usa o ID mesmo quando os nomes coincidem', () {
    expect(sessoesDoFiltroCaixa(sessoes, {'1'}, caixas), [sessoes.first]);
  });
  test('vários caixas incluem sessões antigas sem ID e excluem os demais', () {
    expect(sessoesDoFiltroCaixa(sessoes, {'2', '3'}, caixas), sessoes.skip(1));
  });
  test('caixa sem sessão mantém o resultado vazio', () {
    expect(sessoesDoFiltroCaixa(sessoes, {'3'}, caixas), isEmpty);
  });
}
