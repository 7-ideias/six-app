import { changedReviewFields, reviewRequest } from './customer-review.mjs';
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

const reviewing = new URLSearchParams(location.search).get('review') === '1';
let review, pending, reviewComplete = false, authMessage;
const changes = () => changedReviewFields(new FormData(form), review?.fields || {}, review?.mode === 'BLIND');

function displayReview(result) {
  review = result;
  const locked = result.mode === 'EMAIL' && !result.session;
  $('#review-auth').hidden = !locked;
  form.hidden = locked;
  if (locked) return;
  form.reset();
  fields.tipoPessoa.value = result.type;
  $('.person-choice').hidden = true;
  fields.nome.required = fields.telefone.required = result.mode !== 'BLIND';
  for (const [key, value] of Object.entries(result.fields || {})) {
    if (fields.namedItem(key)) fields.namedItem(key).value = value;
  }
  fields.documento.disabled = Boolean(result.masked);
  if (result.masked) fields.documento.value = result.masked;
  $('#review-note').hidden = false;
  $('details').open = Boolean(result.fields?.logradouro || result.fields?.cidade);
}

async function verify(action) {
  const send = $('#review-send'), check = $('#review-verify');
  send.disabled = check.disabled = true;
  authMessage = null;
  try {
    const response = await reviewRequest(apiBaseUrl, link, action, {language, code: $('#review-code').value.trim()});
    if (action === 'SEND') {
      $('#review-check').hidden = false;
      authMessage = 'review.sent';
      $('#review-code').focus();
    } else {
      $('#review-code').value = '';
      displayReview(response);
    }
  } catch (error) {
    if (customerSignupErrorKey(error) === 'error.used') return fail(error, true);
    authMessage = error.status === 422 ? 'review.invalid' : error.status === 429 ? 'review.limit' : 'error.unavailable';
  } finally {
    send.disabled = check.disabled = false;
    render();
  }
}

$('#review-send').onclick = () => verify('SEND');
$('#review-verify').onclick = () => verify('VERIFY');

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
  if (reviewing) {
    const blind = review?.mode === 'BLIND';
    document.title = copy('review.title');
    $('#review-message').textContent = authMessage ? copy(authMessage) : '';
    $('form h1').textContent = copy('review.title');
    $('#review-note').textContent = copy(blind ? 'review.blind' : 'review.check');
    $('summary').textContent = copy('review.address');
    $('.terms-check span').textContent = copy('review.consent');
    if (blind) {
      $('label[for=customer-name]').textContent = copy(business ? 'signup.business' : 'signup.name');
      $('label[for=customer-phone]').textContent = copy('form.phone');
    }
    $('[data-customer-submit-label]').textContent = copy(submit.disabled ? 'form.loading'
      : blind ? 'review.propose' : Object.keys(changes()).length ? 'review.save' : 'review.confirm');
    if (reviewComplete) {
      $('[data-customer-success] h1').textContent = copy(pending ? 'review.pending' : 'review.done');
      $('#thanks').textContent = copy('review.close');
    }
  }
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
    const raw = reviewing ? await reviewRequest(apiBaseUrl, link, 'OPEN')
      : await validateCustomerSignupLink({ apiBaseUrl, link });
    const result = normalizeCustomerSignupValidationResponse(raw);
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
    if (reviewing) displayReview(raw);
    show('card');
  } catch (error) { fail(error, true); }
}

form.addEventListener('submit', async event => {
  event.preventDefault();
  if (submit.disabled || completedName || reviewComplete || !company) return;
  const values = { ...Object.fromEntries(new FormData(form)), consentimento: fields.consentimento.checked,
    countryCode: company.countryCode };
  try {
    const payload = reviewing ? null : buildCustomerSignupPayload(values, link);
    if (reviewing && (!values.consentimento || (review.mode === 'BLIND' && !Object.keys(changes()).length))) {
      errorKey = 'review.required';
      render();
      feedback.focus();
      return;
    }
    errorKey = null;
    submit.disabled = true;
    render();
    if (reviewing) {
      const response = await reviewRequest(apiBaseUrl, link, 'SUBMIT', {
        consent: values.consentimento, fields: changes(), session: review.session,
      });
      pending = response.pending;
      reviewComplete = true;
      form.reset();
      review = null;
    } else {
      await submitCustomerSignup({ apiBaseUrl, link, values });
      completedName = payload.tipoPessoa === 'PJ' ? payload.nome : payload.nome.split(/\s+/)[0];
    }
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
