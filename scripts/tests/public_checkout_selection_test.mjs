import assert from 'node:assert/strict';
import test from 'node:test';
import { rememberCheckoutSelection } from '../../web/site-assets/js/checkout-selection.mjs';

test('captures exactly the clicked offer in this tab and excludes the amount from the URL', (t) => {
  const storage = new Map();
  const origin = 'https://sixoapp.com';
  globalThis.window = {location: {origin}, sessionStorage: {setItem: (k, v) => storage.set(k, v)}};
  t.after(() => { delete globalThis.window; });
  const href = origin + '/app/assinatura?plan=starter&interval=month&currency=BRL';
  rememberCheckoutSelection({button: 0, ctrlKey: true}, href, 12.90);
  rememberCheckoutSelection({button: 0}, href, 0);
  assert.equal(storage.size, 0);
  rememberCheckoutSelection({button: 0}, href, 12.90);
  const saved = JSON.parse(storage.get('sixapp.checkout.selection'));
  assert.equal(saved.plan, 'starter');
  assert.equal(saved.interval, 'month');
  assert.equal(saved.currency, 'BRL');
  assert.equal(saved.amountMinor, 1290);
  assert.ok(saved.expires > Date.now());
  window.sessionStorage.setItem = () => { throw new Error('disabled'); };
  assert.doesNotThrow(() => rememberCheckoutSelection({button: 0}, href, 12.90));
});
