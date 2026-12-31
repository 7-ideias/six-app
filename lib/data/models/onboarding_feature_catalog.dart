/// Stable company-level presentation preferences. Not an authorization model.
/// Operational records, settings, SUPER tools and pending approvals are never
/// suppressed by these keys.
abstract final class OnboardingFeatureCatalog {
  static const groups = <String, List<String>>{
    'operations': [
      'VENDA',
      'ASSISTENCIA',
      'CONSULTA_VENDAS',
      'COMPRAS',
      'RESERVAS',
      'DEVOLUCOES',
      'CAIXA',
    ],
    'catalog': [
      'PRODUTOS_SERVICOS',
      'ESTOQUE',
      'CATALOGO_VIRTUAL',
      'ETIQUETAS',
    ],
    'people': ['CLIENTES', 'FORNECEDORES', 'COLABORADORES', 'DESEMPENHO'],
    'financial': ['FINANCEIRO_EMPRESA', 'FINANCEIRO_PESSOAL'],
  };

  static const webDestinations = <String, String>{
    'operationsPointOfSale': 'VENDA',
    'operationsTechnicalServices': 'ASSISTENCIA',
    'operationsSales': 'CONSULTA_VENDAS',
    'operationsPurchases': 'COMPRAS',
    'operationsReservations': 'RESERVAS',
    'operationsReturns': 'DEVOLUCOES',
    'cash': 'CAIXA',
    'catalogProducts': 'PRODUTOS_SERVICOS',
    'catalogServices': 'PRODUTOS_SERVICOS',
    'catalogCategories': 'PRODUTOS_SERVICOS',
    'catalogStock': 'ESTOQUE',
    'catalogPublicPage': 'CATALOGO_VIRTUAL',
    'catalogLabels': 'ETIQUETAS',
    'peopleCustomers': 'CLIENTES',
    'peopleSuppliers': 'FORNECEDORES',
    'peopleCollaborators': 'COLABORADORES',
    'peoplePerformance': 'DESEMPENHO',
    'financialAgenda': 'FINANCEIRO_EMPRESA',
    'personalAgenda': 'FINANCEIRO_PESSOAL',
  };

  static const mobileActions = <String, String>{
    'new-sale': 'VENDA',
    'new-service': 'ASSISTENCIA',
    'consult-sales': 'CONSULTA_VENDAS',
    'purchases': 'COMPRAS',
    'return': 'DEVOLUCOES',
    'cash': 'CAIXA',
  };

  static const mobileManagement = <String, String>{
    'PRODUTOS_SERVICOS': 'PRODUTOS_SERVICOS',
    'ESTOQUE': 'ESTOQUE',
    'CATALOGO_VIRTUAL': 'CATALOGO_VIRTUAL',
    'RESERVAS': 'RESERVAS',
    'CLIENTES': 'CLIENTES',
    'FORNECEDORES': 'FORNECEDORES',
    'COLABORADORES': 'COLABORADORES',
    'DESEMPENHO': 'DESEMPENHO',
    'EMPRESA': 'FINANCEIRO_EMPRESA',
    'PESSOAL': 'FINANCEIRO_PESSOAL',
  };

  static const labelKeys = <String, String>{
    'VENDA': 'web.navigation.operations.pos',
    'ASSISTENCIA': 'web.navigation.operations.technicalService',
    'CONSULTA_VENDAS': 'web.navigation.operations.sales',
    'COMPRAS': 'web.navigation.operations.purchases',
    'RESERVAS': 'web.navigation.catalog.reservations',
    'DEVOLUCOES': 'web.navigation.operations.returns',
    'CAIXA': 'web.navigation.operations.cash',
    'PRODUTOS_SERVICOS': 'gestao.catalog.productsServices',
    'ESTOQUE': 'web.navigation.catalog.stock',
    'CATALOGO_VIRTUAL': 'catalog.publicPage.title',
    'ETIQUETAS': 'catalogHub.modules.labels',
    'CLIENTES': 'web.navigation.people.customers',
    'FORNECEDORES': 'gestao.people.suppliers',
    'COLABORADORES': 'web.navigation.people.collaborators',
    'DESEMPENHO': 'web.navigation.people.performance',
    'FINANCEIRO_EMPRESA': 'space.EMPRESA',
    'FINANCEIRO_PESSOAL': 'space.PESSOAL',
  };

  static Set<String> get codes => groups.values.expand((e) => e).toSet();
}
