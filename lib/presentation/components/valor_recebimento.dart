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
