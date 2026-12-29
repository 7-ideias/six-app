import 'package:flutter/material.dart';
import 'six_i18n.dart';

const imageWords = <String, List<String>>{
  'PDV_FRENTE_WEB': ['Frente de caixa · Web', 'Checkout · Web', 'Caja · Web'],
  'PDV_FRENTE_MOBILE': [
    'Frente de caixa · Mobile',
    'Checkout · Mobile',
    'Caja · Mobile',
  ],
  'PDV_SELECAO_WEB': [
    'Seleção de itens · Web',
    'Item selection · Web',
    'Selección de artículos · Web',
  ],
  'PDV_SELECAO_MOBILE': [
    'Seleção de itens · Mobile',
    'Item selection · Mobile',
    'Selección de artículos · Mobile',
  ],
  'WEB_HEADER': ['Cabeçalhos web', 'Web headers', 'Encabezados web'],
  'CATALOGO_WEB': ['Catálogo · Web', 'Catalog · Web', 'Catálogo · Web'],
  'CATALOGO_MOBILE': [
    'Catálogo · Mobile',
    'Catalog · Mobile',
    'Catálogo · Mobile',
  ],
  'PESSOAS_MOBILE': ['Pessoas', 'People', 'Personas'],
  'FINANCEIRO_MOBILE': ['Financeiro', 'Finance', 'Finanzas'],
  'GESTAO': ['Gestão', 'Management', 'Gestión'],
  'HOME_WEB': ['Meu dia · Web', 'My day · Web', 'Mi día · Web'],
  'HOME_MOBILE': ['Meu dia · Mobile', 'My day · Mobile', 'Mi día · Mobile'],
  'VENDAS_MOBILE': ['Vendas', 'Sales', 'Ventas'],
  'ATENDIMENTO': ['Atendimento', 'Customer service', 'Atención'],
  'title': [
    'Personalizar imagens',
    'Customize images',
    'Personalizar imágenes',
  ],
  'gallery': ['Galeria SIXOAPP', 'SIXOAPP gallery', 'Galería SIXOAPP'],
  'file': ['Enviar imagem', 'Upload image', 'Subir imagen'],
  'camera': ['Tirar fotografia', 'Take photo', 'Tomar foto'],
  'edit': ['Ajustar enquadramento', 'Adjust crop', 'Ajustar encuadre'],
  'history': [
    'Histórico de versões',
    'Version history',
    'Historial de versiones',
  ],
  'reset': ['Restaurar padrão', 'Restore default', 'Restaurar predeterminada'],
  'resetAll': ['Restaurar todas', 'Reset all', 'Restaurar todas'],
  'resetArea': ['Restaurar módulo', 'Reset module', 'Restaurar módulo'],
  'custom': ['Personalizadas', 'Customized', 'Personalizadas'],
  'draft': ['Rascunho', 'Draft', 'Borrador'],
  'publish': [
    'Concluir e publicar',
    'Finish and publish',
    'Finalizar y publicar',
  ],
  'discard': ['Descartar rascunhos', 'Discard drafts', 'Descartar borradores'],
  'published': [
    'Imagens publicadas',
    'Images published',
    'Imágenes publicadas',
  ],
  'confirm': ['Confirmar', 'Confirm', 'Confirmar'],
  'impact': [
    'Imagens afetadas neste comércio',
    'Images affected in this business',
    'Imágenes afectadas en este comercio',
  ],
  'onlyDraft': [
    'A alteração ficará em rascunho até a publicação.',
    'Changes stay in draft until published.',
    'El cambio quedará en borrador hasta la publicación.',
  ],
  'visible': [
    'Todos neste comércio verão as alterações.',
    'Everyone in this business will see the changes.',
    'Todos en este comercio verán los cambios.',
  ],
  'upload': ['Salvar rascunho', 'Save draft', 'Guardar borrador'],
  'low': [
    'Resolução abaixo da recomendada. A imagem poderá perder nitidez.',
    'Below the recommended resolution. The image may look blurry.',
    'Resolución inferior a la recomendada. La imagen puede perder nitidez.',
  ],
  'zoom': ['Zoom', 'Zoom', 'Zoom'],
  'move': [
    'Arraste para reposicionar',
    'Drag to reposition',
    'Arrastra para mover',
  ],
  'permission': [
    'Você não tem permissão para esta ação.',
    'You do not have permission for this action.',
    'No tienes permiso para esta acción.',
  ],
  'scope': [
    'Onde aplicar a imagem?',
    'Where should this image be used?',
    '¿Dónde aplicar la imagen?',
  ],
  'global': ['Imagem global', 'Global image', 'Imagen global'],
  'local': [
    'Somente neste comércio',
    'This business only',
    'Solo en este comercio',
  ],
  'globalImpact': [
    'Muda o padrão de todos os comércios que usam esta imagem. As imagens personalizadas serão mantidas.',
    'Changes the default for every business using this image. Custom images are preserved.',
    'Cambia la opción predeterminada de todos los comercios que usan esta imagen. Se mantienen las imágenes personalizadas.',
  ],
  'publishGlobal': [
    'Publicar imagem global',
    'Publish global image',
    'Publicar imagen global',
  ],
  'planPartial': [
    'Plano salvo. Não foi possível salvar a configuração de imagens. Edite o plano para tentar novamente.',
    'Plan saved. Image settings failed to save. Edit the plan to retry.',
    'Plan guardado. No se guardó la configuración de imágenes. Edita el plan para volver a intentarlo.',
  ],
  'planInvalid': [
    'Confira os limites de versões e retenção.',
    'Check version and retention limits.',
    'Revisa los límites de versiones y retención.',
  ],
  'planSaved': [
    'Configuração de imagens salva.',
    'Image settings saved.',
    'Configuración de imágenes guardada.',
  ],
  'saveRule': [
    'Salvar configuração de imagens',
    'Save image settings',
    'Guardar configuración de imágenes',
  ],
  'paidHint': [
    'Permite ao ADMIN editar imagens com assinatura paga ativa.',
    'Allows the ADMIN to edit images with an active paid subscription.',
    'Permite al ADMIN editar imágenes con una suscripción de pago activa.',
  ],
  'copyPlan': [
    'Criar plano a partir deste',
    'Create plan from this one',
    'Crear plan a partir de este',
  ],
  'copyHint': [
    'Copia preços, condições e traduções para um rascunho. Configure as imagens abaixo. Revise os limites de armazenamento e publique pela web.',
    'Copies prices, terms and translations to a draft. Set up images below. Review storage limits and publish on the web.',
    'Copia precios, condiciones y traducciones a un borrador. Configura las imágenes abajo. Revisa los límites de almacenamiento y publica en la web.',
  ],
  'newCode': ['Novo código do plano', 'New plan code', 'Nuevo código del plan'],
  'codeHint': [
    'Use de 2 a 40 letras de A a Z, números ou _',
    'Use 2–40 letters A–Z, numbers or _',
    'Usa de 2 a 40 letras de A a Z, números o _',
  ],
  'draftCreated': ['Rascunho criado.', 'Draft created.', 'Borrador creado.'],
  'plans': ['Planos e imagens', 'Plans and images', 'Planes e imágenes'],
  'upgrade': [
    'Escolha um plano pago com personalização de imagens para editar.',
    'Choose a paid plan with image customization to edit.',
    'Elige un plan de pago con personalización de imágenes para editar.',
  ],
  'versions': [
    'Versões anteriores (1–50)',
    'Previous versions (1–50)',
    'Versiones anteriores (1–50)',
  ],
  'days': [
    'Retenção em dias (1–365)',
    'Retention in days (1–365)',
    'Retención en días (1–365)',
  ],
  'segment': ['Segmento', 'Industry', 'Segmento'],
  'name': ['Nome da imagem', 'Image name', 'Nombre de imagen'],
  'error': [
    'Não foi possível concluir. Confira a conexão e o arquivo (até 6 MB).',
    'Could not finish. Check the connection and file (up to 6 MB).',
    'No se pudo completar. Revisa la conexión y el archivo (hasta 6 MB).',
  ],
  'conflict': [
    'O rascunho mudou. Atualize antes de tentar novamente.',
    'Draft changed. Refresh before retrying.',
    'El borrador cambió. Actualiza antes de reintentar.',
  ],
  'empty': [
    'Nenhuma imagem encontrada',
    'No images found',
    'No se encontraron imágenes',
  ],
  'all': ['Todos', 'All', 'Todos'],
  'active': ['Em uso', 'In use', 'En uso'],
  'search': [
    'Buscar imagem ou módulo',
    'Search images or modules',
    'Buscar imagen o módulo',
  ],
  'apply': ['Usar esta imagem', 'Use this image', 'Usar esta imagen'],
  'pair': ['Ajustar também para', 'Also adjust for', 'Ajustar también para'],
  'saved': ['Rascunho salvo', 'Draft saved', 'Borrador guardado'],
  'remove': [
    'Excluir da galeria',
    'Remove from gallery',
    'Eliminar de la galería',
  ],
  'author': ['Responsável', 'Author', 'Responsable'],
  'preview': ['Prévia', 'Preview', 'Vista previa'],
};
String imageWord(BuildContext c, String key) {
  final i = switch (Localizations.localeOf(c).languageCode) {
    'en' => 1,
    'es' => 2,
    _ => 0,
  };
  return c.t('commerceImages.$key', fallback: imageWords[key]?[i] ?? key);
}
