import 'package:flutter_test/flutter_test.dart';
import 'package:sixpos/data/models/caixa_models.dart';

void main() {
  final sessoes = [
    CaixaSessao.fromJson({'idSessaoCaixa': 'a', 'nomeCaixa': 'Caixa 1'}),
    CaixaSessao.fromJson({'idSessaoCaixa': 'b', 'idCaixaOuGuiche': '2'}),
  ];
  final caixas = [CaixaOuGuiche(id: '2', nome: 'Balcão')];
  test('origem vem da sessão do movimento na lista consolidada', () {
    for (final (id, nome) in [('a', 'Caixa 1'), ('b', 'Balcão'), ('x', null)]) {
      final movimento = MovimentoCaixa.fromJson({'idSessaoCaixa': id});
      expect(movimento.nomeDoCaixa(sessoes, caixas), nome);
    }
  });
  test(
    'recebimento financeiro com operação permite consulta e orienta cancelamento na agenda',
    () {
      final movimento = MovimentoCaixa.fromJson({
        'tipoMovimento': 'RECEBIMENTO_FINANCEIRO',
        'codigoOperacao': 123,
      });
      expect(movimento.identificadorVendaVinculada, '123');
      expect(movimento.recebimentoVinculadoAoFinanceiro, isTrue);
    },
  );
  test('recebimento de OS sem referência continua vinculado ao financeiro', () {
    final movimento = MovimentoCaixa.fromJson({'tipoMovimento': 'ATENDIMENTO_TECNICO'});
    expect(movimento.ehRecebimento, isTrue);
    expect(movimento.recebimentoVinculadoAoFinanceiro, isTrue);
    expect(movimento.identificadorVendaVinculada, isNull);
  });
  test('venda antiga usa referência e lançamento avulso não vira venda', () {
    for (final (tipo, referencia, esperado) in [
      ('VENDA', 'legado', 'legado'),
      ('VENDA', 'Sem referência', null),
      ('RECEBIMENTO_FINANCEIRO', 'comprovante', null),
      ('ABERTURA_CAIXA', 'comprovante', null),
    ]) {
      final movimento = MovimentoCaixa.fromJson({
        'tipoMovimento': tipo,
        'referencia': referencia,
      });
      expect(movimento.identificadorVendaVinculada, esperado);
      expect(movimento.recebimentoVinculadoAoFinanceiro, isFalse);
    }
  });
}
