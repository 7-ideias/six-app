import 'package:sixpos/core/utils/entrada_produto.dart';
import 'package:sixpos/core/utils/entrada_pessoa.dart';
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
  if (base == null || base <= 0) {
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(context.t('six.costRequired'))));
    return;
  }
  var margem = true;
  double? taxa;
  final resultado = await showCatalogDialog<double>(
    context: context,
    builder: (ctx) => StatefulBuilder(builder: (ctx, atualizar) {
      final t = taxa;
      final preco = t == null || t < 0 || (margem && t >= 100)
          ? null : margem ? base / (1 - t / 100) : base * (1 + t / 100);
      return catalogDialog(
        icon: const Icon(Icons.calculate_outlined),
        scrollable: true,
        title: Text(ctx.t('six.calc')),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          SegmentedButton<bool>(
            segments: [
              ButtonSegment(value: true, label: Text(ctx.t('six.margin'))),
              const ButtonSegment(value: false, label: Text('Markup')),
            ],
            selected: {margem},
            onSelectionChanged: (v) => atualizar(() => margem = v.first),
          ),
          const SizedBox(height: 16),
        TextField(keyboardType: const TextInputType.numberWithOptions(decimal: true),
            maxLength: EntradaProduto.taxa.limite,
            buildCounter: EntradaPessoa.contador,
            inputFormatters: [EntradaProduto.taxa.filtro(ctx)],
            decoration: const InputDecoration(suffixText: '%'),
            onChanged: (s) => atualizar(() => taxa =
                ProdutoCadastroFormUtils.tryParseDecimal(s, numberFormat: formato))),
          const SizedBox(height: 12),
        if (preco != null && preco.isFinite)
            Text(numeroCatalogo(preco, formato, moeda: true), style: Theme.of(ctx).textTheme.headlineSmall),
        ]),
        actions: [
          TextButton(onPressed: () => Navigator.pop(ctx), child: Text(ctx.t('common.cancel'))),
          FilledButton(onPressed: preco == null || !preco.isFinite ? null : () => Navigator.pop(ctx, preco),
              child: Text(ctx.t('six.apply'))),
        ],
      );
    }),
  );
  if (resultado == null || !context.mounted) return;
  final texto = numeroCatalogo(resultado, formato, moeda: true);
  final total = EntradaProduto.moeda.contar(texto);
  if (total > EntradaProduto.moeda.limite) {
    EntradaProduto.moeda.avisar(context, total);
    return;
  }
  venda.text = texto;
}
