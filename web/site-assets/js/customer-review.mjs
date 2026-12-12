import { CustomerSignupHttpError, CustomerSignupValidationError } from './customer-signup-core.mjs';

export function changedReviewFields(formData, original, blind) {
  const changes = {};
  for (const [key, raw] of formData) {
    if (['documentoOriginal', 'consentimento', 'tipoPessoa'].includes(key)) continue;
    const value = String(raw).trim();
    if (blind ? value !== '' : value !== (original[key] || '')) changes[key] = value;
  }
  return changes;
}

export async function reviewRequest(base, link, action, body = {}) {
  const response = await fetch(base + '/public/api/customer-reviews', {
    method: 'POST', credentials: 'omit', cache: 'no-store',
    headers: { 'Content-Type': 'application/json', idUnicoDaEmpresa: link.companyId },
    body: JSON.stringify({token: link.token, action, ...body}),
    signal: AbortSignal.timeout(15000),
  });
  if (!response.ok) {
    if (response.status === 409) throw new CustomerSignupValidationError('duplicate');
    if (response.status === 400) throw new CustomerSignupValidationError('contact');
    if ([403, 404, 410].includes(response.status)) throw new CustomerSignupValidationError('used');
    throw new CustomerSignupHttpError(response.status, 'REVIEW');
  }
  return response.json();
}
