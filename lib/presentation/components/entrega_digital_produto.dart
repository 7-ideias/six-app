import 'package:flutter/material.dart';
import 'package:sixpos/core/services/auth_service.dart';
import 'package:sixpos/core/services/produto_service.dart';
import 'package:sixpos/l10n/six_i18n.dart';
import 'catalog_dialog.dart';
import 'gestao_catalogo_six.dart' show confirmarCatalogo;

// Não propagar erro de entrega para o fechamento de uma venda já gravada.
Future<void> entregarProdutoDigital(
  BuildContext context,
  String id,
  String nome,
  String venda,
) async {
  if (venda.trim().isEmpty || id.isEmpty) return;
  final auth = AuthService();
  try {
    final empresa = await auth.getEmpresaId();
    final usuario = await auth.getUserId();
    if (!context.mounted || empresa == null || usuario == null) return;
    if (!await confirmarCatalogo(
      context,
      '$nome · ${context.t("six.revealDelivery")}',
    )) {
      return;
    }
    if (!context.mounted ||
        usuario != await auth.getUserId() ||
        empresa != await auth.getEmpresaId()) {
      return;
    }
    final resposta = await ProdutoService().catalogo(
      'digital/${Uri.encodeComponent(id)}/entregas/${Uri.encodeComponent(venda.trim())}',
      metodo: 'POST',
      empresa: empresa,
    );
    if (usuario != await auth.getUserId() ||
        empresa != await auth.getEmpresaId() ||
        !context.mounted) {
      return;
    }
    final itens = (resposta['valores'] as List).whereType<String>();
    await showCatalogDialog<void>(
      context: context,
      builder:
          (ctx) => catalogDialog(
            icon: const Icon(Icons.verified_user_outlined),
            title: Text(nome),
            content: SelectableText(itens.join('\n')),
            actions: [
              FilledButton(
                onPressed: () => Navigator.pop(ctx),
                child: Text(ctx.t('six.done')),
              ),
            ],
          ),
    );
  } catch (_) {
    if (context.mounted) {
      ScaffoldMessenger.maybeOf(context)?.showSnackBar(
        SnackBar(content: Text(context.t('six.pendingDelivery'))),
      );
    }
  }
}
