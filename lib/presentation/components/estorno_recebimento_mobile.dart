import 'mobile/six_mobile_selection_sheet.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../core/services/agenda_financeira_acoes_financeiras.dart';
import '../../providers/locale_settings_provider.dart';
import '../../l10n/six_i18n.dart';
import 'estorno_recebimento.dart';

Future<bool> revisarEstornoMobile(
  BuildContext context,
  String movimento,
  String venda, {
  AgendaFinanceiraAcoesFinanceiras? service,
}) async {
  final api = service ?? AgendaFinanceiraAcoesFinanceiras();
  try {
    final revisao = await api.revisarEstorno(movimento);
    if (!context.mounted) return false;
    final moeda = context.read<LocaleSettingsProvider>().formatCurrency(
      revisao.valor,
    );
    var processando = false;
    String? falha;
    return await showDialog<bool>(
          context: context,
          barrierDismissible: false,
          builder:
              (ctx) => StatefulBuilder(
                builder: (ctx, atualizar) {
                  return PopScope(
                    canPop: !processando,
                    child: AlertDialog(
                      scrollable: true,
                      title: Text(
                        ctx.t('receipt.review').replaceAll('{amount}', moeda),
                      ),
                      content: Text(
                        [
                          venda,
                          revisao.caixa,
                          revisao.formas.join(' + '),
                          efeitoEstorno(context, revisao),
                          if (falha != null) falha!,
                        ].join('\n'),
                      ),
                      actions: [
                        TextButton(
                          onPressed:
                              processando
                                  ? null
                                  : () => Navigator.pop(ctx, false),
                          child: Text(ctx.t('common.cancel')),
                        ),
                        FilledButton(
                          onPressed:
                              processando || falha != null
                                  ? null
                                  : () async {
                                    if (processando) return;
                                    atualizar(() => processando = true);
                                    try {
                                      await api.estornarRecebimento(
                                        movimento,
                                        revisao,
                                      );
                                      if (ctx.mounted) Navigator.pop(ctx, true);
                                    } catch (erro) {
                                      if (ctx.mounted)
                                        atualizar(() {
                                          falha = mensagemErroEstorno(
                                            ctx,
                                            erro,
                                          );
                                          processando = false;
                                        });
                                    }
                                  },
                          child:
                              processando
                                  ? const SizedBox.square(
                                    dimension: 20,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                    ),
                                  )
                                  : Text(ctx.t('receipt.reverse')),
                        ),
                      ],
                    ),
                  );
                },
              ),
        ) ??
        false;
  } catch (erro) {
    if (context.mounted) {
      await showDialog<void>(
        context: context,
        builder:
            (ctx) => AlertDialog(
              title: Text(ctx.t('receipt.reverse')),
              content: Text(mensagemErroEstorno(ctx, erro)),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: Text(ctx.t('common.close')),
                ),
              ],
            ),
      );
    }
    return false;
  }
}

class SeletorEstornoMobile extends StatelessWidget {
  const SeletorEstornoMobile({
    super.key,
    required this.opcoes,
    required this.escolher,
    required this.onSelected,
  });
  final Map<String, String> opcoes;
  final String escolher;
  final ValueChanged<String> onSelected;

  @override
  Widget build(BuildContext context) => FilledButton(
    onPressed: () async {
      final id = await showSixMobileSelectionSheet<String>(
        context: context,
        title: escolher,
        selectedValue: null,
        emptyTitle: escolher,
        options: [
          for (final opcao in opcoes.entries)
            SixMobileSelectionOption(
              value: opcao.key,
              title: opcao.value,
              icon: Icons.receipt_long_outlined,
            ),
        ],
      );
      if (id != null && context.mounted) onSelected(id);
    },
    child: Text(escolher),
  );
}
