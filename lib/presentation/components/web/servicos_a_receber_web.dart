import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../data/models/atendimento_tecnico_models.dart';
import '../../../l10n/six_i18n.dart';
import '../../../providers/locale_settings_provider.dart';
import '../../theme/web_theme_tokens.dart';
import '../assistencias_frente_caixa.dart';
import '../six_backend_loading.dart';
import 'six_web_modal_header.dart';
import 'six_web_select_field.dart';

class ServicosAReceberWeb extends ServicosAReceber {
  const ServicosAReceberWeb({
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
  State<ServicosAReceberWeb> createState() => _ServicosWebState();
}

class _ServicosWebState extends EstadoServicosAReceber<ServicosAReceberWeb> {
  @override
  Future<DateTimeRange?> escolherIntervalo(LocaleSettingsProvider locale) =>
      showDateRangePicker(
        context: context,
        firstDate: DateTime(1900),
        lastDate: DateTime(2200),
        currentDate: locale.calendarNow,
        locale: locale.currentLocale,
        initialDateRange: intervalo,
        helpText: context.t('receivables.period'),
      );

  @override
  Widget build(BuildContext context) {
    final tokens = WebThemeTokens.of(context);
    final locale = context.watch<LocaleSettingsProvider>();
    final ordens = filtradas(locale);
    return Material(
      color: tokens.workspaceBackground,
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 8, 8),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    context.t('atendimento.mobile.servicesToReceiveTitle'),
                    style: Theme.of(context).textTheme.titleLarge,
                  ),
                ),
                IconButton(
                  onPressed: widget.atualizar,
                  tooltip: context.t('common.refresh'),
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
            child: ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Wrap(
                  spacing: 16,
                  runSpacing: 10,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    SegmentedButton<bool>(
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
                      SixWebSelectField(
                        width: 270,
                        label: context.t('receivables.period'),
                        value: periodo,
                        displayValue: periodoLabel(locale),
                        items: const ['all', 'today', 'custom'],
                        itemLabel: (it) => context.t('receivables.$it'),
                        icon: Icons.date_range,
                        onSelected: (valor) => selecionar(valor, locale),
                      ),
                    if (!retirada && periodo == 'custom')
                      IconButton(
                        tooltip: context.t('receivables.custom'),
                        icon: const Icon(Icons.edit_calendar_outlined),
                        onPressed: () => selecionar('custom', locale),
                      ),
                  ],
                ),
                const SizedBox(height: 16),
                if (widget.carregando)
                  SixBackendLoading(
                    title: context.t(
                      'atendimento.mobile.pendingPaymentsLoadingTitle',
                    ),
                    subtitle: context.t('atendimentoTecnico.mobile.loading'),
                    backgroundColor: tokens.surface,
                  )
                else if (widget.erro)
                  Center(
                    child: TextButton.icon(
                      onPressed: widget.atualizar,
                      icon: const Icon(Icons.refresh),
                      label: Text(context.t('common.tryAgain')),
                    ),
                  )
                else if (ordens.isEmpty)
                  Card.outlined(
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
                  )
                else
                  LayoutBuilder(
                    builder:
                        (context, bounds) => SingleChildScrollView(
                          scrollDirection: Axis.horizontal,
                          child: SizedBox(
                            width: math.max(1080.0, bounds.maxWidth),
                            child: Column(
                              children: [
                                _linha(tokens.surfaceMuted, [
                                  for (final chave in [
                                    'assist.clientDevice',
                                    'assist.number',
                                    'assist.status',
                                    'assist.technician',
                                    'receivables.due',
                                    'assist.finance',
                                  ])
                                    Text(
                                      context.t(chave),
                                      style: const TextStyle(
                                        fontWeight: FontWeight.w600,
                                      ),
                                    ),
                                  const SizedBox.shrink(),
                                ]),
                                for (final ordem in ordens)
                                  _ordem(ordem, locale, tokens),
                              ],
                            ),
                          ),
                        ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _ordem(
    AtendimentoTecnicoModel ordem,
    LocaleSettingsProvider locale,
    WebThemeTokens tokens,
  ) => _linha(tokens.surface, [
    Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          widget.cliente(ordem),
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        Text(widget.equipamento(ordem)),
      ],
    ),
    Align(alignment: Alignment.centerLeft, child: numero(ordem)),
    Align(
      alignment: Alignment.centerLeft,
      child: DecoratedBox(
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(8),
          color: tokens.selectedBackground,
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
          child: Text(widget.situacao(ordem)),
        ),
      ),
    ),
    Text(widget.tecnico(ordem)),
    Text(
      ordem.dataVencimentoEm == null
          ? '—'
          : locale.formatDate(ordem.dataVencimentoEm!),
    ),
    Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          "${context.t('assist.receivable')} ${locale.formatCurrency(ordem.valorEmAberto)}",
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        Text(
          "${context.t('assist.total')} ${locale.formatCurrency(ordem.valorTotalAtendimento)}",
        ),
      ],
    ),
    acoes(ordem),
  ]);

  Widget _linha(Color fundo, List<Widget> celulas) {
    const larguras = [19, 17, 18, 12, 10, 14, 14];
    return DecoratedBox(
      decoration: BoxDecoration(
        color: fundo,
        border: Border(
          bottom: BorderSide(color: WebThemeTokens.of(context).divider),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        child: Row(
          children: [
            for (int i = 0; i < celulas.length; i++)
              Expanded(
                flex: larguras[i],
                child: Padding(
                  padding: const EdgeInsets.only(right: 6),
                  child: celulas[i],
                ),
              ),
          ],
        ),
      ),
    );
  }
}
