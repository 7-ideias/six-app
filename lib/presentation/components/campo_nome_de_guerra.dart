import 'package:flutter/material.dart';
import '../../core/utils/entrada_pessoa.dart';
import '../../core/utils/limite_entrada.dart';
import '../../l10n/six_i18n.dart';

class CampoNomeDeGuerra extends StatelessWidget {
  const CampoNomeDeGuerra({
    super.key,
    required this.controller,
    required this.decoration,
    this.readOnly = false,
    this.enabled = true,
    this.style,
    this.fieldKey,
  });

  final TextEditingController controller;
  final InputDecoration decoration;
  final bool readOnly;
  final bool enabled;
  final TextStyle? style;
  final GlobalKey<FormFieldState<String>>? fieldKey;

  @override
  Widget build(BuildContext context) {
    final entrada = EntradaPessoa(CampoPessoa.nomeDeGuerra, brasil: false);
    return TextFormField(
      key: fieldKey,
      controller: controller,
      enabled: enabled,
      readOnly: readOnly,
      style: style,
      textInputAction: TextInputAction.next,
      maxLength: entrada.limite,
      buildCounter: EntradaPessoa.contador,
      maxLengthEnforcement: LimiteEntrada.controlePorFormatador,
      inputFormatters: [entrada, LimiteEntrada(entrada.limite)],
      decoration: decoration.copyWith(
        labelText: context.t('nickname.label'),
        helperText: context.t('nickname.help'),
        helperMaxLines: 3,
        errorMaxLines: 4,
      ),
      autovalidateMode: AutovalidateMode.onUserInteraction,
      validator:
          (value) =>
              NomeDeGuerra.valido(value) ? null : context.t('nickname.invalid'),
    );
  }
}
