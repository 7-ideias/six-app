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
  String? empresa, usuario;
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
    if (empresa == acesso?.empresaIdCarregada &&
        usuario == acesso?.idUnicoDoUsuarioCarregado)
      return;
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
    final key = '$e:$u';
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
    final admin =
        context.read<ColaboradorAutorizacoesProvider?>()?.ehAdministrador ==
        true;
    final analisar =
        admin && registros.any((r) => (r['etapa'] as num? ?? 0) >= 3);
    final resumo = registros
        .map((r) {
          final data = DateTime.tryParse(r['criado'].toString());
          final momento = data == null ? '' : locale.formatDateTime(data);
          return '${r["origem"]} · ${fluxo.valor(r["valor"] as num)}\n$momento · ${r["operador"]}\nSX-${r["chave"]}';
        })
        .join('\n\n');
    final acao = await fluxo.aviso('analyze', fluxo.t('pending'), resumo, [
      'done',
      'help',
      if (analisar) 'analyze',
      'check',
    ]);
    if (!fluxo.ativo) return;
    if (acao == 'analyze') {
      for (final row in registros.where(
        (r) => (r['etapa'] as num? ?? 0) >= 3,
      )) {
        if (!fluxo.ativo) return;
        try {
          await ControleRecebimento.consultar(
            empresa!,
            usuario!,
            protocolo: row['chave'].toString(),
            acao: 'conciliar',
          );
        } catch (_) {
          if (fluxo.ativo)
            await fluxo.aviso('error', fluxo.t('error'), '', ['help', 'done']);
          break;
        }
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
