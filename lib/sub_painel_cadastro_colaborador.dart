import 'package:flutter/material.dart';
import 'package:sixpos/design_system/components/web/sub_painel_web_general.dart';

import 'presentation/screens/colaboradores_usuario_web_page.dart';

class SubPainelCadastroColaborador extends SubPainelWebGeneral {
  const SubPainelCadastroColaborador({
    super.key,
    required super.body,
    required super.textoDaAppBar,
  });
}

void showSubPainelCadastroColaborador(
  BuildContext context,
  String textoDaAppBar,
) {
  showNovoColaboradorWebDialog(context, textoDaAppBar);
}
