import 'package:sixpos/presentation/components/nomes_atuais.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../data/models/atendimento_tecnico_models.dart';
import '../../../domain/services/atendimento_tecnico/atendimento_tecnico_service.dart';
import '../../../l10n/six_i18n.dart';
import '../../../providers/colaborador_autorizacoes_provider.dart';
import '../../theme/web_theme_tokens.dart';
import '../cancelamento_assistencia.dart';
import '../six_backend_loading.dart';
import 'six_web_animated_dialog.dart';
import 'six_web_empty_state_card.dart';
import 'six_web_modal_header.dart';

Future<void> abrirAssistenciasCanceladasWeb(
  BuildContext context,
  AtendimentoTecnicoService service,
) => showSixWebAnimatedDialog<void>(
  context: context,
  barrierLabel: context.t('common.close'),
  builder:
      (context) => Dialog(
        clipBehavior: Clip.antiAlias,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 960, maxHeight: 640),
          child: _CanceladasWeb(service: service),
        ),
      ),
);

class _CanceladasWeb extends StatefulWidget {
  const _CanceladasWeb({required this.service});
  final AtendimentoTecnicoService service;
  @override
  State<_CanceladasWeb> createState() => _CanceladasWebState();
}

class _CanceladasWebState extends State<_CanceladasWeb>
    with ConsultaAssistenciasCanceladas<_CanceladasWeb>, NomesAtuais<_CanceladasWeb> {
  @override
  void atualizarNomes(CadastroAlterado tipo) => recarregar();

  @override
  AtendimentoTecnicoService get service => widget.service;

  @override
  Widget build(BuildContext context) {
    final tokens = WebThemeTokens.of(context);
    final acesso = context.watch<ColaboradorAutorizacoesProvider>();
    return ColoredBox(
      color: tokens.workspaceBackground,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 12, 8, 12),
            child: Row(
              children: [
                Icon(Icons.history, color: tokens.secondaryText),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    context.t('staff.os.canceladas'),
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
                IconButton(
                  tooltip: context.t('common.refresh'),
                  onPressed: ordens == null ? null : recarregar,
                  icon: const Icon(Icons.refresh),
                ),
                SixWebModalClose(
                  onPressed: () => Navigator.of(context).maybePop(),
                ),
              ],
            ),
          ),
          const Divider(height: 1),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: FutureBuilder<List<AtendimentoTecnicoModel>>(
                future: ordens,
                builder: (context, snapshot) {
                  if (acesso.loading ||
                      (ordens != null &&
                          snapshot.connectionState != ConnectionState.done)) {
                    return Center(
                      child: SixBackendLoading(
                        title: context.t('assist.title'),
                        subtitle: context.t(
                          'atendimentoTecnico.mobile.loading',
                        ),
                      ),
                    );
                  }
                  if (snapshot.hasError) {
                    return Center(
                      child: TextButton.icon(
                        onPressed: recarregar,
                        icon: const Icon(Icons.refresh),
                        label: Text(context.t('space.retry')),
                      ),
                    );
                  }
                  final lista = snapshot.data;
                  if (ordens == null || lista == null || lista.isEmpty) {
                    return SixWebEmptyStateCard(
                      icon: Icons.history,
                      title: context.t('staff.os.canceladas'),
                      description: context.t(
                        ordens == null
                            ? 'staff.os.nenhuma'
                            : 'staff.os.semCanceladas',
                      ),
                    );
                  }
                  return Material(
                    color: tokens.surface,
                    borderRadius: BorderRadius.circular(14),
                    clipBehavior: Clip.antiAlias,
                    child: ListView.separated(
                      itemCount: lista.length,
                      separatorBuilder: (_, __) => const Divider(height: 1),
                      itemBuilder: (context, index) {
                        final os = lista[index];
                        return ListTile(
                          title: Text(os.nomeClienteSnapshot ?? ''),
                          subtitle: Text(os.referencia),
                          trailing: IconButton(
                            tooltip: context.t('staff.os.restaurar'),
                            icon: const Icon(Icons.restore),
                            onPressed: () async {
                              if (await confirmarAcaoAssistencia(
                                    context,
                                    os,
                                    service,
                                    restaurar: true,
                                  ) &&
                                  mounted &&
                                  escopo?.$3 == true) {
                                recarregar();
                              }
                            },
                          ),
                        );
                      },
                    ),
                  );
                },
              ),
            ),
          ),
        ],
      ),
    );
  }
}
