import 'package:flutter_test/flutter_test.dart';
import 'package:sixpos/data/models/operacao_models.dart';
import 'package:sixpos/mappers/operacao_mapper.dart';

void main() {
  test('PDV associa o saldo parcial ao cliente e omite cliente avulso', () {
    Map<String, dynamic> pedido(String? cliente) =>
        OperacaoRequestMapper()
            .toRequest(
              OperacaoVendaInput(
                idCliente: cliente,
                detalhesPagamento: const DetalhesPagamentoPdv(nota: ' caixa '),
                descricao: 'Venda',
                idColaborador: 'u',
                nomeColaborador: 'Ana',
                itens: [
                  ItemVendaAtual(
                    idProduto: 'p',
                    nome: 'Peça',
                    quantidade: 1,
                    valorUnitario: 120,
                  ),
                ],
                formasPagamento: [
                  FormaPagamentoSelecionada(codigo: 'TIPO2', valor: 50),
                ],
                receberDepois: true,
              ),
            )
            .toJson();
    final venda = pedido('cliente');
    expect(venda['idCliente'], 'cliente');
    expect(venda['statusQuitada'], isFalse);
    expect(venda['notaRecebimento'], 'caixa');
    expect(venda['publicarNotaRecebimento'], isFalse);
    expect(
      (venda['objRecebimentosList'] as List).single['objGrana']['tipo2'],
      50,
    );
    expect(pedido(null).containsKey('idCliente'), isFalse);
  });
}
