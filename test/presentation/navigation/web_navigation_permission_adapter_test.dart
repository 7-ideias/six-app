import 'package:flutter_test/flutter_test.dart';
import 'package:sixpos/presentation/navigation/web_navigation_item.dart';
import 'package:sixpos/presentation/navigation/web_navigation_permission_adapter.dart';
import 'package:sixpos/presentation/navigation/web_navigation_registry.dart';
import 'package:sixpos/providers/colaborador_autorizacoes_provider.dart';

import 'package:sixpos/data/models/colaborador_autorizacoes_model.dart';

void main() {
  group('WebNavigationPermissionAdapter', () {
    test(
      'ADMIN enxerga todas as areas V1, incluindo lacunas conservadoras',
      () {
        final List<WebNavigationItem> visible = _visibleItemsFor(
          _FakeAutorizacoesProvider(admin: true),
        );

        expect(_topLevelIds(visible), <String>[
          WebNavigationIds.home,
          WebNavigationIds.operations,
          WebNavigationIds.catalog,
          WebNavigationIds.people,
          WebNavigationIds.financial,
          WebNavigationIds.settings,
        ]);
        expect(
          _childIds(_requiredItem(visible, WebNavigationIds.operations)),
          contains(WebNavigationIds.cash),
        );
        expect(
          _childIds(_requiredItem(visible, WebNavigationIds.people)),
          contains(WebNavigationIds.peopleCollaborators),
        );
        expect(
          _childIds(_requiredItem(visible, WebNavigationIds.people)),
          contains(WebNavigationIds.peoplePerformance),
        );
      },
    );

    test(
      'colaborador de venda enxerga Frente de caixa e Reservas no Catalogo',
      () {
        final List<WebNavigationItem> visible = _visibleItemsFor(
          _FakeAutorizacoesProvider(podeFazerVenda: true),
        );

        expect(_topLevelIds(visible), <String>[
          WebNavigationIds.home,
          WebNavigationIds.operations,
          WebNavigationIds.catalog,
        ]);
        expect(
          _childIds(_requiredItem(visible, WebNavigationIds.operations)),
          <String>[
            WebNavigationIds.operationsPos,
          ],
        );
        expect(
          _childIds(_requiredItem(visible, WebNavigationIds.catalog)),
          <String>[WebNavigationIds.operationsReservations],
        );
      },
    );

    test('colaborador de assistencia enxerga apenas Assistencias tecnicas', () {
      final List<WebNavigationItem> visible = _visibleItemsFor(
        _FakeAutorizacoesProvider(podeAcompanharAssistenciaTecnica: true),
      );

      expect(_topLevelIds(visible), <String>[
        WebNavigationIds.home,
        WebNavigationIds.operations,
      ]);
      expect(
        _childIds(_requiredItem(visible, WebNavigationIds.operations)),
        <String>[WebNavigationIds.operationsTechnicalServices],
      );
    });

    test('Operacoes fica invisivel quando nenhum filho e permitido', () {
      final List<WebNavigationItem> visible = _visibleItemsFor(
        _FakeAutorizacoesProvider(),
      );

      expect(_topLevelIds(visible), <String>[WebNavigationIds.home]);
      expect(_findItem(visible, WebNavigationIds.operations), isNull);
    });

    test('Catalogo parcial com estoque nao libera Produtos nem Servicos', () {
      final List<WebNavigationItem> visible = _visibleItemsFor(
        _FakeAutorizacoesProvider(podeVerEstoqueDeProduto: true),
      );

      expect(_topLevelIds(visible), <String>[
        WebNavigationIds.home,
        WebNavigationIds.catalog,
      ]);
      expect(
        _childIds(_requiredItem(visible, WebNavigationIds.catalog)),
        <String>[WebNavigationIds.catalogStock],
      );
    });

    test('permissao de catalogo libera apenas o hub de produtos', () {
      final List<WebNavigationItem> visible = _visibleItemsFor(
        _FakeAutorizacoesProvider(podeAcessarCatalogo: true),
      );

      expect(
        _childIds(_requiredItem(visible, WebNavigationIds.catalog)),
        <String>[WebNavigationIds.catalogProducts],
      );
    });

    test('Catalogo com cadastro de produto libera o hub centralizado', () {
      final List<WebNavigationItem> visible = _visibleItemsFor(
        _FakeAutorizacoesProvider(podeCadastrarProduto: true),
      );

      expect(
        _childIds(_requiredItem(visible, WebNavigationIds.catalog)),
        <String>[WebNavigationIds.catalogProducts],
      );
    });

    test('Pessoas parcial com clientes nao libera colaboradores', () {
      final List<WebNavigationItem> visible = _visibleItemsFor(
        _FakeAutorizacoesProvider(podeEditarCliente: true),
      );

      expect(_topLevelIds(visible), <String>[
        WebNavigationIds.home,
        WebNavigationIds.people,
      ]);
      expect(
        _childIds(_requiredItem(visible, WebNavigationIds.people)),
        <String>[WebNavigationIds.peopleCustomers],
      );
    });

    test('compras aparece somente com permissao propria', () {
      final comCompras = _visibleItemsFor(
        _FakeAutorizacoesProvider(podeConsultarCompras: true),
      );
      expect(
        _childIds(_requiredItem(comCompras, WebNavigationIds.operations)),
        <String>[WebNavigationIds.operationsPurchases],
      );
      final semCompras = _visibleItemsFor(
        _FakeAutorizacoesProvider(podeEditarCliente: true),
      );
      expect(
        _findItem(semCompras, WebNavigationIds.operationsPurchases),
        isNull,
      );
    });

    test('fornecedores independem de permissao de clientes', () {
      final comFornecedor = _visibleItemsFor(
        _FakeAutorizacoesProvider(podeConsultarFornecedores: true),
      );
      final somenteCliente = _visibleItemsFor(
        _FakeAutorizacoesProvider(podeEditarCliente: true),
      );
      expect(
        _childIds(_requiredItem(comFornecedor, WebNavigationIds.people)),
        <String>[WebNavigationIds.peopleSuppliers],
      );
      expect(
        _findItem(somenteCliente, WebNavigationIds.peopleSuppliers),
        isNull,
      );
    });

    test('Planos aparece apenas para SUPER, logo apos Financeiro', () {
      final superVisible = _visibleItemsFor(
        _FakeAutorizacoesProvider(admin: true, superUser: true),
      );
      final ids = _topLevelIds(superVisible);
      expect(
        ids.indexOf(WebNavigationIds.adminPlans),
        ids.indexOf(WebNavigationIds.financial) + 1,
      );
      expect(
        _findItem(
          _visibleItemsFor(_FakeAutorizacoesProvider(admin: true)),
          WebNavigationIds.adminPlans,
        ),
        isNull,
      );
      expect(
        _findItem(
          _visibleItemsFor(_FakeAutorizacoesProvider()),
          WebNavigationIds.adminPlans,
        ),
        isNull,
      );
    });

    test('Painel SUPER aparece apos Campanhas somente para SUPER', () {
      for (final admin in [false, true]) {
        final ids = _topLevelIds(
          _visibleItemsFor(
            _FakeAutorizacoesProvider(admin: admin, superUser: true),
          ),
        );
        expect(
          ids.indexOf(WebNavigationIds.superPanel),
          ids.indexOf(WebNavigationIds.pushCampaigns) + 1,
        );
        expect(ids, contains(WebNavigationIds.productIdeas));
        expect(
          _findItem(
            _visibleItemsFor(_FakeAutorizacoesProvider(admin: admin)),
            WebNavigationIds.productIdeas,
          ),
          isNull,
        );
        expect(
          _findItem(
            _visibleItemsFor(_FakeAutorizacoesProvider(admin: admin)),
            WebNavigationIds.superPanel,
          ),
          isNull,
        );
      }
    });

    test('Campanhas aparece apos Planos somente para SUPER', () {
      final ids = _topLevelIds(
        _visibleItemsFor(
          _FakeAutorizacoesProvider(admin: true, superUser: true),
        ),
      );
      expect(
        ids.indexOf(WebNavigationIds.pushCampaigns),
        ids.indexOf(WebNavigationIds.adminPlans) + 1,
      );
      for (final provider in [
        _FakeAutorizacoesProvider(admin: true),
        _FakeAutorizacoesProvider(),
      ]) {
        expect(
          _findItem(_visibleItemsFor(provider), WebNavigationIds.pushCampaigns),
          isNull,
        );
      }
    });

    test('somente SUPER enxerga o painel de Imagens', () {
      final List<WebNavigationItem> superVisible = _visibleItemsFor(
        _FakeAutorizacoesProvider(superUser: true),
      );
      final List<WebNavigationItem> adminVisible = _visibleItemsFor(
        _FakeAutorizacoesProvider(admin: true),
      );

      expect(
        _topLevelIds(superVisible),
        contains(WebNavigationIds.visualAssets),
      );
      expect(_findItem(adminVisible, WebNavigationIds.visualAssets), isNull);
    });

    test('somente SUPER enxerga Usuarios do Sixo', () {
      final List<WebNavigationItem> superVisible = _visibleItemsFor(
        _FakeAutorizacoesProvider(superUser: true),
      );
      final List<WebNavigationItem> adminVisible = _visibleItemsFor(
        _FakeAutorizacoesProvider(admin: true),
      );

      expect(
        _childIds(_requiredItem(superVisible, WebNavigationIds.people)),
        contains(WebNavigationIds.peopleSixoUsers),
      );
      expect(_findItem(adminVisible, WebNavigationIds.peopleSixoUsers), isNull);
    });

    test('colaborador com relatorio nao enxerga desempenho da equipe', () {
      final List<WebNavigationItem> visible = _visibleItemsFor(
        _FakeAutorizacoesProvider(podeGerarRelatorio: true),
      );

      expect(_topLevelIds(visible), <String>[WebNavigationIds.home]);
      expect(_findItem(visible, WebNavigationIds.peoplePerformance), isNull);
    });

    test('Caixa pode aparecer dentro de Operacoes sem liberar Financeiro', () {
      final List<WebNavigationItem> visible = _visibleItemsFor(
        _FakeAutorizacoesProvider(podeReceberNoCaixa: true),
      );

      expect(_topLevelIds(visible), <String>[
        WebNavigationIds.home,
        WebNavigationIds.operations,
      ]);
      expect(
        _childIds(_requiredItem(visible, WebNavigationIds.operations)),
        <String>[WebNavigationIds.operationsPos, WebNavigationIds.cash],
      );
      expect(_findItem(visible, WebNavigationIds.financial), isNull);
    });

    test(
      'Consultar vendas não libera a agenda da empresa',
      () {
        final List<WebNavigationItem> visible = _visibleItemsFor(
          _FakeAutorizacoesProvider(podeVerQuantoVendeu: true),
        );

        expect(_topLevelIds(visible), <String>[
          WebNavigationIds.home,
          WebNavigationIds.operations,
        ]);
        expect(_findItem(visible, WebNavigationIds.financial), isNull);
        expect(
          _childIds(_requiredItem(visible, WebNavigationIds.operations)),
          <String>[WebNavigationIds.operationsSales],
        );
      },
    );

    test(
      'Financeiro da empresa independe de vendas e de caixa',
      () {
        final acesso = _FakeAutorizacoesProvider(empresa: true);
        final visible = _visibleItemsFor(acesso);
        expect(acesso.espacosFinanceiros, ['EMPRESA']);
        expect(acesso.espacosFinanceirosWeb, ['EMPRESA']);
        expect(_findItem(visible, WebNavigationIds.cash), isNull);
        expect(
          _childIds(_requiredItem(visible, WebNavigationIds.financial)),
          <String>[WebNavigationIds.financialAgenda],
        );
      },
    );

    test('pessoal pode ser o único submenu financeiro do colaborador', () {
      final visible = _visibleItemsFor(_FakeAutorizacoesProvider(podeAcessarAgendaPessoal: true));
      expect(_childIds(_requiredItem(visible, WebNavigationIds.financial)), [WebNavigationIds.personalAgenda]);
    });

    test('Configurações fica visivel apenas para ADMIN nesta etapa', () {
      final List<WebNavigationItem> collaboratorVisible = _visibleItemsFor(
        _FakeAutorizacoesProvider(podeVerQuantoVendeu: true),
      );
      final List<WebNavigationItem> adminVisible = _visibleItemsFor(
        _FakeAutorizacoesProvider(admin: true),
      );

      expect(_findItem(collaboratorVisible, WebNavigationIds.settings), isNull);
      expect(_findItem(adminVisible, WebNavigationIds.settings), isNotNull);
    });

    test('sem autorizacoes confiaveis mostra somente Inicio', () {
      final List<WebNavigationItem> visible = _visibleItemsFor(
        _FakeAutorizacoesProvider(
          loaded: false,
          podeFazerVenda: true,
          podeEditarProduto: true,
        ),
      );

      expect(_topLevelIds(visible), <String>[WebNavigationIds.home]);
    });
  });
}

List<WebNavigationItem> _visibleItemsFor(
  ColaboradorAutorizacoesProvider provider,
) {
  return WebNavigationRegistry.activeItemsForPermissions(
    WebNavigationPermissionAdapter.permissionsFor(provider),
    includeUnresolved: WebNavigationPermissionAdapter.includeUnresolvedFor(
      provider,
    ),
  );
}

List<String> _topLevelIds(List<WebNavigationItem> items) {
  return items.map((WebNavigationItem item) => item.id).toList();
}

List<String> _childIds(WebNavigationItem item) {
  return item.children.map((WebNavigationItem child) => child.id).toList();
}

WebNavigationItem _requiredItem(List<WebNavigationItem> items, String id) {
  final WebNavigationItem? item = _findItem(items, id);
  expect(item, isNotNull, reason: 'Item $id deveria existir.');
  return item!;
}

WebNavigationItem? _findItem(List<WebNavigationItem> items, String id) {
  for (final WebNavigationItem item in items) {
    for (final WebNavigationItem flattenedItem in item.flatten()) {
      if (flattenedItem.id == id) return flattenedItem;
    }
  }
  return null;
}

class _FakeAutorizacoesProvider extends ColaboradorAutorizacoesProvider {
  _FakeAutorizacoesProvider({
    this.admin = false,
    this.superUser = false,
    this.loaded = true,
    this.podeAcessarAgendaPessoal = false,
    this.podeFazerVenda = false,
    this.podeAcompanharAssistenciaTecnica = false,
    this.podeEditarCliente = false,
    this.podeConsultarFornecedores = false,
    this.podeConsultarCompras = false,
    this.podeCadastrarProduto = false,
    this.podeEditarProduto = false,
    this.podeVerEstoqueDeProduto = false,
    this.podeAcessarCatalogo = false,
    this.podeGerarRelatorio = false,
    this.podeReceberNoCaixa = false,
    this.podeVerQuantoVendeu = false,
    this.empresa = false,
  });

  final bool empresa;

  @override
  ColaboradorAutorizacoesModel get autorizacoes =>
      ColaboradorAutorizacoesModel.fromJson({
        'permissoesAdicionais': [
          if (empresa) 'FINANCEIRO_EMPRESA',
          if (podeReceberNoCaixa) 'CAIXA_RECEBER',
        ],
        'objLancamentosFinanceirosPode': {
          'podeVerQuantoVendeu': podeVerQuantoVendeu,
          'podeReceberNoCaixa': podeReceberNoCaixa,
        },
      });

  final bool admin;
  final bool superUser;
  final bool loaded;
  @override
  final bool podeAcessarAgendaPessoal;

  @override
  final bool podeFazerVenda;

  @override
  final bool podeAcompanharAssistenciaTecnica;

  @override
  final bool podeEditarCliente;

  @override
  final bool podeConsultarFornecedores;

  @override
  final bool podeConsultarCompras;

  @override
  final bool podeCadastrarProduto;

  @override
  final bool podeEditarProduto;

  @override
  final bool podeVerEstoqueDeProduto;

  @override
  final bool podeAcessarCatalogo;

  @override
  final bool podeGerarRelatorio;

  @override
  final bool podeReceberNoCaixa;

  @override
  final bool podeVerQuantoVendeu;

  @override
  bool get ehAdministrador => admin;

  @override
  bool get ehSuperUsuario => superUser;

  @override
  bool get ehColaborador => !admin;

  @override
  bool get autorizacoesCarregadasComSucesso => loaded;
}
