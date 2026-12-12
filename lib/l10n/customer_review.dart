import 'package:flutter/widgets.dart';
import 'six_i18n.dart';

const _text = <String, List<String>>{
  'title': ['Revisão cadastral', 'Customer review', 'Revisión de datos'],
  'request': [
    'Solicitar revisão cadastral',
    'Request a review',
    'Solicitar revisión',
  ],
  'open': ['Acompanhar revisão', 'Track review', 'Ver revisión'],
  'review': ['Revisar alterações', 'Review changes', 'Revisar cambios'],
  'pending': [
    'Aguardando aprovação',
    'Awaiting approval',
    'Pendiente de aprobación',
  ],
  'active': ['Convite ativo', 'Active invitation', 'Invitación activa'],
  'pendingCount': [
    'Revisões pendentes',
    'Pending reviews',
    'Revisiones pendientes',
  ],
  'activeCount': [
    'Aguardando o cliente',
    'Waiting for customer',
    'Esperando al cliente',
  ],
  'notice': [
    'Há uma revisão de cliente para aprovar.',
    'A customer review needs approval.',
    'Hay una revisión de cliente para aprobar.',
  ],
  'remote': [
    'Enviar link de revisão',
    'Send review link',
    'Enviar enlace de revisión',
  ],
  'qr': [
    'Autorizar QR Code presencial',
    'Authorize in-person QR code',
    'Autorizar QR presencial',
  ],
  'qrHint': [
    'Confirme a identidade do cliente no balcão antes de exibir o QR Code. Ele dá acesso aos dados por 10 minutos.',
    'Verify the customer in person before showing the QR code. It grants access for 10 minutes.',
    'Confirma la identidad en persona antes de mostrar el QR. Permite acceder a los datos por 10 minutos.',
  ],
  'emailHint': [
    'O link vale por 24 horas. O cliente confirma sua identidade com um código enviado ao e-mail cadastrado.',
    'The link lasts 24 hours. A code is sent to the email on file.',
    'El enlace dura 24 horas. Se enviará un código al correo registrado.',
  ],
  'blindHint': [
    'Sem e-mail cadastrado, o cliente recebe um formulário vazio. As alterações exigem aprovação. Link válido por 24 horas.',
    'Without an email on file, customers receive a blank form. Changes require approval. Valid for 24 hours.',
    'Sin correo registrado, el cliente recibe un formulario en blanco. Los cambios requieren aprobación. Válido por 24 horas.',
  ],
  'share': [
    'Revise seus dados pelo navegador usando este link.',
    'Review your details in your browser using this link.',
    'Revisa tus datos en el navegador con este enlace.',
  ],
  'again': ['Compartilhar novamente', 'Share again', 'Volver a compartir'],
  'revoke': ['Revogar convite', 'Revoke invitation', 'Revocar invitación'],
  'selectionHint': [
    'A ação vale só para os campos marcados. Os demais ficam pendentes.',
    'Only checked fields are affected. The rest stay pending.',
    'La acción se aplica solo a los campos marcados. Los demás quedan pendientes.',
  ],
  'approve': ['Aprovar alterações', 'Approve changes', 'Aprobar cambios'],
  'reject': ['Rejeitar alterações', 'Reject changes', 'Rechazar cambios'],
  'confirm': ['Confirmar', 'Confirm', 'Confirmar'],
  'cancel': ['Cancelar', 'Cancel', 'Cancelar'],
  'close': ['Fechar', 'Close', 'Cerrar'],
  'expires': ['Válido até', 'Valid until', 'Válido hasta'],
  'issuer': ['Solicitado por', 'Requested by', 'Solicitado por'],
  'created': ['Cadastro criado', 'Customer created', 'Registro creado'],
  'updated': ['Última alteração', 'Last change', 'Último cambio'],
  'confirmed': [
    'Última confirmação',
    'Last confirmation',
    'Última confirmación',
  ],
  'history': ['Histórico cadastral', 'Review history', 'Historial de datos'],
  'before': ['Atual', 'Current', 'Actual'],
  'after': ['Proposto', 'Proposed', 'Propuesto'],
  'error': [
    'Não foi possível concluir. Atualize os dados e tente novamente.',
    'Could not complete this action. Refresh and try again.',
    'No se pudo completar. Actualiza los datos e inténtalo de nuevo.',
  ],
  'conflict': [
    'Os dados mudaram ou há informações duplicadas. Recarregue e confira antes de prosseguir.',
    'The record changed or contains duplicate details. Refresh and check before proceeding.',
    'Los datos cambiaron o están duplicados. Actualiza y revisa antes de continuar.',
  ],
  'refresh': ['Atualizar', 'Refresh', 'Actualizar'],
  'EMAIL': ['Código por e-mail', 'Email code', 'Código por correo'],
  'QR': ['Presencial', 'In person', 'Presencial'],
  'BLIND': ['Remoto sem e-mail', 'Remote without email', 'Remoto sin correo'],
  'INTERNAL': ['Equipe', 'Staff', 'Equipo'],
  'REQUESTED': [
    'Revisão solicitada',
    'Review requested',
    'Revisión solicitada',
  ],
  'REVOKED': ['Convite revogado', 'Invitation revoked', 'Invitación revocada'],
  'EXPIRED': ['Convite expirado', 'Invitation expired', 'Invitación caducada'],
  'PENDING': [
    'Enviado para aprovação',
    'Submitted for approval',
    'Enviado para aprobación',
  ],
  'APPROVED': ['Alterações aprovadas', 'Changes approved', 'Cambios aprobados'],
  'REJECTED': [
    'Alterações rejeitadas',
    'Changes rejected',
    'Cambios rechazados',
  ],
  'UPDATED': [
    'Atualizado pelo cliente',
    'Updated by customer',
    'Actualizado por el cliente',
  ],
  'CONFIRMED': ['Dados confirmados', 'Details confirmed', 'Datos confirmados'],
  'EDITED': ['Cadastro editado', 'Record edited', 'Registro editado'],
  'nome': ['Nome', 'Name', 'Nombre'],
  'nomeFantasia': ['Nome fantasia', 'Trading name', 'Nombre comercial'],
  'telefone': ['Telefone', 'Phone', 'Teléfono'],
  'email': ['E-mail', 'Email', 'Correo'],
  'documento': ['Documento', 'Tax ID', 'Documento'],
  'cep': ['Código postal', 'Postal code', 'Código postal'],
  'logradouro': ['Logradouro', 'Street', 'Calle'],
  'numero': ['Número', 'Number', 'Número'],
  'complemento': ['Complemento', 'Unit', 'Complemento'],
  'bairro': ['Bairro', 'District', 'Barrio'],
  'cidade': ['Cidade', 'City', 'Ciudad'],
  'uf': ['Estado ou região', 'State or region', 'Estado o región'],
  'noChange': [
    'Os dados enviados coincidem com o cadastro atual.',
    'Submitted details match the current record.',
    'Los datos coinciden con el registro actual.',
  ],
};
String reviewText(String key, String language) =>
    _text[key]?[switch (language) {
      'es' => 2,
      'en' => 1,
      _ => 0,
    }] ??
    key;

extension ReviewTranslation on BuildContext {
  String review(String key) => t(
    'customerReview.$key',
    fallback: reviewText(key, Localizations.localeOf(this).languageCode),
  );
}
