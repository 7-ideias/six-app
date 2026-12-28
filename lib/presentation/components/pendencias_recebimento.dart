import 'dart:async';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/colaborador_autorizacoes_provider.dart';
import '../../providers/locale_settings_provider.dart';
import '../../l10n/six_i18n.dart';
import '../../core/services/controle_recebimento.dart';
import '../coordinators/fluxo_recebimento.dart';

class PendenciasRecebimento extends StatefulWidget {
  const PendenciasRecebimento(this.fluxo, {super.key});
  final FluxoRecebimento Function(BuildContext) fluxo;
  @override
  State<PendenciasRecebimento> createState() => _PendenciasState();
}

class _PendenciasState extends State<PendenciasRecebimento> {
  static final _consultas = <String, Future<List<Map<String, dynamic>>>>{};
  List<Map<String, dynamic>> registros = [];
  String? empresa, usuario, escopo;
  Timer? timer;
  int versao = 0;
  @override
  void initState() {
    super.initState();
    ControleRecebimento.iniciar();
    ControleRecebimento.mudancas.addListener(atualizar);
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final acesso = context.watch<ColaboradorAutorizacoesProvider?>();
    final nivel =
        '${acesso?.ehAdministrador}:${acesso?.autorizacoes.permissoesAdicionais}';
    if (escopo == nivel &&
        empresa == acesso?.empresaIdCarregada &&
        usuario == acesso?.idUnicoDoUsuarioCarregado)
      return;
    escopo = nivel;
    empresa = acesso?.empresaIdCarregada;
    usuario = acesso?.idUnicoDoUsuarioCarregado;
    registros = [];
    unawaited(atualizar());
  }

  Future<void> atualizar() async {
    timer?.cancel();
    final seq = ++versao;
    final e = empresa, u = usuario;
    if (e == null || u == null) return;
    final key = '$e:$u:$escopo';
    try {
      final lista = await _consultas.putIfAbsent(
        key,
        () => ControleRecebimento.consultar(
          e,
          u,
        ).whenComplete(() => _consultas.remove(key)),
      );
      if (mounted && seq == versao) setState(() => registros = lista);
    } catch (_) {
      /* O servidor também protege o fechamento. */
    }
    if (mounted && seq == versao && registros.isNotEmpty)
      timer = Timer(const Duration(seconds: 30), atualizar);
  }

  @override
  void dispose() {
    timer?.cancel();
    ControleRecebimento.mudancas.removeListener(atualizar);
    super.dispose();
  }

  Future<void> detalhes() async {
    final fluxo = widget.fluxo(context);
    final locale = context.read<LocaleSettingsProvider>();
    final acesso = context.read<ColaboradorAutorizacoesProvider>();
    final nivel = escopo;
    bool ativo() =>
        fluxo.ativo &&
        nivel == escopo &&
        nivel ==
            '${acesso.ehAdministrador}:${acesso.autorizacoes.permissoesAdicionais}';
    final pode =
        acesso.ehAdministrador ||
        acesso.autorizacoes.permissoesAdicionais.contains('CAIXA_CONCILIAR');
    final chave = await showDialog<String>(
      context: context,
      builder: (c) {
        c.watch<ColaboradorAutorizacoesProvider?>();
        if (!ativo() || acesso.empresaIdCarregada != empresa) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (c.mounted && ModalRoute.of(c)?.isCurrent == true)
              Navigator.pop(c);
          });
          return const SizedBox.shrink();
        }
        return AlertDialog(
          title: Text(fluxo.t('pending')),
          scrollable: true,
          content: SizedBox(
            width: 480,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  fluxo.valor(
                    registros.fold<num>(0, (s, r) => s + (r['valor'] as num)),
                  ),
                  style: Theme.of(c).textTheme.titleLarge,
                ),
                for (final row in registros) ...[
                  const Divider(),
                  Text(
                    '${row["origem"]} · ${fluxo.valor(row["valor"] as num)}',
                    style: Theme.of(c).textTheme.titleMedium,
                  ),
                  if (DateTime.tryParse(row['criado'].toString())
                      case final data?)
                    Text(locale.formatDateTime(data)),
                  SelectableText(
                    '${row["referencia"]}\n${row["operador"]}\nSX-${row["chave"]}',
                  ),
                  if (pode && (row['etapa'] as num? ?? 0) >= 3)
                    TextButton.icon(
                      onPressed:
                          () => Navigator.pop(c, row['chave'].toString()),
                      icon: const Icon(Icons.fact_check_outlined),
                      label: Text(fluxo.t('analyze')),
                    ),
                ],
              ],
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(c, 'help'),
              child: Text(fluxo.t('help')),
            ),
            TextButton(
              onPressed: () => Navigator.pop(c, 'check'),
              child: Text(fluxo.t('check')),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(c),
              child: Text(fluxo.t('done')),
            ),
          ],
        );
      },
    );
    if (!ativo()) return;
    if (chave == 'help') {
      await fluxo.suporte(context);
      return;
    }
    if (chave != null && chave != 'check' && pode) {
      String motivo = '', prova = '';
      final confirmado = await showDialog<bool>(
        context: context,
        builder:
            (c) => StatefulBuilder(
              builder:
                  (c, refresh) => AlertDialog(
                    title: Text(fluxo.t('analyze')),
                    scrollable: true,
                    content: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text('SX-$chave'),
                        TextField(
                          maxLength: 500,
                          maxLines: 2,
                          decoration: InputDecoration(
                            labelText: fluxo.t('audit'),
                          ),
                          onChanged: (v) => refresh(() => motivo = v.trim()),
                        ),
                        TextField(
                          maxLength: 500,
                          maxLines: 2,
                          decoration: InputDecoration(
                            labelText: fluxo.t('proof'),
                          ),
                          onChanged: (v) => refresh(() => prova = v.trim()),
                        ),
                      ],
                    ),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.pop(c),
                        child: Text(fluxo.t('cancel')),
                      ),
                      FilledButton(
                        onPressed:
                            motivo.isEmpty || prova.isEmpty
                                ? null
                                : () => Navigator.pop(c, true),
                        child: Text(fluxo.t('check')),
                      ),
                    ],
                  ),
            ),
      );
      if (!ativo() || confirmado != true) return;
      try {
        await ControleRecebimento.consultar(
          empresa!,
          usuario!,
          protocolo: chave,
          acao: 'conciliar',
          revisao: {'justificativa': motivo, 'evidencia': prova},
        );
        ControleRecebimento.invalidar();
      } catch (_) {
        if (fluxo.ativo)
          await fluxo.aviso('error', fluxo.t('error'), '', ['help', 'done']);
      }
    }
    if (mounted) await atualizar();
  }

  @override
  Widget build(BuildContext context) {
    if (registros.isEmpty) return const SizedBox.shrink();
    return TextButton.icon(
      onPressed: detalhes,
      icon: const Icon(Icons.hourglass_top),
      label: Text('${context.t("receiptFlow.pending")} · ${registros.length}'),
    );
  }
}
