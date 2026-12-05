import 'package:flutter/services.dart';

class NumeroVendaInput {
  static const int tamanho = 13;
  static final RegExp _digitos = RegExp(r'^[0-9]*$');

  static bool valido(String numero) =>
      numero.length == tamanho && _digitos.hasMatch(numero);

  // Rejeita a colagem inteira para evitar consultar um número truncado.
  static final TextInputFormatter formato = TextInputFormatter.withFunction(
    (anterior, novo) =>
        novo.text.length <= tamanho && _digitos.hasMatch(novo.text)
            ? novo
            : anterior,
  );
}
