import 'package:flutter/widgets.dart';

String comercioContaText(BuildContext context, String key) {
  const textos = {
    'title': ['Meus comércios', 'My businesses', 'Mis comercios'],
    'name': ['Nome do novo comércio', 'New business name', 'Nombre del nuevo comercio'],
    'create': ['Criar comércio', 'Create business', 'Crear comercio'],
    'trial': ['Cada comércio tem assinatura própria e 7 dias de teste.', 'Each business has its own subscription and a 7-day trial.', 'Cada comercio tiene su propia suscripción y 7 días de prueba.'],
    'created': ['Nova empresa criada com sucesso!', 'Business created successfully!', '¡Nueva empresa creada con éxito!'],
    'loginAgain': [
      'Saia da sua conta e entre novamente. Na tela de seleção de comércio, escolha “{nome}”.',
      'Sign out and sign in again. Choose “{nome}” on the business selection screen.',
      'Cierra sesión y vuelve a entrar. En la pantalla de selección de comercios, elige «{nome}».',
    ],
    'gotIt': ['Entendi', 'Got it', 'Entendido'],
    'failed': ['Não foi possível concluir. Tente novamente.', 'Could not finish. Please try again.', 'No se pudo completar. Inténtalo de nuevo.'],
    'retry': ['Recarregar comércios', 'Reload businesses', 'Recargar comercios'],
    'close': ['Fechar', 'Close', 'Cerrar'],
  };
  final lang = Localizations.localeOf(context).languageCode;
  return textos[key]![lang == 'en' ? 1 : lang == 'es' ? 2 : 0];
}
