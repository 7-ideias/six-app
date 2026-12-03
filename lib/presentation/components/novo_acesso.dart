import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/services/novos_acessos_service.dart';
import '../../data/models/permissao_colaborador.dart';
import '../../l10n/six_i18n.dart';

export '../../data/models/permissao_colaborador.dart' show PermissaoColaborador;

class NovoAcesso extends StatelessWidget {
  const NovoAcesso(this.permissao, {super.key, required this.child});
  final PermissaoColaborador? permissao;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final codigo = permissao?.codigo;
    if (codigo == null) return child;
    final service =
        context.read<NovosAcessosService?>() ?? NovosAcessosService.instance;
    return ListenableBuilder(
      listenable: service,
      builder: (context, _) {
        if (service.evento(codigo) == null) return child;
        final cores = Theme.of(context).colorScheme;
        return Wrap(
          spacing: 5,
          runSpacing: 2,
          crossAxisAlignment: WrapCrossAlignment.center,
          children: [
            child,
            DecoratedBox(
              decoration: BoxDecoration(
                color: cores.errorContainer,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                child: Text(
                  context.t('staff.newAccessBadge'),
                  style: TextStyle(
                    color: cores.onErrorContainer,
                    fontSize: 10,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }
}

// A confirmação leva o ID da concessão observada. Uma ação antiga não limpa uma nova concessão.
void registrarAcessoAberto(
  BuildContext context,
  PermissaoColaborador? permissao,
) {
  if (permissao == null) return;
  final service =
      context.read<NovosAcessosService?>() ?? NovosAcessosService.instance;
  final evento = service.evento(permissao.codigo);
  if (evento == null) return;
  WidgetsBinding.instance.addPostFrameCallback((_) {
    if (context.mounted && ModalRoute.of(context)?.isCurrent != false) {
      unawaited(service.descobrir(permissao.codigo, evento));
    }
  });
}

void confirmarUsoDePermissao(PermissaoColaborador permissao) {
  final service = NovosAcessosService.instance;
  final evento = service.evento(permissao.codigo);
  if (evento != null) unawaited(service.descobrir(permissao.codigo, evento));
}

void registrarAcessoVisivel(
  BuildContext context,
  PermissaoColaborador? permissao,
) {
  context.watch<NovosAcessosService?>();
  registrarAcessoAberto(context, permissao);
}
