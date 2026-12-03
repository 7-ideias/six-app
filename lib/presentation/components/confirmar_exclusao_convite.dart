import 'package:flutter/material.dart';

import '../../data/models/colaborador_usuario_model.dart';
import '../../data/services/colaborador_usuario/colaborador_usuario_api_client.dart';
import '../../l10n/six_i18n.dart';

Future<bool> confirmarExclusaoConvite({
  required BuildContext context,
  required ConviteColaboradorPendente convite,
  required ColaboradorUsuarioApiClient api,
  required Future<bool?> Function({
    required BuildContext context,
    required WidgetBuilder builder,
  })
  abrirDialogo,
}) async {
  final confirmado = await abrirDialogo(
    context: context,
    builder:
        (ctx) => AlertDialog(
          title: Text(ctx.t('colaborador.invite.delete')),
          content: Text(
            ctx
                .t('colaborador.invite.deletePrompt')
                .replaceAll('{email}', convite.email),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(ctx.t('common.cancel')),
            ),
            FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: Theme.of(ctx).colorScheme.error,
                foregroundColor: Theme.of(ctx).colorScheme.onError,
              ),
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(ctx.t('colaborador.invite.delete')),
            ),
          ],
        ),
  );
  if (!context.mounted || confirmado != true) return false;
  String mensagem = 'colaborador.invite.deleted';
  try {
    await api.excluirConvitePendente(convite.id);
  } on ColaboradorUsuarioApiException catch (erro) {
    mensagem =
        erro.statusCode == 409
            ? 'colaborador.invite.unavailable'
            : 'colaborador.invite.deleteError';
  } catch (_) {
    mensagem = 'colaborador.invite.deleteError';
  }
  if (context.mounted) {
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(SnackBar(content: Text(context.t(mensagem))));
  }
  return true;
}
