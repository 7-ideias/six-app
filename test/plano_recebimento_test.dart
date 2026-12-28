import 'package:flutter_test/flutter_test.dart';
import 'package:sixpos/data/models/plano_recebimento.dart';
import 'package:sixpos/data/models/venda_nao_liquidada_models.dart';

VendaNaoLiquidadaModel venda(
  String id,
  double valor,
  int? dia, {
  String cliente = 'a',
}) => VendaNaoLiquidadaModel(
  idRecebimento: id,
  idOperacaoFinanceira: id,
  idOperacaoApp: id,
  descricao: id,
  valorOriginal: valor,
  valorAberto: valor,
  status: 'PENDENTE',
  codigoTipoRecebimento: 'tipo2',
  dataCompetencia: DateTime(2026, 12, 1),
  dataVencimento: dia == null ? null : DateTime(2026, 12, dia),
  idCliente: cliente,
  nomeCliente: 'Cliente',
  idColaboradorCriacao: '1',
  nomeColaboradorCriacao: 'Operador',
  itens: [],
  recebimentos: [],
);
void main() {
  test(
    'Somente valores positivos entram no recebimento e o restante segue o saldo',
    () {
      final p = PlanoRecebimento(12200)..mudarModo(true);
      p.digitar('tipo1', 10000);
      p.digitar('tipo2', 0);
      expect(p.formas, {'tipo1': 10000});
      expect(p.agora, 10000);
      expect(p.restante, 2200);
      p.completar('tipo1');
      expect(p.dinheiro, 10000);
      p.completar('tipo2');
      expect(p.formas, {'tipo1': 10000, 'tipo2': 2200});
      p.atualizarSaldoAjustado(12199, total: true);
      expect(p.valido, isFalse);
      p.digitar('tipo2', 0);
      p.completar('tipo3');
      expect(p.formas, {'tipo1': 10000, 'tipo3': 2199});
      p.digitar('tipo4', null);
      expect(p.valido, isFalse);
      p.digitar('tipo4', 0);
      expect(p.valido, isTrue);
    },
  );
  test('Divisão parcial preserva centavos, troco e saldo após edição', () {
    final p =
        PlanoRecebimento(18000)
          ..valor(12200)
          ..mudarModo(true);
    expect(p.valido, isFalse);
    p.digitar('tipo1', 5000);
    p.entregue = 10000;
    p.escolher('tipo2');
    expect(p.formas['tipo2'], 13000);
    p.digitar('tipo2', 3000);
    p.escolher('tipo3');
    p.digitar('tipo3', 2200);
    p.digitar('tipo4', 2000);
    expect(p.formas.values, [5000, 3000, 2200, 2000]);
    expect(p.valido, isTrue);
    expect(p.restante, 5800);
    expect(p.troco, 5000);
    expect(p.podeConfirmar(false), isFalse);
    expect(p.podeConfirmar(true), isTrue);
    p.digitar('tipo4', 7801);
    expect(p.valido, isFalse);
    expect(p.falta, -1);
    p.digitar('tipo4', null);
    expect(p.valido, isFalse);
    expect(p.temErro, isTrue);
    p.remover('tipo4');
    p.digitar('tipo1', 4999);
    expect(p.entregue, isNull);
    p.escolher('tipo4');
    expect(p.formas['tipo4'], 7801);
    expect(p.podeConfirmar(false), isTrue);
    expect(p.valido, isTrue);
    p.mudarModo(false);
    expect(p.formas, isEmpty);
    expect(p.agora, 12200);
    expect(p.valido, isFalse);
  });

  test('Grupo misto mantém quatro formas sem confundir rateio e saldo', () {
    final lote = LoteVendas(venda('OS:1', 62.01, 1), [venda('2', 59.99, 2)]);
    lote.selecionar({'OS:1', '2'});
    final p = PlanoRecebimento(lote.saldo)..mudarModo(true);
    for (final (codigo, valor) in [
      ('tipo1', 5000),
      ('tipo2', 3000),
      ('tipo3', 2200),
    ]) {
      p.escolher(codigo);
      p.digitar(codigo, valor);
    }
    p.escolher('tipo4');
    expect(p.valido, isTrue);
    expect(lote.distribuir(p.distribuido), {'OS:1': 6201, '2': 5999});
    expect(p.formas['tipo4'], 2000);
  });

  test('venda e OS do mesmo cliente preservam origem, saldo e centavos', () {
    final lote = LoteVendas(venda('OS:9', 79.90, 10), [
      venda('9', 120.10, 1),
      venda('OS:3', 40, 2, cliente: 'outra'),
    ]);
    lote.selecionar({'OS:9', '9'});
    expect(lote.saldo, 20000);
    expect(lote.distribuir(15000), {'9': 12010, 'OS:9': 2990});
    lote.fixadas['OS:9'] = 5000;
    expect(lote.distribuir(15000), {'9': 10000, 'OS:9': 5000});
    expect(lote.distribuir(lote.saldo)['OS:3'], isNull);
    expect(() => lote.selecionar({'9'}), throwsArgumentError);
  });

  test('total sem escolha, divisão, troco e parcial com revisão', () {
    final p = PlanoRecebimento(12000);
    expect(p.valido, isFalse);
    p.escolher('tipo2');
    expect(p.revisar, isFalse);
    p.valor(8000);
    p.ajustar('tipo2', 5000);
    expect(p.falta, 3000);
    expect(p.restante, 4000);
    expect(p.valido, isFalse);
    p.escolher('tipo1');
    p.entregue = 5000;
    expect(p.troco, 2000);
    expect(p.valido, isTrue);
    expect(p.revisar, isTrue);
    p.remover('tipo1');
    expect(p.entregue, isNull);
    expect(p.valido, isFalse);
    expect(() => p.valor(12001), throwsArgumentError);
  });
  test('cliente e vencimento, edição, excesso e restauração', () {
    final inicial = venda('3', 150, null);
    final lote = LoteVendas(inicial, [
      inicial,
      venda('1', 100, 10),
      venda('2', 200, 15),
      venda('4', 200, 1, cliente: 'b'),
    ]);
    expect(lote.vendas.map((v) => v.idRecebimento), ['1', '2', '3']);
    lote.selecionar({'1', '2', '3'});
    expect(lote.distribuir(25000), {'1': 10000, '2': 15000, '3': 0});
    lote.fixadas['1'] = 5000;
    expect(lote.distribuir(25000), {'1': 5000, '2': 20000, '3': 0});
    expect(lote.diferenca(4000), -1000);
    lote.fixadas.clear();
    expect(lote.diferenca(4000), 0);
  });
  test('não agrupa clientes avulsos', () {
    expect(
      LoteVendas(venda('x', 1, null, cliente: ''), [
        venda('y', 1, null, cliente: ''),
      ]).vendas.length,
      1,
    );
  });
}
