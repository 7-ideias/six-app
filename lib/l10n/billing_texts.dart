import 'package:flutter/material.dart';

import 'package:provider/provider.dart';

import '../data/models/billing_access.dart';
import '../providers/locale_settings_provider.dart';
import 'six_i18n.dart';

const billingTexts = <String, List<String>>{
  'manualAccessTag': ['Liberação manual', 'Manual access', 'Acceso manual'],
  'manualAccessHint': [
    'Possui comércio com acesso liberado pelo SUPER.',
    'Owns a business with access granted by a SUPER user.',
    'Tiene un comercio con acceso concedido por un usuario SUPER.',
  ],
  'registeredAt': [
    'Cadastro do comércio',
    'Business registration',
    'Registro del comercio',
  ],
  'blocksAt': [
    'Bloqueio sem contratação ou renovação',
    'Access ends without purchase or renewal',
    'Bloqueo sin contratación o renovación',
  ],
  'alreadyBlocked': [
    'Acesso suspenso',
    'Access suspended',
    'Acceso suspendido',
  ],
  'noDeadline': [
    'Sem bloqueio previsto',
    'No scheduled suspension',
    'Sin bloqueo previsto',
  ],
  'unknownDate': [
    'Data indisponível',
    'Date unavailable',
    'Fecha no disponible',
  ],
  'subscriptionDetails': [
    'Detalhes da assinatura',
    'Subscription details',
    'Detalles de la suscripción',
  ],
  'openingCheckout': [
    'Abrindo checkout…',
    'Opening checkout…',
    'Abriendo el pago…',
  ],
  'reviewNewPrice': [
    'O preço mudou. Confira o novo valor antes de continuar.',
    'The price has changed. Review the new amount before continuing.',
    'El precio cambió. Revisa el nuevo importe antes de continuar.',
  ],
  'choosePlan': [
    'Escolha um plano para o seu comércio',
    'Choose a plan for your business',
    'Elige un plan para tu comercio',
  ],
  'billingCompany': [
    'Comércio: {company}',
    'Business: {company}',
    'Comercio: {company}',
  ],
  'continueHere': [
    'Ver planos no app',
    'View plans in the app',
    'Ver planes en la aplicación',
  ],
  'comparePlans': ['Comparar planos', 'Compare plans', 'Comparar planes'],
  'subscribeTo': [
    'Assinar {plan}',
    'Subscribe to {plan}',
    'Suscribirse a {plan}',
  ],
  'resolvePayment': [
    'Regularizar pagamento',
    'Resolve payment',
    'Regularizar pago',
  ],
  'plansIntro': [
    'Escolha o plano para o seu comércio.',
    'Choose the plan for your business.',
    'Elige el plan para tu comercio.',
  ],
  'popular': ['Popular', 'Popular', 'Popular'],
  "paymentConfirming": [
    "Estamos confirmando seu pagamento…",
    "We are confirming your payment…",
    "Estamos confirmando tu pago…",
  ],
  "paymentConfirmed": [
    "Assinatura ativada! Tudo pronto para continuar.",
    "Subscription activated! You are ready to continue.",
    "¡Suscripción activada! Todo listo para continuar.",
  ],
  "paymentStillPending": [
    "A confirmação ainda não chegou. Aguarde um momento e toque em atualizar pagamento. Não é necessário pagar novamente.",
    "Confirmation has not arrived yet. Wait a moment and refresh payment. You do not need to pay again.",
    "La confirmación aún no ha llegado. Espera un momento y actualiza el pago. No necesitas pagar de nuevo.",
  ],
  "checkoutCanceled": [
    "Você voltou do checkout. Confira o status da assinatura antes de tentar novamente.",
    "You returned from checkout. Check your subscription status before trying again.",
    "Volviste del checkout. Revisa el estado de la suscripción antes de intentarlo de nuevo.",
  ],
  "returnOtherCompany": [
    "Este retorno é de outro comércio. Selecione o comércio usado no pagamento e atualize a assinatura.",
    "This return is for another business. Select the business used for payment and refresh its subscription.",
    "Este retorno es de otro comercio. Selecciona el comercio del pago y actualiza su suscripción.",
  ],
  "selectedPlan": [
    "Plano escolhido no site",
    "Plan selected on the website",
    "Plan elegido en el sitio",
  ],
  "selectedPlanUnavailable": [
    "O plano escolhido não está disponível nesta moeda. Confira os planos e valores antes de continuar.",
    "The selected plan is unavailable in this currency. Review plans and prices before continuing.",
    "El plan elegido no está disponible en esta moneda. Revisa planes y precios antes de continuar.",
  ],
  "priceChanged": [
    "O preço foi atualizado. Atualize os planos e confira o novo valor antes de assinar.",
    "The price has changed. Refresh plans and review the new price before subscribing.",
    "El precio cambió. Actualiza los planes y revisa el nuevo valor antes de suscribirte.",
  ],
  "plans": ["Planos e pagamento", "Plans and payment", "Planes y pago"],
  "month": ["Mensal", "Monthly", "Mensual"],
  "year": ["Anual", "Annual", "Anual"],
  "monthCycle": [
    "por mês, com renovação automática",
    "per month, automatically renewed",
    "por mes, con renovación automática",
  ],
  "yearCycle": [
    "por ano, em cobrança única com renovação automática",
    "per year, one payment with automatic renewal",
    "por año, un pago con renovación automática",
  ],
  "purchase": [
    "Assinar com Stripe",
    "Subscribe with Stripe",
    "Suscribirse con Stripe",
  ],
  "portal": [
    "Gerenciar pagamento e cancelamento",
    "Manage payment and cancellation",
    "Gestionar pago y cancelación",
  ],
  "sync": [
    "Já paguei / atualizar pagamento",
    "I have paid / refresh payment",
    "Ya pagué / actualizar pago",
  ],
  "paymentTerms": [
    "Ao confirmar na Stripe, a cobrança começa imediatamente, inclusive durante o teste. O valor e a periodicidade são os do plano selecionado. O anual dá acesso por 12 meses. Cancelar interrompe a próxima renovação; o acesso segue até o fim do período pago.",
    "Confirming in Stripe starts billing immediately, including during your trial. The selected plan determines the price and billing interval. Annual billing includes 12 months of access. Cancellation stops the next renewal; access continues until the paid period ends.",
    "Al confirmar en Stripe, el cobro empieza inmediatamente, incluso durante la prueba. El plan seleccionado define el precio y la periodicidad. El anual incluye 12 meses de acceso. La cancelación detiene la próxima renovación; el acceso continúa hasta finalizar el período pagado.",
  ],
  "paymentTest": [
    "Ambiente de testes · sem cobrança real",
    "Test mode · no real charges",
    "Modo de prueba · sin cobros reales",
  ],
  "paymentUnavailable": [
    "Pagamento indisponível no momento. Tente novamente mais tarde ou contate o suporte.",
    "Payment is currently unavailable. Try later or contact support.",
    "Pago no disponible. Intenta más tarde o contacta con soporte.",
  ],
  "purchaseConflict": [
    "Atualize o pagamento antes de continuar. Se já existe uma contratação aberta, retome o mesmo plano; para uma assinatura existente, use Gerenciar pagamento.",
    "Refresh payment before continuing. Resume the same plan if checkout is already open; use Manage payment for an existing subscription.",
    "Actualiza el pago antes de continuar. Retoma el mismo plan si ya hay una contratación abierta; usa Gestionar pago para una suscripción existente.",
  ],
  "ownerOnly": [
    "A contratação é feita pelo administrador deste comércio.",
    "Only this business administrator can subscribe.",
    "Solo el administrador de este comercio puede contratar.",
  ],
  "noPlans": [
    "Nenhum plano disponível para contratação. Contate o suporte.",
    "No plans available. Contact support.",
    "No hay planes disponibles. Contacta con soporte.",
  ],
  "cancelScheduled": [
    "Cancelamento agendado para o fim do período pago.",
    "Cancellation scheduled for the end of the paid period.",
    "Cancelación programada al finalizar el período pagado.",
  ],
  "selectCompany": [
    "Selecione um comércio para gerenciar sua assinatura.",
    "Select a business to manage its subscription.",
    "Selecciona un comercio para gestionar su suscripción.",
  ],
  "active": ["Assinatura ativa", "Active subscription", "Suscripción activa"],
  "past_due": ["Pagamento pendente", "Payment overdue", "Pago pendiente"],
  "unpaid": [
    "Pagamento não regularizado",
    "Unpaid subscription",
    "Suscripción impagada",
  ],
  "incomplete": [
    "Confirmação do pagamento pendente",
    "Payment confirmation pending",
    "Confirmación de pago pendiente",
  ],
  "incomplete_expired": [
    "Contratação expirada",
    "Checkout expired",
    "Contratación caducada",
  ],
  "canceled": [
    "Assinatura cancelada",
    "Subscription canceled",
    "Suscripción cancelada",
  ],
  "paused": [
    "Assinatura pausada",
    "Subscription paused",
    "Suscripción pausada",
  ],
  "trialing": [
    "Teste da assinatura",
    "Subscription trial",
    "Prueba de suscripción",
  ],

  'title': [
    'Assinatura e acesso',
    'Subscription and access',
    'Suscripción y acceso',
  ],
  "gateTrial": [
    "Seu período de teste terminou",
    "Your trial has ended",
    "Tu período de prueba ha terminado",
  ],
  "gateSuspended": [
    "Acesso ao comércio suspenso",
    "Business access suspended",
    "Acceso al comercio suspendido",
  ],
  "gateSelectMessage": [
    "Escolha um plano pago para voltar a usar o Six neste comércio.",
    "Choose a paid plan to use Six in this business again.",
    "Elige un plan de pago para volver a usar Six en este comercio.",
  ],
  "gatePaymentMessage": [
    "Regularize o pagamento da assinatura para retomar o acesso.",
    "Resolve the subscription payment to restore access.",
    "Regulariza el pago de la suscripción para recuperar el acceso.",
  ],
  "gateStaffMessage": [
    "Para retomar o acesso, fale com o administrador deste comércio.",
    "Contact the administrator of this business to restore access.",
    "Para recuperar el acceso, habla con el administrador de este comercio.",
  ],
  "gateReviewMessage": [
    "Confira a situação da assinatura deste comércio.",
    "Review the subscription for this business.",
    "Revisa la suscripción de este comercio.",
  ],
  "gateUnknown": [
    "Verifique o acesso novamente para atualizar os dados deste comércio.",
    "Check access again to refresh this business’s details.",
    "Verifica el acceso de nuevo para actualizar los datos de este comercio.",
  ],
  "gateChoose": ["Escolher plano", "Choose a plan", "Elegir plan"],
  "gateSwitch": [
    "Trocar de comércio",
    "Switch business",
    "Cambiar de comercio",
  ],
  "gateSwitchError": [
    "Não foi possível trocar de comércio. Tente novamente.",
    "Could not switch businesses. Try again.",
    "No se pudo cambiar de comercio. Inténtalo de nuevo.",
  ],
  "gateStillBlocked": [
    "O acesso a este comércio continua suspenso.",
    "Access to this business is still suspended.",
    "El acceso a este comercio sigue suspendido.",
  ],
  "gateCheckFailed": [
    "Não foi possível verificar o acesso. Tente novamente.",
    "Could not check access. Try again.",
    "No se pudo verificar el acceso. Inténtalo de nuevo.",
  ],
  "gateLinksFailed": [
    "Não foi possível carregar a lista de comércios. Verifique o acesso novamente.",
    "Could not load your businesses. Check access again.",
    "No se pudieron cargar tus comercios. Verifica el acceso de nuevo.",
  ],
  "gateAvailable": [
    "Acesso disponível",
    "Access available",
    "Acceso disponible",
  ],
  "gateUnavailable": [
    "Acesso suspenso",
    "Access suspended",
    "Acceso suspendido",
  ],
  "gateUnconfirmed": [
    "Acesso a verificar",
    "Access unconfirmed",
    "Acceso por verificar",
  ],
  "gateBack": ["Voltar", "Back", "Volver"],
  "gateBusiness": ["Comércio", "Business", "Comercio"],
  "gateExit": ["Sair da conta", "Sign out", "Cerrar sesión"],
  'adminMessage': [
    'A liberação vale para todos os usuários deste comércio até ser revogada. Ela não registra pagamento e não altera as franquias de armazenamento.',
    'Release applies to all users of this business until revoked. It does not record a payment or change storage allowances.',
    'La liberación se aplica a todos los usuarios de este comercio hasta su revocación. No registra un pago ni cambia las cuotas de almacenamiento.',
  ],
  'refresh': ['Verificar acesso', 'Check access', 'Verificar acceso'],
  'exit': ['Sair', 'Sign out', 'Salir'],
  'close': ['Fechar', 'Close', 'Cerrar'],
  'reason': ['Motivo (opcional)', 'Reason (optional)', 'Motivo (opcional)'],
  'release': [
    'Liberar até revogação',
    'Release until revoked',
    'Liberar hasta revocación',
  ],
  'revoke': [
    'Revogar liberação manual',
    'Revoke manual release',
    'Revocar liberación manual',
  ],
  'loading': ['Verificando acesso…', 'Checking access…', 'Verificando acceso…'],
  'error': [
    'Não foi possível concluir. Verifique sua conexão e tente novamente.',
    'Could not complete. Check your connection and try again.',
    'No se pudo completar. Revisa tu conexión e inténtalo de nuevo.',
  ],
  'conflict': [
    'O acesso foi alterado por outra operação. Atualize antes de tentar novamente.',
    'Access was changed by another operation. Refresh before trying again.',
    'Otra operación cambió el acceso. Actualiza antes de volver a intentarlo.',
  ],
  'forbidden': [
    'Você não tem permissão para esta ação.',
    'You do not have permission for this action.',
    'No tienes permiso para esta acción.',
  ],
  'session': [
    'Sua sessão expirou. Entre novamente.',
    'Your session expired. Sign in again.',
    'Tu sesión expiró. Inicia sesión nuevamente.',
  ],
  'reasonError': [
    'Informe um motivo com até 500 caracteres.',
    'Enter a reason of up to 500 characters.',
    'Indica un motivo de hasta 500 caracteres.',
  ],
  'PAYMENT_REQUIRED': [
    'Bloqueado: pagamento necessário',
    'Blocked: payment required',
    'Bloqueado: pago necesario',
  ],
  'MANUAL_RELEASE': [
    'Liberado pelo SUPER',
    'Released by SUPER',
    'Liberado por SUPER',
  ],
  'TRIAL': ['Teste em andamento', 'Trial in progress', 'Prueba en curso'],
  'PAID': ['Pagamento vigente', 'Payment current', 'Pago vigente'],
  'SUPER': ['Acesso SUPER', 'SUPER access', 'Acceso SUPER'],
  'until': ['Válido até', 'Valid until', 'Válido hasta'],
};
String billingText(BuildContext context, String key) {
  final language = Localizations.localeOf(context).languageCode;
  final labels = billingTexts[key] ?? billingTexts['error']!;
  return context.t(
    'billing.$key',
    fallback:
        labels[language == 'en'
            ? 1
            : language == 'es'
            ? 2
            : 0],
  );
}

List<({IconData icon, String label, String value})> billingAccessDates(
  BuildContext context,
  BillingAccess access,
) {
  final settings = context.watch<LocaleSettingsProvider>();
  String date(DateTime instant) =>
      '${settings.formatDateTime(instant.toUtc())} (${settings.timeZone})';
  final unknown = billingText(context, 'unknownDate');
  return [
    (
      icon: Icons.storefront_outlined,
      label: billingText(context, 'registeredAt'),
      value: access.registeredAt == null ? unknown : date(access.registeredAt!),
    ),
    (
      icon: Icons.event_outlined,
      label: billingText(
        context,
        access.allowed ? 'blocksAt' : 'alreadyBlocked',
      ),
      value:
          access.blocksAt != null
              ? date(access.blocksAt!)
              : (access.status == 'SUPER' ||
                  (access.allowed &&
                      access.manualRelease &&
                      access.validUntil == null))
              ? billingText(context, 'noDeadline')
              : unknown,
    ),
  ];
}
