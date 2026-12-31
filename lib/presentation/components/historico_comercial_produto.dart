import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:sixpos/l10n/six_i18n.dart';
import 'package:sixpos/providers/locale_settings_provider.dart';

import 'catalog_dialog.dart';

/// O servidor filtra os registros e o cliente também limita os campos renderizados.
List<Map> eventosComerciaisProduto(List<dynamic> eventos, {required bool verCusto}) =>
    eventos.whereType<Map>().where((e) =>
      e['campo'] == 'precoVenda' ||
      verCusto && e['campo'] == 'custoReferencia').toList().reversed.toList();

Future<void> mostrarHistoricoComercialProduto(BuildContext context, {
  required Future<dynamic> Function() carregar,
  required bool verCusto,
}) async {
  final future = carregar();
  await showDialog<void>(context: context, builder: (ctx) => catalogDialog(
    icon: const Icon(Icons.history),
    width: 560,
    title: Text(ctx.t('produto.sections.history')),
    content: SizedBox(width: 500, height: 320, child: FutureBuilder<dynamic>(
      future: future,
      builder: (ctx, snapshot) {
        if (snapshot.hasError) return Center(child: Text(ctx.t('six.exit.failed')));
        if (snapshot.connectionState != ConnectionState.done) {
          return const Center(child: CircularProgressIndicator());
        }
        final eventos = eventosComerciaisProduto(
          snapshot.data is List ? snapshot.data as List : const [], verCusto: verCusto);
        if (eventos.isEmpty) return Center(child: Text(ctx.t('produto.sections.historyEmpty')));
        final locale = ctx.watch<LocaleSettingsProvider>();
        String valor(dynamic v) {
          final numero = num.tryParse(v?.toString() ?? '');
          return numero == null ? '—' : locale.formatCurrency(numero);
        }
        return ListView.separated(
          itemCount: eventos.length,
          separatorBuilder: (_, __) => const Divider(),
          itemBuilder: (_, i) {
            final e = eventos[i];
            final data = DateTime.tryParse(e['data']?.toString() ?? '')?.toLocal();
            final materiais = MaterialLocalizations.of(ctx);
            return ListTile(
              title: Text(ctx.t(e['campo'] == 'precoVenda' ? 'produto.mobile.salePriceLabel' : 'six.cost')),
              subtitle: Text([
                if (data != null) materiais.formatMediumDate(data),
                '${valor(e['antes'])} → ${valor(e['depois'])}',
              ].join('\n')),
            );
          },
        );
      },
    )),
    actions: [TextButton(onPressed: () => Navigator.pop(ctx), child: Text(ctx.t('common.close')))],
  ));
}
