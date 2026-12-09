import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:uuid/uuid.dart';
import '../../../l10n/six_i18n.dart';
import '../../../providers/locale_settings_provider.dart';
import '../../../data/models/venda_nao_liquidada_models.dart';
import '../../../data/services/caixa/caixa_api_client.dart';
import '../../../data/services/caixa/venda_nao_liquidada_api_client.dart';
import 'six_mobile_recebimento_bottom_sheet.dart';

Future<bool> alterarPerdaMobile(
  BuildContext context,
  String id,
  String acao,
  double saldo,
  String venda, {
  VendaNaoLiquidadaApiClient? apiClient,
}) async {
  final label = context.t('loss.$acao');
  final chave = const Uuid().v4();
  final api = apiClient ?? VendaNaoLiquidadaApiClient();
  final erro = context.t('loss.failed');
  try {
    if (acao == 'RECUPERAR_PERDA') {
      final sessao = await HttpCaixaApiClient().getSessaoAtual();
      if (!context.mounted) return false;
      if (sessao == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text(context.t('pdv.openForPayment'))),
        );
        return false;
      }
      final resultado = await SixMobileRecebimentoBottomSheet.show(
        context,
        titulo: label,
        descricao: venda,
        valorAberto: saldo,
        destinosFinanceiros: true,
        onConfirm:
            (r) => api.alterarPerda(
              id,
              acao,
              chave,
              saldo,
              recebimento: LiquidarVendaNaoLiquidadaInput(
                itens: const [],
                valorRecebido: r.valor,
                codigoTipoRecebimento: r.codigoTipoRecebimento,
                recebimentos: r.recebimentos,
                idSessaoCaixa: sessao.idSessaoCaixa,
                observacao: r.observacao,
              ),
            ),
      );
      return resultado != null;
    }
    final registrar = acao == 'REGISTRAR_PERDA';
    String motivo = '';
    bool enviando = false;
    String? falha;
    final valor = context.read<LocaleSettingsProvider>().formatCurrency(saldo);
    Widget builder(BuildContext ctx) => StatefulBuilder(
      builder: (ctx, atualizar) {
        final conteudo = Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('$venda · $valor', style: Theme.of(ctx).textTheme.titleMedium),
            const SizedBox(height: 8),
            Text(ctx.t(registrar ? 'loss.writeHint' : 'loss.reopenHint')),
            if (registrar)
              TextField(
                enabled: !enviando,
                maxLength: 500,
                decoration: InputDecoration(labelText: ctx.t('loss.reason')),
                onChanged: (v) => atualizar(() => motivo = v.trim()),
              ),
            if (falha != null)
              Text(
                falha!,
                style: TextStyle(color: Theme.of(ctx).colorScheme.error),
              ),
          ],
        );
        final botoes = <Widget>[
          TextButton(
            onPressed: enviando ? null : () => Navigator.pop(ctx),
            child: Text(MaterialLocalizations.of(ctx).cancelButtonLabel),
          ),
          FilledButton(
            onPressed:
                enviando || registrar && motivo.isEmpty
                    ? null
                    : () async {
                      atualizar(() {
                        enviando = true;
                        falha = null;
                      });
                      try {
                        await api.alterarPerda(
                          id,
                          acao,
                          chave,
                          saldo,
                          motivo: motivo,
                        );
                        if (ctx.mounted) Navigator.pop(ctx, true);
                      } catch (_) {
                        if (ctx.mounted)
                          atualizar(() {
                            enviando = false;
                            falha = erro;
                          });
                      }
                    },
            child:
                enviando
                    ? const SizedBox.square(
                      dimension: 18,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                    : Text(label),
          ),
        ];
        return PopScope(
          canPop: !enviando,
          child: Padding(
            padding: EdgeInsets.fromLTRB(
              20,
              20,
              20,
              20 + MediaQuery.viewInsetsOf(ctx).bottom,
            ),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label, style: Theme.of(ctx).textTheme.titleMedium),
                  const SizedBox(height: 12),
                  conteudo,
                  const SizedBox(height: 16),
                  Wrap(spacing: 8, children: botoes),
                ],
              ),
            ),
          ),
        );
      },
    );
    final confirmado = await showModalBottomSheet<bool>(
      enableDrag: false,
      isDismissible: false,
      context: context,
      useSafeArea: true,
      isScrollControlled: true,
      builder: builder,
    );
    return confirmado == true;
  } catch (_) {
    if (context.mounted)
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(erro)));
    return false;
  }
}
