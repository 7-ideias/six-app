import '../images/image_center.dart';
import '../images/image_actions.dart';
import '../images/image_workspace.dart';
import '../../l10n/commerce_images_texts.dart';
import 'dart:async';
import '../../design_system/themes/six_mobile_color_scheme.dart';
import '../../domain/services/atendimento_tecnico/atendimento_tecnico_service.dart';
import '../../providers/colaborador_autorizacoes_provider.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'receivable_count_badge.dart';
import 'package:sixpos/data/models/usuario_model.dart';
import 'package:sixpos/domain/services/usuario/usuario_service.dart';
import 'package:sixpos/l10n/six_i18n.dart';
import '../controllers/mobile_card_order_preference_controller.dart';
import '../controllers/pdv_selecao_imagens_controller.dart';
import 'mobile/six_mobile_reorderable_card.dart';
import 'six_cached_network_image.dart';
import 'six_visual_asset_shimmer.dart';
import '../theme/web_theme_tokens.dart';

part 'mobile/frente_caixa_cards_mobile.dart';
part 'web/frente_caixa_cards_web.dart';

class FrenteCaixaCards extends StatefulWidget {
  const FrenteCaixaCards({
    super.key,
    this.mobile = false,
    this.editor,
    this.mobileAvailableHeight,
    this.venda,
    this.assistencia,
    this.receberVenda,
    this.totalVendasAReceber,
    this.consultaVendas,
    this.receberAssistencia,
    this.servicoTecnico,
  });
  final bool mobile;
  final ImageWorkspace? editor;
  final double? mobileAvailableHeight;
  final int? totalVendasAReceber;
  final ReceivableQuery? consultaVendas;
  final VoidCallback? venda, assistencia, receberVenda;
  final Future<void> Function()? receberAssistencia;
  final AtendimentoTecnicoService? servicoTecnico;
  @override
  State<FrenteCaixaCards> createState() => _FrenteCaixaCardsState();
}

class _FrenteCaixaCardsState extends State<FrenteCaixaCards> {
  ImageWorkspace? webEditor;
  void toggleEditor() {
    if (webEditor != null) {
      webEditor!.dispose();
      setState(() => webEditor = null);
      return;
    }
    final w = ImageWorkspace(
      Localizations.localeOf(context).languageCode,
      area: 'PDV_FRENTE_WEB',
    );
    w.addListener(_atualizar);
    setState(() => webEditor = w);
    w.run();
  }

  final imagens = PdvSelecaoImagensController(frenteCaixa: true);
  MobileCardOrderPreferenceController<VendasMobileCardPreferencia>? ordem;
  @override
  void initState() {
    super.initState();
    imagens
      ..addListener(_atualizar)
      ..initialize();
    if (widget.mobile) {
      ordem =
          MobileCardOrderPreferenceController<VendasMobileCardPreferencia>(
              ordemPadrao: VendasMobileCardPreferencia.values,
              selecionarOrdem: (p) => p.ordemCardsVendasMobile,
              persistirOrdem:
                  (o) => UsuarioService().atualizarPreferenciasIndividuais(
                    ordemCardsVendasMobile: o.map((i) => i.codigo).toList(),
                  ),
              nomeDaTela: 'Frente de caixa',
            )
            ..addListener(_atualizar)
            ..inicializar();
    }
  }

  late final _servico = widget.servicoTecnico ?? AtendimentoTecnicoService();
  Timer? _timerServicos;
  (String?, String?, String?, bool, bool)? _escopo;
  int _consulta = 0;
  int? _totalServicos;
  final _consultaServicos = ReceivableQuery();

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    Provider.of<ColaboradorAutorizacoesProvider>(context);
    _sincronizarEscopo();
  }

  @override
  void didUpdateWidget(FrenteCaixaCards oldWidget) {
    super.didUpdateWidget(oldWidget);
    if ((oldWidget.receberAssistencia == null) !=
        (widget.receberAssistencia == null)) {
      _sincronizarEscopo();
    }
  }

  void _sincronizarEscopo() {
    final acesso = context.read<ColaboradorAutorizacoesProvider>();
    final permitido =
        widget.receberAssistencia != null && acesso.podeAcessarRecebiveisOs;
    final escopo = (
      acesso.empresaIdCarregada,
      acesso.idUnicoDoUsuarioCarregado,
      acesso.autorizacoes.idTecnicoDoVinculo,
      acesso.temAcaoOs('CONSULTAR_TODAS'),
      permitido,
    );
    if (_escopo == escopo) return;
    _escopo = escopo;
    ++_consulta;
    _totalServicos = null;
    _consultaServicos.finish();
    _timerServicos?.cancel();
    if (!permitido) return;
    _atualizarServicos();
    _timerServicos = Timer.periodic(const Duration(seconds: 20), (_) {
      if (!_consultaServicos.pending &&
          ModalRoute.of(context)?.isCurrent == true) {
        _atualizarServicos();
      }
    });
  }

  Future<void> _atualizarServicos() async {
    if (_escopo?.$5 != true) return;
    final consulta = ++_consulta;
    _consultaServicos.start();
    try {
      final ordens = await _servico.listar();
      if (!mounted || consulta != _consulta) return;
      final total = ordens.where((o) => o.temSaldoAReceber).length;
      if (total != _totalServicos) setState(() => _totalServicos = total);
    } catch (_) {
      // Uma falha transitória preserva a última contagem confirmada neste escopo.
    } finally {
      if (consulta == _consulta) _consultaServicos.finish();
    }
  }

  Future<void> _abrirServicos() async {
    await widget.receberAssistencia?.call();
    if (mounted) await _atualizarServicos();
  }

  void _atualizar() => setState(() {});
  @override
  void dispose() {
    _timerServicos?.cancel();
    ++_consulta;
    _consultaServicos.dispose();
    webEditor?.dispose();
    imagens.dispose();
    ordem?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final admin =
        context.watch<ColaboradorAutorizacoesProvider>().ehAdministrador;
    final w = admin ? widget.editor ?? webEditor : null;
    final cards = {
      VendasMobileCardPreferencia.novaVenda: (
        'homeToday.sale',
        'atendimento mobile/acao-nova-venda',
        widget.venda,
      ),
      VendasMobileCardPreferencia.novaAssistencia: (
        'assist.new',
        'atendimento mobile/acao-novo-servico',
        widget.assistencia,
      ),
      VendasMobileCardPreferencia.vendasAReceber: (
        'atendimento.mobile.salesToReceiveTitle',
        'atendimento mobile/acao-receber',
        widget.receberVenda,
      ),
      VendasMobileCardPreferencia.assistenciasAReceber: (
        'atendimento.mobile.servicesToReceiveTitle',
        'receber mobile/acao-servicos-a-receber',
        widget.receberAssistencia == null ? null : _abrirServicos,
      ),
    };
    int? totalPara(VendasMobileCardPreferencia id) => switch (id) {
      VendasMobileCardPreferencia.vendasAReceber => widget.totalVendasAReceber,
      VendasMobileCardPreferencia.assistenciasAReceber => _totalServicos,
      _ => null,
    };

    ReceivableQuery? consultaPara(VendasMobileCardPreferencia id) =>
        switch (id) {
          VendasMobileCardPreferencia.vendasAReceber => widget.consultaVendas,
          VendasMobileCardPreferencia.assistenciasAReceber => _consultaServicos,
          _ => null,
        };

    Widget imagem(VendasMobileCardPreferencia id, String asset) {
      final slot = w?.slot('${w.area}_${id.codigo}');
      final url = slot == null ? imagens.url(id.codigo) : w!.url(slot['id']);
      const shimmer = SixVisualAssetShimmer(borderRadius: 0);
      Widget fallback() =>
          Image.asset('assets/images/$asset.webp', fit: BoxFit.contain);
      final picture =
          url == null
              ? (imagens.carregando ? shimmer : fallback())
              : SixCachedNetworkImage(
                imageUrl: url,
                placeholder: shimmer,
                fit: BoxFit.cover,
                errorBuilder:
                    (_, __, ___) => imagens.carregando ? shimmer : fallback(),
              );
      if (w == null || slot == null) return picture;
      return Stack(
        fit: StackFit.expand,
        children: [
          picture,
          PositionedDirectional(
            end: 6,
            top: 6,
            child: Builder(
              builder:
                  (c) => IconButton.filled(
                    tooltip: imageWord(c, 'edit'),
                    onPressed: w.busy ? null : () => chooseAction(c, w, slot),
                    icon: const Icon(Icons.camera_alt_outlined),
                  ),
            ),
          ),
          if (w.drafts.containsKey(slot['id']))
            PositionedDirectional(
              start: 4,
              bottom: 4,
              child: Chip(label: Text(imageWord(context, 'draft'))),
            ),
        ],
      );
    }

    if (!widget.mobile) {
      return _EscolhaAtendimentoWeb(
        editor: w,
        toggle: admin ? toggleEditor : null,
        cards: [
          for (final entry in cards.entries)
            if (entry.value.$3 != null)
              _AcaoCaixaWeb(
                key: ValueKey(entry.key),
                id: entry.key,
                label: context.t(entry.value.$1),
                image: imagem(entry.key, entry.value.$2),
                total: totalPara(entry.key),
                query: w == null ? consultaPara(entry.key) : null,
                onTap: w == null ? entry.value.$3! : () {},
              ),
        ],
      );
    }

    final visible = [
      for (final id in ordem?.ordem ?? cards.keys)
        if (cards[id]?.$3 != null) id,
    ];
    if (visible.isEmpty) return const SizedBox.shrink();
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 740),
      child: LayoutBuilder(
        builder: (context, constraints) {
          const gap = 12.0;
          final fontSize = MediaQuery.textScalerOf(context).scale(16);
          final columns =
              visible.length == 1 || constraints.maxWidth < 288 || fontSize > 22
                  ? 1
                  : 2;
          final rows = (visible.length / columns).ceil();
          final width = (constraints.maxWidth - gap * (columns - 1)) / columns;
          final available =
              widget.mobileAvailableHeight ?? constraints.maxHeight;
          final minHeight = 104 + fontSize * 3;
          final height =
              ((available - gap * (rows - 1)) / rows)
                  .clamp(minHeight, minHeight + width * .9)
                  .toDouble();

          return Wrap(
            spacing: gap,
            runSpacing: gap,
            alignment: WrapAlignment.center,
            children: [
              for (final id in visible)
                SizedBox(
                  key: ValueKey(id),
                  width: width,
                  child:
                      w != null
                          ? _AcaoCaixaMobile(
                            id: id,
                            height: height,
                            label: context.t(cards[id]!.$1),
                            image: imagem(id, cards[id]!.$2),
                            total: null,
                            query: null,
                            onTap: () {},
                          )
                          : SixMobileReorderableCard(
                            value: id,
                            feedbackWidth: width,
                            feedbackHeight: height,
                            handleOnLeft: true,
                            handleColor: context.sixMobileColors.accent,
                            onReorder: ordem!.reordenar,
                            cardBuilder:
                                () => _AcaoCaixaMobile(
                                  id: id,
                                  height: height,
                                  label: context.t(cards[id]!.$1),
                                  image: imagem(id, cards[id]!.$2),
                                  total: totalPara(id),
                                  query: consultaPara(id),
                                  onTap: cards[id]!.$3!,
                                ),
                          ),
                ),
            ],
          );
        },
      ),
    );
  }
}
