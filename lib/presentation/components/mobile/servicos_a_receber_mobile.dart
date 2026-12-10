import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../../data/models/atendimento_tecnico_models.dart';
import '../../../design_system/themes/six_mobile_color_scheme.dart';
import '../../../l10n/six_i18n.dart';
import '../../../providers/locale_settings_provider.dart';
import '../assistencias_frente_caixa.dart';
import '../date_selector_mobile_bottom_sheet.dart';
import '../six_backend_loading.dart';
import 'six_mobile_page_shell.dart';
import 'six_mobile_selection_sheet.dart';

class ServicosAReceberMobile extends ServicosAReceber {
  const ServicosAReceberMobile({
    super.key,
    required super.ordens,
    required super.carregando,
    required super.erro,
    required super.atualizar,
    required super.cliente,
    required super.equipamento,
    required super.situacao,
    required super.tecnico,
    required super.receber,
    required super.entregar,
  });
  @override
  State<ServicosAReceberMobile> createState() => _ServicosMobileState();
}

class _ServicosMobileState
    extends EstadoServicosAReceber<ServicosAReceberMobile> {
  Future<DateTime?> _data(String chave, DateTime inicial, DateTime minima) =>
      showModalBottomSheet<DateTime>(
        context: context,
        isScrollControlled: true,
        useSafeArea: true,
        builder:
            (_) => DateSelectorMobileBottomSheet(
              title: context.t(chave),
              initialDate: inicial,
              firstDate: minima,
              lastDate: DateTime(2200),
            ),
      );

  @override
  Future<DateTimeRange?> escolherIntervalo(
    LocaleSettingsProvider locale,
  ) async {
    final inicio = await _data(
      'agenda.web.startDate',
      intervalo?.start ?? locale.calendarNow,
      DateTime(1900),
    );
    if (inicio == null || !mounted) return null;
    final anterior = intervalo?.end;
    final fim = await _data(
      'agenda.web.endDate',
      anterior != null && anterior.isAfter(inicio) ? anterior : inicio,
      inicio,
    );
    return fim == null
        ? null
        : DateTimeRange(
          start: DateUtils.dateOnly(inicio),
          end: DateUtils.dateOnly(fim),
        );
  }

  Future<void> _periodo(LocaleSettingsProvider locale) async {
    final titulo = context.t('receivables.period');
    final valor = await showSixMobileSelectionSheet<String>(
      context: context,
      title: titulo,
      emptyTitle: titulo,
      selectedValue: periodo,
      options: [
        for (final valor in ['all', 'today', 'custom'])
          SixMobileSelectionOption(
            value: valor,
            title: context.t('receivables.$valor'),
          ),
      ],
    );
    if (valor != null && mounted) await selecionar(valor, locale);
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.sixMobileColors;
    final locale = context.watch<LocaleSettingsProvider>();
    final ordens = filtradas(locale);
    return SixMobilePageShell(
      title: context.t('atendimento.mobile.servicesToReceiveTitle'),
      backgroundColor: colors.background,
      primaryColor: colors.primary,
      secondaryColor: colors.secondary,
      accentColor: colors.accent,
      enableAnimatedBackground: false,
      actions: [
        IconButton(
          onPressed: widget.atualizar,
          tooltip: context.t('common.refresh'),
          icon: const Icon(Icons.refresh),
        ),
      ],
      bodyBuilder:
          (context, controller, inset) => SafeArea(
            top: false,
            child: ListView.builder(
              controller: controller,
              padding: EdgeInsets.fromLTRB(16, inset + 8, 16, 24),
              itemCount:
                  1 +
                  (widget.carregando || widget.erro || ordens.isEmpty
                      ? 1
                      : ordens.length),
              itemBuilder: (context, index) {
                if (index == 0) {
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SegmentedButton<bool>(
                        showSelectedIcon: false,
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
                        onSelectionChanged:
                            (it) => setState(() => retirada = it.single),
                      ),
                      if (!retirada)
                        Padding(
                          padding: const EdgeInsets.only(top: 12),
                          child: SixMobileSelectionField(
                            label: context.t('receivables.period'),
                            value: periodoLabel(locale),
                            icon: Icons.date_range,
                            onTap: () => _periodo(locale),
                          ),
                        ),
                      const SizedBox(height: 14),
                    ],
                  );
                }
                if (widget.carregando) {
                  return SixBackendLoading(
                    title: context.t(
                      'atendimento.mobile.pendingPaymentsLoadingTitle',
                    ),
                    subtitle: context.t('atendimentoTecnico.mobile.loading'),
                    compact: true,
                  );
                }
                if (widget.erro) {
                  return TextButton.icon(
                    onPressed: widget.atualizar,
                    icon: const Icon(Icons.refresh),
                    label: Text(context.t('common.tryAgain')),
                  );
                }
                if (ordens.isEmpty) {
                  return Card(
                    child: Padding(
                      padding: const EdgeInsets.all(24),
                      child: Text(
                        context.t(
                          retirada
                              ? 'pos.services.emptyPickup'
                              : 'pos.services.emptyCollect',
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ),
                  );
                }
                return _linha(ordens[index - 1], locale);
              },
            ),
          ),
    );
  }

  Widget _linha(AtendimentoTecnicoModel ordem, LocaleSettingsProvider locale) {
    final colors = context.sixMobileColors;
    return Card.outlined(
      color: colors.surface,
      margin: const EdgeInsets.only(bottom: 8),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 14, 6),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              widget.cliente(ordem),
              style: Theme.of(
                context,
              ).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.bold),
            ),
            Text(widget.equipamento(ordem)),
            numero(ordem),
            Text(
              widget.situacao(ordem),
              style: TextStyle(
                color: colors.primary,
                fontWeight: FontWeight.w600,
              ),
            ),
            Text(
              "${context.t('assist.technician')} · ${widget.tecnico(ordem)}",
            ),
            if (ordem.dataVencimentoEm != null)
              Text(
                "${context.t('receivables.due')} · ${locale.formatDate(ordem.dataVencimentoEm!)}",
              ),
            const Divider(),
            Text(
              "${context.t('receivables.balance')} · ${locale.formatCurrency(ordem.valorEmAberto)}",
              style: const TextStyle(fontWeight: FontWeight.bold),
            ),
            Text(
              "${context.t('assist.total')} · ${locale.formatCurrency(ordem.valorTotalAtendimento)}",
            ),
            acoes(ordem),
          ],
        ),
      ),
    );
  }
}
