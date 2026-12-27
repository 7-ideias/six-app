import 'package:sixpos/presentation/components/nomes_atuais.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:sixpos/core/services/catalogo_reserva_service.dart';
import 'package:sixpos/data/models/catalogo_reserva_model.dart';
import 'package:sixpos/data/models/today_query.dart';
import 'package:sixpos/design_system/themes/six_mobile_color_scheme.dart';
import 'package:sixpos/l10n/six_i18n.dart';
import 'package:sixpos/providers/colaborador_autorizacoes_provider.dart';
import 'package:sixpos/providers/locale_settings_provider.dart';

String _label(BuildContext context, CatalogoReservaStatus status) {
  final key = switch (status) {
    CatalogoReservaStatus.recebida => 'received',
    CatalogoReservaStatus.emAnalise => 'analysis',
    CatalogoReservaStatus.confirmada => 'confirmed',
    CatalogoReservaStatus.cancelada => 'cancelled',
    CatalogoReservaStatus.convertida => 'converted',
  };
  return context.t('catalogReservations.status.$key');
}

class TodayReservationsMobile extends StatefulWidget {
  const TodayReservationsMobile({super.key, required this.today});
  final TodayQuery today;

  @override
  State<TodayReservationsMobile> createState() =>
      _TodayReservationsMobileState();
}

class _TodayReservationsMobileState extends State<TodayReservationsMobile> with NomesAtuais<TodayReservationsMobile> {
  @override
  Future<void> atualizarNomes(CadastroAlterado tipo) async {
    if (tipo != CadastroAlterado.colaborador) refresh(_paginaAtual);
  }

  final service = CatalogoReservaService();
  CatalogoReservaStatus? status;
  bool oldest = true;
  int _paginaAtual = 0;
  int version = 0;
  late Future<CatalogoReservaPaginaModel> results;

  @override
  void initState() {
    super.initState();
    status = switch (widget.today.indicator) {
      'received' => CatalogoReservaStatus.recebida,
      'inReview' => CatalogoReservaStatus.emAnalise,
      _ => null,
    };
    widget.today.reload = () {
      status = null;
      refresh();
    };
    results = load(0);
  }

  Future<CatalogoReservaPaginaModel> load(int page) async {
    final current = ++version;
    final data = await service.listar(
      status: status,
      pagina: page,
      antigasPrimeiro: oldest,
    );
    if (mounted && current == version) {
      if (page > 0 && data.reservas.isEmpty) return load(page - 1);
      _paginaAtual = page;
      widget.today.report(data.totalElementos);
    }
    return data;
  }

  void refresh([int page = 0]) => setState(() => results = load(page));

  Future<void> open(CatalogoReservaResumoModel item, int page) async {
    final changed = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) => _Detail(service: service, id: item.idReserva),
      ),
    );
    if (mounted && changed == true) refresh(page);
  }

  @override
  Widget build(BuildContext context) {
    final locale = context.watch<LocaleSettingsProvider>();
    final colors = context.sixMobileColors;
    return Scaffold(
      appBar: AppBar(title: Text(context.t('homeToday.reservations'))),
      body: SafeArea(child: _list(context, locale, colors)),
    );
  }

  Widget _list(
    BuildContext context,
    LocaleSettingsProvider locale,
    SixMobileColorScheme colors,
  ) {
    return Column(
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              FilterChip(
                label: Text(context.t('homeToday.oldest')),
                selected: oldest,
                onSelected: (v) {
                  oldest = v;
                  refresh();
                },
              ),
              for (final value in CatalogoReservaStatus.values)
                Padding(
                  padding: const EdgeInsets.only(left: 8),
                  child: FilterChip(
                    label: Text(_label(context, value)),
                    selected: status == value,
                    onSelected: (selected) {
                      widget.today.remove(refresh: false);
                      status = selected ? value : null;
                      refresh();
                    },
                  ),
                ),
            ],
          ),
        ),
        Expanded(
          child: FutureBuilder<CatalogoReservaPaginaModel>(
            future: results,
            builder: (context, snapshot) {
              if (snapshot.connectionState != ConnectionState.done) {
                return const Center(child: CircularProgressIndicator());
              }
              if (snapshot.hasError) return _retry(context, () => refresh());
              final data = snapshot.requireData;
              if (data.reservas.isEmpty) {
                return Center(
                  child: Text(context.t('catalogReservations.empty')),
                );
              }
              return Column(
                children: [
                  Expanded(
                    child: RefreshIndicator(
                      onRefresh: () async {
                        refresh(data.pagina);
                        await results;
                      },
                      child: ListView.builder(
                        key: ValueKey((status, oldest, data.pagina)),
                        padding: const EdgeInsets.all(12),
                        physics: const AlwaysScrollableScrollPhysics(),
                        itemCount: data.reservas.length,
                        itemBuilder: (context, i) {
                          final item = data.reservas[i];
                          return Card(
                            color: colors.surface,
                            child: ListTile(
                              title: Text(item.nomeCliente),
                              subtitle: Text(
                                [
                                  _label(context, item.status),
                                  if (item.criadaEm != null)
                                    locale.formatDateTime(item.criadaEm!),
                                  locale.formatCurrency(item.valorTotal),
                                ].join(' · '),
                              ),
                              onTap: () => open(item, data.pagina),
                              trailing: const Icon(Icons.chevron_right),
                            ),
                          );
                        },
                      ),
                    ),
                  ),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      IconButton(
                        tooltip: context.t('catalogReservations.previous'),
                        onPressed:
                            data.pagina == 0
                                ? null
                                : () => refresh(data.pagina - 1),
                        icon: const Icon(Icons.chevron_left),
                      ),
                      Text(
                        '${locale.formatInteger(data.pagina + 1)} / ${locale.formatInteger(data.totalPaginas)}',
                      ),
                      IconButton(
                        tooltip: context.t('catalogReservations.next'),
                        onPressed:
                            data.pagina + 1 >= data.totalPaginas
                                ? null
                                : () => refresh(data.pagina + 1),
                        icon: const Icon(Icons.chevron_right),
                      ),
                    ],
                  ),
                ],
              );
            },
          ),
        ),
      ],
    );
  }
}

Widget _retry(BuildContext context, VoidCallback retry) => Center(
  child: Column(
    mainAxisSize: MainAxisSize.min,
    children: [
      Text(context.t('catalogReservations.error')),
      TextButton(onPressed: retry, child: Text(context.t('homeToday.retry'))),
    ],
  ),
);

class _Detail extends StatefulWidget {
  const _Detail({required this.service, required this.id});
  final CatalogoReservaService service;
  final String id;

  @override
  State<_Detail> createState() => _DetailState();
}

class _DetailState extends State<_Detail> with NomesAtuais<_Detail> {
  @override
  Future<void> atualizarNomes(CadastroAlterado tipo) async {
    if (!busy && tipo != CadastroAlterado.colaborador) {
      setState(() => detail = widget.service.consultar(widget.id));
    }
  }

  late Future<CatalogoReservaDetalheModel> detail = widget.service.consultar(
    widget.id,
  );
  bool busy = false;

  Future<void> save(CatalogoReservaStatus status) async {
    if (busy) return;
    final convert = status == CatalogoReservaStatus.convertida;
    final title =
        convert
            ? context.t('catalogReservations.convert.confirmTitle')
            : _label(context, status);
    final confirmed = await showDialog<bool>(
      context: context,
      builder:
          (ctx) => AlertDialog(
            title: Text(title),
            content: Text(
              convert
                  ? ctx.t('catalogReservations.convert.confirmMessage')
                  : ctx.t('catalogReservations.status'),
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.pop(ctx, false),
                child: Text(ctx.t('common.cancel')),
              ),
              FilledButton(
                onPressed: () => Navigator.pop(ctx, true),
                child: Text(ctx.t('common.confirm')),
              ),
            ],
          ),
    );
    if (!mounted || confirmed != true || busy) return;
    setState(() => busy = true);
    try {
      if (convert) {
        await widget.service.converterEmVenda(widget.id);
      } else {
        await widget.service.atualizarStatus(
          idReserva: widget.id,
          status: status,
        );
      }
      if (mounted) {
        setState(() => busy = false);
        Navigator.pop(context, true);
      }
    } catch (_) {
      if (!mounted) return;
      setState(() {
        busy = false;
        detail = widget.service.consultar(widget.id);
      });
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            context.t(
              convert
                  ? 'catalogReservations.convert.error.generic'
                  : 'catalogReservations.error',
            ),
          ),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final locale = context.watch<LocaleSettingsProvider>();
    final access = context.watch<ColaboradorAutorizacoesProvider>();
    final canManage =
        access.ehAdministrador ||
        access.ehSuperUsuario ||
        access.podeFazerVenda;
    return PopScope(
      canPop: !busy,
      child: Scaffold(
        appBar: AppBar(
          title: Text(context.t('catalogReservations.detailTitle')),
        ),
        body: FutureBuilder<CatalogoReservaDetalheModel>(
          future: detail,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return _retry(
                context,
                () => setState(
                  () => detail = widget.service.consultar(widget.id),
                ),
              );
            }
            if (!snapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }
            final data = snapshot.requireData;
            return ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Text(
                  data.cliente.nome,
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                Text(_label(context, data.status)),
                if (data.criadaEm != null)
                  Text(locale.formatDateTime(data.criadaEm!)),
                if (data.cliente.telefone.isNotEmpty)
                  SelectableText(data.cliente.telefone),
                if (data.cliente.email.isNotEmpty)
                  SelectableText(data.cliente.email),
                if (data.observacao.isNotEmpty) Text(data.observacao),
                for (final item in data.itens)
                  Card(
                    child: ListTile(
                      title: Text(
                        [
                          item.nomeProduto,
                          item.modeloProduto,
                        ].where((s) => s.isNotEmpty).join(' · '),
                      ),
                      subtitle: Text(
                        '${locale.formatInteger(item.quantidade)} × ${locale.formatCurrency(item.valorUnitario)} · ${locale.formatCurrency(item.valorTotal)}',
                      ),
                    ),
                  ),
                Text(
                  locale.formatCurrency(data.valorTotal),
                  style: Theme.of(context).textTheme.titleLarge,
                ),
                if (data.idOperacaoVenda.isNotEmpty)
                  SelectableText(data.idOperacaoVenda),
                if (busy) const LinearProgressIndicator(),
                if (canManage &&
                    data.status != CatalogoReservaStatus.convertida)
                  Wrap(
                    spacing: 8,
                    children: [
                      for (final status in CatalogoReservaStatus.values)
                        if (status != data.status &&
                            status != CatalogoReservaStatus.convertida)
                          OutlinedButton(
                            onPressed: busy ? null : () => save(status),
                            child: Text(_label(context, status)),
                          ),
                      if (data.status == CatalogoReservaStatus.confirmada)
                        FilledButton(
                          onPressed:
                              busy
                                  ? null
                                  : () =>
                                      save(CatalogoReservaStatus.convertida),
                          child: Text(
                            context.t('catalogReservations.convert.action'),
                          ),
                        ),
                    ],
                  ),
              ],
            );
          },
        ),
      ),
    );
  }
}
