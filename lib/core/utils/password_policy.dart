import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

/// A senha é uma string: zeros iniciais fazem parte da credencial.
class PasswordPolicy {
  static const length = 8;
  static final _valid = RegExp(r'^[0-9]{8}$');
  static final _editing = RegExp(r'^[0-9]{0,8}$');
  static bool isValid(String value) =>
      value.length == length && _valid.hasMatch(value);
  static bool canEdit(String value) =>
      value.length <= length && _editing.hasMatch(value) &&
          !value.contains(RegExp(r'[^0-9]'));
  static String instruction(BuildContext context) =>
      switch (Localizations.localeOf(context).languageCode) {
        'en' => 'Use exactly 8 numeric digits.',
        'es' => 'Utiliza exactamente 8 dígitos numéricos.',
        _ => 'Utilize exatamente 8 dígitos numéricos.',
      };
  static String legacyKeyboardLabel(BuildContext context, bool legacy) =>
      switch (Localizations.localeOf(context).languageCode) {
        'en' => legacy ? 'Use numeric keyboard' : 'Use old password',
        'es' => legacy ? 'Usar teclado numérico' : 'Usar contraseña anterior',
        _ => legacy ? 'Usar teclado numérico' : 'Usar senha antiga',
      };
  static String migration(BuildContext context) =>
      switch (Localizations.localeOf(context).languageCode) {
        'en' => 'Update your password to 8 digits to continue. Verify your email.',
        'es' => 'Actualiza tu contraseña a 8 dígitos para continuar. Verifica tu correo.',
        _ => 'Atualize sua senha para 8 dígitos para continuar. Confirme seu e-mail.',
      };
}

/// Rejects the entire invalid edit (including pasted text), never truncates.
class PasswordPolicyFormatter extends TextInputFormatter {
  const PasswordPolicyFormatter({this.onRejected});
  final VoidCallback? onRejected;
  @override
  TextEditingValue formatEditUpdate(TextEditingValue oldValue, TextEditingValue newValue) {
    if (PasswordPolicy.canEdit(newValue.text)) return newValue;
    onRejected?.call();
    return oldValue;
  }
}

class PasswordPolicyHint extends StatelessWidget {
  const PasswordPolicyHint({super.key, required this.controller});
  final TextEditingController controller;
  @override
  Widget build(BuildContext context) => ValueListenableBuilder<TextEditingValue>(
    valueListenable: controller,
    builder: (context, value, _) => Padding(
      padding: const EdgeInsets.only(top: 4),
      child: Text(
        '${PasswordPolicy.instruction(context)}  ${value.text.length}/${PasswordPolicy.length}',
        style: Theme.of(context).textTheme.bodySmall,
      ),
    ),
  );
}

PasswordPolicyFormatter newPasswordFormatter(BuildContext context) =>
    PasswordPolicyFormatter(onRejected: () {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (!context.mounted) return;
        ScaffoldMessenger.maybeOf(context)?.showSnackBar(
          SnackBar(content: Text(PasswordPolicy.instruction(context))),
        );
      });
    });
