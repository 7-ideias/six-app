import 'package:sixpos/l10n/six_i18n.dart';
import 'package:flutter/material.dart';
import 'package:sixpos/data/models/produto_model.dart';

class SubPainelCadastroProduto extends StatelessWidget {
  const SubPainelCadastroProduto({
    super.key,
    required this.textoDaAppBar,
    this.body,
  });

  final String textoDaAppBar;
  final Widget? body;

  @override
  Widget build(BuildContext context) {
    return const SizedBox.shrink();
  }
}

Future<bool?> showSubPainelCadastroProduto(
  BuildContext context,
  String textoDaAppBar, {
  ProdutoModel? produtoParaEdicao,
  bool modoEdicao = false,
  String tipoInicial = 'PRODUTO',
  ValueChanged<ProdutoModel>? onCriado,
}) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(
      content: Text(context.t('interface.cadastroDeProdutoDisponivelApenasNaVersaoWeb', fallback: 'Cadastro de produto disponível apenas na versão web.')),
    ),
  );
  return Future<bool?>.value(false);
}
