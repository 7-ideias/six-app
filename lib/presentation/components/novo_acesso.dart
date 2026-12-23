import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/services/novos_acessos_service.dart';
import '../../data/models/permissao_colaborador.dart';
import '../../l10n/six_i18n.dart';

export '../../data/models/permissao_colaborador.dart' show PermissaoColaborador;

extension _CodigoDoAviso on PermissaoColaborador {
  // O cadastro armazena a negação. O aviso identifica o acesso concedido.
  String get codigoDoAviso =>
      this == PermissaoColaborador.agendaPessoal ? 'AGENDA_PESSOAL' : codigo;
}

void registrarEspacoFinanceiroVisivel(BuildContext context, String espaco) {
  registrarAcessoVisivel(context, switch (espaco) {
    'EMPRESA' => PermissaoColaborador.financeiroEmpresa,
    'PESSOAL' => PermissaoColaborador.agendaPessoal,
    _ => null,
  });
}

class NovoAcesso extends StatelessWidget {
  const NovoAcesso(this.permissao, {super.key, required this.child})
    : permissoes = const [],
      compacto = false;
  const NovoAcesso.grupo(
    this.permissoes, {
    super.key,
    required this.child,
    this.compacto = false,
  }) : permissao = null;
  final List<PermissaoColaborador> permissoes;
  final bool compacto;
  final PermissaoColaborador? permissao;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final codigo = permissao?.codigoDoAviso;
    if (codigo == null && permissoes.isEmpty) return child;
    final service =
        context.read<NovosAcessosService?>() ?? NovosAcessosService.instance;
    return ListenableBuilder(
      listenable: service,
      builder: (context, _) {
        final pendente =
            codigo != null
                ? service.evento(codigo) != null
                : permissoes.any((p) => service.evento(p.codigoDoAviso) != null);
        if (!pendente) return child;
        final cores = Theme.of(context).colorScheme;
        if (compacto) {
          return Badge(
            backgroundColor: cores.error,
            child: Semantics(
              label: context.t('staff.newAccessBadge'),
              child: child,
            ),
          );
        }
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
  final evento = service.evento(permissao.codigoDoAviso);
  if (evento == null) return;
  WidgetsBinding.instance.addPostFrameCallback((_) {
    if (context.mounted && ModalRoute.of(context)?.isCurrent != false) {
      unawaited(service.descobrir(permissao.codigoDoAviso, evento));
    }
  });
}

void confirmarUsoDePermissao(PermissaoColaborador permissao) {
  final service = NovosAcessosService.instance;
  final evento = service.evento(permissao.codigoDoAviso);
  if (evento != null) unawaited(service.descobrir(permissao.codigoDoAviso, evento));
}

void registrarAcessoVisivel(
  BuildContext context,
  PermissaoColaborador? permissao,
) {
  context.watch<NovosAcessosService?>();
  registrarAcessoAberto(context, permissao);
}
