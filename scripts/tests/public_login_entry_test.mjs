import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { runInNewContext } from 'node:vm';
import test from 'node:test';
import * as loginCore from '../../web/site-assets/js/login-core.mjs';

const source = readFileSync(new URL('../../web/site-assets/js/login.js', import.meta.url), 'utf8')
  .replace(/^import \{[^}]*\} from '[^']+';$/gm, '');

async function openLogin(search) {
  const nodes = new Map();
  const destinations = [];
  let sessionChecks = 0;
  const handlers = new Map();
  function element(selector) {
    if (!nodes.has(selector)) nodes.set(selector, {
      classList: { add() {}, remove() {}, toggle() {} },
      addEventListener(event, handler) { handlers.set(selector + event, handler); }, setAttribute() {}, querySelector() { return null; },
    });
    return nodes.get(selector);
  }
  runInNewContext(source, {
    ...loginCore, URL, URLSearchParams,
    performPublicLogin: async () => {},
    document: { querySelector: element, querySelectorAll: () => [], documentElement: element('html') },
    window: { SIXAPP_PUBLIC_CONFIG: { apiBaseUrl: 'https://api.example.test' }, location: { search, origin: 'https://www.sixoapp.com', replace: value => destinations.push(value) }, addEventListener() {} },
    takeGoogleReturn: () => null,
    shouldBlockPublicLoginOnMobile: () => false,
    resolveGoogleWebClientId: () => null, selectPublicLanguage: () => 'pt',
    applyPublicLanguage: () => 'pt', setupPublicLanguageSwitcher() {}, cleanupLegacyFlutterWorker() {},
    restorePublicLoginSession: async () => { sessionChecks++; return true; },
  });
  await new Promise(resolve => setImmediate(resolve));
  return { destinations, sessionChecks, element, handlers, card: element('[data-login-card]') };
}

test('Entrar on the public home opens the login form even with an existing session', async () => {
  const home = readFileSync(new URL('../../web/public_home.html', import.meta.url), 'utf8');
  assert.match(home, /href="\/login" data-i18n="nav.login"/);
  const result = await openLogin('');
  assert.equal(result.card.hidden, false);
  assert.equal(result.sessionChecks, 0);
  assert.deepEqual(result.destinations, []);
});

test('a protected subscription destination can still resume an existing session', async () => {
  const result = await openLogin('?redirect=%2Fapp%2Fassinatura');
  assert.equal(result.sessionChecks, 1);
  assert.deepEqual(result.destinations, ['/app/assinatura']);
});

test('interactive login requests the company notice before opening the app', async () => {
  const result = await openLogin('');
  result.element('[data-login-input]').value = 'account@example.test';
  result.element('[data-password-input]').value = 'example';
  await result.handlers.get('[data-login-form]submit')({ preventDefault() {} });
  assert.deepEqual(result.destinations, ['/app?loginCompanyNotice=1']);
});
