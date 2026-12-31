import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sixpos/core/utils/password_policy.dart';

void main() {
  test('password accepts 8 ASCII digits including leading zeros and repetitions', () {
    for (final value in ['00000000', '01234567', '12345678', '11111111']) {
      expect(PasswordPolicy.isValid(value), isTrue);
    }
    for (final value in ['', '1234567', '123456789', '1234567a', '12345678 ', '１２３４５６７８']) {
      expect(PasswordPolicy.isValid(value), isFalse);
    }
  });

  test('invalid paste is refused without truncating or removing characters', () {
    const formatter = PasswordPolicyFormatter();
    const old = TextEditingValue(text: '01');
    for (final value in ['012345678', '01abc', '01 23']) {
      expect(formatter.formatEditUpdate(old, TextEditingValue(text: value)), old);
    }
    expect(formatter.formatEditUpdate(old, const TextEditingValue(text: '01234567')).text, '01234567');
  });
}
