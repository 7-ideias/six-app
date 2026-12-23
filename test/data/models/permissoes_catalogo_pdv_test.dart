import 'package:flutter_test/flutter_test.dart';
import 'package:sixpos/core/utils/catalogo_selecao_pdv.dart';
import 'package:sixpos/data/models/colaborador_autorizacoes_model.dart';
import 'package:sixpos/data/models/permissao_colaborador.dart';
import 'package:sixpos/data/models/produto_model.dart';

void main() {
  test('convite restrito, edição independente e leitura de acesso legado', () {
    final selecao = {
      PermissaoColaborador.receber,
      PermissaoColaborador.estornar,
      PermissaoColaborador.perdas,
    };
    final convite = PermissaoColaborador.codigosConvite(selecao);
    expect(convite, containsAll(['CAIXA_RECEBER', 'CAIXA_RECEBER_PROPRIAS',
      'CAIXA_ESTORNAR_PROPRIOS', 'VENDAS_PERDAS_PROPRIAS']));
    expect(convite, isNot(contains('FINANCEIRO_ACESSAR')));
    final dados = <String, dynamic>{
      'objLancamentosFinanceirosPode': {'podeReceberNoCaixa': true},
    };
    expect(PermissaoColaborador.ler(dados), containsAll([
      PermissaoColaborador.financeiroEmpresa, PermissaoColaborador.receberTodas,
    ]));
    selecao.add(PermissaoColaborador.estornarTodos);
    PermissaoColaborador.aplicar(dados, selecao);
    expect(PermissaoColaborador.ler(dados), selecao);
    expect(dados['permissoesAdicionais'], isNot(contains('CAIXA_ESTORNAR_PROPRIOS')));
  });

  test(
    'cadastro por código independe de editar produtos e receber no caixa',
    () {
      final acesso = ColaboradorAutorizacoesModel.fromJson({
        'permissoesAdicionais': ['PRODUTOS_CADASTRAR'],
        'objProdutosPode': {'podeEditarProduto': false},
      });
      expect(acesso.podeCadastrarProduto, isTrue);
      expect(acesso.objProdutosPode.podeEditarProduto, isFalse);
      expect(acesso.podeCadastrarServico, isFalse);
      expect(acesso.objLancamentosFinanceirosPode.podeReceberNoCaixa, isFalse);
    },
  );

  test(
    'permissões do cadastro fazem ida e volta preservando comissões e campos antigos',
    () {
      final dados = <String, dynamic>{
        'podeFazerDevolucao': true,
        'objVendasPode': {'comissaoDeVendas': 4},
      };

      for (final p in PermissaoColaborador.values.where((p) => p.usaAutorizacoesDoCadastro)) {
        final selecao = {
          p,
          if (p.operacaoAssistencia) PermissaoColaborador.assistencia,
          for (final entry in PermissaoColaborador.alcances.entries)
            if (entry.value == p) entry.key,
        };
        PermissaoColaborador.aplicar(dados, selecao);
        expect(PermissaoColaborador.ler(dados), selecao);
        expect(dados['objVendasPode']['comissaoDeVendas'], 4);
        expect(dados['podeFazerDevolucao'], true);
      }
      expect(PermissaoColaborador.iniciais(), {PermissaoColaborador.agendaPessoal});
      expect(PermissaoColaborador.ler({}), contains(PermissaoColaborador.agendaPessoal));
      expect(PermissaoColaborador.codigosConvite({}), contains('AGENDA_PESSOAL_DESABILITADA'));
      expect(PermissaoColaborador.codigosConvite(PermissaoColaborador.iniciais()), isEmpty);
    },
  );

  test('catálogo vazio orienta segundo cada autorização', () {
    final vazio = CatalogoSelecaoPdv({'PRODUTO': [], 'SERVICO': []});
    expect(
      vazio
          .orientacao('PRODUTO', criarProduto: false, criarServico: false)
          .acao,
      AcaoCatalogo.voltar,
    );
    expect(
      vazio.orientacao('PRODUTO', criarProduto: true, criarServico: false).acao,
      AcaoCatalogo.criarProduto,
    );
    expect(
      vazio.orientacao('PRODUTO', criarProduto: false, criarServico: true).acao,
      AcaoCatalogo.criarServico,
    );
  });

  test(
    'inatividade, falha de consulta e busca sem resultado têm estados próprios',
    () {
      final item = ProdutoModel.fromJson({'ativo': false});
      final catalogo = CatalogoSelecaoPdv({
        'PRODUTO': [item],
        'SERVICO': [],
      });
      expect(
        catalogo
            .orientacao('PRODUTO', criarProduto: false, criarServico: false)
            .titulo,
        'pdv.empty.inactiveProducts',
      );
      expect(
        CatalogoSelecaoPdv({
          'PRODUTO': null,
          'SERVICO': [],
        }).orientacao('PRODUTO', criarProduto: false, criarServico: false),
        OrientacaoCatalogo.erro,
      );
      final ativos = CatalogoSelecaoPdv({
        'PRODUTO': [item.copyWith(ativo: true)],
        'SERVICO': [],
      });
      expect(
        ativos.orientacao('PRODUTO', criarProduto: true, criarServico: true),
        OrientacaoCatalogo.filtro,
      );
    },
  );
}
