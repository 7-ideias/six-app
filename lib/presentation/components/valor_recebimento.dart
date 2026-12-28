import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/locale_settings_provider.dart';
import '../../l10n/six_i18n.dart';

class ValorRecebimento extends StatefulWidget {
  const ValorRecebimento(
    this.titulo,
    this.maximo, {
    super.key,
    this.minimo = 1,
    this.saldo,
    this.inicial,
  });
  final String titulo;
  final int maximo, minimo;
  final int? saldo, inicial;
  @override
  State<ValorRecebimento> createState() => _ValorState();
}

class _ValorState extends State<ValorRecebimento> {
  int? valor;
  @override
  void initState() {
    super.initState();
    valor = widget.inicial;
  }

  @override
  Widget build(BuildContext context) {
    final reg = context.watch<LocaleSettingsProvider>();
    String moeda(int c) => reg.formatCurrency(c / 100);
    String t(String k) => context.t('receiptFlow.$k');
    final ok =
        valor != null && valor! >= widget.minimo && valor! <= widget.maximo;
    void concluir() {
      if (ok) Navigator.pop(context, valor);
    }

    return SingleChildScrollView(
      padding: const EdgeInsets.all(22),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(widget.titulo, style: Theme.of(context).textTheme.titleLarge),
          const SizedBox(height: 16),
          Text(
            widget.saldo != null
                ? '${t("open")} · ${moeda(widget.saldo!)}'
                : widget.minimo > 1
                ? '${t("minimum")} · ${moeda(widget.minimo)}'
                : '${t("limit")} · ${moeda(widget.maximo)}',
          ),
          const SizedBox(height: 12),
          TextFormField(
            autofocus: true,
            maxLength: 18,
            initialValue:
                widget.inicial == null
                    ? null
                    : reg.formatDecimal(widget.inicial! / 100),
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            style: Theme.of(context).textTheme.headlineSmall,
            decoration: InputDecoration(
              border: const OutlineInputBorder(),
              hintText: reg.formatDecimal(0),
              counterText: '',
              errorText: valor != null && !ok ? t('reviewPayment') : null,
            ),
            onChanged:
                (s) => setState(() {
                  final v = reg.tryParseAmount(s);
                  valor =
                      v == null || !v.isFinite || v.abs() > 9000000000000
                          ? null
                          : (v * 100).round();
                }),
          ),
          if (ok && widget.saldo != null)
            Text('${t("later")} · ${moeda(widget.saldo! - valor!)}'),
          const SizedBox(height: 18),
          Wrap(
            alignment: WrapAlignment.end,
            spacing: 10,
            children: [
              TextButton(
                onPressed: () => Navigator.pop(context),
                child: Text(t('cancel')),
              ),
              FilledButton(
                onPressed: ok ? concluir : null,
                child: Text(t('next')),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Campo monetário compartilhado, sem navegação ou decisão sobre o pagamento.
class CampoDivisao extends StatefulWidget {
  const CampoDivisao({
    super.key,
    required this.codigo,
    required this.nome,
    required this.inicial,
    required this.alterar,
  });
  final String codigo, nome;
  final int inicial;
  final ValueChanged<int?> alterar;
  @override
  State<CampoDivisao> createState() => _CampoDivisaoState();
}

class _CampoDivisaoState extends State<CampoDivisao> {
  late final TextEditingController campo;
  final foco = FocusNode();
  bool invalido = false;
  @override
  void initState() {
    super.initState();
    final reg = context.read<LocaleSettingsProvider>();
    campo = TextEditingController(
      text: widget.inicial == 0 ? '' : reg.formatDecimal(widget.inicial / 100),
    );
    foco.addListener(aoFocar);
  }

  void aoFocar() {
    if (foco.hasFocus) {
      campo.selection = TextSelection(
        baseOffset: 0,
        extentOffset: campo.text.length,
      );
    } else if (widget.inicial > 0) {
      campo.text = context.read<LocaleSettingsProvider>().formatDecimal(
        widget.inicial / 100,
      );
    }
  }

  @override
  void dispose() {
    foco.dispose();
    campo.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final reg = context.watch<LocaleSettingsProvider>();
    return TextFormField(
      key: ValueKey('split-${widget.codigo}'),
      controller: campo,
      focusNode: foco,
      autofocus: widget.inicial == 0,
      maxLength: 18,
      textAlign: TextAlign.end,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      decoration: InputDecoration(
        labelText: widget.nome,
        prefixText: reg.currencyPrefix,
        suffixText: reg.currencySuffix,
        floatingLabelBehavior: FloatingLabelBehavior.always,
        suffixIcon: IconButton(
          tooltip: context.t('receiptFlow.editSplit'),
          icon: const Icon(Icons.edit_outlined, size: 18),
          onPressed: () {
            foco.requestFocus();
            aoFocar();
          },
        ),
        errorText: invalido ? context.t('receiptFlow.positiveAmount') : null,
        border: const OutlineInputBorder(),
        counterText: '',
      ),
      onChanged: (s) {
        final v = reg.tryParseAmount(s);
        final valor =
            v != null && v > 0 && v <= 9000000000000 ? (v * 100).round() : 0;
        setState(() => invalido = valor <= 0);
        widget.alterar(valor);
      },
    );
  }
}
