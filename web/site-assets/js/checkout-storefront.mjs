import {
  applyPublicLanguage,
  selectPublicLanguage,
  setupPublicLanguageSwitcher,
} from './public-locale.mjs';

const dictionary = {
  pt: {
    title: 'Planos · SixoApp',
    heading: 'Escolha um plano para o seu comércio',
    intro: 'Compare os planos e continue com sua conta para confirmar a assinatura.',
  },
  en: {
    title: 'Plans · SixoApp',
    heading: 'Choose a plan for your business',
    intro: 'Compare plans and continue with your account to confirm your subscription.',
  },
  es: {
    title: 'Planes · SixoApp',
    heading: 'Elige un plan para tu comercio',
    intro: 'Compara los planes y continúa con tu cuenta para confirmar la suscripción.',
  },
};

applyPublicLanguage({
  dictionary,
  language: new URLSearchParams(window.location.search).get('locale') || selectPublicLanguage(),
  persist: false,
});
setupPublicLanguageSwitcher({
  dictionary,
  onChange: () => window.dispatchEvent(new Event('sixapp:locale-changed')),
});
await import('./home-plans.js');
