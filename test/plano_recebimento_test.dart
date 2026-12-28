import 'package:sixpos/data/models/recebimento_forma_input.dart';
import 'package:sixpos/presentation/components/valor_recebimento.dart';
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
  test('Entrada direta começa vazia e completa com uma ou mais formas', () {
    final plano = PlanoRecebimento.direto(12200);
    expect(plano.podeConfirmar(true), isFalse);
    plano.completar('tipo2');
    expect(plano.formas, {'tipo2': 12200});
    expect(plano.podeConfirmar(false), isTrue);
    plano.remover('tipo2');
    plano.digitar('tipo1', 8000);
    expect(plano.podeConfirmar(false), isFalse);
    plano.completar('tipo2');
    expect(plano.formas, {'tipo1': 8000, 'tipo2': 4200});
    expect(plano.podeConfirmar(false), isTrue);
  });
  test(
    'Troca de total para parcial preserva dinheiro entregue e recalcula o troco',
    () {
      final p =
          PlanoRecebimento(12200)
            ..escolher('tipo1')
            ..informarDinheiro(15000);
      expect(p.troco, 2800);
      p.valor(10000);
      expect(p.troco, 5000);
      expect(p.restante, 2200);
      expect(p.podeConfirmar(false), isFalse);
      p.informarDinheiro(null);
      p.valor(12200);
      expect(p.valido, isFalse);
      p.remover('tipo1');
      p.escolher('tipo2');
      expect(p.troco, 0);
      expect(p.valido, isTrue);
    },
  );
  test(
    'Atalhos respeitam a moeda e troco acompanha somente a forma em espécie',
    () {
      expect(notasRecebimento('BRL'), [10, 20, 50, 100, 200]);
      expect(notasRecebimento('USD'), isNot(contains(200)));
      expect(notasRecebimento('XYZ'), isEmpty);
      final req = LiquidarVendaNaoLiquidadaInput(
        codigoTipoRecebimento: 'tipo2',
        valorRecebido: 122,
        itens: const [],
        troco: 20,
        recebimentos: const [
          RecebimentoFormaInput(codigo: 'tipo2', valor: 42),
          RecebimentoFormaInput(codigo: 'tipo1', valor: 80),
        ],
      );
      final formas = req.toJson()['recebimentos'] as List;
      expect(formas.first.containsKey('troco'), isFalse);
      expect(formas.last['troco'], 20);
      expect(formas.last['valor'], 80);
    },
  );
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
      expect(p.valido, isTrue);
      expect(p.troco, 1);
      p.digitar('tipo2', 0);
      expect(p.troco, 0);
      p.completar('tipo3');
      expect(p.formas, {'tipo1': 10000, 'tipo3': 2199});
      p.digitar('tipo4', null);
      expect(p.valido, isFalse);
      p.digitar('tipo4', 0);
      expect(p.valido, isTrue);
    },
  );
  test(
    'Divisão parcial preserva o bruto e recalcula os centavos após edição',
    () {
      final p =
          PlanoRecebimento(18000)
            ..valor(12200)
            ..mudarModo(true);
      expect(p.valido, isFalse);
      p.digitar('tipo1', 10000);
      p.completar('tipo2');
      expect(p.formas['tipo2'], 2200);
      p.digitar('tipo2', 3000);
      p.digitar('tipo3', 2200);
      p.digitar('tipo4', 2000);
      expect(p.formas.values, [5000, 3000, 2200, 2000]);
      expect(p.restante, 5800);
      expect(p.troco, 5000);
      expect(p.podeConfirmar(false), isFalse);
      expect(p.podeConfirmar(true), isTrue);
      p.digitar('tipo4', 7001);
      expect(p.valido, isFalse);
      expect(p.falta, -1);
      p.digitar('tipo4', null);
      expect(p.temErro, isTrue);
      expect(p.valido, isFalse);
      p.remover('tipo4');
      p.digitar('tipo1', 4999);
      expect(p.entregue, isNull);
      p.escolher('tipo4');
      expect(p.formas['tipo4'], 2001);
      expect(p.podeConfirmar(false), isFalse);
      p.mudarModo(false);
      expect(p.formas, isEmpty);
      expect(p.agora, 12200);
      expect(p.valido, isFalse);
    },
  );

  test('Troco não converte Pix em espécie e independe da ordem', () {
    for (final primeiro in [true, false]) {
      final p = PlanoRecebimento(12200)..mudarModo(true);
      if (primeiro) p.digitar('tipo2', 4200);
      p.digitar('tipo1', 10000);
      if (!primeiro) p.digitar('tipo2', 4200);
      expect(p.formas, {'tipo2': 4200, 'tipo1': 8000});
      expect(p.troco, 2000);
      expect(p.agora, 12200);
      expect(p.podeConfirmar(false), isTrue);
      p.digitar('tipo2', 12201);
      expect(p.valido, isFalse);
      p.digitar('tipo2', 12200);
      expect(p.valido, isFalse);
      p.remover('tipo2');
      expect(p.dinheiro, 10000);
      expect(p.troco, 0);
      p.remover('tipo1');
      p.digitar('tipo4', 15000);
      expect(p.valido, isFalse);
      expect(p.troco, 0);
    }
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
