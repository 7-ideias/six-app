import '../../../l10n/app_localizations.dart';

String guideTitle(AppLocalizations t, String path) {
  final name = path
      .split('/')
      .last
      .replaceFirst(RegExp(r'\.md$', caseSensitive: false), '');
  return switch (name) {
    'vendas' || 'sales' || 'ventas' => t.procedimentosOperationSale,
    'pdf-compartilhamento' ||
    'pdf-sharing' ||
    'pdf-compartir' => t.helpGuidePdf,
    'atendimento-tecnico' ||
    'technical-service' ||
    'asistencia-tecnica' => t.helpGuideService,
    'produtos-servicos' ||
    'products-services' ||
    'productos-servicios' => t.helpGuideProducts,
    'clientes' || 'customers' => t.helpGuideClients,
    'fornecedores' || 'suppliers' || 'proveedores' => t.helpGuideSuppliers,
    'colaboradores' || 'collaborators' => t.helpGuideCollaborators,
    'compras' || 'purchases' => t.helpGuidePurchases,
    'configuracoes' || 'settings' || 'configuracion' => t.helpGuideSettings,
    'conta' || 'account' || 'cuenta' => t.helpGuideAccount,
    'suporte' || 'support' || 'soporte' => t.helpGuideSupport,
    'financeiro' || 'finance' || 'financiero' => t.helpGuideFinance,
    'permissoes' || 'permissions' || 'permisos' => t.helpGuidePermissions,
    _ =>
      name.isEmpty
          ? t.helpGuide
          : '${t.helpGuide} · ${name.replaceAll(RegExp(r"[-_]"), " ")}',
  };
}
