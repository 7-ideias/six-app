import 'package:flutter/widgets.dart';

String acessoColaboradorText(BuildContext context, String key) {
  const labels = {
    'access': ['Acesso ao comércio', 'Business access', 'Acceso al comercio'],
    'hint': ['Desativar e salvar encerra a sessão neste comércio.', 'Turning this off and saving ends the session for this business.', 'Desactivar y guardar cierra la sesión en este comercio.'],
    'search': ['Buscar permissão', 'Search permissions', 'Buscar permiso'],
    'empty': ['Nenhuma permissão encontrada.', 'No permissions found.', 'No se encontraron permisos.'],
    'blocked': ['Seu acesso a este comércio foi inativado. Para voltar, fale com o administrador.', 'Your access to this business was deactivated. Contact the administrator to regain access.', 'Tu acceso a este comercio fue desactivado. Contacta al administrador para recuperarlo.'],
    'disabled': ['Acesso ao comércio inativado.', 'Business access deactivated.', 'Acceso al comercio desactivado.'],
    'enabled': ['Acesso ao comércio reativado.', 'Business access restored.', 'Acceso al comercio reactivado.'],
    'login': ['Voltar ao login', 'Return to sign in', 'Volver al inicio de sesión'],
  };
  final language = Localizations.localeOf(context).languageCode;
  return labels[key]![language == 'en' ? 1 : language == 'es' ? 2 : 0];
}
