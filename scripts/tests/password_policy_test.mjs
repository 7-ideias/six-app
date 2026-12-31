import assert from 'node:assert/strict';
import test from 'node:test';
import { validPassword, editablePassword } from '../../web/site-assets/js/password-policy.mjs';
test('exactly eight ASCII digits, with leading zeros and common sequences', () => {
  for (const value of ['00000000', '01234567', '12345678', '11111111']) assert.equal(validPassword(value), true);
  for (const value of ['','1234567','123456789','1234567a','12345678\n','12345678 ','１２３４５６７８']) assert.equal(validPassword(value), false);
});
test('editing never allows truncation or invalid digits', () => {
  for (const value of ['','0','01234567']) assert.equal(editablePassword(value), true);
  for (const value of ['012345678','01a','01 23']) assert.equal(editablePassword(value), false);
});
