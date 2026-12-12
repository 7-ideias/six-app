import {
  applyPublicLanguage,
  cleanupLegacyFlutterWorker,
  selectPublicLanguage,
  setupPublicLanguageSwitcher,
} from './public-locale.mjs';
import {
  CUSTOMER_SIGNUP_DICTIONARY,
  buildCustomerSignupPayload,
  customerSignupErrorKey,
  extractCustomerSignupLink,
  normalizeCustomerSignupValidationResponse,
  resolvePublicApiConfig,
  submitCustomerSignup,
  validateCustomerSignupLink,
} from './customer-signup-core.mjs';

const $ = selector => document.querySelector(selector);
const form = $('[data-customer-form]');
const fields = form.elements;
const feedback = $('[data-customer-feedback]');
const retry = $('[data-customer-retry]');
const submit = form.querySelector('button[type=submit]');
let language = applyPublicLanguage({ dictionary: CUSTOMER_SIGNUP_DICTIONARY, language: selectPublicLanguage() });
const copy = key => CUSTOMER_SIGNUP_DICTIONARY[language][key];
let link, apiBaseUrl, company, completedName, errorKey;
const terminal = new Set(['error.expired', 'error.used', 'error.notFound', 'error.invalidLink']);

function render() {
  const br = company?.countryCode === 'BR';
  const business = fields.tipoPessoa.value === 'PJ';
  $('[data-company-name]').textContent = company?.displayName || copy('title');
  $('#trade').hidden = !business;
  fields.nomeFantasia.disabled = !business;
  fields.nome.autocomplete = business ? 'organization' : 'name';
  $('label[for=customer-name]').textContent = copy(business ? 'signup.business' : 'signup.name') + ' *';
  $('label[for=customer-phone]').textContent = copy('form.phone') + ' *';
  $('label[for=customer-document]').textContent = br ? (business ? 'CNPJ' : 'CPF') : copy('signup.doc');
  $('label[for=customer-state]').textContent = br ? 'UF' : copy('signup.region');
  fields.uf.maxLength = br ? 2 : 60;
  fields.documento.inputMode = fields.cep.inputMode = br ? 'numeric' : 'text';
  fields.telefone.placeholder = br ? '(11) 99999-9999' : '+1 555 123 4567';
  $('[data-customer-submit-label]').textContent = copy(submit.disabled ? 'form.loading' : 'form.submit');
  feedback.hidden = !errorKey;
  if (errorKey) {
    feedback.textContent = copy(errorKey);
    $('[data-customer-error-message]').textContent = copy(errorKey);
  }
  if (completedName) $('#thanks').textContent = copy('signup.thanks').replace(/\{(name|company)\}/g,
    (_, key) => key === 'name' ? completedName : company.displayName || copy('title'));
}

function show(state) {
  for (const section of ['loading', 'error', 'card']) {
    $('[data-customer-' + section + ']').hidden = state !== section;
  }
  render();
}

function fail(error, loading = false) {
  errorKey = customerSignupErrorKey(error);
  if (loading || terminal.has(errorKey)) {
    retry.hidden = !link || terminal.has(errorKey);
    show('error');
  } else {
    render();
    feedback.focus();
  }
}

async function load() {
  errorKey = null;
  show('loading');
  try {
    ({ apiBaseUrl } = resolvePublicApiConfig(window.SIXAPP_PUBLIC_CONFIG));
    link = extractCustomerSignupLink(location.search);
    const result = normalizeCustomerSignupValidationResponse(await validateCustomerSignupLink({ apiBaseUrl, link }));
    company = result.company;
    const logo = $('[data-company-logo]');
    if (company.logoBase64) {
      const fallback = logo.previousElementSibling;
      logo.onload = () => { fallback.style.display = 'none'; logo.hidden = false; };
      logo.src = company.logoBase64;
    }
    fields.tipoPessoa.value = link.tipoPessoa;
    const customer = result.customer;
    if (customer) {
      for (const key of Object.keys(customer)) {
        if (fields.namedItem(key)) fields.namedItem(key).value = customer[key] || '';
      }
      fields.documentoOriginal.value = customer.documento;
      $('details').open = Boolean(customer.cep || customer.logradouro || customer.cidade);
    }
    show('card');
  } catch (error) { fail(error, true); }
}

form.addEventListener('submit', async event => {
  event.preventDefault();
  if (submit.disabled || completedName || !company) return;
  const values = { ...Object.fromEntries(new FormData(form)), consentimento: fields.consentimento.checked,
    countryCode: company.countryCode };
  try {
    const payload = buildCustomerSignupPayload(values, link);
    errorKey = null;
    submit.disabled = true;
    render();
    await submitCustomerSignup({ apiBaseUrl, link, values });
    completedName = payload.tipoPessoa === 'PJ' ? payload.nome : payload.nome.split(/\s+/)[0];
    form.hidden = true;
    $('[data-customer-success]').hidden = false;
    $('[data-customer-success] h1').focus();
  } catch (error) { fail(error); }
  finally { submit.disabled = false; render(); }
});
setupPublicLanguageSwitcher({ dictionary: CUSTOMER_SIGNUP_DICTIONARY, onChange(value) { language = value; render(); } });
form.addEventListener('input', () => { errorKey = null; render(); });
retry.addEventListener('click', load);
cleanupLegacyFlutterWorker();
load();
