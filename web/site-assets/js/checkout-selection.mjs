// A URL can be bookmarked. Only an explicit click in this tab starts checkout.
export function rememberCheckoutSelection(event, href, amount) {
  if (event.defaultPrevented || event.button !== 0 || event.metaKey ||
      event.ctrlKey || event.shiftKey || event.altKey) return;

  const url = new URL(href);
  const amountMinor = Math.round(amount * 100);
  if (url.origin !== window.location.origin || !['/app/assinatura', '/checkout'].includes(url.pathname) ||
      !Number.isSafeInteger(amountMinor) || amountMinor <= 0) return;

  const query = url.searchParams;
  const selection = {
    plan: query.get('plan'),
    interval: query.get('interval'),
    currency: query.get('currency'),
    amountMinor,
    expires: Date.now() + 30 * 60 * 1000,
  };
  try {
    window.sessionStorage.setItem('sixapp.checkout.selection', JSON.stringify(selection));
  } catch {
    // When storage is unavailable the app can still confirm the offer manually.
  }
}
