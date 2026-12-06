import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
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
        String resultado = '—';
        if (custoAtual != null && custoAtual > 0 && vendaAtual != null) {
          final markup = (vendaAtual - custoAtual) / custoAtual;
          if (markup.isFinite) {
            final percentual = NumberFormat.percentPattern(
              Localizations.localeOf(context).toString(),
            )..maximumFractionDigits = 2;
            resultado = percentual.format(markup);
          }
        }
        return Text('${context.t('produto.catalogo.markup')}: $resultado');
      },
    );
  }
}
