import 'package:flutter/material.dart';

class PlanTexts {
  const PlanTexts(this.language);
  final String language;

  factory PlanTexts.of(BuildContext context) =>
      PlanTexts(Localizations.localeOf(context).languageCode);

  String get superOnly =>
      en
          ? 'Access restricted to SUPER.'
          : es
          ? 'Acceso exclusivo para SUPER.'
          : 'Acesso exclusivo para SUPER.';
  String get refresh =>
      en
          ? 'Refresh plans'
          : es
          ? 'Actualizar planes'
          : 'Atualizar planos';
  bool get en => language == 'en';
  bool get es => language == 'es';
  String get title =>
      en
          ? 'Public plans'
          : es
          ? 'Planes públicos'
          : 'Planos públicos';
  String get eyebrow =>
      en
          ? 'COMMERCIAL CATALOG'
          : es
          ? 'CATÁLOGO COMERCIAL'
          : 'CATÁLOGO COMERCIAL';
  String get heading =>
      en
          ? 'Plans shown on the website'
          : es
          ? 'Planes exhibidos en el sitio'
          : 'Planos exibidos no site';
  String get subtitle =>
      en
          ? 'Manage prices, conditions and content without a new deployment.'
          : es
          ? 'Administra precios, condiciones y contenido sin un nuevo despliegue.'
          : 'Gerencie preços, condições e conteúdo sem realizar um novo deploy.';
  String get total =>
      en
          ? 'Total'
          : es
          ? 'Total'
          : 'Total';
  String get published =>
      en
          ? 'Published'
          : es
          ? 'Publicados'
          : 'Publicados';
  String get newPlan =>
      en
          ? 'New plan'
          : es
          ? 'Nuevo plan'
          : 'Novo plano';
  String get editPlan =>
      en
          ? 'Edit plan'
          : es
          ? 'Editar plan'
          : 'Editar plano';
  List<String> get tabs =>
      en
          ? ['General', 'Prices', 'Features', 'Terms', 'Translations']
          : es
          ? ['General', 'Precios', 'Recursos', 'Condiciones', 'Traducciones']
          : ['Geral', 'Preços', 'Recursos', 'Condições', 'Traduções'];
  String get pending =>
      en
          ? 'Unsaved changes'
          : es
          ? 'Cambios sin guardar'
          : 'Alterações pendentes';
  String get discardQuestion =>
      en
          ? 'Discard changes?'
          : es
          ? '¿Descartar los cambios?'
          : 'Descartar alterações?';
  String get discardHelp =>
      en
          ? 'You will lose the edits made in all tabs.'
          : es
          ? 'Se perderán los cambios de todas las pestañas.'
          : 'Você perderá as alterações feitas em todas as abas.';
  String get discard =>
      en
          ? 'Discard'
          : es
          ? 'Descartar'
          : 'Descartar';
  String get keepEditing =>
      en
          ? 'Keep editing'
          : es
          ? 'Seguir editando'
          : 'Continuar editando';
  String get saveChanges =>
      en
          ? 'Save changes'
          : es
          ? 'Guardar cambios'
          : 'Salvar alterações';
  String get unlimited =>
      en
          ? 'Blank for unlimited'
          : es
          ? 'Vacío para ilimitado'
          : 'Vazio para ilimitado';
  String get edit =>
      en
          ? 'Edit'
          : es
          ? 'Editar'
          : 'Editar';
  String get archive =>
      en
          ? 'Archive'
          : es
          ? 'Archivar'
          : 'Arquivar';
  String get archiveTitle =>
      en
          ? 'Archive plan?'
          : es
          ? '¿Archivar el plan?'
          : 'Arquivar plano?';
  String archiveBody(String code) =>
      en
          ? '$code will no longer be displayed publicly.'
          : es
          ? '$code dejará de mostrarse públicamente.'
          : '$code deixará de ser exibido publicamente.';
  String get archived =>
      en
          ? 'Plan archived.'
          : es
          ? 'Plan archivado.'
          : 'Plano arquivado.';
  String get created =>
      en
          ? 'Plan created.'
          : es
          ? 'Plan creado.'
          : 'Plano criado.';
  String get updated =>
      en
          ? 'Plan updated.'
          : es
          ? 'Plan actualizado.'
          : 'Plano atualizado.';
  String get cancel =>
      en
          ? 'Cancel'
          : es
          ? 'Cancelar'
          : 'Cancelar';
  String get save =>
      en
          ? 'Save'
          : es
          ? 'Guardar'
          : 'Salvar';
  String get retry =>
      en
          ? 'Try again'
          : es
          ? 'Intentar de nuevo'
          : 'Tentar novamente';
  String get empty =>
      en
          ? 'No plans registered yet.'
          : es
          ? 'Aún no hay planes registrados.'
          : 'Nenhum plano cadastrado ainda.';
  String get identification =>
      en
          ? 'Identification and publication'
          : es
          ? 'Identificación y publicación'
          : 'Identificação e publicação';
  String get code =>
      en
          ? 'Stable code'
          : es
          ? 'Código estable'
          : 'Código estável';
  String get order =>
      en
          ? 'Order'
          : es
          ? 'Orden'
          : 'Ordem';
  String get status =>
      en
          ? 'Status'
          : es
          ? 'Estado'
          : 'Status';
  String get featured =>
      en
          ? 'Featured plan'
          : es
          ? 'Plan destacado'
          : 'Plano em destaque';
  String get featuredHelp =>
      en
          ? 'Only one published plan is highlighted at a time.'
          : es
          ? 'Solo un plan publicado se destaca a la vez.'
          : 'Somente um plano publicado fica destacado por vez.';
  String get prices =>
      en
          ? 'Prices by currency and billing period'
          : es
          ? 'Precios por moneda y periodicidad'
          : 'Preços por moeda e periodicidade';
  String get addPrice =>
      en
          ? 'Add price'
          : es
          ? 'Agregar precio'
          : 'Adicionar preço';
  String get removePrice =>
      en
          ? 'Remove price'
          : es
          ? 'Eliminar precio'
          : 'Remover preço';
  String get currency =>
      en
          ? 'Currency'
          : es
          ? 'Moneda'
          : 'Moeda';
  String get amount =>
      en
          ? 'Amount'
          : es
          ? 'Valor'
          : 'Valor';
  String get periodicity =>
      en
          ? 'Billing period'
          : es
          ? 'Periodicidad'
          : 'Periodicidade';
  String get conditions =>
      en
          ? 'Commercial conditions'
          : es
          ? 'Condiciones comerciales'
          : 'Condições comerciais';
  String get trialDays =>
      en
          ? 'Trial days'
          : es
          ? 'Días de prueba'
          : 'Dias de teste';
  String get userLimit =>
      en
          ? 'User limit (empty = unlimited)'
          : es
          ? 'Límite de usuarios (vacío = ilimitado)'
          : 'Limite de usuários (vazio = ilimitado)';
  String get loyaltyMonths =>
      en
          ? 'Lock-in months'
          : es
          ? 'Meses de permanencia'
          : 'Meses de fidelidade';
  String get cancelAnytime =>
      en
          ? 'Free cancellation'
          : es
          ? 'Cancelación libre'
          : 'Cancelamento livre';
  String get translations =>
      en
          ? 'Public content by language'
          : es
          ? 'Contenido público por idioma'
          : 'Conteúdo público por idioma';
  String get name =>
      en
          ? 'Plan name'
          : es
          ? 'Nombre del plan'
          : 'Nome do plano';
  String get description =>
      en
          ? 'Short description'
          : es
          ? 'Descripción breve'
          : 'Descrição curta';
  String get cta =>
      en
          ? 'Button text'
          : es
          ? 'Texto del botón'
          : 'Texto do botão';
  String get features =>
      en
          ? 'Benefits'
          : es
          ? 'Beneficios'
          : 'Benefícios';
  String get featuresHelp =>
      en
          ? 'One benefit per line.'
          : es
          ? 'Un beneficio por línea.'
          : 'Um benefício por linha.';
  String get invalidCode =>
      en
          ? 'Use 2 to 40 uppercase letters, numbers or underscores in the code.'
          : es
          ? 'Usa entre 2 y 40 letras mayúsculas, números o guiones bajos.'
          : 'Use de 2 a 40 letras maiúsculas, números ou sublinhados no código.';
  String get invalidOrder =>
      en
          ? 'Enter a valid non-negative order.'
          : es
          ? 'Ingresa un orden válido no negativo.'
          : 'Informe uma ordem válida e não negativa.';
  String get invalidPrice =>
      en
          ? 'Check currency, amount and billing period. Do not repeat the same currency and period.'
          : es
          ? 'Revisa la moneda, el valor y la periodicidad. No repitas la misma moneda y periodicidad.'
          : 'Revise a moeda, o valor e a periodicidade. Não repita a mesma moeda e periodicidade.';
  String get invalidConditions =>
      en
          ? 'Check the commercial conditions.'
          : es
          ? 'Revisa las condiciones comerciales.'
          : 'Revise as condições comerciais.';
  String incompleteTranslation(String locale) =>
      en
          ? 'Complete name and button for $locale.'
          : es
          ? 'Completa nombre y botón para $locale.'
          : 'Preencha nome e botão para $locale.';
  String statusLabel(String value) {
    if (value == 'PUBLICADO') {
      return en
          ? 'Published'
          : es
          ? 'Publicado'
          : 'Publicado';
    }
    if (value == 'ARQUIVADO') {
      return en
          ? 'Archived'
          : es
          ? 'Archivado'
          : 'Arquivado';
    }
    return en
        ? 'Draft'
        : es
        ? 'Borrador'
        : 'Rascunho';
  }

  String periodicityLabel(String value) {
    if (value == 'GRATUITO') {
      return en
          ? 'Free'
          : es
          ? 'Gratuito'
          : 'Gratuito';
    }
    if (value == 'ANUAL') {
      return en
          ? 'Yearly'
          : es
          ? 'Anual'
          : 'Anual';
    }
    if (value == 'UNICO') {
      return en
          ? 'One time'
          : es
          ? 'Pago único'
          : 'Pagamento único';
    }
    return en
        ? 'Monthly'
        : es
        ? 'Mensual'
        : 'Mensal';
  }

  String get failed =>
      en
          ? "Could not complete the operation."
          : es
          ? "No se pudo completar la operación."
          : "Não foi possível concluir a operação.";
  String get search =>
      en
          ? 'Search by name, code or description'
          : es
          ? 'Buscar por nombre, código o descripción'
          : 'Buscar por nome, código ou descrição';
  String get none =>
      en
          ? 'No matching plans'
          : es
          ? 'Ningún plan encontrado'
          : 'Nenhum plano encontrado';
  String get actions =>
      en
          ? 'Actions'
          : es
          ? 'Acciones'
          : 'Ações';
  String field(String f) => switch (f) {
    'name' =>
      en
          ? 'Plan'
          : es
          ? 'Plan'
          : 'Plano',
    'code' => code,
    'order' => order,
    'status' => status,
    'description' => description,
    'other' =>
      en
          ? 'Other prices'
          : es
          ? 'Otros precios'
          : 'Outros preços',
    _ => periodicityLabel(f),
  };
  String filter(String f) => switch (f) {
    'PUBLICADO' => published,
    'ARQUIVADO' =>
      en
          ? 'Archived'
          : es
          ? 'Archivados'
          : 'Arquivados',
    'RASCUNHO' =>
      en
          ? 'Drafts'
          : es
          ? 'Borradores'
          : 'Rascunhos',
    _ => en ? 'All' : 'Todos',
  };
}
