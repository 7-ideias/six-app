import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../data/models/atendimento_tecnico_models.dart';
import '../../l10n/six_i18n.dart';
import '../../providers/locale_settings_provider.dart';

class AssistenciasFrenteCaixa extends StatefulWidget {
  const AssistenciasFrenteCaixa({
    super.key,
    required this.ordens,
    required this.carregando,
    required this.erro,
    required this.atualizar,
    required this.descricao,
    required this.receber,
    required this.entregar,
  });
  final List<AtendimentoTecnicoModel> ordens;
  final bool carregando, erro;
  final VoidCallback atualizar;
  final String Function(AtendimentoTecnicoModel) descricao;
  final ValueChanged<AtendimentoTecnicoModel>? receber, entregar;
  @override
  State<AssistenciasFrenteCaixa> createState() =>
      _AssistenciasFrenteCaixaState();
}

class _AssistenciasFrenteCaixaState extends State<AssistenciasFrenteCaixa> {
  bool retirada = false;
  String periodo = 'all';
  DateTimeRange? intervalo;

  bool pronta(AtendimentoTecnicoModel o) => const {
    'READY_FOR_PICKUP',
    'PRONTO_PARA_RETIRADA',
  }.contains(o.statusCodigo.toUpperCase());
  bool saldo(AtendimentoTecnicoModel o) =>
      !o.operacaoLiquidada && o.valorEmAberto > 0;
  bool visivel(
    AtendimentoTecnicoModel o,
    DateTime hoje,
    LocaleSettingsProvider locale,
  ) {
    if (retirada) return pronta(o);
    if (!saldo(o) ||
        const {
          'CANCELED',
          'CANCELADA',
          'CANCELADO',
        }.contains(o.statusCodigo.toUpperCase()))
      return false;
    if (periodo == 'all') return true;
    final data = o.dataVencimentoEm;
    if (data == null) return false;
    final dia = DateUtils.dateOnly(locale.dateTimeForDisplay(data));
    if (periodo == 'today') return DateUtils.isSameDay(dia, hoje);
    return !dia.isBefore(intervalo!.start) && !dia.isAfter(intervalo!.end);
  }

  Future<void> selecionar(String valor, DateTime hoje) async {
    if (valor == 'custom') {
      final datas = await showDateRangePicker(
        context: context,
        firstDate: DateTime(1900),
        lastDate: DateTime(2200),
        currentDate: hoje,
        initialDateRange: intervalo,
      );
      if (datas == null || !mounted) return;
      intervalo = datas;
    }
    setState(() => periodo = valor);
  }

  @override
  Widget build(BuildContext context) {
    final locale = context.watch<LocaleSettingsProvider>();
    final hoje = locale.calendarNow;
    final ordens =
        widget.ordens.where((o) => visivel(o, hoje, locale)).toList();
    return Scaffold(
      appBar: AppBar(
        leading: BackButton(onPressed: () => Navigator.of(context).maybePop()),
        title: Text(context.t('atendimento.mobile.servicesToReceiveTitle')),
        actions: [
          IconButton(
            tooltip: context.t('common.refresh'),
            onPressed: widget.atualizar,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Center(
            child: SegmentedButton<bool>(
              segments: [
                ButtonSegment(
                  value: false,
                  label: Text(context.t('pos.services.collect')),
                ),
                ButtonSegment(
                  value: true,
                  label: Text(context.t('pos.services.pickup')),
                ),
              ],
              selected: {retirada},
              onSelectionChanged: (s) => setState(() => retirada = s.single),
            ),
          ),
          if (!retirada) ...[
            const SizedBox(height: 16),
            Text(context.t('receivables.period')),
            Wrap(
              spacing: 8,
              children: [
                for (final p in ['all', 'today', 'custom'])
                  ChoiceChip(
                    label: Text(context.t('receivables.$p')),
                    selected: periodo == p,
                    onSelected: (_) => selecionar(p, hoje),
                  ),
              ],
            ),
            if (periodo == 'custom')
              Text(
                '${locale.formatDate(intervalo!.start)} – ${locale.formatDate(intervalo!.end)}',
              ),
          ],
          const SizedBox(height: 16),
          if (widget.carregando)
            const Center(child: CircularProgressIndicator())
          else if (widget.erro)
            Center(
              child: TextButton(
                onPressed: widget.atualizar,
                child: Text(context.t('common.tryAgain')),
              ),
            )
          else if (ordens.isEmpty)
            Center(
              child: Text(
                context.t(
                  retirada
                      ? 'pos.services.emptyPickup'
                      : 'pos.services.emptyCollect',
                ),
              ),
            )
          else
            for (final o in ordens)
              Card.outlined(
                child: Padding(
                  padding: const EdgeInsets.all(12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        '#${o.numero} · ${widget.descricao(o)}',
                        style: Theme.of(context).textTheme.titleMedium,
                      ),
                      if (o.dataVencimentoEm != null)
                        Text(
                          "${context.t('receivables.due')} · ${locale.formatDate(o.dataVencimentoEm!)}",
                        ),
                      Text(
                        "${context.t('receivables.balance')} · ${locale.formatCurrency(o.valorEmAberto)}",
                      ),
                      Wrap(
                        spacing: 8,
                        children: [
                          if (widget.receber != null && saldo(o))
                            TextButton.icon(
                              onPressed: () => widget.receber!(o),
                              icon: const Icon(Icons.payments_outlined),
                              label: Text(context.t('pos.services.receive')),
                            ),
                          if (widget.entregar != null && pronta(o))
                            TextButton.icon(
                              onPressed: () => widget.entregar!(o),
                              icon: const Icon(Icons.handshake_outlined),
                              label: Text(context.t('pos.services.deliver')),
                            ),
                        ],
                      ),
                    ],
                  ),
                ),
              ),
        ],
      ),
    );
  }
}
