import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart' show StringCharacters;

/// Rejeita a edição inteira para que uma colagem não altere um valor,
/// código ou senha por truncamento. Não modifica dados carregados da API.
class LimiteEntrada extends TextInputFormatter {
  const LimiteEntrada(this.maximo) : assert(maximo > 0);

  final int maximo;

  static const nome = 200;
  static const email = 254;
  static const telefone = 32;
  static const documento = 64;
  static const busca = 256;
  static const senha = 1024;
  static const valor = 24;
  static const quantidade = 18;
  static const data = 10;
  static const caixa = 30;
  static const observacao = 4000;

  // O Flutter exibe o contador, mas só este formatador aplica o limite.
  static const controlePorFormatador = MaxLengthEnforcement.none;

  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    if (oldValue.text == newValue.text) return newValue;
    final texto = newValue.text;
    if (texto.length <= maximo || texto.characters.length <= maximo) {
      return newValue;
    }
    // Permite corrigir um registro legado aos poucos, sem cortar o final.
    if (oldValue.text.length > maximo &&
        texto.characters.length < oldValue.text.characters.length) {
      return newValue;
    }
    return oldValue;
  }
}
