import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart' show StringCharacters;

/// Limites do onboarding (iguais aos do backend). Não corta registros existentes.
abstract final class OnboardingInput {
  static const nome = 100;
  static const busca = 100;
  static const especialidade = 120;
  static const piloto = 100;
  static bool cabe(String value, int max) =>
      value.characters.length <= max &&
      value.length <= (max == especialidade ? max : max * 4);

  static TextInputFormatter formatter(int max) =>
      TextInputFormatter.withFunction((oldValue, newValue) {
        if (cabe(newValue.text, max) ||
            (oldValue.text.length > newValue.text.length &&
                !cabe(oldValue.text, max))) {
          return newValue;
        }
        return oldValue;
      });
}
