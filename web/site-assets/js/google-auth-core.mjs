export const GOOGLE_AUTH_TIMEOUT_MS = 20000;
const GOOGLE_AUTH_SCOPES = 'openid email profile';

export class PublicGoogleAuthError extends Error {
  constructor(message, { status = null, code = null } = {}) {
    super(message);
    this.name = 'PublicGoogleAuthError';
    this.status = status;
    this.code = code;
  }
}

export function resolveGoogleWebClientId(config) {
  const value = String(config?.googleWebClientId || '').trim();
  if (!/^[0-9]+-[a-z0-9_-]+\.apps\.googleusercontent\.com$/i.test(value)) {
    throw new PublicGoogleAuthError('Google Web Client ID ausente ou invalido.', {
      code: 'config',
    });
  }
  return value;
}

export function googleBackendLanguage(language) {
  const normalized = String(language || '').trim().toLowerCase();
  if (normalized.startsWith('en')) return 'en-US';
  if (normalized.startsWith('es')) return 'es-ES';
  return 'pt-BR';
}

function normalizeApiBaseUrl(apiBaseUrl) {
  const raw = String(apiBaseUrl || '').trim().replace(/\/+$/, '');
  let url;
  try {
    url = new URL(raw);
  } catch (_) {
    throw new PublicGoogleAuthError('API base URL invalida.', { code: 'config' });
  }
  if (url.protocol !== 'https:' && url.hostname !== 'localhost' && url.hostname !== '127.0.0.1') {
    throw new PublicGoogleAuthError('API publica deve usar HTTPS.', { code: 'config' });
  }
  return url.href.replace(/\/+$/, '');
}

function extractBackendCode(body) {
  const text = String(body || '').trim();
  if (!text) return null;
  try {
    const parsed = JSON.parse(text);
    const candidates = [parsed?.code, parsed?.message, parsed?.detail, parsed?.error];
    for (const candidate of candidates) {
      const code = typeof candidate === 'string' && candidate.match(/\bGOOGLE_[A-Z0-9_]+\b/);
      if (code) return code[0];
    }
  } catch (_) {}
  const match = text.match(/GOOGLE_[A-Z0-9_]+/);
  return match ? match[0] : null;
}

async function performGoogleRequest({
  apiBaseUrl,
  accessToken,
  idToken = null,
  fluxo,
  aceiteTermos,
  idioma,
  senha,
  link = false,
  fetchImpl = globalThis.fetch,
  timeoutMs = GOOGLE_AUTH_TIMEOUT_MS,
  AbortControllerClass = globalThis.AbortController,
} = {}) {
  if (typeof fetchImpl !== 'function') {
    throw new PublicGoogleAuthError('Fetch indisponivel.', { code: 'network' });
  }

  const oauthAccessToken = String(accessToken || '').trim();
  if (!oauthAccessToken) {
    throw new PublicGoogleAuthError('Google nao retornou um access token valido.', {
      code: 'missingCredential',
    });
  }

  const body = {
    idToken: String(idToken || '').trim() || null,
    accessToken: oauthAccessToken,
    fluxo: String(fluxo || 'LOGIN').toUpperCase(),
    aceiteTermos: Boolean(aceiteTermos),
    idioma: googleBackendLanguage(idioma),
  };

  if (link) {
    const password = String(senha || '');
    if (!password) {
      throw new PublicGoogleAuthError('Senha atual obrigatoria.', { code: 'passwordRequired' });
    }
    body.senha = password;
  }

  const controller = typeof AbortControllerClass === 'function'
    ? new AbortControllerClass()
    : null;
  const timeoutDuration = Number.isFinite(timeoutMs) && timeoutMs > 0
    ? timeoutMs
    : GOOGLE_AUTH_TIMEOUT_MS;
  let timeoutId;

  const timeoutPromise = new Promise((_, reject) => {
    timeoutId = setTimeout(() => {
      if (controller) controller.abort();
      reject(new PublicGoogleAuthError('Tempo limite excedido.', { code: 'timeout' }));
    }, timeoutDuration);
  });

  const endpoint = `${normalizeApiBaseUrl(apiBaseUrl)}/auth/web/google${link ? '/link' : ''}`;
  const fetchPromise = fetchImpl(endpoint, {
    method: 'POST',
    credentials: 'include',
    cache: 'no-store',
    headers: {
      'Content-Type': 'application/json',
      Accept: 'application/json',
    },
    body: JSON.stringify(body),
    signal: controller ? controller.signal : undefined,
  });

  try {
    const response = await Promise.race([fetchPromise, timeoutPromise]);
    if (response?.ok) return response;

    const responseBody = response ? await response.text() : '';
    throw new PublicGoogleAuthError('Google authentication backend rejected request.', {
      status: response?.status ?? 0,
      code: extractBackendCode(responseBody),
    });
  } catch (error) {
    if (error instanceof PublicGoogleAuthError) throw error;
    if (error?.name === 'AbortError') {
      throw new PublicGoogleAuthError('Tempo limite excedido.', { code: 'timeout' });
    }
    throw new PublicGoogleAuthError('Falha de rede na autenticacao Google.', {
      code: 'network',
    });
  } finally {
    clearTimeout(timeoutId);
  }
}

export function performGoogleLogin(options = {}) {
  return performGoogleRequest({ ...options, fluxo: 'LOGIN', link: false });
}

export function performGoogleRegistration(options = {}) {
  return performGoogleRequest({ ...options, fluxo: 'CADASTRO', link: false });
}

export function performGoogleLink(options = {}) {
  return performGoogleRequest({ ...options, link: true });
}

export function googleErrorKey(error, mode = 'login') {
  if (!(error instanceof PublicGoogleAuthError)) return 'google.error.unexpected';
  if (error.code === 'config' || error.code === 'gsiUnavailable') return 'google.error.config';
  if (error.code === 'timeout') return 'google.error.timeout';
  if (error.code === 'network') return 'google.error.network';
  if (error.code === 'passwordRequired') return 'google.link.passwordRequired';
  if (error.status === 409 || error.code === 'GOOGLE_VINCULACAO_NECESSARIA') {
    return 'google.link.required';
  }
  if (error.code === 'GOOGLE_CONTA_NAO_CADASTRADA') {
    return mode === 'login' ? 'google.error.registrationRequired' : 'google.error.notFound';
  }
  if (error.status === 422 || error.code === 'GOOGLE_ACEITE_TERMOS_OBRIGATORIO') {
    return 'google.error.termsRequired';
  }
  if (error.status === 401 || error.status === 403) {
    return 'google.error.invalidCredential';
  }
  if (error.status === 404 || error.status >= 500) return 'google.error.unavailable';
  return 'google.error.unexpected';
}

function googleButtonLabel(text, language) {
  const lang = String(language || 'pt').toLowerCase();
  const signup = text === 'signup_with';
  if (lang.startsWith('en')) return signup ? 'Sign up with Google' : 'Sign in with Google';
  if (lang.startsWith('es')) return signup ? 'Crear cuenta con Google' : 'Entrar con Google';
  return signup ? 'Criar conta com Google' : 'Entrar com Google';
}

const transactionKey = 'six.google.redirect.v1';

function base64Url(bytes) {
  return btoa(String.fromCharCode(...bytes)).replaceAll('+', '-').replaceAll('/', '_').replace(/=+$/, '');
}

export async function startGoogleRedirect({ clientId, language, registration, windowRef = window }) {
  const verifier = base64Url(windowRef.crypto.getRandomValues(new Uint8Array(32)));
  const state = base64Url(windowRef.crypto.getRandomValues(new Uint8Array(32)));
  const hash = await windowRef.crypto.subtle.digest('SHA-256', new TextEncoder().encode(verifier));
  const { origin, pathname, search, hash: fragment } = windowRef.location;
  const path = registration ? '/register' : '/login';
  const redirectUri = origin + path;
  const query = new URLSearchParams({
    client_id: clientId, redirect_uri: redirectUri, response_type: 'code',
    scope: GOOGLE_AUTH_SCOPES, state, code_challenge: base64Url(new Uint8Array(hash)),
    code_challenge_method: 'S256', prompt: 'select_account', hl: language,
  });
  windowRef.sessionStorage.setItem(transactionKey, JSON.stringify({
    state, verifier, redirectUri, language, registration, createdAt: Date.now(),
    returnPath: pathname + search + fragment,
  }));
  windowRef.location.assign('https://accounts.google.com/o/oauth2/v2/auth?' + query);
}

export function takeGoogleReturn(windowRef = window) {
  const { origin, pathname, search } = windowRef.location;
  const query = new URLSearchParams(search);
  if (!query.has('code') && !query.has('error')) return null;
  let pending;
  try {
    pending = JSON.parse(windowRef.sessionStorage.getItem(transactionKey));
  } catch (_) { /* Treat unavailable storage as an expired attempt. */ }
  if (!pending || !query.get('state') || pending.state !== query.get('state') ||
      pending.redirectUri !== origin + pathname || Date.now() - pending.createdAt > 600000) {
    windowRef.history.replaceState(null, '', pathname);
    return { error: 'invalid_state' };
  }
  windowRef.sessionStorage.removeItem(transactionKey);
  const target = new URL(pending.returnPath, origin);
  windowRef.history.replaceState(null, '', target.origin === origin ? target.href : pathname);
  return { ...pending, code: query.get('code'), error: query.get('error') };
}

export async function exchangeGoogleCode(apiBaseUrl, pending) {
  const controller = new AbortController();
  const timer = setTimeout(() => controller.abort(), GOOGLE_AUTH_TIMEOUT_MS);
  try {
    const response = await fetch(normalizeApiBaseUrl(apiBaseUrl) + '/auth/web/google/code', {
      method: 'POST', cache: 'no-store', signal: controller.signal,
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({ code: pending.code, verifier: pending.verifier, redirectUri: pending.redirectUri }),
    });
    if (!response.ok) throw new PublicGoogleAuthError('Google code exchange failed', { status: response.status });
    return await response.json();
  } catch (error) {
    if (error.name === 'AbortError') throw new PublicGoogleAuthError('Google exchange timeout', { code: 'timeout' });
    throw error;
  } finally {
    clearTimeout(timer);
  }
}

export function renderGoogleButton({
  container, clientId, callback, language = 'pt', text = 'continue_with',
  documentRef = globalThis.document, windowRef = globalThis.window,
} = {}) {
  const button = documentRef.createElement('button');
  button.type = 'button';
  button.className = 'google-oauth-button';
  const logo = documentRef.createElement('img');
  logo.src = '/site-assets/google-g.svg';
  logo.alt = '';
  logo.width = logo.height = 20;
  button.append(logo, documentRef.createTextNode(googleButtonLabel(text, language)));
  button.addEventListener('click', async () => {
    button.disabled = true;
    try {
      await startGoogleRedirect({ clientId, language, registration: text === 'signup_with', windowRef });
    } catch (_) {
      button.disabled = false;
      callback({ error: 'redirect_failed' });
    }
  });
  container.replaceChildren(button);
}
