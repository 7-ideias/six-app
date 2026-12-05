import 'package:flutter/widgets.dart';

class LoginCompanyTexts {
  LoginCompanyTexts(BuildContext context)
    : language = Localizations.localeOf(context).languageCode;

  final String language;

  String title(int count) => switch (language) {
    'en' => 'We found $count businesses in your account',
    'es' => 'Encontramos $count comercios en tu cuenta',
    _ => 'Encontramos $count comércios na sua conta',
  };

  String get choose => switch (language) {
    'en' => 'Choose the business you want to open.',
    'es' => 'Elige el comercio al que quieres entrar.',
    _ => 'Escolha o comércio que deseja acessar.',
  };

  String get next => language == 'en' ? 'Continue' : 'Continuar';

  String role(String value) => switch (value.trim().toUpperCase()) {
    'ADMINISTRADOR' => language == 'en' ? 'Administrator' : 'Administrador',
    'COLABORADOR' => language == 'en' ? 'Staff member' : 'Colaborador',
    _ => switch (language) {
      'en' => 'Role unavailable',
      'es' => 'Rol no disponible',
      _ => 'Papel indisponível',
    },
  };
}
