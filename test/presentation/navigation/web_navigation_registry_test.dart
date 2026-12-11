import 'package:flutter_test/flutter_test.dart';
import 'package:sixpos/presentation/navigation/web_navigation_item.dart';
import 'package:sixpos/presentation/navigation/web_navigation_registry.dart';

void main() {
  group('WebNavigationRegistry', () {
    test('declara a estrutura ativa aprovada para a navegacao Web V1', () {
      expect(_topLevelIds(), <String>[
        WebNavigationIds.home,
        WebNavigationIds.operations,
        WebNavigationIds.catalog,
        WebNavigationIds.people,
        WebNavigationIds.visualAssets,
        WebNavigationIds.financial,
        WebNavigationIds.adminPlans,
        WebNavigationIds.pushCampaigns,
        WebNavigationIds.superPanel,
        WebNavigationIds.productIdeas,
        WebNavigationIds.settings,
      ]);

      final WebNavigationItem operations = _requiredItem(
        WebNavigationIds.operations,
      );
      expect(_childIds(operations), <String>[
        WebNavigationIds.operationsPos,
        WebNavigationIds.operationsTechnicalServices,
        WebNavigationIds.operationsSales,
        WebNavigationIds.cash,
        WebNavigationIds.operationsPurchases,
      ]);
      expect(_childLabels(operations), <String>[
        'Frente de caixa',
        'Assistências técnicas',
        'Consultar vendas',
        'Operações de caixa',
        'Compras',
      ]);
      expect(
        operations.children[4].destination,
        WebNavigationDestination.operationsPurchases,
      );
      final WebNavigationItem catalog = _requiredItem(WebNavigationIds.catalog);
      expect(_childIds(catalog), <String>[
        WebNavigationIds.operationsReservations,
        WebNavigationIds.catalogProducts,
        WebNavigationIds.catalogStock,
      ]);
      expect(
        catalog.children[0].destination,
        WebNavigationDestination.operationsReservations,
      );

      final WebNavigationItem people = _requiredItem(WebNavigationIds.people);
      expect(_childIds(people), <String>[
        WebNavigationIds.peopleCustomers,
        WebNavigationIds.peopleSuppliers,
        WebNavigationIds.peopleCollaborators,
        WebNavigationIds.peopleSixoUsers,
        WebNavigationIds.peoplePerformance,
      ]);

      final WebNavigationItem financial = _requiredItem(
        WebNavigationIds.financial,
      );
      expect(_childIds(financial), <String>[WebNavigationIds.financialAgenda, WebNavigationIds.personalAgenda]);

      expect(_requiredItem(WebNavigationIds.home).labelFallback, 'Início');
      expect(_requiredItem(WebNavigationIds.cash).labelFallback, 'Operações de caixa');
      expect(
        _requiredItem(WebNavigationIds.settings).labelFallback,
        'Configurações',
      );
    });

    test(
      'nao inclui itens preparatorios, legados ou acoes na arvore ativa',
      () {
        final Set<String> ids = _allActiveItems()
            .map((item) => item.id)
            .toSet();
        final Set<String> labels = _allActiveItems()
            .map((item) => item.labelFallback)
            .toSet();

        expect(ids, isNot(contains(WebNavigationIds.reports)));
        expect(ids, isNot(contains(WebNavigationIds.catalogPublicPage)));

        expect(labels, isNot(contains('Legado')));
        expect(labels, isNot(contains('Página pública')));
        expect(labels, isNot(contains('Relatórios')));
        expect(labels, isNot(contains('Fiado')));
        expect(labels, isNot(contains('Crediário')));
        expect(labels, contains('Fornecedores'));
        expect(labels, isNot(contains('Nova venda')));
        expect(labels, isNot(contains('Novo atendimento')));
        expect(labels, isNot(contains('Novo orçamento')));
        expect(labels, isNot(contains('Abrir caixa')));
        expect(labels, isNot(contains('Fechar caixa')));
        expect(labels, isNot(contains('Sangria')));
        expect(labels, isNot(contains('Suprimento')));
      },
    );

    test('mantem IDs unicos e estaveis, independentes dos labels', () {
      final List<WebNavigationItem> items = _allActiveItems();
      final List<String> ids = items.map((item) => item.id).toList();

      expect(ids.toSet(), hasLength(ids.length));
      expect(
        ids,
        containsAll(<String>[
          'home',
          'operations',
          'operations.pos',
          'operations.technical_service',
          'operations.purchases',
          'operations.reservations',
          'catalog',
          'catalog.products',
          'catalog.stock',
          'people',
          'people.customers',
          'people.suppliers',
          'people.collaborators',
          'people.sixo_users',
          'people.performance',
          'visual.assets',
          'cash',
          'financial',
          'financial.agenda',
          'settings',
        ]),
      );

      for (final WebNavigationItem item in items) {
        expect(item.id, isNot(item.labelFallback));
        expect(item.id, matches(RegExp(r'^[a-z]+(\.[a-z_]+)*$')));
        expect(item.id, isNot(_normalizedLabel(item.labelFallback)));
      }
    });

    test('limita a hierarquia ativa a grupo e filho', () {
      for (final WebNavigationItem item in WebNavigationRegistry.activeItems) {
        expect(item.maxDepth, lessThanOrEqualTo(2));
      }
    });

    test(
      'mantem relatorios apenas como item reservado fora da arvore ativa',
      () {
        expect(WebNavigationRegistry.reservedItems, hasLength(1));
        expect(WebNavigationRegistry.reservedItems.single.id, 'reports');
        expect(
          WebNavigationRegistry.reservedItems.single.destination,
          WebNavigationDestination.reports,
        );

        expect(
          WebNavigationRegistry.findActiveById(WebNavigationIds.reports),
          isNull,
        );
      },
    );

    test('prepara filtro futuro ocultando grupos sem filhos permitidos', () {
      final List<WebNavigationItem> visible =
          WebNavigationRegistry.activeItemsForPermissions(
            <WebNavigationPermission>{WebNavigationPermission.podeFazerVenda},
            includeUnresolved: false,
          );

      expect(visible.map((item) => item.id), <String>[
        WebNavigationIds.home,
        WebNavigationIds.operations,
        WebNavigationIds.catalog,
      ]);

      final WebNavigationItem operations = visible.singleWhere(
        (item) => item.id == WebNavigationIds.operations,
      );
      expect(_childIds(operations), <String>[WebNavigationIds.operationsPos]);
      final WebNavigationItem catalog = visible.singleWhere(
        (item) => item.id == WebNavigationIds.catalog,
      );
      expect(_childIds(catalog), <String>[
        WebNavigationIds.operationsReservations,
      ]);
    });

    test('exibe Compras para admin com destino valido e ordem estavel', () {
      final List<WebNavigationItem> visible =
          WebNavigationRegistry.activeItemsForPermissions(
            WebNavigationPermission.values.toSet(),
            includeUnresolved: true,
          );

      final WebNavigationItem operations = visible.singleWhere(
        (item) => item.id == WebNavigationIds.operations,
      );
      final List<String> childIds = _childIds(operations);
      final int technicalIndex = childIds.indexOf(
        WebNavigationIds.operationsTechnicalServices,
      );
      final int purchasesIndex = childIds.indexOf(
        WebNavigationIds.operationsPurchases,
      );

      expect(technicalIndex, childIds.indexOf(WebNavigationIds.operationsPos) + 1);
      expect(purchasesIndex, childIds.indexOf(WebNavigationIds.cash) + 1);
      expect(
        operations.children[purchasesIndex].destination,
        WebNavigationDestination.operationsPurchases,
      );

      final WebNavigationItem catalog = visible.singleWhere(
        (item) => item.id == WebNavigationIds.catalog,
      );
      final int reservationsIndex = _childIds(
        catalog,
      ).indexOf(WebNavigationIds.operationsReservations);
      expect(reservationsIndex, 0);
      expect(
        catalog.children[reservationsIndex].destination,
        WebNavigationDestination.operationsReservations,
      );
    });
  });
}

List<WebNavigationItem> _allActiveItems() {
  return WebNavigationRegistry.flattenActiveItems().toList();
}

List<String> _topLevelIds() {
  return WebNavigationRegistry.activeItems.map((item) => item.id).toList();
}

WebNavigationItem _requiredItem(String id) {
  final WebNavigationItem? item = WebNavigationRegistry.findActiveById(id);
  expect(item, isNotNull, reason: 'Item $id deveria existir.');
  return item!;
}

List<String> _childIds(WebNavigationItem item) {
  return item.children.map((child) => child.id).toList();
}

List<String> _childLabels(WebNavigationItem item) {
  return item.children.map((child) => child.labelFallback).toList();
}

String _normalizedLabel(String label) {
  return label
      .toLowerCase()
      .replaceAll(RegExp(r'[^a-z0-9]+'), '.')
      .replaceAll(RegExp(r'^\.+|\.+$'), '');
}
