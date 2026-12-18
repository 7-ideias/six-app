import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:sixpos/core/utils/catalogo_comercial.dart';
import 'package:sixpos/core/utils/produto_cadastro_form_utils.dart';
import 'package:sixpos/l10n/six_i18n.dart';

class ProdutoMarkup extends StatelessWidget {
  const ProdutoMarkup({
    super.key,
    required this.custo,
    required this.venda,
    required this.formato,
    this.vendaPadrao,
  });

  final TextEditingController custo;
  final TextEditingController venda;
  final TextEditingController? vendaPadrao;
  final ProdutoCadastroNumberFormat formato;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: Listenable.merge([custo, venda, vendaPadrao]),
      builder: (context, _) {
        final custoAtual = ProdutoCadastroFormUtils.tryParseDecimal(
          custo.text, numberFormat: formato,
        );
        final vendaAtual = ProdutoCadastroFormUtils.tryParseDecimal(
          venda.text.trim().isEmpty ? vendaPadrao?.text ?? '' : venda.text,
          numberFormat: formato,
        );
        if (custoAtual == null || vendaAtual == null) return const SizedBox.shrink();
        final lucro = vendaAtual - custoAtual;
        final percent = NumberFormat.percentPattern(Localizations.localeOf(context).toString())
          ..maximumFractionDigits = 2;
        return Wrap(spacing: 16, runSpacing: 6, children: [
          Text('${context.t("six.profit")} ${numeroCatalogo(lucro, formato, moeda: true)}'),
          if (vendaAtual > 0) Text('${context.t("six.margin")} ${percent.format(lucro / vendaAtual)}'),
          if (custoAtual > 0) Text('Markup ${percent.format(lucro / custoAtual)}'),
          if (lucro < 0) Text(context.t('six.below'), style: TextStyle(color: Theme.of(context).colorScheme.error)),
        ]);
      },
    );
  }
}
