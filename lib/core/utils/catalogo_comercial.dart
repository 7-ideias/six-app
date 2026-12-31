import 'package:sixpos/core/utils/entrada_produto.dart';
import 'package:sixpos/presentation/components/calculadora_preco.dart';
import 'package:sixpos/presentation/components/catalog_dialog.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:sixpos/providers/colaborador_autorizacoes_provider.dart';
import 'package:sixpos/core/utils/produto_cadastro_form_utils.dart';
import 'package:sixpos/l10n/six_i18n.dart';

bool permiteCatalogo(BuildContext context, String acao) {
  final p = context.read<ColaboradorAutorizacoesProvider?>();
  return p != null && (p.ehAdministrador ||
      p.autorizacoes.permissoesAdicionais.contains(acao));
}

bool gtinValido(String codigo) {
  if (![8, 12, 13, 14].contains(codigo.length) ||
      !RegExp(r'^[0-9]+$').hasMatch(codigo)) return false;
  var soma = 0;
  var peso = 1;
  for (final n in codigo.codeUnits.reversed) {
    soma += (n - 48) * peso;
    peso = 4 - peso;
  }
  return soma % 10 == 0;
}

String numeroCatalogo(num? valor, ProdutoCadastroNumberFormat formato, {bool moeda = false}) {
  if (valor == null) return '';
  return (moeda ? valor.toStringAsFixed(2) : valor.toString().replaceFirst(RegExp(r'\.0$'), ''))
      .replaceAll('.', formato.decimalSeparator);
}

class EntradaMonetaria extends TextInputFormatter {
  final ProdutoCadastroNumberFormat formato;
  final ValueChanged<int>? aoExceder;
  EntradaMonetaria(this.formato, {this.aoExceder});

  @override
  TextEditingValue formatEditUpdate(TextEditingValue anterior, TextEditingValue novo) {
    if (novo.text.isEmpty) return TextEditingValue.empty;
    final texto = novo.text.replaceFirst(RegExp(r'^\s*(?:R\$|\$|€|£)\s*'), '')
        .replaceFirst(RegExp(r'\s*€\s*$'), '').trim();
    if (RegExp(r'[^0-9.,\s]').hasMatch(texto)) return anterior;
    final digitos = texto.replaceAll(RegExp('[^0-9]'), '');
    if (digitos.isEmpty) return anterior;
    if (digitos.length > EntradaProduto.moeda.limite) {
      aoExceder?.call(digitos.length);
      return anterior;
    }
    final colagem = novo.text.length - (anterior.text.length - anterior.selection.end + anterior.selection.start) > 1;
    double? valor;
    if (colagem && texto.contains(formato.decimalSeparator)) {
      final partes = texto.split(formato.decimalSeparator);
      if (partes.length != 2 || !RegExp(r'^\d{1,2}$').hasMatch(partes.last)) return anterior;
      valor = ProdutoCadastroFormUtils.tryParseDecimal(texto, numberFormat: formato);
    } else {
      valor = int.parse(digitos) / 100;
    }
    if (valor == null || !valor.isFinite || valor < 0) return anterior;
    final saida = numeroCatalogo(valor, formato, moeda: true);
    return TextEditingValue(text: saida, selection: TextSelection.collapsed(offset: saida.length));
  }
}

Future<void> calcularPreco(BuildContext context, TextEditingController custo,
    TextEditingController venda, ProdutoCadastroNumberFormat formato) async {
  final base = ProdutoCadastroFormUtils.tryParseDecimal(custo.text, numberFormat: formato);
  if (base == null || !base.isFinite || base <= 0) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(context.t('six.costRequired'))));
    return;
  }
  final resultado = await showCatalogDialog<double>(
    context: context,
    builder: (_) => CalculadoraPreco(custo: base, formato: formato,
      vendaInicial: ProdutoCadastroFormUtils.tryParseDecimal(venda.text, numberFormat: formato)),
  );
  if (resultado == null || !context.mounted) return;
  venda.text = numeroCatalogo(resultado, formato, moeda: true);
}
