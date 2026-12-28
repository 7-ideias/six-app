import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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

/// Campo de uma forma. Em branco equivale a zero, entrada inválida bloqueia a revisão.
class CampoDivisao extends StatefulWidget {
  const CampoDivisao({
    super.key,
    required this.codigo,
    required this.nome,
    required this.valor,
    required this.alterar,
    required this.primeiro,
    required this.ultimo,
  });
  final String codigo, nome;
  final int valor;
  final bool primeiro, ultimo;
  final ValueChanged<int?> alterar;
  @override
  State<CampoDivisao> createState() => _CampoDivisaoState();
}

class _CampoDivisaoState extends State<CampoDivisao> {
  final campo = TextEditingController();
  final foco = FocusNode();
  bool invalido = false;
  String? formato;
  @override
  void initState() {
    super.initState();
    foco.addListener(aoFocar);
    foco.onKeyEvent = (node, event) {
      if (event is! KeyDownEvent ||
          HardwareKeyboard.instance.isControlPressed ||
          (event.logicalKey != LogicalKeyboardKey.enter &&
              event.logicalKey != LogicalKeyboardKey.numpadEnter)) {
        return KeyEventResult.ignored;
      }
      if (widget.ultimo) {
        node.unfocus();
      } else {
        node.nextFocus();
      }
      return KeyEventResult.handled;
    };
    if (widget.primeiro) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) foco.requestFocus();
      });
    }
  }

  void formatar() {
    if (invalido) return;
    final reg = context.read<LocaleSettingsProvider>();
    campo.text = widget.valor == 0 ? '' : reg.formatDecimal(widget.valor / 100);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final reg = context.watch<LocaleSettingsProvider>();
    final novo = reg.formatDecimal(12345.6);
    if (formato != novo) {
      formato = novo;
      formatar();
    }
  }

  @override
  void didUpdateWidget(CampoDivisao oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.valor != oldWidget.valor && !foco.hasFocus) formatar();
  }

  void aoFocar() {
    if (foco.hasFocus) {
      campo.selection = TextSelection(
        baseOffset: 0,
        extentOffset: campo.text.length,
      );
    } else {
      formatar();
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
    final cores = Theme.of(context).colorScheme;
    return TextFormField(
      key: ValueKey('split-${widget.codigo}'),
      controller: campo,
      focusNode: foco,
      maxLength: 18,
      textAlign: TextAlign.end,
      selectAllOnFocus: true,
      textInputAction:
          widget.ultimo ? TextInputAction.done : TextInputAction.next,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      decoration: InputDecoration(
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(
          horizontal: 10,
          vertical: 14,
        ),
        hintText: reg.formatDecimal(0),
        prefixText: reg.currencyPrefix,
        suffixText: reg.currencySuffix,
        floatingLabelBehavior: FloatingLabelBehavior.always,
        filled: widget.valor > 0,
        fillColor: cores.primary.withValues(alpha: .055),
        suffixIcon:
            campo.text.isEmpty
                ? null
                : ExcludeFocus(
                  child: IconButton(
                    key: ValueKey('clear-${widget.codigo}'),
                    tooltip:
                        '${MaterialLocalizations.of(context).clearButtonTooltip} ${widget.nome}',
                    icon: const Icon(Icons.close, size: 17),
                    onPressed: () {
                      campo.clear();
                      setState(() => invalido = false);
                      widget.alterar(0);
                    },
                  ),
                ),
        errorText: invalido ? context.t('receiptFlow.invalidAmount') : null,
        border: OutlineInputBorder(borderRadius: BorderRadius.circular(10)),
        counterText: '',
      ),
      onChanged: (s) {
        final v = s.trim().isEmpty ? 0.0 : reg.tryParseAmount(s);
        final valor =
            v != null && v >= 0 && v <= 9000000000000
                ? (v * 100).round()
                : null;
        setState(() => invalido = valor == null);
        widget.alterar(valor);
      },
    );
  }
}

/// Atalhos aditivos por moeda. A primeira nota substitui o valor sugerido.
List<int> notasRecebimento(String moeda) => switch (moeda) {
  'BRL' => const [10, 20, 50, 100, 200],
  'USD' || 'CAD' || 'AUD' => const [5, 10, 20, 50, 100],
  'EUR' => const [5, 10, 20, 50, 100, 200],
  'GBP' => const [5, 10, 20, 50],
  'MXN' => const [20, 50, 100, 200, 500, 1000],
  'JPY' => const [1000, 2000, 5000, 10000],
  _ => const [],
};

class NotasRecebimento extends StatelessWidget {
  const NotasRecebimento({super.key, required this.somar});
  final ValueChanged<int> somar;
  @override
  Widget build(BuildContext context) {
    final reg = context.watch<LocaleSettingsProvider>();
    return Wrap(
      spacing: 4,
      children: [
        for (final nota in notasRecebimento(reg.currencyCode))
          ExcludeFocus(
            child: TextButton(
              key: ValueKey('nota-$nota'),
              style: TextButton.styleFrom(
                minimumSize: const Size(44, 40),
                padding: const EdgeInsets.symmetric(horizontal: 8),
                backgroundColor: Theme.of(
                  context,
                ).colorScheme.primary.withValues(alpha: .07),
              ),
              onPressed: () => somar(nota * 100),
              child: Text(
                '${reg.currencyPrefix ?? ""}$nota${reg.currencySuffix ?? ""}',
              ),
            ),
          ),
      ],
    );
  }
}

/// Par de cores semânticas do recebimento, independente da cor da marca.
class DestaqueRecebimento extends StatelessWidget {
  const DestaqueRecebimento({
    super.key,
    required this.texto,
    this.valor,
    this.pendente = false,
    this.erro = false,
  });
  final String texto;
  final String? valor;
  final bool pendente, erro;
  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final dark = scheme.brightness == Brightness.dark;
    final troco = valor != null;
    final (bg, fg) =
        erro
            ? (scheme.errorContainer, scheme.onErrorContainer)
            : pendente
            ? (
              dark ? const Color(0xff49350e) : const Color(0xfffff3d7),
              dark ? const Color(0xffffdb89) : const Color(0xff894905),
            )
            : (
              dark
                  ? const Color(0xff103d35)
                  : troco
                  ? const Color(0xffdcf7ef)
                  : const Color(0xffeffaf6),
              dark ? const Color(0xff93f2d6) : const Color(0xff00654f),
            );
    return Semantics(
      liveRegion: true,
      child: Container(
        key: ValueKey(
          erro
              ? 'receipt-error'
              : troco
              ? 'receipt-change'
              : pendente
              ? 'receipt-open'
              : 'receipt-paid',
        ),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(12),
        ),
        padding: EdgeInsets.symmetric(
          horizontal: 12,
          vertical: troco ? 14 : 10,
        ),
        child: Row(
          children: [
            if (!troco) ...[
              Icon(
                erro
                    ? Icons.error_outline
                    : pendente
                    ? Icons.schedule
                    : Icons.check_circle_outline,
                color: fg,
                size: 19,
              ),
              const SizedBox(width: 7),
            ],
            Expanded(
              child: Text(
                texto,
                style: TextStyle(color: fg, fontWeight: FontWeight.w600),
              ),
            ),
            if (troco)
              Flexible(
                child: Align(
                  alignment: Alignment.centerRight,
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      valor!,
                      style: TextStyle(
                        fontSize: 26,
                        color: fg,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}
