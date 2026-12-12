import 'package:flutter/widgets.dart';
import 'six_i18n.dart';

const _labels = <String, List<String>>{
  'new': ['Novo cliente', 'New customer', 'Nuevo cliente'],
  'manual': ['Cadastrar agora', 'Register now', 'Registrar ahora'],
  'here': [
    'Preencha os dados do cliente neste dispositivo.',
    'Enter customer details on this device.',
    'Completa los datos del cliente en este dispositivo.',
  ],
  'auto': ['Autocadastro', 'Self-registration', 'Autorregistro'],
  'how': [
    'Compartilhe um link ou QR Code. O cliente preenche os dados pelo navegador, sem instalar o aplicativo.',
    'Share a link or QR code. Customers register in their browser without installing the app.',
    'Comparte un enlace o código QR. El cliente se registra en el navegador sin instalar la aplicación.',
  ],
  'copy': ['Copiar link', 'Copy link', 'Copiar enlace'],
  'qr': ['Exibir QR Code', 'Show QR code', 'Mostrar código QR'],
  'more': ['Mais opções', 'More options', 'Más opciones'],
  'whatsapp': ['WhatsApp', 'WhatsApp', 'WhatsApp'],
  'valid': [
    'Válido por 24 horas para um único cadastro.',
    'Valid for 24 hours for one registration.',
    'Válido por 24 horas para un solo registro.',
  ],
  'copied': ['Link copiado.', 'Link copied.', 'Enlace copiado.'],
  'share': [
    'Olá! Faça seu cadastro pelo navegador usando este link.',
    'Hello! Register in your browser using this link.',
    '¡Hola! Regístrate en tu navegador con este enlace.',
  ],
  'error': [
    'Não foi possível concluir. Tente novamente ou copie o link.',
    'Could not complete the action. Try again or copy the link.',
    'No se pudo completar. Inténtalo de nuevo o copia el enlace.',
  ],
  'blocked': [
    'Convite indisponível. Verifique suas permissões.',
    'Invitation unavailable. Check your permissions.',
    'Invitación no disponible. Revisa tus permisos.',
  ],
  'done': [
    'Autocadastro concluído',
    'Self-registration complete',
    'Autorregistro completado',
  ],
  'notice': [
    'Um cliente concluiu o cadastro pelo seu convite.',
    'A customer registered using your invitation.',
    'Un cliente se registró con tu invitación.',
  ],
  'view': ['Ver cliente', 'View customer', 'Ver cliente'],
  'close': ['Concluir', 'Done', 'Finalizar'],
  'back': ['Voltar', 'Back', 'Volver'],
  'wait': [
    'Aguardando o cadastro do cliente…',
    'Waiting for the customer to register…',
    'Esperando el registro del cliente…',
  ],
};
String inviteLabel(String key, String language) =>
    _labels[key]![switch (language) {
      'en' => 1,
      'es' => 2,
      _ => 0,
    }];

extension CustomerInviteText on BuildContext {
  String invite(String key) => t(
    'customerInvite.$key',
    fallback: inviteLabel(key, Localizations.localeOf(this).languageCode),
  );
}
