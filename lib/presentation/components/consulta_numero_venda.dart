import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../data/models/consulta_vendas_models.dart';
import '../../data/services/vendas/consulta_vendas_api_client.dart';
import '../../l10n/six_i18n.dart';
import 'numero_venda_input.dart';

class LimparCampoVenda extends StatelessWidget {
  const LimparCampoVenda(this.controller, {super.key, this.aoLimpar});
  final TextEditingController controller;
  final VoidCallback? aoLimpar;

  @override
  Widget build(BuildContext context) =>
      ValueListenableBuilder<TextEditingValue>(
        valueListenable: controller,
        builder:
            (context, value, _) =>
                value.text.isEmpty
                    ? const SizedBox.shrink()
                    : IconButton(
                      tooltip: context.t('common.clear'),
                      icon: const Icon(Icons.clear),
                      onPressed: () {
                        controller.clear();
                        aoLimpar?.call();
                      },
                    ),
      );
}

class NumeroVendaCopiavel extends StatefulWidget {
  const NumeroVendaCopiavel(this.numero, {super.key});
  final String numero;

  @override
  State<NumeroVendaCopiavel> createState() => _NumeroVendaCopiavelState();
}

class _NumeroVendaCopiavelState extends State<NumeroVendaCopiavel> {
  Timer? _confirmacao;

  @override
  void dispose() {
    _confirmacao?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => TextButton.icon(
    icon: Icon(
      _confirmacao == null ? Icons.content_copy : Icons.check,
      size: 16,
    ),
    label: Text(context.t('sale.numberLabel').replaceAll('{n}', widget.numero)),
    onPressed: () async {
      await Clipboard.setData(ClipboardData(text: widget.numero));
      if (!mounted) return;
      _confirmacao?.cancel();
      setState(
        () =>
            _confirmacao = Timer(const Duration(seconds: 2), () {
              if (mounted) setState(() => _confirmacao = null);
            }),
      );
    },
  );
}

class ConsultaNumeroVenda extends StatefulWidget {
  const ConsultaNumeroVenda({
    super.key,
    required this.api,
    required this.abrir,
  });
  final ConsultaVendasApiClient api;
  final Future<void> Function(String numero, VendaDetalheResponse detalhe)
  abrir;

  @override
  State<ConsultaNumeroVenda> createState() => _ConsultaNumeroVendaState();
}

class _ConsultaNumeroVendaState extends State<ConsultaNumeroVenda> {
  final _numero = TextEditingController();
  bool _buscando = false;
  String? _erro;

  @override
  void dispose() {
    _numero.dispose();
    super.dispose();
  }

  Future<void> _buscar() async {
    if (_buscando) return;
    final numero = _numero.text;
    if (!NumeroVendaInput.valido(numero)) {
      setState(() => _erro = 'sale.numberInvalid');
      return;
    }
    setState(() {
      _buscando = true;
      _erro = null;
    });
    try {
      final detalhe = await widget.api.detalhar(numero);
      if (mounted && _numero.text == numero) {
        await widget.abrir(numero, detalhe);
      }
    } catch (error) {
      if (mounted && _numero.text == numero) {
        setState(
          () =>
              _erro =
                  error is ConsultaVendasApiException && error.statusCode == 404
                      ? 'sale.numberMissing'
                      : 'sale.lookupFailed',
        );
      }
    } finally {
      if (mounted) setState(() => _buscando = false);
    }
  }

  @override
  Widget build(BuildContext context) => TextField(
    controller: _numero,
    keyboardType: TextInputType.number,
    inputFormatters: [NumeroVendaInput.formato],
    textInputAction: TextInputAction.search,
    onSubmitted: (_) => _buscar(),
    onChanged: (_) {
      if (_erro != null) setState(() => _erro = null);
    },
    decoration: InputDecoration(
      border: const OutlineInputBorder(),
      labelText: context.t('sale.numberSearch'),
      errorText: _erro == null ? null : context.t(_erro!),
      errorMaxLines: 2,
      suffixIcon: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          LimparCampoVenda(
            _numero,
            aoLimpar: () => setState(() => _erro = null),
          ),
          IconButton(
            tooltip: context.t('sale.numberSearch'),
            onPressed: _buscando ? null : _buscar,
            icon:
                _buscando
                    ? const SizedBox.square(
                      dimension: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                    : const Icon(Icons.search),
          ),
        ],
      ),
    ),
  );
}
