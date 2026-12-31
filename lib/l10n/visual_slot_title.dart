import 'package:flutter/material.dart';
import '../data/models/admin_visual_assets_models.dart';
import 'six_i18n.dart';

String visualSlotTitle(BuildContext context, AdminVisualAssetSlotPanel slot) {
  if (slot.slot.startsWith('ONBOARDING_')) {
    const stages = {
      'LANGUAGE': ['Idioma', 'Language', 'Idioma'],
      'IDENTITY': ['Identificação', 'Identity', 'Identificación'],
      'BUSINESS': ['Empresa', 'Business', 'Empresa'],
      'ACTIVITIES': ['Atividades', 'Activities', 'Actividades'],
      'REGION': ['Região', 'Region', 'Región'],
      'REVIEW': ['Revisão', 'Review', 'Revisión'],
      'SUCCESS': ['Conclusão', 'Completion', 'Finalización'],
    };
    final label = stages[slot.slot.split('_').last];
    final lang = Localizations.localeOf(context).languageCode;
    if (label != null)
      return "${slot.slot.contains('_WEB_') ? 'Web' : 'Mobile'} · Onboarding · ${label[lang == 'en'
          ? 1
          : lang == 'es'
          ? 2
          : 0]}";
  }
  if (slot.slot == 'CONNECTION_WEB') return context.t('link.artWeb');
  if (slot.slot == 'CONNECTION_MOBILE') return context.t('link.artMobile');
  if (const {
    'ATENDIMENTO_RESUMIDO',
    'ATENDIMENTO_COMPLETO',
  }.contains(slot.slot)) {
    final key =
        slot.slot == 'ATENDIMENTO_RESUMIDO'
            ? 'produto.journey.summaryTitle'
            : 'produto.journey.completeTitle';
    return 'Web + Mobile · ${context.t(key)}';
  }
  const acoesAtendimento = {
    'ATENDIMENTO_VENDAS': 'web.navigation.operations.pos',
    'ATENDIMENTO_SERVICOS': 'web.navigation.operations.technicalService',
    'ATENDIMENTO_CONSULTAR_VENDAS': 'web.navigation.operations.sales',
    'ATENDIMENTO_AUTORIZACOES': 'six.requests',
    'ATENDIMENTO_COMPRAS': 'web.navigation.operations.purchases',
    'ATENDIMENTO_OPERACOES_CAIXA': 'web.navigation.operations.cash',
    'ATENDIMENTO_DEVOLUCAO': 'web.navigation.operations.returns',
  };
  final acao = acoesAtendimento[slot.slot];
  if (acao != null) {
    return '${context.t('staff.groups.atendimento')} · ${context.t(acao)}';
  }
  final labels =
      <String, List<String>>{
        'PDV_FRENTE_WEB_FLOW_CLOSED': [
          'Web · Seu caixa está fechado',
          'Web · Your register is closed',
          'Web · Tu caja está cerrada',
        ],
        'PDV_FRENTE_WEB_FLOW_DENIED': [
          'Web · Solicite a abertura ao administrador ou a um responsável autorizado.',
          'Web · Ask an administrator or an authorized operator to open the register.',
          'Web · Solicita la apertura al administrador o a un responsable autorizado.',
        ],
        'PDV_FRENTE_WEB_FLOW_CHANGED': [
          'Web · A sessão do caixa mudou',
          'Web · The register session changed',
          'Web · La sesión de caja cambió',
        ],
        'PDV_FRENTE_WEB_FLOW_BALANCE': [
          'Web · O saldo foi atualizado',
          'Web · Balance updated',
          'Web · Saldo actualizado',
        ],
        'PDV_FRENTE_WEB_FLOW_PAID': [
          'Web · Pagamento já concluído',
          'Web · Payment already completed',
          'Web · Pago ya completado',
        ],
        'PDV_FRENTE_WEB_FLOW_SUCCESS': [
          'Web · Recebimento realizado!',
          'Web · Payment received!',
          'Web · ¡Pago recibido!',
        ],
        'PDV_FRENTE_WEB_FLOW_UNCERTAIN': [
          'Web · Estamos verificando o pagamento. Não repita a operação até a confirmação.',
          'Web · We are checking this payment. Do not repeat it until confirmed.',
          'Web · Estamos verificando el pago. No repitas la operación hasta la confirmación.',
        ],
        'PDV_FRENTE_WEB_FLOW_ANALYZE': [
          'Web · Analisar operação',
          'Web · Review operation',
          'Web · Analizar operación',
        ],
        'PDV_FRENTE_WEB_FLOW_CLOSEBLOCKED': [
          'Web · Resolva as operações pendentes antes de fechar o caixa.',
          'Web · Resolve pending operations before closing the register.',
          'Web · Resuelve las operaciones pendientes antes de cerrar la caja.',
        ],
        'PDV_FRENTE_WEB_FLOW_READY': [
          'Web · O equipamento está pronto para retirada. Deseja registrar a entrega agora?',
          'Web · The device is ready for pickup. Record the handover now?',
          'Web · El equipo está listo para retirar. ¿Registrar la entrega ahora?',
        ],
        'PDV_FRENTE_MOBILE_FLOW_CLOSED': [
          'Mobile · Seu caixa está fechado',
          'Mobile · Your register is closed',
          'Mobile · Tu caja está cerrada',
        ],
        'PDV_FRENTE_MOBILE_FLOW_DENIED': [
          'Mobile · Solicite a abertura ao administrador ou a um responsável autorizado.',
          'Mobile · Ask an administrator or an authorized operator to open the register.',
          'Mobile · Solicita la apertura al administrador o a un responsable autorizado.',
        ],
        'PDV_FRENTE_MOBILE_FLOW_CHANGED': [
          'Mobile · A sessão do caixa mudou',
          'Mobile · The register session changed',
          'Mobile · La sesión de caja cambió',
        ],
        'PDV_FRENTE_MOBILE_FLOW_BALANCE': [
          'Mobile · O saldo foi atualizado',
          'Mobile · Balance updated',
          'Mobile · Saldo actualizado',
        ],
        'PDV_FRENTE_MOBILE_FLOW_PAID': [
          'Mobile · Pagamento já concluído',
          'Mobile · Payment already completed',
          'Mobile · Pago ya completado',
        ],
        'PDV_FRENTE_MOBILE_FLOW_SUCCESS': [
          'Mobile · Recebimento realizado!',
          'Mobile · Payment received!',
          'Mobile · ¡Pago recibido!',
        ],
        'PDV_FRENTE_MOBILE_FLOW_UNCERTAIN': [
          'Mobile · Estamos verificando o pagamento. Não repita a operação até a confirmação.',
          'Mobile · We are checking this payment. Do not repeat it until confirmed.',
          'Mobile · Estamos verificando el pago. No repitas la operación hasta la confirmación.',
        ],
        'PDV_FRENTE_MOBILE_FLOW_ANALYZE': [
          'Mobile · Analisar operação',
          'Mobile · Review operation',
          'Mobile · Analizar operación',
        ],
        'PDV_FRENTE_MOBILE_FLOW_CLOSEBLOCKED': [
          'Mobile · Resolva as operações pendentes antes de fechar o caixa.',
          'Mobile · Resolve pending operations before closing the register.',
          'Mobile · Resuelve las operaciones pendientes antes de cerrar la caja.',
        ],
        'PDV_FRENTE_MOBILE_FLOW_READY': [
          'Mobile · O equipamento está pronto para retirada. Deseja registrar a entrega agora?',
          'Mobile · The device is ready for pickup. Record the handover now?',
          'Mobile · El equipo está listo para retirar. ¿Registrar la entrega ahora?',
        ],
        'PDV_FRENTE_WEB_NOVA_VENDA': [
          'Web · Nova venda',
          'Web · New sale',
          'Web · Nueva venta',
        ],
        'PDV_FRENTE_WEB_NOVA_ASSISTENCIA': [
          'Web · Nova assistência técnica',
          'Web · New repair order',
          'Web · Nueva asistencia técnica',
        ],
        'PDV_FRENTE_WEB_VENDAS_A_RECEBER': [
          'Web · Vendas a receber',
          'Web · Sales receivables',
          'Web · Ventas por cobrar',
        ],
        'PDV_FRENTE_WEB_ASSISTENCIAS_A_RECEBER': [
          'Web · Serviços a receber',
          'Web · Service receivables',
          'Web · Servicios por cobrar',
        ],
        'PDV_FRENTE_MOBILE_NOVA_VENDA': [
          'Mobile · Nova venda',
          'Mobile · New sale',
          'Mobile · Nueva venta',
        ],
        'PDV_FRENTE_MOBILE_NOVA_ASSISTENCIA': [
          'Mobile · Nova assistência técnica',
          'Mobile · New repair order',
          'Mobile · Nueva asistencia técnica',
        ],
        'PDV_FRENTE_MOBILE_VENDAS_A_RECEBER': [
          'Mobile · Vendas a receber',
          'Mobile · Sales receivables',
          'Mobile · Ventas por cobrar',
        ],
        'PDV_FRENTE_MOBILE_ASSISTENCIAS_A_RECEBER': [
          'Mobile · Serviços a receber',
          'Mobile · Service receivables',
          'Mobile · Servicios por cobrar',
        ],
        'PDV_SELECAO_WEB_PRODUTO': [
          'Web · Produtos',
          'Web · Products',
          'Web · Productos',
        ],
        'PDV_SELECAO_WEB_SERVICO': [
          'Web · Serviços',
          'Web · Services',
          'Web · Servicios',
        ],
        'PDV_SELECAO_MOBILE_PRODUTO': [
          'Mobile · Produtos',
          'Mobile · Products',
          'Mobile · Productos',
        ],
        'PDV_SELECAO_MOBILE_SERVICO': [
          'Mobile · Serviços',
          'Mobile · Services',
          'Mobile · Servicios',
        ],
        'WEB_DEVOLUCOES_HEADER': [
          'Web · Devoluções e trocas',
          'Web · Returns and exchanges',
          'Web · Devoluciones y cambios',
        ],
        'WEB_CAIXA_HEADER': [
          'Web · Caixa',
          'Web · Cash register',
          'Web · Caja',
        ],
        'WEB_ASSISTENCIAS_HEADER': [
          'Web · Assistências técnicas',
          'Web · Technical assistance',
          'Web · Asistencias técnicas',
        ],
        'WEB_COMPRAS_HEADER': [
          'Web · Compras',
          'Web · Purchases',
          'Web · Compras',
        ],
        'WEB_RESERVAS_HEADER': [
          'Web · Reservas',
          'Web · Reservations',
          'Web · Reservas',
        ],
        'WEB_PRODUTOS_HEADER': [
          'Web · Produtos',
          'Web · Products',
          'Web · Productos',
        ],
        'WEB_ESTOQUE_HEADER': [
          'Web · Estoque',
          'Web · Inventory',
          'Web · Inventario',
        ],
        'WEB_DESEMPENHO_HEADER': [
          'Web · Desempenho',
          'Web · Performance',
          'Web · Desempeño',
        ],
        'WEB_AGENDA_FINANCEIRA_HEADER': [
          'Web · Agenda financeira',
          'Web · Financial agenda',
          'Web · Agenda financiera',
        ],
        'WEB_USUARIOS_SIXO_HEADER': [
          'Web · Usuários do Sixo',
          'Web · Sixo users',
          'Web · Usuarios de Sixo',
        ],
        'CATALOGO_MOBILE_PRODUTOS_SERVICOS': [
          'Catálogo · Produtos e Serviços',
          'Catalog · Products and services',
          'Catálogo · Productos y servicios',
        ],
        'CATALOGO_MOBILE_ESTOQUE': [
          'Catálogo · Estoque',
          'Catalog · Inventory',
          'Catálogo · Inventario',
        ],
        'CATALOGO_MOBILE_CATALOGO_VIRTUAL': [
          'Catálogo · Catálogo virtual',
          'Catalog · Online catalog',
          'Catálogo · Catálogo virtual',
        ],
        'CATALOGO_MOBILE_RESERVAS': [
          'Catálogo · Reservas',
          'Catalog · Reservations',
          'Catálogo · Reservas',
        ],
        'FINANCEIRO_MOBILE_EMPRESA': [
          'Financeiro · Empresa',
          'Finances · Company',
          'Finanzas · Empresa',
        ],
        'FINANCEIRO_MOBILE_PESSOAL': [
          'Financeiro · Pessoal',
          'Finances · Personal',
          'Finanzas · Personal',
        ],
        'PESSOAS_MOBILE_CLIENTES': [
          'Pessoas · Clientes',
          'People · Customers',
          'Personas · Clientes',
        ],
        'PESSOAS_MOBILE_FORNECEDORES': [
          'Pessoas · Fornecedores',
          'People · Suppliers',
          'Personas · Proveedores',
        ],
        'PESSOAS_MOBILE_COLABORADORES': [
          'Pessoas · Colaboradores',
          'People · Employees',
          'Personas · Colaboradores',
        ],
        'PESSOAS_MOBILE_USUARIOS_SIXO': [
          'Pessoas · Usuários do Sixo (SUPER)',
          'People · Sixo users (SUPER)',
          'Personas · Usuarios de Sixo (SUPER)',
        ],
        'PESSOAS_MOBILE_DESEMPENHO': [
          'Pessoas · Desempenho do colaborador',
          'People · Employee performance',
          'Personas · Desempeño del colaborador',
        ],
        'VENDAS_MOBILE_VENDAS': [
          'Vendas · Nova venda',
          'Sales · New sale',
          'Ventas · Nueva venta',
        ],
        'VENDAS_MOBILE_RECEBER': [
          'Vendas · A receber',
          'Sales · Receivables',
          'Ventas · Por cobrar',
        ],
        'VENDAS_MOBILE_CONSULTAR': [
          'Vendas · Consultar vendas',
          'Sales · History',
          'Ventas · Consultar ventas',
        ],
        'WEB_INICIO_HEADER': ['Web · Início', 'Web · Home', 'Web · Inicio'],
        'CATALOGO_WEB_PRODUTOS': [
          'Catálogo Web · Produtos',
          'Web catalog · Products',
          'Catálogo Web · Productos',
        ],
        'CATALOGO_WEB_SERVICOS': [
          'Catálogo Web · Serviços',
          'Web catalog · Services',
          'Catálogo Web · Servicios',
        ],
        'CATALOGO_WEB_CATEGORIAS': [
          'Catálogo Web · Categorias',
          'Web catalog · Categories',
          'Catálogo Web · Categorías',
        ],
        'CATALOGO_WEB_ETIQUETAS': [
          'Catálogo Web · Etiquetas',
          'Web catalog · Labels',
          'Catálogo Web · Etiquetas',
        ],
      }[slot.slot];
  return context.t(
    slot.labelKey,
    fallback:
        labels == null
            ? slot.labelFallback
            : labels[switch (Localizations.localeOf(context).languageCode) {
              'en' => 1,
              'es' => 2,
              _ => 0,
            }],
  );
}
