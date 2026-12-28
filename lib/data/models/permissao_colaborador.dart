import 'package:flutter/material.dart';

enum GrupoPermissao {
  pessoas('staff.groups.peopleCustomers'),
  atendimento('staff.groups.atendimento'),
  catalogo('staff.groups.catalogo'),
  fornecedores('staff.groups.fornecedores'),
  compras('staff.groups.compras'),
  financeiro('staff.groups.financeiro'),
  administracao('staff.groups.administracao');

  const GrupoPermissao(this.chave);
  final String chave;
}

enum PermissaoColaborador {
  vendas(
    GrupoPermissao.atendimento,
    'VENDAS_CRIAR',
    Icons.point_of_sale_outlined,
    'staff.pos.sell',
    'staff.permission.vendas.description',
    'objVendasPode',
    'fazVenda',
  ),
  assistencia(GrupoPermissao.atendimento, 'ASSISTENCIA_TECNICA_ACESSAR', Icons.handyman_outlined,
    'web.navigation.operations.technicalService', 'staff.os.assistencia'),
  criarOs(GrupoPermissao.atendimento, 'ASSISTENCIA_TECNICA_CRIAR', Icons.add_circle_outline,
    'staff.os.criarOs', 'staff.os.criarOs', 'objAssistenciaTecnicaPode', 'lancaServico'),
  tecnicoOs(GrupoPermissao.atendimento, 'ASSISTENCIA_TECNICA_TECNICO', Icons.engineering_outlined,
    'staff.os.tecnicoOs', 'staff.os.tecnicoOs', 'objAssistenciaTecnicaPode', 'ehUmTecnicoEFazAssistenciaTecnica'),
  atribuirOs(GrupoPermissao.atendimento, 'ASSISTENCIA_TECNICA_ATRIBUIR', Icons.person_add_alt,
    'staff.os.atribuirOs', 'staff.os.atribuirOs'),
  entregarOs(GrupoPermissao.atendimento, 'ASSISTENCIA_TECNICA_ENTREGAR', Icons.inventory_2_outlined,
    'staff.os.entregarOs', 'staff.os.entregarOs'),
  cancelarOs(GrupoPermissao.atendimento, 'ASSISTENCIA_TECNICA_CANCELAR', Icons.cancel_outlined,
    'staff.os.cancelarOs', 'staff.os.cancelarOs'),
  restaurarOs(GrupoPermissao.atendimento, 'ASSISTENCIA_TECNICA_RESTAURAR', Icons.restore,
    'staff.os.restaurarOs', 'staff.os.restaurarOs'),
  receberOs(GrupoPermissao.atendimento, 'ASSISTENCIA_TECNICA_RECEBER', Icons.payments_outlined,
    'staff.os.receberOs', 'staff.os.receberOs'),
  consultarTodasOs(GrupoPermissao.atendimento, 'ASSISTENCIA_TECNICA_CONSULTAR_TODAS', Icons.search,
    'staff.os.consultarTodasOs', 'staff.os.consultarTodasOs'),
  atualizarOs(GrupoPermissao.atendimento, 'ASSISTENCIA_TECNICA_ATUALIZAR', Icons.edit_outlined,
    'staff.os.atualizarOs', 'staff.os.atualizarOs'),
  atualizarTodasOs(GrupoPermissao.atendimento, 'ASSISTENCIA_TECNICA_ATUALIZAR_TODAS', Icons.edit_note,
    'staff.os.atualizarTodasOs', 'staff.os.atualizarTodasOs'),
  clientes(
    GrupoPermissao.pessoas,
    'CLIENTES_EDITAR',
    Icons.people_alt_outlined,
    'staff.permission.clientes',
    'staff.permission.clientes.description',
    'objClientesPode',
    'podeEditarCliente',
  ),
  solicitarRevisao(GrupoPermissao.pessoas, 'CLIENTES_REVISAO_SOLICITAR', Icons.send_outlined,
    'staff.review.request', 'staff.review.requestHint'),
  aprovarRevisao(GrupoPermissao.pessoas, 'CLIENTES_REVISAO_APROVAR', Icons.fact_check_outlined,
    'staff.review.approve', 'staff.review.approveHint'),
  produtos(
    GrupoPermissao.catalogo,
    'PRODUTOS_CADASTRAR',
    Icons.inventory_2_outlined,
    'staff.permission.produtos',
    'staff.permission.produtos.description',
  ),
  servicos(
    GrupoPermissao.catalogo,
    'SERVICOS_CADASTRAR',
    Icons.design_services_outlined,
    'staff.permission.servicos',
    'staff.permission.servicos.description',
  ),
  etiquetas(
    GrupoPermissao.catalogo,
    'ETIQUETAS_GERENCIAR',
    Icons.local_offer_outlined,
    'colaboradores.labels',
    'colaboradores.labelsAccessHint',
  ),
  fornecedoresRead(
    GrupoPermissao.fornecedores,
    'FORNECEDORES_CONSULTAR',
    Icons.local_shipping_outlined,
    'suppliers.permission.read',
    'suppliers.permission.readDescription',
  ),
  fornecedoresCreate(
    GrupoPermissao.fornecedores,
    'FORNECEDORES_CADASTRAR',
    Icons.add_business_outlined,
    'suppliers.permission.create',
    'suppliers.permission.createDescription',
  ),
  fornecedoresEdit(
    GrupoPermissao.fornecedores,
    'FORNECEDORES_EDITAR',
    Icons.edit_outlined,
    'suppliers.permission.edit',
    'suppliers.permission.editDescription',
  ),
  fornecedoresDisable(
    GrupoPermissao.fornecedores,
    'FORNECEDORES_INATIVAR',
    Icons.block_outlined,
    'suppliers.permission.disable',
    'suppliers.permission.disableDescription',
  ),
  comprasRead(
    GrupoPermissao.compras,
    'COMPRAS_CONSULTAR',
    Icons.shopping_cart_outlined,
    'purchases.permission.read',
    'purchases.permission.readDescription',
  ),
  comprasCreate(
    GrupoPermissao.compras,
    'COMPRAS_CRIAR',
    Icons.add_shopping_cart_outlined,
    'purchases.permission.create',
    'purchases.permission.createDescription',
  ),
  comprasEdit(
    GrupoPermissao.compras,
    'COMPRAS_EDITAR',
    Icons.edit_note_outlined,
    'purchases.permission.edit',
    'purchases.permission.editDescription',
  ),
  comprasConfirm(
    GrupoPermissao.compras,
    'COMPRAS_CONFIRMAR',
    Icons.check_circle_outline_rounded,
    'purchases.permission.confirm',
    'purchases.permission.confirmDescription',
  ),
  comprasCancel(
    GrupoPermissao.compras,
    'COMPRAS_CANCELAR',
    Icons.cancel_outlined,
    'purchases.permission.cancel',
    'purchases.permission.cancelDescription',
  ),
  comprasReceive(
    GrupoPermissao.compras,
    'COMPRAS_RECEBER',
    Icons.inventory_2_outlined,
    'purchases.permission.receive',
    'purchases.permission.receiveDescription',
  ),
  agendaPessoal(GrupoPermissao.financeiro, 'AGENDA_PESSOAL_DESABILITADA',
    Icons.person_outline, 'staff.finance.personal', 'staff.finance.personalHint'),
  financeiroEmpresa(GrupoPermissao.financeiro, 'FINANCEIRO_EMPRESA',
      Icons.account_balance_outlined, 'staff.pos.finance', 'staff.pos.financeHint'),
  receberTodas(GrupoPermissao.atendimento, 'CAIXA_RECEBER_PROPRIAS',
      Icons.payments_outlined, 'staff.pos.sales', 'staff.pos.salesHint'),
  estornarTodos(GrupoPermissao.atendimento, 'CAIXA_ESTORNAR_PROPRIOS',
      Icons.undo_rounded, 'staff.pos.reverseScope', 'staff.pos.reverseScope'),
  perdasTodas(GrupoPermissao.atendimento, 'VENDAS_PERDAS_PROPRIAS',
      Icons.money_off, 'staff.pos.lossScope', 'staff.pos.lossScope'),
  receber(
    GrupoPermissao.financeiro,
    'CAIXA_RECEBER',
    Icons.account_balance_wallet_outlined,
    'staff.pos.receive',
    'staff.permission.receber.description',
    'objLancamentosFinanceirosPode',
    'podeReceberNoCaixa',
  ),
  categoriaCriar(GrupoPermissao.catalogo, 'CATEGORIA_CRIAR', Icons.rule_outlined,
      'six.CATEGORIA_CRIAR', 'six.permissionHint'),
  categoriaEditar(GrupoPermissao.catalogo, 'CATEGORIA_EDITAR', Icons.rule_outlined,
      'six.CATEGORIA_EDITAR', 'six.permissionHint'),
  categoriaInativar(GrupoPermissao.catalogo, 'CATEGORIA_INATIVAR', Icons.rule_outlined,
      'six.CATEGORIA_INATIVAR', 'six.permissionHint'),
  custoVer(GrupoPermissao.catalogo, 'CUSTO_VER', Icons.rule_outlined,
      'six.CUSTO_VER', 'six.permissionHint'),
  custoEditar(GrupoPermissao.catalogo, 'CUSTO_EDITAR', Icons.rule_outlined,
      'six.CUSTO_EDITAR', 'six.permissionHint'),
  estoqueInicial(GrupoPermissao.catalogo, 'ESTOQUE_INICIAL', Icons.rule_outlined,
      'six.ESTOQUE_INICIAL', 'six.permissionHint'),
  regrasProduto(GrupoPermissao.catalogo, 'REGRAS_PRODUTO', Icons.rule_outlined,
      'six.REGRAS_PRODUTO', 'six.permissionHint'),
  produtoExcluir(GrupoPermissao.catalogo, 'PRODUTO_EXCLUIR', Icons.rule_outlined,
      'six.PRODUTO_EXCLUIR', 'six.permissionHint'),
  produtoRestaurar(GrupoPermissao.catalogo, 'PRODUTO_RESTAURAR', Icons.rule_outlined,
      'six.PRODUTO_RESTAURAR', 'six.permissionHint'),
  vendaGratis(GrupoPermissao.atendimento, 'VENDA_GRATIS', Icons.rule_outlined,
      'six.VENDA_GRATIS', 'six.permissionHint'),
  alterarDataVenda(GrupoPermissao.atendimento, 'VENDAS_ALTERAR_DATA',
      Icons.edit_calendar_outlined, 'saleDate.edit', 'saleDate.description'),
  vendaPreco(GrupoPermissao.atendimento, 'VENDA_PRECO', Icons.rule_outlined,
      'six.VENDA_PRECO', 'six.permissionHint'),
  autorizarAcesso(GrupoPermissao.atendimento, 'AUTORIZAR_ACESSO', Icons.rule_outlined,
      'six.AUTORIZAR_ACESSO', 'six.permissionHint'),
  autorizarGratis(GrupoPermissao.atendimento, 'AUTORIZAR_GRATIS', Icons.rule_outlined,
      'six.AUTORIZAR_GRATIS', 'six.permissionHint'),
  autorizarPreco(GrupoPermissao.atendimento, 'AUTORIZAR_PRECO', Icons.rule_outlined,
      'six.AUTORIZAR_PRECO', 'six.permissionHint'),
  autorizarDefinitivo(GrupoPermissao.atendimento, 'AUTORIZAR_DEFINITIVO', Icons.rule_outlined,
      'six.AUTORIZAR_DEFINITIVO', 'six.permissionHint'),
  autorizarHistorico(GrupoPermissao.atendimento, 'AUTORIZAR_HISTORICO', Icons.rule_outlined,
      'six.AUTORIZAR_HISTORICO', 'six.permissionHint'),
  perdas(GrupoPermissao.atendimento, 'VENDAS_GERENCIAR_PERDAS', Icons.money_off,
    'loss.permission','loss.permissionHint'),
  cashLedger(GrupoPermissao.atendimento,'CAIXA_VER_MOVIMENTOS',Icons.receipt_long,'cashDay.allowLedger','cashDay.ledgerHint'),
  cashBalance(GrupoPermissao.atendimento,'CAIXA_VER_DINHEIRO',Icons.payments,'cashDay.allowCash','cashDay.cashHint'),
  pendenciasCaixa(GrupoPermissao.atendimento,'CAIXA_PENDENCIAS_SESSAO',Icons.point_of_sale,'receiptFlow.scopeCash','receiptFlow.pending'),
  pendenciasEmpresa(GrupoPermissao.atendimento,'CAIXA_PENDENCIAS_EMPRESA',Icons.storefront,'receiptFlow.scopeCompany','receiptFlow.pending'),
  regularizarRecebimentos(GrupoPermissao.atendimento,'CAIXA_CONCILIAR',Icons.fact_check,'receiptFlow.reconcile','receiptFlow.audit'),
  cashDifference(GrupoPermissao.atendimento,'CAIXA_VER_DIVERGENCIAS',Icons.balance,'cashDay.allowDiff','cashDay.diffHint'),
  estornar(GrupoPermissao.atendimento, 'CAIXA_ESTORNAR_RECEBIMENTOS', Icons.undo_rounded,
    'staff.pos.reverse', 'receipt.reverseHint'),
  resumo(
    GrupoPermissao.atendimento,
    'VENDAS_CONSULTAR',
    Icons.insights_outlined,
    'staff.permission.resumo',
    'staff.permission.resumo.description',
    'objLancamentosFinanceirosPode',
    'podeVerQuantoVendeu',
  ),
  relatorios(
    GrupoPermissao.financeiro,
    'RELATORIOS_GERAR',
    Icons.analytics_outlined,
    'staff.permission.relatorios',
    'staff.permission.relatorios.description',
    'objRelatoriosPode',
    'geraRelatorioDeVendas',
  ),
  permissoes(
    GrupoPermissao.administracao,
    'PERMISSOES_GERENCIAR',
    Icons.verified_user_outlined,
    'staff.permission.permissoes',
    'staff.permission.permissoes.description',
  );

  bool get operacaoAssistencia => codigo.startsWith('ASSISTENCIA_TECNICA_');

  // A seleção representa alcance amplo. No contrato, só a restrição é gravada
  // para preservar o comportamento dos vínculos anteriores aos seletores.
  static const alcances = {
    receber: receberTodas,
    estornar: estornarTodos,
    perdas: perdasTodas,
  };

  bool get operacaoFrenteCaixa =>
      this == vendas || alcances.containsKey(this) || alcances.containsValue(this);

  static String normalizarBusca(String texto) {
    return texto.trim().toLowerCase()
        .replaceAll(RegExp('[áàâãä]'), 'a')
        .replaceAll(RegExp('[éèêë]'), 'e')
        .replaceAll(RegExp('[íìîï]'), 'i')
        .replaceAll(RegExp('[óòôõö]'), 'o')
        .replaceAll(RegExp('[úùûü]'), 'u')
        .replaceAll('ç', 'c')
        .replaceAll('ñ', 'n');
  }

  static List<PermissaoColaborador> filtrar(String filtro, String Function(String) traduzir) {
    final busca = normalizarBusca(filtro);
    return values.where((permissao) =>
        normalizarBusca(traduzir(permissao.titulo)).contains(busca) ||
        normalizarBusca(traduzir(permissao.grupo.chave)).contains(busca)).toList();
  }

  const PermissaoColaborador(
    this.grupo,
    this.codigo,
    this.icone,
    this.titulo,
    this.descricao, [
    this.objeto,
    this.campo,
  ]);
  final GrupoPermissao grupo;
  final String codigo;
  final IconData icone;
  final String titulo;
  final String descricao;
  final String? objeto;
  final String? campo;

  static Set<PermissaoColaborador> iniciais() => {agendaPessoal};

  static List<String> codigosConvite(Set<PermissaoColaborador> marcadas) =>
      [for (final p in values) if (p.gravarCodigo(marcadas)) p.codigo];

  // O bloqueio é explícito para preservar os vínculos anteriores.
  bool gravarCodigo(Set<PermissaoColaborador> marcadas) {
    for (final entry in alcances.entries) {
      if (entry.value == this) {
        return marcadas.contains(entry.key) && !marcadas.contains(this);
      }
    }
    return this == agendaPessoal ? !marcadas.contains(this) : marcadas.contains(this);
  }

  // Na edição, etiquetas pertencem ao endpoint específico do vínculo.
  bool get usaAutorizacoesDoCadastro => this != etiquetas;

  static Set<PermissaoColaborador> ler(Map<String, dynamic> autorizacoes) {
    final adicionais = autorizacoes['permissoesAdicionais'];
    final resultado = {
      for (final p in values.where((p) => p.usaAutorizacoesDoCadastro))
        if ((p.objeto != null && autorizacoes[p.objeto]?[p.campo] == true) ||
            (p == produtos && autorizacoes['podeCadastrarProduto'] == true) ||
            ((adicionais is List && adicionais.contains(p.codigo)) != (p == agendaPessoal)))
          p,
    };
    final codigos = adicionais is List ? adicionais : const [];
    if (resultado.contains(receber) && !codigos.contains(receber.codigo)) {
      resultado.add(financeiroEmpresa);
    }
    for (final entry in alcances.entries) {
      resultado.remove(entry.value);
      if (resultado.contains(entry.key) && !codigos.contains(entry.value.codigo)) {
        resultado.add(entry.value);
      }
    }
    return resultado;
  }

  static void aplicar(
    Map<String, dynamic> autorizacoes,
    Set<PermissaoColaborador> marcadas,
  ) {
    for (final p in values.where((p) => p.objeto != null)) {
      final campos = Map<String, dynamic>.from(autorizacoes[p.objeto] ?? {});
      campos[p.campo!] = marcadas.contains(p);
      autorizacoes[p.objeto!] = campos;
    }
    autorizacoes['podeCadastrarProduto'] = marcadas.contains(produtos);
    autorizacoes['permissoesAdicionais'] = [
      if (marcadas.contains(receber)) receber.codigo,
      for (final p in values)
        if (p.gravarCodigo(marcadas) && p.objeto == null && p.usaAutorizacoesDoCadastro) p.codigo,
    ];
  }
}
