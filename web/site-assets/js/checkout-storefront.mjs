import {
  applyPublicLanguage,
  selectPublicLanguage,
  setupPublicLanguageSwitcher,
} from './public-locale.mjs';

const dictionary = {
  pt: {
    homeLink: 'Voltar ao início',
    canceledHeading: 'Você saiu do checkout',
    canceledIntro: 'Para retomar a assinatura, escolha um plano abaixo.',
    accessIntro: 'Escolha um plano para retomar o acesso. Se você já tem uma assinatura, consulte o pagamento na sua conta.',
    manageAccess: 'Gerenciar pagamento e acesso',
    title: 'Planos · SixoApp',
    heading: 'Escolha um plano para o seu comércio',
    intro: 'Compare os planos e continue com sua conta para confirmar a assinatura.',
  },
  en: {
    homeLink: 'Back to home',
    canceledHeading: 'You left checkout',
    canceledIntro: 'Choose a plan below to resume your subscription checkout.',
    accessIntro: 'Choose a plan to restore access. If you already have a subscription, check your payment in your account.',
    manageAccess: 'Manage payment and access',
    title: 'Plans · SixoApp',
    heading: 'Choose a plan for your business',
    intro: 'Compare plans and continue with your account to confirm your subscription.',
  },
  es: {
    homeLink: 'Volver al inicio',
    canceledHeading: 'Saliste del pago',
    canceledIntro: 'Para retomar la suscripción, elige un plan a continuación.',
    accessIntro: 'Elige un plan para recuperar el acceso. Si ya tienes una suscripción, consulta el pago en tu cuenta.',
    manageAccess: 'Gestionar pago y acceso',
    title: 'Planes · SixoApp',
    heading: 'Elige un plan para tu comercio',
    intro: 'Compara los planes y continúa con tu cuenta para confirmar la suscripción.',
  },
};

document.querySelector('.checkout-home-links').addEventListener('click', (event) => {
  if (!event.target.closest('a') || event.defaultPrevented || event.button !== 0 ||
      event.metaKey || event.ctrlKey || event.altKey || event.shiftKey) return;
  try {
    window.sessionStorage.setItem('sixapp.returnToPublicHome', String(Date.now() + 60000));
  } catch {
    // The links remain usable through normal browser navigation.
  }
});

const query = new URLSearchParams(window.location.search);
if (query.get('retorno') === 'cancelado') {
  document.querySelector('[data-i18n="heading"]').dataset.i18n = 'canceledHeading';
  document.querySelector('[data-i18n="intro"]').dataset.i18n = 'canceledIntro';
} else if (query.get('origem') === 'acesso') {
  document.querySelector('[data-i18n="intro"]').dataset.i18n = 'accessIntro';
  document.querySelector('[data-access-actions]').hidden = false;
}

applyPublicLanguage({
  dictionary,
  language: query.get('locale') || selectPublicLanguage(),
  persist: false,
});
setupPublicLanguageSwitcher({
  dictionary,
  onChange: () => window.dispatchEvent(new Event('sixapp:locale-changed')),
});
await import('./home-plans.js');
