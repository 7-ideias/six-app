import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sixpos/core/utils/onboarding_input.dart';

void main() {
  test(
    'rejects oversized paste without truncating and permits legacy reduction',
    () {
      final formatter = OnboardingInput.formatter(OnboardingInput.nome);
      final old = const TextEditingValue(text: 'Ana');
      final oversized = TextEditingValue(text: 'a' * 101);
      expect(formatter.formatEditUpdate(old, oversized), old);
      expect(
        formatter
            .formatEditUpdate(oversized, TextEditingValue(text: 'a' * 100))
            .text
            .length,
        100,
      );
      expect(OnboardingInput.cabe('a' * 100, OnboardingInput.nome), isTrue);
      expect(
        OnboardingInput.cabe('a' * 121, OnboardingInput.especialidade),
        isFalse,
      );
    },
  );
}
