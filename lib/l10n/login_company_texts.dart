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

  String get business => switch (language) {
    'en' => 'Business',
    'es' => 'Comercio',
    _ => 'Comércio',
  };

  String get selectBusiness => switch (language) {
    'en' => 'Select a business',
    'es' => 'Selecciona un comercio',
    _ => 'Selecione um comércio',
  };

  String get searchBusiness => switch (language) {
    'en' => 'Search businesses',
    'es' => 'Buscar comercio',
    _ => 'Buscar comércio',
  };

  String get noMatches => switch (language) {
    'en' => 'No businesses found',
    'es' => 'No se encontraron comercios',
    _ => 'Nenhum comércio encontrado',
  };

  String get switchProfile => switch (language) {
    'en' => 'Switch profile',
    'es' => 'Cambiar de perfil',
    _ => 'Trocar perfil',
  };

  String get switchBusiness => switch (language) {
    'en' => 'Switch business',
    'es' => 'Cambiar de comercio',
    _ => 'Trocar de comércio',
  };

  String confirmBusiness(String name) => switch (language) {
    'en' => 'Switch to $name?',
    'es' => '¿Quieres cambiar a $name?',
    _ => 'Deseja trocar para $name?',
  };

  String currentBusiness(String name) => switch (language) {
    'en' => 'You are currently using $name.',
    'es' => 'Estás usando $name.',
    _ => 'Você está usando $name.',
  };

  String get leaveSale => switch (language) {
    'en' => 'Switching businesses will discard the current sale draft.',
    'es' => 'Al cambiar de comercio se descartará la venta en curso.',
    _ => 'Ao trocar de comércio, a venda em andamento será descartada.',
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
