import 'package:sixpos/presentation/components/pendencias_recebimento.dart';
import 'package:sixpos/presentation/components/web/six_web_recebimento_caixa_dialog.dart';
import 'package:sixpos/core/utils/limite_entrada.dart';
import 'package:sixpos/presentation/components/six_cached_network_image.dart';
import 'six_web_catalog_dialog.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:sixpos/core/services/notificacao_service.dart';
import 'package:sixpos/l10n/six_i18n.dart';
import 'package:sixpos/presentation/screens/chat_suporte_web_page.dart';
import 'package:sixpos/providers/locale_settings_provider.dart';
import '../central_autorizacoes.dart';
import '../../theme/web_theme_tokens.dart';
import 'six_web_animated_dialog.dart';
import 'six_web_select_field.dart';

Future<PedidoPreco?> abrirCentralWeb(BuildContext context, {
  String? pedido, VendaAutorizada? venda, required bool mensagens,
}) => showSixWebAnimatedDialog<PedidoPreco>(
  context: context,
  barrierLabel: context.t('common.close'),
  padding: const EdgeInsets.all(12),
  builder: (_) => _CentralWeb(pedido: pedido, venda: venda, mensagens: mensagens),
);

class _CentralWeb extends StatefulWidget {
  const _CentralWeb({this.pedido, this.venda, required this.mensagens});
  final String? pedido;
  final VendaAutorizada? venda;
  final bool mensagens;

  @override
  State<_CentralWeb> createState() => _CentralWebState();
}

class _CentralWebState extends State<_CentralWeb> with EstadoCentral<_CentralWeb> {
  @override
  void initState() {
    super.initState();
    iniciarCentral(mensagens: widget.mensagens, pedido: widget.pedido);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final cores = theme.colorScheme;
    final tokens = WebThemeTokens.of(context);
    final compacto = MediaQuery.sizeOf(context).width < 720;
    final reduzido = MediaQuery.sizeOf(context).height - MediaQuery.viewInsetsOf(context).bottom < 380;
    final titulo = context.t('inbox.title');
    return PopScope<PedidoPreco>(
      canPop: !decidindo,
      child: Semantics(namesRoute: true, label: titulo, child: Dialog(
        insetPadding: EdgeInsets.zero,
        backgroundColor: tokens.surface,
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
        child: SizedBox(width: 870, height: 680, child: Column(children: [
          Padding(padding: const EdgeInsets.fromLTRB(20, 14, 8, 10), child: Row(children: [
            if (!compacto && !reduzido) ...[
              CircleAvatar(backgroundColor: cores.primaryContainer,
                child: Icon(Icons.mark_email_unread_outlined, color: cores.onPrimaryContainer)),
              const SizedBox(width: 14),
            ],
            Expanded(child: Text(titulo, maxLines: 2, overflow: TextOverflow.ellipsis,
              style: theme.textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w700))),
            if (!emMensagens)
              IconButton(tooltip: context.t('common.refresh'), onPressed: ocupado ? null : atualizar,
                icon: const Icon(Icons.refresh)),
            if (emMensagens && avisos.total > 0)
              IconButton(tooltip: context.t('inbox.clear'), icon: const Icon(Icons.delete_outline),
                onPressed: avisos.limpar),
            IconButton(tooltip: context.t('common.close'), onPressed: decidindo ? null : () => Navigator.pop(context),
              icon: const Icon(Icons.close)),
          ])),
          const Divider(height: 1),
           PendenciasRecebimento((c)=>fluxoWeb(c)),
          Expanded(child: Flex(direction: compacto ? Axis.vertical : Axis.horizontal, children: [
            SizedBox(width: compacto ? null : 242, height: compacto ? 66 : null,
              child: ListView(scrollDirection: compacto ? Axis.horizontal : Axis.vertical,
                padding: const EdgeInsets.all(8),
                children: [for (final a in AbaCentral.values) _aba(a, compacto)])),
            if (!compacto) const VerticalDivider(width: 1),
            Expanded(child: ColoredBox(color: tokens.surfaceMuted,
              child: emMensagens ? _mensagens() : _pedidosWeb())),
          ])),
        ])),
      )),
    );
  }

  Widget _aba(AbaCentral a, bool compacto) {
    final cores = Theme.of(context).colorScheme;
    final ativo = foco == null && a == aba;
    final total = a == AbaCentral.pendentes ? totalPendentes :
        a == AbaCentral.avisos ? avisos.naoLidas : 0;
    final cor = ativo ? cores.onSecondaryContainer : cores.onSurface;
    final texto = Text(context.t(a.chave), maxLines: compacto ? 1 : 3, overflow: TextOverflow.ellipsis, style: TextStyle(color: cor,
        fontWeight: ativo ? FontWeight.w700 : FontWeight.w500));
    return Padding(padding: const EdgeInsets.all(2), child: Material(
      color: ativo ? cores.secondaryContainer : Colors.transparent,
      borderRadius: BorderRadius.circular(14),
      child: InkWell(borderRadius: BorderRadius.circular(14), onTap: () => selecionar(a),
        child: Padding(padding: EdgeInsets.symmetric(horizontal: 12, vertical: compacto ? 4 : 15),
          child: Row(mainAxisSize: MainAxisSize.min, children: [
            Icon(a.icone, size: 19, color: cor), const SizedBox(width: 10),
            if (compacto) texto else Expanded(child: texto),
            if (total > 0) ...[const SizedBox(width: 6), Badge.count(count: total)],
          ]))),
    ));
  }

  Widget _mensagens() {
    final locale = context.watch<LocaleSettingsProvider>();
    final lista = avisos.notificacoes.toList()..sort((a,b) => b.receivedAt.compareTo(a.receivedAt));
    final grupos = agruparAvisosDeChat(lista, (evento) => evento.payload);
    final itens = grupos.keys.toList();
    if (itens.isEmpty) return Center(child: Text(context.t('inbox.empty')));
    return ListView.separated(
      key: const PageStorageKey('mensagens-web'),
      padding: const EdgeInsets.all(12), itemCount: itens.length,
      separatorBuilder: (_, __) => const Divider(),
      itemBuilder: (_, i) {
        final evento = itens[i];
        final p = evento.payload;
        final pedido = pedidoDoAviso(p);
        final chat = idConversaDoAviso(p);
        final nome = p['nomeRemetente']?.toString();
        final titulo = chat != null && nome != null
            ? context.t('chatSupport.newMessageFrom', fallback: evento.title).replaceAll('{name}', nome)
            : pedido == null ? tituloCentral(context, evento) : context.t('six.requests');
        final descricao = mensagemCentral(context, evento);
        return ListTile(
          contentPadding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          leading: Badge.count(count: grupos[evento]!, isLabelVisible: grupos[evento]! > 1,
            child: Icon(pedido != null ? Icons.fact_check_outlined :
                chat != null ? Icons.forum_outlined : Icons.notifications_outlined)),
          title: Text(titulo, style: TextStyle(fontWeight: evento.isUnread ? FontWeight.w800 : FontWeight.w600)),
          subtitle: Text([
            if (descricao != titulo) descricao,
            if (p['ordemId'] != null) '#${p["ordemId"]}',
            if (p['status'] != null) p['status'],
            locale.formatDateTime(evento.receivedAt),
          ].join('\n')),
          trailing: pedido != null || chat != null ? const Icon(Icons.chevron_right) : null,
          onTap: pedido != null ? () => selecionar(AbaCentral.pendentes, pedido: pedido)
              : chat == null ? null : () => abrirChatSuporteWeb(context,
                idConversaInicial: chat, idEmpresaInicial: p['idUnicoDaEmpresa']?.toString()),
        );
      },
    );
  }

  Widget _pedidosWeb() {
    final itens = resultados;
    final nomes = lojas;
    return ListView(key: ValueKey((aba, foco)), padding: const EdgeInsets.all(16), children: [
      if (foco != null)
        Align(alignment: Alignment.centerLeft, child: TextButton.icon(
          onPressed: () => selecionar(AbaCentral.avisos), icon: const Icon(Icons.arrow_back),
          label: Text(context.t('inbox.notifications'))))
      else ...[
        if (nomes.length > 1) ...[
          SixWebSelectField(label: context.t('six.company'), value: empresa,
            icon: Icons.storefront_outlined, items: ['', ...nomes.keys],
            itemLabel: (e) => nomes[e] ?? context.t('six.all'),
            onSelected: (e) => setState(() => empresa = e)),
          const SizedBox(height: 12),
        ],
        TextField(inputFormatters: [const LimiteEntrada(LimiteEntrada.busca)], controller: busca, onChanged: (_) => setState(() {}),
          decoration: InputDecoration(prefixIcon: const Icon(Icons.search),
            hintText: context.t('inbox.search'), border: const OutlineInputBorder())),
      ],
      const SizedBox(height: 12),
      if (ocupado) const LinearProgressIndicator(),
      if (erro) TextButton.icon(onPressed: ocupado ? null : atualizar,
        icon: const Icon(Icons.refresh), label: Text(context.t('six.retry')))
      else if (itens.isEmpty && !ocupado) Text(context.t(foco == null ? 'six.empty' : 'inbox.missing')),
      for (final d in itens) _pedido(d),
    ]);
  }

  Widget _pedido(PedidoPreco d) {
    final cores = WebThemeTokens.of(context);
    final foto = d['foto']?.toString();
    return SixWebCatalogCard(child: Padding(
      padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          if (foto != null && Uri.tryParse(foto)?.scheme == 'https') ...[
            SixCachedNetworkImage(imageUrl: foto, width: 54, height: 54, fit: BoxFit.contain,
                errorBuilder: (_, __, ___) => const Icon(Icons.inventory_2_outlined)),
            const SizedBox(width: 12),
          ],
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('${d["nome"]} × ${d["quantidade"]}', style: Theme.of(context).textTheme.titleMedium),
            Text([d['loja'] ?? context.t('six.company'), d['sku'], d['gtin']].where((s) => s != null && s != '').join(' · ')),
          ])),
        ]),
        const SizedBox(height: 10),
        Container(
          decoration: BoxDecoration(color: cores.selectedBackground, borderRadius: BorderRadius.circular(12)),
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          child: Text(situacao(d), style: TextStyle(color: cores.info, fontWeight: FontWeight.w700)),
        ),
        const SizedBox(height: 8),
        Text(detalhesPedido(d), style: TextStyle(color: cores.secondaryText)),
        const SizedBox(height: 10),
        Wrap(spacing: 6, runSpacing: 4, children: [
          if (d['editar'] == true) TextButton(onPressed: ocupado ? null : () => cadastro(d),
            child: Text(context.t('six.viewFull'))),
          if (pendente(d)) for (final a in (d['acoes'] as List? ?? const []).whereType<String>())
            OutlinedButton(onPressed: ocupado ? null : () => decidir(d,a), child: Text(context.t('six.$a'))),
          if (podeIncluir(d,widget.venda)) FilledButton(onPressed: ocupado ? null : () => Navigator.pop(context,d),
            child: Text(context.t('six.include'))),
        ]),
      ]),
    ));
  }
}
