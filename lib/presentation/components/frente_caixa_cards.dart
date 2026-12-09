import 'package:flutter/material.dart';
import 'package:sixpos/data/models/usuario_model.dart';
import 'package:sixpos/domain/services/usuario/usuario_service.dart';
import 'package:sixpos/l10n/six_i18n.dart';
import '../controllers/mobile_card_order_preference_controller.dart';
import '../controllers/pdv_selecao_imagens_controller.dart';
import 'mobile/six_mobile_reorderable_card.dart';
import 'six_cached_network_image.dart';

class FrenteCaixaCards extends StatefulWidget {
  const FrenteCaixaCards({
    super.key,
    this.mobile = false,
    this.venda,
    this.assistencia,
    this.receberVenda,
    this.receberAssistencia,
  });
  final bool mobile;
  final VoidCallback? venda, assistencia, receberVenda, receberAssistencia;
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

  void _atualizar() => setState(() {});
  @override
  void dispose() {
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
        widget.receberAssistencia,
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
                      Widget card() {
                        final url = imagens.url(id.codigo);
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
                                              ? fallback()
                                              : SixCachedNetworkImage(
                                                imageUrl: url,
                                                fit: BoxFit.cover,
                                                errorBuilder:
                                                    (_, __, ___) => fallback(),
                                              ),
                                    ),
                                  ),
                                  Padding(
                                    padding: const EdgeInsets.all(8),
                                    child: Text(
                                      context.t(title),
                                      textAlign: TextAlign.center,
                                      style:
                                          Theme.of(
                                            context,
                                          ).textTheme.titleSmall,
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
