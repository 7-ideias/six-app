import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../core/utils/company_time.dart';
import '../../l10n/six_i18n.dart';
import '../../providers/locale_settings_provider.dart';
import 'catalog_dialog.dart';

Future<String?> mostrarRascunhosProduto({
  required BuildContext context,
  required List<dynamic> lista,
  required Future<void> Function(String) excluir,
}) {
  final itens = [
    for (final item in lista)
      (
        id: item['_id'] as String,
        nome: item['nome'] as String,
        data: CompanyTime.tryParse(item['data']),
      ),
  ];
  // Comparar os instantes antes de aplicar o fuso e o formato de exibição.
  itens.sort((a, b) {
    final antes = a.data;
    final depois = b.data;
    if (antes == null && depois != null) return 1;
    if (antes != null && depois == null) return -1;
    final ordem = depois?.compareTo(antes!) ?? 0;
    return ordem == 0 ? a.id.compareTo(b.id) : ordem;
  });

  return showCatalogDialog<String>(
    context: context,
    builder: (ctx) => StatefulBuilder(builder: (ctx, atualizar) {
      final locale = ctx.watch<LocaleSettingsProvider>();
      return catalogDialog(
        icon: const Icon(Icons.drafts_outlined),
        title: Text(ctx.t('six.drafts')),
        content: Column(mainAxisSize: MainAxisSize.min, children: [
          if (itens.isEmpty) Text(ctx.t('six.drafts.empty')),
          for (final item in itens)
            ListTile(
              key: ValueKey(item.id),
              contentPadding: EdgeInsets.zero,
              title: Text(item.nome),
              subtitle: item.data == null
                  ? null
                  : Text(locale.formatDateTime(item.data!)),
              onTap: () => Navigator.pop(ctx, item.id),
              trailing: IconButton(
                tooltip: '${ctx.t('six.drafts.remove')} · ${item.nome}',
                icon: const Icon(Icons.delete_outline),
                color: Theme.of(ctx).colorScheme.error,
                onPressed: () async {
                  final removido = await _confirmarExclusao(
                    ctx,
                    item.nome,
                    item.data == null ? null : locale.formatDateTime(item.data!),
                    () => excluir(item.id),
                  );
                  if (removido == true && ctx.mounted) {
                    // A cópia da tela de origem mantém o contador sincronizado.
                    lista.removeWhere((r) => r['_id'] == item.id);
                    atualizar(() => itens.removeWhere((r) => r.id == item.id));
                  }
                },
              ),
            ),
        ]),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(ctx.t(itens.isEmpty ? 'common.close' : 'six.cancel')),
          ),
        ],
      );
    }),
  );
}

Future<bool?> _confirmarExclusao(
  BuildContext context,
  String nome,
  String? data,
  Future<void> Function() excluir,
) {
  bool enviando = false;
  bool falhou = false;
  return showCatalogDialog<bool>(
    context: context,
    barrierDismissible: false,
    builder: (ctx) => StatefulBuilder(builder: (ctx, atualizar) {
      final cores = Theme.of(ctx).colorScheme;
      return PopScope<bool>(
        canPop: !enviando,
        child: catalogDialog(
          destructive: true,
          icon: const Icon(Icons.delete_outline),
          title: Text(ctx.t('six.drafts.confirm')),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(nome, style: Theme.of(ctx).textTheme.titleMedium),
              if (data != null) Text(data),
              const SizedBox(height: 12),
              Text(ctx.t('six.drafts.consequence')),
              if (falhou)
                Semantics(
                  liveRegion: true,
                  child: Text(ctx.t('six.drafts.failure'),
                      style: TextStyle(color: cores.error)),
                ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: enviando ? null : () => Navigator.pop(ctx, false),
              child: Text(ctx.t('six.cancel')),
            ),
            FilledButton.icon(
              style: FilledButton.styleFrom(
                backgroundColor: cores.error,
                foregroundColor: cores.onError,
              ),
              icon: enviando
                  ? const SizedBox.square(
                      dimension: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.delete_outline),
              label: Text(ctx.t('six.delete')),
              onPressed: enviando ? null : () async {
                if (enviando) return;
                atualizar(() {
                  enviando = true;
                  falhou = false;
                });
                try {
                  await excluir();
                } catch (_) {
                  if (ctx.mounted) {
                    atualizar(() {
                      enviando = false;
                      falhou = true;
                    });
                  }
                  return;
                }
                if (ctx.mounted) Navigator.pop(ctx, true);
              },
            ),
          ],
        ),
      );
    }),
  );
}
