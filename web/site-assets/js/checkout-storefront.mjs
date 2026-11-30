import {
  applyPublicLanguage,
  selectPublicLanguage,
  setupPublicLanguageSwitcher,
} from './public-locale.mjs';

const dictionary = {
  pt: {
    canceledHeading: 'Você saiu do checkout',
    canceledIntro: 'Para retomar a assinatura, escolha um plano abaixo.',
    title: 'Planos · SixoApp',
    heading: 'Escolha um plano para o seu comércio',
    intro: 'Compare os planos e continue com sua conta para confirmar a assinatura.',
  },
  en: {
    canceledHeading: 'You left checkout',
    canceledIntro: 'Choose a plan below to resume your subscription checkout.',
    title: 'Plans · SixoApp',
    heading: 'Choose a plan for your business',
    intro: 'Compare plans and continue with your account to confirm your subscription.',
  },
  es: {
    canceledHeading: 'Saliste del pago',
    canceledIntro: 'Para retomar la suscripción, elige un plan a continuación.',
    title: 'Planes · SixoApp',
    heading: 'Elige un plan para tu comercio',
    intro: 'Compara los planes y continúa con tu cuenta para confirmar la suscripción.',
  },
};

const query = new URLSearchParams(window.location.search);
if (query.get('retorno') === 'cancelado') {
  document.querySelector('[data-i18n="heading"]').dataset.i18n = 'canceledHeading';
  document.querySelector('[data-i18n="intro"]').dataset.i18n = 'canceledIntro';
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
