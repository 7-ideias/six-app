import 'package:sixpos/presentation/components/pendencias_recebimento.dart';
import 'package:sixpos/presentation/components/mobile/recebimento_caixa_mobile.dart';
import 'package:sixpos/core/utils/limite_entrada.dart';
import 'package:sixpos/presentation/components/six_cached_network_image.dart';
import '../components/central_autorizacoes.dart';
import '../components/mobile/six_mobile_selection_sheet.dart';
import 'package:provider/provider.dart';
import 'package:sixpos/providers/locale_settings_provider.dart';
import 'package:flutter/material.dart';
import '../../l10n/six_i18n.dart';
import 'package:sixpos/design_system/themes/six_mobile_color_scheme.dart';
import 'package:sixpos/design_system/themes/six_mobile_palette.dart';
import 'package:sixpos/presentation/components/mobile/six_mobile_page_shell.dart';

import '../../core/services/notificacao_service.dart';
import 'chat_suporte_mobile_screen.dart';

class NotificacoesMobileScreen extends StatefulWidget {
  const NotificacoesMobileScreen({
    super.key,
    this.marcarComoLidasAoAbrir = true,
    this.abrirMensagens = true,
    this.pedido,
    this.venda,
  });

  final bool marcarComoLidasAoAbrir;
  final bool abrirMensagens;
  final String? pedido;
  final VendaAutorizada? venda;

  @override
  State<NotificacoesMobileScreen> createState() =>
      _NotificacoesMobileScreenState();
}

class _NotificacoesMobileScreenState extends State<NotificacoesMobileScreen>
    with EstadoCentral<NotificacoesMobileScreen> {
  @override
  void initState() {
    super.initState();
    iniciarCentral(mensagens: widget.abrirMensagens, pedido: widget.pedido,
        marcar: widget.marcarComoLidasAoAbrir);
  }

  @override
  Widget build(BuildContext context) {
    final events = avisos.notificacoes;
    final ordenados = events.toList()..sort((a, b) => b.receivedAt.compareTo(a.receivedAt));
    final contagens = agruparAvisosDeChat(ordenados, (evento) => evento.payload);
    final groups = _groupEvents(contagens.keys.toList());

    return PopScope(canPop: !decidindo, child: SixMobilePageShell(
      title: context.t('inbox.title'),
      backgroundColor: SixMobilePalette.background,
      primaryColor: SixMobilePalette.primary,
      secondaryColor: SixMobilePalette.secondary,
      accentColor: SixMobilePalette.accent,
      enableAnimatedBackground: false,
      toolbarHeight: 48,
      initialContentSpacing: 4,
      scrollEffectOffset: 24,
      scrolledSurfaceOpacity: 0.66,
      actions: <Widget>[
        if (!emMensagens)
          IconButton(tooltip: context.t('common.refresh'), onPressed: ocupado ? null : atualizar,
            icon: const Icon(Icons.refresh))
        else if (events.isNotEmpty)
          IconButton(tooltip: context.t('inbox.clear'), icon: const Icon(Icons.delete_outline_rounded),
            onPressed: avisos.limpar),
      ],
      bodyBuilder: (
        BuildContext context,
        ScrollController scrollController,
        double topInset,
      ) {
        return SafeArea(
          top: false,
          child: ListView(
            controller: scrollController,
            padding: EdgeInsets.fromLTRB(16, topInset + 4, 16, 24),
            children: [
           PendenciasRecebimento((c)=>fluxoMobile(c)),
            Padding(padding: const EdgeInsets.only(bottom: 12),
              child: LayoutBuilder(builder: (context, box) {
                final cores = context.sixMobileColors;
                return Wrap(spacing: 6, runSpacing: 6, children: [
                  for (final a in AbaCentral.values)
                    SizedBox(width: (box.maxWidth - 6) / 2, child: Material(
                      color: aba == a && foco == null ? cores.accent.withValues(alpha: .14) : cores.surface,
                      borderRadius: BorderRadius.circular(14),
                      child: InkWell(borderRadius: BorderRadius.circular(14),
                        onTap: () {
                          selecionar(a);
                          if (scrollController.hasClients) scrollController.jumpTo(0);
                        },
                        child: ConstrainedBox(constraints: const BoxConstraints(minHeight: 48),
                          child: Padding(padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
                            child: Row(children: [
                              Icon(a.icone, size: 18, color: cores.titleText),
                              const SizedBox(width: 6),
                              Expanded(child: Text(context.t(a.chave), style: TextStyle(
                                fontSize: 13, fontWeight: aba == a && foco == null ? FontWeight.w800 : FontWeight.w500,
                                color: cores.titleText))),
                              if (a == AbaCentral.pendentes && totalPendentes > 0)
                                Badge.count(count: totalPendentes),
                              if (a == AbaCentral.avisos && avisos.naoLidas > 0)
                                Badge.count(count: avisos.naoLidas),
                            ]))),
                      ),
                    )),
                ]);
              }),
            ),
            if (!emMensagens) ..._solicitacoes()
            else if (events.isEmpty) _buildEmptyState(context)
            else ...groups.entries.map(
              (entry) => Builder(builder: (ctx) => _buildGroup(ctx, entry.key, entry.value, contagens)),
            ),
          ]),
        );
      },
    ));
  }

  Future<void> _escolherLoja() async {
    final nomes = lojas;
    final valor = await showSixMobileSelectionSheet<String>(
      context: context, title: context.t('six.company'), selectedValue: empresa,
      emptyTitle: context.t('six.empty'), searchHint: context.t('six.company'),
      options: [
        SixMobileSelectionOption(value: '', title: context.t('six.all')),
        for (final e in nomes.entries)
          SixMobileSelectionOption(value: e.key, title: e.value, icon: Icons.storefront_outlined),
      ],
    );
    if (mounted && valor != null) setState(() => empresa = valor);
  }

  List<Widget> _solicitacoes() {
    final itens = resultados;
    final cores = context.sixMobileColors;
    return [
      if (foco != null)
        Align(alignment: Alignment.centerLeft, child: TextButton.icon(
          onPressed: () => selecionar(AbaCentral.avisos), icon: const Icon(Icons.arrow_back),
          label: Text(context.t('inbox.notifications'))))
      else ...[
        if (lojas.length > 1) ...[
          SixMobileSelectionField(label: context.t('six.company'),
            value: lojas[empresa] ?? context.t('six.all'),
            icon: Icons.storefront_outlined, onTap: _escolherLoja),
          const SizedBox(height: 10),
        ],
        TextField(inputFormatters: [const LimiteEntrada(LimiteEntrada.busca)], controller: busca, onChanged: (_) => setState(() {}),
          decoration: InputDecoration(prefixIcon: const Icon(Icons.search),
            hintText: context.t('inbox.search'), border: const OutlineInputBorder())),
      ],
      const SizedBox(height: 12),
      if (ocupado) const LinearProgressIndicator(),
      if (erro) TextButton.icon(onPressed: ocupado ? null : atualizar, icon: const Icon(Icons.refresh),
        label: Text(context.t('six.retry')))
      else if (itens.isEmpty && !ocupado)
        Center(child: Text(context.t(foco == null ? 'six.empty' : 'inbox.missing'))),
      for (final d in itens)
        Container(margin: const EdgeInsets.only(bottom: 12), padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(color: cores.surface, borderRadius: BorderRadius.circular(18),
            border: Border.all(color: cores.border)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(d['loja']?.toString() ?? context.t('six.company'), style: TextStyle(color: cores.mutedText)),
            const SizedBox(height: 8),
            Row(children: [
              if (d['foto'] is String && Uri.tryParse(d['foto'])?.scheme == 'https') ...[
                SixCachedNetworkImage(imageUrl: d['foto'], width: 48, height: 48, fit: BoxFit.contain,
                  errorBuilder: (_, __, ___) => const Icon(Icons.inventory_2_outlined)),
                const SizedBox(width: 10),
              ],
              Expanded(child: Text('${d["nome"]} × ${d["quantidade"]}',
                style: TextStyle(fontWeight: FontWeight.w800, color: cores.titleText, fontSize: 16))),
            ]),
            if ([d['sku'],d['gtin']].any((s) => s != null && s != ''))
              Text([d['sku'],d['gtin']].where((s) => s != null && s != '').join(' · ')),
            const SizedBox(height: 8),
            Container(
          decoration: BoxDecoration(color: cores.softAccentSurface, borderRadius: BorderRadius.circular(12)),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          child: Text(situacao(d), style: TextStyle(color: cores.titleText, fontWeight: FontWeight.w700)),
        ),
        const SizedBox(height: 8),
        Text(detalhesPedido(d), style: TextStyle(color: cores.mutedText)),
        const SizedBox(height: 10),
            Wrap(spacing: 6, runSpacing: 4, children: [
              if (d['editar'] == true)
                TextButton(onPressed: ocupado ? null : () => cadastro(d), child: Text(context.t('six.viewFull'))),
              if (pendente(d)) for (final a in (d['acoes'] as List? ?? const []).whereType<String>())
                OutlinedButton(onPressed: ocupado ? null : () => decidir(d,a), child: Text(context.t('six.$a'))),
              if (podeIncluir(d,widget.venda))
                FilledButton(onPressed: ocupado ? null : () => Navigator.pop(context,d),
                  child: Text(context.t('six.include'))),
            ]),
          ])),
    ];
  }

  Widget _buildEmptyState(BuildContext context) {
    final SixMobileColorScheme colors = context.sixMobileColors;
    return Container(
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: colors.surface,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: colors.border),
      ),
      child: Column(
        children: [
          Icon(
            Icons.notifications_none_rounded,
            color: colors.mutedText,
            size: 42,
          ),
          const SizedBox(height: 12),
          Text(
            context.t('inbox.empty'),
            textAlign: TextAlign.center,
            style: TextStyle(
              color: colors.titleText,
              fontWeight: FontWeight.w900,
              fontSize: 16,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            context.t('inbox.emptyHint'),
            textAlign: TextAlign.center,
            style: TextStyle(color: colors.mutedText, height: 1.35),
          ),
        ],
      ),
    );
  }

  Widget _buildGroup(
    BuildContext context,
    String title,
    List<SixNotificationEvent> events,
    Map<SixNotificationEvent, int> contagens,
  ) {
    final SixMobileColorScheme colors = context.sixMobileColors;
    return Padding(
      padding: const EdgeInsets.only(bottom: 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              color: colors.titleText,
              fontSize: 16,
              fontWeight: FontWeight.w900,
              letterSpacing: 0.1,
            ),
          ),
          const SizedBox(height: 10),
          ...events.map(
            (SixNotificationEvent event) => Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: _buildNotificationCard(context, event, contagens[event]!),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNotificationCard(
    BuildContext context,
    SixNotificationEvent event,
    int quantidade,
  ) {
    final SixMobileColorScheme colors = context.sixMobileColors;
    final conversaId = idConversaDoAviso(event.payload);
    final remetente = event.payload['nomeRemetente']?.toString();
    final bool isUnread = event.isUnread;
    final Color cardColor = isUnread ? colors.surfaceElevated : colors.surface;
    final Color cardBorderColor =
        event.isError
            ? colors.errorBorder
            : isUnread
            ? colors.strongBorder
            : colors.border;

    return Material(
      color: cardColor,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: () {
              final pedido = pedidoDoAviso(event.payload);
              if (pedido != null) {
                selecionar(AbaCentral.pendentes, pedido: pedido);
                final scroll = Scrollable.maybeOf(context)?.position;
                if (scroll != null && scroll.hasPixels) scroll.jumpTo(0);
                return;
              }
          if (conversaId == null) {
            _showEventDetails(context, event);
            return;
          }
          Navigator.of(context).push(MaterialPageRoute<void>(
            builder: (_) => ChatSuporteMobileScreen(
              idConversaInicial: conversaId,
              idEmpresaInicial: event.payload['idUnicoDaEmpresa']?.toString(),
            ),
          ));
        },
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: cardColor,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: cardBorderColor),
            boxShadow: <BoxShadow>[
              BoxShadow(
                color: colors.navigationShadow.withValues(alpha: 0.52),
                blurRadius: 14,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Stack(
                clipBehavior: Clip.none,
                children: <Widget>[
                  Container(
                    width: 46,
                    height: 46,
                    decoration: BoxDecoration(
                      color:
                          event.isError
                              ? colors.errorBorder.withValues(alpha: 0.24)
                              : isUnread
                              ? colors.softAccentSurface
                              : colors.iconSurface,
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Icon(
                      _iconFor(event),
                      color:
                          event.isError
                              ? colors.error
                              : isUnread
                              ? colors.accent
                              : colors.titleText,
                      size: 23,
                    ),
                  ),
                  if (isUnread)
                    Positioned(
                      right: -2,
                      top: -2,
                      child: Semantics(
                        label: 'Notificação não lida',
                        child: Container(
                          width: 10,
                          height: 10,
                          decoration: BoxDecoration(
                            color: event.isError ? colors.error : colors.accent,
                            shape: BoxShape.circle,
                            border: Border.all(color: cardColor, width: 2),
                          ),
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: Text(
                            conversaId != null && remetente != null
                                ? context.t('chatSupport.newMessageFrom',
                                    fallback: 'Nova mensagem de {name}')
                                    .replaceAll('{name}', remetente)
                                : pedidoDoAviso(event.payload) != null ? context.t('six.requests') : tituloCentral(context, event),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: colors.titleText,
                              fontSize: 15,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        if (quantidade > 1)
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 6),
                            child: Badge(label: Text('$quantidade')),
                          ),
                        Text(
                          context.watch<LocaleSettingsProvider>().formatTime(event.receivedAt.toUtc()),
                          style: TextStyle(
                            color: colors.mutedText,
                            fontSize: 11,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                    if (conversaId == null || remetente == null) ...[
                      const SizedBox(height: 4),
                      Text(
                        mensagemCentral(context, event),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: colors.mutedText,
                          fontSize: 12,
                          height: 1.35,
                        ),
                      ),
                    ],
                    const SizedBox(height: 10),
                    if (pedidoDoAviso(event.payload) != null)
                      Text(context.t('inbox.open'), style: TextStyle(color: colors.accent))
                    else if (conversaId != null)
                      Text(
                        context.t('chatSupport.openChat', fallback: 'Abrir conversa'),
                        style: TextStyle(color: colors.accent),
                      )
                    else
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: <Widget>[
                          _buildChip(
                            context,
                            event.entity,
                            emphasis: _shouldHighlightEntity(event),
                          ),
                          _buildChip(context, event.channel),
                          _buildChip(
                            context,
                            event.status,
                            emphasis: isUnread && !event.isError,
                            isError: event.isError,
                          ),
                        ],
                      ),
                  ],
                ),
              ),
              const SizedBox(width: 4),
              Icon(Icons.chevron_right_rounded, color: colors.mutedText),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildChip(
    BuildContext context,
    String label, {
    bool emphasis = false,
    bool isError = false,
  }) {
    final SixMobileColorScheme colors = context.sixMobileColors;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color:
            isError
                ? colors.errorBorder.withValues(alpha: 0.22)
                : emphasis
                ? colors.softAccentSurface
                : colors.softSurface,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color:
              isError
                  ? colors.errorBorder.withValues(alpha: 0.84)
                  : emphasis
                  ? colors.accent.withValues(alpha: 0.20)
                  : colors.border,
        ),
      ),
      child: Text(
        label,
        style: TextStyle(
          color:
              isError
                  ? colors.error
                  : emphasis
                  ? colors.accent
                  : colors.mutedText,
          fontSize: 10,
          fontWeight: FontWeight.w900,
          letterSpacing: 0.2,
        ),
      ),
    );
  }

  void _showEventDetails(BuildContext context, SixNotificationEvent event) {
    final SixMobileColorScheme colors = context.sixMobileColors;
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      backgroundColor: colors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (BuildContext context) {
        final SixMobileColorScheme colors = context.sixMobileColors;
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(
                  tituloCentral(context, event),
                  style: TextStyle(
                    color: colors.titleText,
                    fontSize: 18,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  mensagemCentral(context, event),
                  style: TextStyle(color: colors.mutedText, height: 1.4),
                ),
                const SizedBox(height: 16),
                _buildDetailRow(context, 'Entidade', event.entity),
                _buildDetailRow(context, 'Canal', event.channel),
                _buildDetailRow(context, 'Status', event.status),
                _buildDetailRow(context, 'Horário', context.watch<LocaleSettingsProvider>().formatTime(event.receivedAt.toUtc())),
                if (event.payload['valorTotal'] != null)
                  _buildDetailRow(
                    context,
                    'Valor',
                    event.payload['valorTotal'] is num
                      ? context.watch<LocaleSettingsProvider>().formatCurrency(event.payload['valorTotal'] as num)
                      : event.payload['valorTotal'].toString(),
                  ),
                if (event.payload['quantidadeItens'] != null)
                  _buildDetailRow(
                    context,
                    'Itens',
                    event.payload['quantidadeItens'].toString(),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildDetailRow(BuildContext context, String label, String value) {
    final SixMobileColorScheme colors = context.sixMobileColors;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        children: <Widget>[
          SizedBox(
            width: 86,
            child: Text(
              label,
              style: TextStyle(
                color: colors.mutedText,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                color: colors.titleText,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Map<String, List<SixNotificationEvent>> _groupEvents(
    List<SixNotificationEvent> events,
  ) {
    final Map<String, List<SixNotificationEvent>> groups =
        <String, List<SixNotificationEvent>>{};

    final locale = context.watch<LocaleSettingsProvider>();
    final hoje = locale.nowInCompany;
    final inicio = DateTime.utc(hoje.year, hoje.month, hoje.day);
    for (final SixNotificationEvent event in events) {
      final instante = event.receivedAt.toUtc();
      final data = locale.instantInCompany(instante);
      final dias = inicio.difference(DateTime.utc(data.year, data.month, data.day)).inDays;
      final titulo = switch (dias) {
        0 => context.t('usuariosSixo.lastLogin.today'),
        1 => context.t('usuariosSixo.lastLogin.yesterday'),
        _ => locale.formatDate(instante),
      };
      groups
          .putIfAbsent(titulo, () => <SixNotificationEvent>[])
          .add(event);
    }

    return groups;
  }

  bool _shouldHighlightEntity(SixNotificationEvent event) {
    return event.entity.length <= 32 && !event.entity.contains(' ');
  }

  IconData _iconFor(SixNotificationEvent event) {
    final String tipoDeEvento =
        event.payload['tipoDeEvento']?.toString().toUpperCase() ?? '';
    final String channel = event.channel.toUpperCase();

    if (event.isError) {
      return Icons.error_outline_rounded;
    }

    if (tipoDeEvento == 'NOVA_VENDA') {
      return Icons.point_of_sale_rounded;
    }

    if (channel.contains('WHATSAPP') || channel.contains('TELEGRAM')) {
      return Icons.chat_outlined;
    }

    if (channel.contains('EMAIL')) {
      return Icons.mail_outline_rounded;
    }

    return Icons.campaign_rounded;
  }
}
