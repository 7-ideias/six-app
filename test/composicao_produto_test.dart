import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:sixpos/core/utils/composicao_produto.dart';
import 'package:sixpos/core/utils/produto_cadastro_form_utils.dart';
import 'package:sixpos/data/models/produto_model.dart';
import 'package:sixpos/data/models/operacao_models.dart';
import 'package:sixpos/presentation/components/central_autorizacoes.dart';

void main() {
  test(
    'rascunho e contrato digital contêm apenas a forma, sem conteúdo da entrega',
    () {
      final cadastro =
          ComposicaoProduto()
            ..tipo = 'DIGITAL'
            ..entrega = 'LINK';
      final copia =
          ComposicaoProduto()
            ..recuperar(jsonDecode(jsonEncode(cadastro.rascunho())));
      expect(copia.entrega, 'LINK');
      final detalhes = ProdutoDetalhesModel.fromJson({
        'estrutura': 'DIGITAL',
        'entregaDigital': 'LICENCA',
        'conteudo': 'NAO-PERSISTIR',
      });
      expect(detalhes.toJson()['entregaDigital'], 'LICENCA');
      expect(jsonEncode(detalhes.toJson()), isNot(contains('NAO-PERSISTIR')));
      expect(
        ProdutoDetalhesModel.fromJson({
          'entregaDigital': 'LINK',
        }).toJson().containsKey('entregaDigital'),
        isFalse,
      );
    },
  );

  const formato = ProdutoCadastroNumberFormat(
    decimalSeparator: ',',
    thousandSeparator: '.',
  );
  test('quantidade regional do componente sobrevive ao rascunho e edição', () {
    final kit = ComposicaoProduto()..tipo = 'VIRTUAL';
    kit.nomes['azul'] = 'Camiseta · Azul';
    kit.quantidades['azul'] = '1,25';
    final retomado =
        ComposicaoProduto()..recuperar(jsonDecode(jsonEncode(kit.rascunho())));
    expect(retomado.valido(formato), isTrue);
    final dados = ProdutoDetalhesModel(
      estrutura: retomado.tipo,
      componentes: retomado.componentes(formato),
    );
    expect(dados.componentes.single['quantidade'], 1.25);
    expect(dados.componentes.single.containsKey('nome'), isFalse);
    final editado =
        ComposicaoProduto()
          ..editar(ProdutoDetalhesModel.fromJson(dados.toJson()), formato);
    expect(editado.quantidades['azul'], '1,25');
    expect(editado.tipo, 'VIRTUAL');
  });
  test(
    'kit vazio, zero e negativo são inválidos, simples descarta composição',
    () {
      final kit = ComposicaoProduto()..tipo = 'MONTADO';
      expect(kit.valido(formato), isFalse);
      for (final q in ['0', '-1', 'a', '']) {
        kit.quantidades['p'] = q;
        expect(kit.valido(formato), isFalse);
      }
      kit.tipo = 'SIMPLES';
      expect(kit.componentes(formato), isEmpty);
      expect(ProdutoDetalhesModel.fromJson({}).estrutura, 'SIMPLES');
    },
  );
  test('PDV soma linhas de uma variação e ignora serviços', () {
    ItemVendaAtual item(String id, {bool servico = false}) => ItemVendaAtual(
      idProduto: id,
      nome: id,
      quantidade: 2,
      valorUnitario: 5,
      ehServico: servico,
    );
    final venda = OperacaoVendaInput(
      descricao: '',
      idColaborador: 'c',
      nomeColaborador: 'C',
      itens: [item('a'), item('b'), item('a'), item('s', servico: true)],
      formasPagamento: [],
    );
    expect(quantidadesDaVenda(venda), {'a': 4, 'b': 2});
  });
  test('autorizar saldo não concede autorização de preço', () {
    final venda = VendaAutorizada();
    final pedido = {'meu': true, 'venda': venda.id, 'estado': 'approved'};
    expect(venda.corresponde(pedido), isTrue);
    expect(venda.corresponde({...pedido, 'estoque': true}), isFalse);
  });
}
