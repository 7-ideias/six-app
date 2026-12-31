import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:sixpos/core/utils/entrada_pessoa.dart';
import 'package:sixpos/core/utils/entrada_produto.dart';
import 'package:sixpos/core/utils/produto_cadastro_form_utils.dart';
import 'package:sixpos/l10n/six_i18n.dart';
import 'package:sixpos/providers/locale_settings_provider.dart';

import 'catalog_dialog.dart';

/// Interpreta apenas um preço inequívoco no formato regional do comércio.
double? precoDiretoCalculadora(String texto, ProdutoCadastroNumberFormat formato) {
  final limpo = texto.trim();
  final padrao = RegExp(r'^\d+(?:' + RegExp.escape(formato.decimalSeparator) + r'\d{1,2})?$');
  if (!padrao.hasMatch(limpo) || limpo.length > EntradaProduto.moeda.limite + 1) return null;
  final valor = ProdutoCadastroFormUtils.tryParseDecimal(limpo, numberFormat: formato);
  if (valor == null || !valor.isFinite || valor < 0 ||
      (valor * 100).round().toString().length > EntradaProduto.moeda.limite) return null;
  return valor;
}

class CalculadoraPreco extends StatefulWidget {
  const CalculadoraPreco({super.key, required this.custo, required this.formato, this.vendaInicial});

  final double custo;
  final double? vendaInicial;
  final ProdutoCadastroNumberFormat formato;

  @override
  State<CalculadoraPreco> createState() => _CalculadoraPrecoState();
}

class _CalculadoraPrecoState extends State<CalculadoraPreco> {
  bool _margem = true;
  bool _porVenda = false;
  bool _ajuda = false;
  String _texto = '';
  final _venda = TextEditingController();

  @override
  void initState() {
    super.initState();
    final inicial = widget.vendaInicial;
    if (inicial != null && inicial.isFinite && inicial >= 0) {
      _venda.text = inicial.toStringAsFixed(2).replaceAll('.', widget.formato.decimalSeparator);
    }
  }

  @override
  void dispose() {
    _venda.dispose();
    super.dispose();
  }

  // Razão inteira para evitar imprecisão em margens próximas de 100%.
  // Arredonda em centavos uma única vez, tanto na prévia quanto ao aplicar.
  double? _preco(String taxa, {required bool margem}) {
    final partes = taxa.split('.');
    final escala = BigInt.from(100) * BigInt.from(10).pow(
      partes.length == 1 ? 0 : partes.last.length,
    );
    final percentual = BigInt.parse(partes.join(), radix: 10);
    final custo = BigInt.from((widget.custo * 100).round());
    final divisor = margem ? escala - percentual : escala;
    if (divisor <= BigInt.zero) return null;
    final numerador = custo * (margem ? escala : escala + percentual);
    final centavos = (numerador + (divisor >> 1)) ~/ divisor;
    if (centavos.toString().length > EntradaProduto.moeda.limite) return null;
    return centavos.toDouble() / 100;
  }

  @override
  Widget build(BuildContext context) {
    final locale = context.watch<LocaleSettingsProvider>();
    final tema = Theme.of(context);
    final cores = tema.colorScheme;
    String t(String chave) => context.t('six.calculator.$chave');
    String moeda(num valor) => locale.formatCurrency(valor);
    final separador = widget.formato.decimalSeparator;
    final exemplo = '20${separador}5';
    final taxa = _texto.trim().replaceAll(separador, '.');
    final valido = RegExp(r'^\d+(?:\.\d+)?$').hasMatch(taxa) &&
        (separador == '.' || !_texto.contains('.'));
    final valor = valido ? double.tryParse(taxa) : null;
    final precoVenda = precoDiretoCalculadora(_venda.text, widget.formato);
    final preco = _porVenda ? precoVenda :
        valor == null || !valor.isFinite ? null : _preco(taxa, margem: _margem);
    final String? erro;
    if (taxa.isEmpty) {
      erro = null;
    } else if (valor == null) {
      erro = t('invalid').replaceAll('{example}', exemplo);
    } else if (_margem && valor >= 100) {
      erro = t('limit');
    } else {
      erro = preco == null ? t('tooHigh') : null;
    }

    String parcelaDoCusto(double margem) {
      final casas = taxa.contains('.') ? taxa.split('.').last.length : 0;
      if (casas > 6 && 100 - margem < 0.000001) {
        return '< ${locale.formatPercent(0.000001, decimalPlaces: 6)}';
      }
      return locale.formatPercent(100 - margem, decimalPlaces: casas);
    }

    Widget linha(String titulo, double? quantia) => Wrap(
      alignment: WrapAlignment.spaceBetween,
      crossAxisAlignment: WrapCrossAlignment.center,
      spacing: 8,
      children: [
        Text(titulo, style: tema.textTheme.bodyMedium),
        Text(quantia == null ? '—' : moeda(quantia), style: tema.textTheme.titleSmall),
      ],
    );

    return catalogDialog(
      icon: kIsWeb ? const Icon(Icons.calculate_outlined) : null,
      width: 460,
      title: Row(children: [
        Expanded(child: Text(context.t('six.calc'))),
        IconButton(
          tooltip: t('help'),
          isSelected: _ajuda,
          icon: const Icon(Icons.info_outline),
          selectedIcon: const Icon(Icons.info),
          onPressed: () {
            FocusScope.of(context).unfocus();
            setState(() => _ajuda = !_ajuda);
          },
        ),
      ]),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          linha(context.t('six.cost'), widget.custo),
          if (_ajuda) ...[
            const SizedBox(height: 10),
            Text(t('example').replaceAll('{cost}', moeda(widget.custo))
                .replaceAll('{rate}', locale.formatPercent(20))),
            const SizedBox(height: 6),
            linha(context.t('six.margin'), _preco('20', margem: true)),
            linha('Markup', _preco('20', margem: false)),
            const SizedBox(height: 6),
            Text(t('gross'), style: tema.textTheme.bodySmall),
          ],
          const SizedBox(height: 12),
          SwitchListTile.adaptive(
            contentPadding: EdgeInsets.zero,
            title: Text(t('reverse')),
            value: _porVenda,
            onChanged: (v) => setState(() {
              if (v && preco != null) {
                _venda.text = preco.toStringAsFixed(2).replaceAll('.', separador);
              }
              _porVenda = v;
            }),
          ),
          if (_porVenda)
            TextField(
              controller: _venda,
              keyboardType: const TextInputType.numberWithOptions(decimal: true),
              maxLength: EntradaProduto.moeda.limite + 1,
              decoration: InputDecoration(
                labelText: t('salePrice'),
                errorText: _venda.text.isNotEmpty && precoVenda == null
                    ? t('invalidPrice') : null,
              ),
              onChanged: (_) => setState(() {}),
            )
          else ...[
          SegmentedButton<bool>(
            showSelectedIcon: false,
            segments: [
              ButtonSegment(value: true, label: Text(context.t('six.margin'))),
              const ButtonSegment(value: false, label: Text('Markup')),
            ],
            selected: {_margem},
            onSelectionChanged: (v) => setState(() => _margem = v.first),
          ),
          const SizedBox(height: 8),
          Text(t(_margem ? 'margin' : 'markup'), style: tema.textTheme.bodyMedium),
          const SizedBox(height: 14),
          TextField(
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            textInputAction: TextInputAction.done,
            scrollPadding: const EdgeInsets.only(bottom: 160),
            maxLength: EntradaProduto.taxa.limite,
            buildCounter: EntradaPessoa.contador,
            inputFormatters: [EntradaProduto.taxa.filtro(context)],
            decoration: InputDecoration(
              labelText: t(_margem ? 'rateMargin' : 'rateMarkup'),
              suffixText: '%',
              hintText: exemplo,
              errorText: erro,
              errorMaxLines: 8,
            ),
            onChanged: (s) => setState(() => _texto = s),
          ),
          const SizedBox(height: 10),
          if (preco != null && _margem && valor != null && valor >= 90) ...[
            Text(
              t('high').replaceAll('{share}', parcelaDoCusto(valor)),
              style: tema.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 10),
          ],
          ],
          Semantics(
            liveRegion: true,
            child: Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: cores.primary.withValues(alpha: 0.07),
                borderRadius: BorderRadius.circular(14),
              ),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Text(t(_porVenda ? 'salePrice' : 'suggestion'), style: tema.textTheme.bodyMedium),
                Text(preco == null ? '—' : moeda(preco),
                    style: tema.textTheme.titleLarge?.copyWith(
                        color: cores.primary, fontWeight: FontWeight.bold)),
                const SizedBox(height: 4),
                linha(context.t('six.profit'), preco == null ? null : preco - widget.custo),
                if (preco != null && preco > 0) Text('${context.t('six.margin')} · ${locale.formatPercent((preco - widget.custo) / preco * 100)}'),
                if (preco != null && widget.custo > 0) Text('Markup · ${locale.formatPercent((preco - widget.custo) / widget.custo * 100)}'),
              ]),
            ),
          ),
        ],
      ),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context), child: Text(context.t('common.cancel'))),
        FilledButton(
          onPressed: preco == null ? null : () => Navigator.pop(context, preco),
          child: Text(context.t('six.apply')),
        ),
      ],
    );
  }
}
