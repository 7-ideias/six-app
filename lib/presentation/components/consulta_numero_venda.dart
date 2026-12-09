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
    required this.onModoAlterado,
    required this.resultadoBuilder,
  });
  final ConsultaVendasApiClient api;
  final ValueChanged<bool> onModoAlterado;
  final Widget Function(VendaDetalheResponse detalhe, VoidCallback atualizar)
  resultadoBuilder;

  @override
  State<ConsultaNumeroVenda> createState() => _ConsultaNumeroVendaState();
}

class _ConsultaNumeroVendaState extends State<ConsultaNumeroVenda>
    with AutomaticKeepAliveClientMixin {
  final _numero = TextEditingController();
  bool _buscando = false;
  int _consulta = 0;
  String? _erro;
  VendaDetalheResponse? _resultado;

  @override
  bool get wantKeepAlive => _numero.text.isNotEmpty;

  @override
  void dispose() {
    _numero.dispose();
    super.dispose();
  }

  void _alterar(String texto) {
    setState(() {
      _consulta++;
      _resultado = null;
      _erro = null;
      _buscando = false;
    });
    updateKeepAlive();
    widget.onModoAlterado(texto.isNotEmpty);
  }

  Future<void> _buscar() async {
    if (!mounted) return;
    final numero = _numero.text;
    if (_buscando || !NumeroVendaInput.valido(numero)) return;
    final consulta = ++_consulta;
    setState(() {
      _resultado = null;
      _erro = null;
      _buscando = true;
    });
    try {
      final detalhe = await widget.api.detalhar(numero);
      if (mounted && consulta == _consulta)
        setState(() => _resultado = detalhe);
    } catch (error) {
      if (mounted && consulta == _consulta) {
        setState(
          () =>
              _erro =
                  error is ConsultaVendasApiException && error.statusCode == 404
                      ? 'sale.numberMissing'
                      : 'sale.lookupFailed',
        );
      }
    } finally {
      if (mounted && consulta == _consulta) setState(() => _buscando = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    super.build(context);
    final ativo = _numero.text.isNotEmpty;
    final cores = Theme.of(context).colorScheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Padding(
          padding: const EdgeInsetsDirectional.only(start: 2, bottom: 6),
          child: ExcludeSemantics(
            child: Text(
              context.t('sale.numberSearch'),
              style: Theme.of(
                context,
              ).textTheme.labelLarge?.copyWith(color: cores.onSurface),
            ),
          ),
        ),
        Semantics(
          label: context.t('sale.numberSearch'),
          child: TextField(
            controller: _numero,
            keyboardType: TextInputType.number,
            inputFormatters: [NumeroVendaInput.formato],
            textInputAction: TextInputAction.search,
            onSubmitted: (_) => _buscar(),
            onChanged: _alterar,
            decoration: InputDecoration(
              border: const OutlineInputBorder(),
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 14,
              ),
              filled: ativo,
              fillColor: cores.primaryContainer.withValues(alpha: 0.4),
              prefixIcon: ativo ? Icon(Icons.tag, color: cores.primary) : null,
              helperText: ativo ? context.t('sale.searchAllTime') : null,
              errorText: _erro == null ? null : context.t(_erro!),
              errorMaxLines: 2,
              suffixIcon: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  LimparCampoVenda(_numero, aoLimpar: () => _alterar('')),
                  IconButton(
                    tooltip: context.t('sale.numberSearch'),
                    onPressed:
                        !_buscando && NumeroVendaInput.valido(_numero.text)
                            ? _buscar
                            : null,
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
          ),
        ),
        if (_resultado != null) ...[
          const SizedBox(height: 12),
          widget.resultadoBuilder(_resultado!, _buscar),
        ],
      ],
    );
  }
}
