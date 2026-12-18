import 'dart:async';
import '../../domain/services/atendimento_tecnico/atendimento_tecnico_service.dart';
import '../../providers/colaborador_autorizacoes_provider.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../providers/locale_settings_provider.dart';
import 'package:sixpos/data/models/usuario_model.dart';
import 'package:sixpos/domain/services/usuario/usuario_service.dart';
import 'package:sixpos/l10n/six_i18n.dart';
import '../controllers/mobile_card_order_preference_controller.dart';
import '../controllers/pdv_selecao_imagens_controller.dart';
import 'mobile/six_mobile_reorderable_card.dart';
import 'six_cached_network_image.dart';
import 'six_visual_asset_shimmer.dart';

class FrenteCaixaCards extends StatefulWidget {
  const FrenteCaixaCards({
    super.key,
    this.mobile = false,
    this.venda,
    this.assistencia,
    this.receberVenda,
    this.totalVendasAReceber,
    this.receberAssistencia,
    this.servicoTecnico,
  });
  final bool mobile;
  final int? totalVendasAReceber;
  final VoidCallback? venda, assistencia, receberVenda;
  final Future<void> Function()? receberAssistencia;
  final AtendimentoTecnicoService? servicoTecnico;
  @override
  State<FrenteCaixaCards> createState() => _FrenteCaixaCardsState();
}

class _FrenteCaixaCardsState extends State<FrenteCaixaCards> {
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
  bool _carregando = false;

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
    _timerServicos?.cancel();
    if (!permitido) return;
    _atualizarServicos();
    _timerServicos = Timer.periodic(const Duration(seconds: 20), (_) {
      if (!_carregando && ModalRoute.of(context)?.isCurrent == true) {
        _atualizarServicos();
      }
    });
  }

  Future<void> _atualizarServicos() async {
    if (_escopo?.$5 != true) return;
    final consulta = ++_consulta;
    _carregando = true;
    try {
      final ordens = await _servico.listar();
      if (!mounted || consulta != _consulta) return;
      final total = ordens.where((o) => o.temSaldoAReceber).length;
      if (total != _totalServicos) setState(() => _totalServicos = total);
    } catch (_) {
      // Uma falha transitória preserva a última contagem confirmada neste escopo.
    } finally {
      if (consulta == _consulta) _carregando = false;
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
    imagens.dispose();
    ordem?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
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
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 740),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final width =
              constraints.maxWidth < 300
                  ? constraints.maxWidth
                  : (constraints.maxWidth - 12) / 2;
          final height =
              (widget.mobile ? 136.0 : 156.0) +
              (MediaQuery.textScalerOf(context).scale(16) - 16).clamp(0, 48) *
                  2;
          return Wrap(
            spacing: 12,
            runSpacing: 12,
            children: [
              for (final id in ordem?.ordem ?? cards.keys)
                if (cards[id]?.$3 != null)
                  Builder(
                    builder: (context) {
                      final (title, asset, onTap) = cards[id]!;
                      final total = switch (id) {
                        VendasMobileCardPreferencia.vendasAReceber =>
                          widget.totalVendasAReceber,
                        VendasMobileCardPreferencia.assistenciasAReceber =>
                          _totalServicos,
                        _ => null,
                      };
                      Widget card() {
                        final url = imagens.url(id.codigo);
                        const shimmer = SixVisualAssetShimmer(borderRadius: 0);
                        Widget fallback() => Image.asset(
                          'assets/images/$asset.webp',
                          fit: BoxFit.contain,
                        );
                        return SizedBox(
                          width: width,
                          height: height,
                          child: Card.outlined(
                            margin: EdgeInsets.zero,
                            clipBehavior: Clip.antiAlias,
                            child: InkWell(
                              onTap: onTap,
                              child: Column(
                                children: [
                                  Expanded(
                                    child: SizedBox.expand(
                                      child:
                                          url == null
                                              ? (imagens.carregando
                                                  ? shimmer
                                                  : fallback())
                                              : SixCachedNetworkImage(
                                                imageUrl: url,
                                                placeholder: shimmer,
                                                fit: BoxFit.cover,
                                                errorBuilder:
                                                    (_, __, ___) =>
                                                        imagens.carregando
                                                            ? shimmer
                                                            : fallback(),
                                              ),
                                    ),
                                  ),
                                  Padding(
                                    padding: const EdgeInsets.all(8),
                                    child: Wrap(
                                      alignment: WrapAlignment.center,
                                      crossAxisAlignment:
                                          WrapCrossAlignment.center,
                                      spacing: 6,
                                      runSpacing: 2,
                                      children: [
                                        Text(
                                          context.t(title),
                                          textAlign: TextAlign.center,
                                          style:
                                              Theme.of(
                                                context,
                                              ).textTheme.titleSmall,
                                        ),
                                        if (total != null)
                                          _ContadorPendencias(total: total),
                                      ],
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      }

                      if (!widget.mobile) return card();
                      return SizedBox(
                        width: width,
                        child: SixMobileReorderableCard(
                          value: id,
                          feedbackWidth: width,
                          feedbackHeight: height,
                          handleColor: Theme.of(context).colorScheme.primary,
                          cardBuilder: card,
                          onReorder: ordem!.reordenar,
                        ),
                      );
                    },
                  ),
            ],
          );
        },
      ),
    );
  }
}

class _ContadorPendencias extends StatelessWidget {
  const _ContadorPendencias({required this.total});
  final int total;

  @override
  Widget build(BuildContext context) {
    final cores = Theme.of(context).colorScheme;
    return Container(
      constraints: const BoxConstraints(minWidth: 24),
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 2),
      decoration: ShapeDecoration(
        shape: const StadiumBorder(),
        color:
            total > 0 ? cores.primaryContainer : cores.surfaceContainerHighest,
      ),
      child: Text(
        context.watch<LocaleSettingsProvider>().formatInteger(total),
        textAlign: TextAlign.center,
        style: Theme.of(context).textTheme.labelMedium?.copyWith(
          fontWeight: FontWeight.w600,
          color: total > 0 ? cores.onPrimaryContainer : cores.onSurfaceVariant,
        ),
      ),
    );
  }
}
