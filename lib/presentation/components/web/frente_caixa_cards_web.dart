part of '../frente_caixa_cards.dart';

class _EscolhaAtendimentoWeb extends StatelessWidget {
  const _EscolhaAtendimentoWeb({
    required this.cards,
    required this.editor,
    required this.toggle,
  });

  final List<Widget> cards;
  final ImageWorkspace? editor;
  final VoidCallback? toggle;

  @override
  Widget build(BuildContext context) {
    final tokens = WebThemeTokens.of(context);
    final scaler = MediaQuery.textScalerOf(context);
    return LayoutBuilder(
      builder: (context, bounds) {
        final compact = bounds.maxHeight < 520 || bounds.maxWidth < 800;
        final gap = compact ? 12.0 : 20.0;
        final titleSize = compact ? 22.0 : 28.0;
        final available =
            (bounds.maxWidth - 2 * gap).clamp(0.0, 1440.0).toDouble();
        final columns = available < 640 || cards.length < 2 ? 1 : 2;
        final width =
            columns == 1
                ? available.clamp(0.0, 640.0).toDouble()
                : ((bounds.maxWidth * .82).clamp(640.0, available) - gap) / 2;
        final rows = (cards.length / columns).ceil().clamp(1, 4);
        final free =
            bounds.maxHeight -
            scaler.scale(titleSize) * 1.25 -
            (rows + 2) * gap -
            2;
        final extra = (scaler.scale(20) - 20).clamp(0.0, double.infinity);
        final height =
            (free / rows)
                .clamp(
                  156.0 + extra * 2,
                  width.clamp(260.0, 720.0) * .44 + 48 + extra * 2,
                )
                .toDouble();

        return Center(
          child: SingleChildScrollView(
            padding: EdgeInsets.all(gap),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Flexible(
                      child: Text(
                        editor == null
                            ? context.t('pdv.start.title')
                            : imageWord(context, 'title'),
                        textAlign: TextAlign.center,
                        style: Theme.of(
                          context,
                        ).textTheme.headlineSmall?.copyWith(
                          color: tokens.primaryText,
                          fontSize: titleSize,
                          fontWeight: FontWeight.w600,
                          height: 1.25,
                        ),
                      ),
                    ),
                    if (toggle != null)
                      IconButton(
                        tooltip: imageWord(context, 'title'),
                        icon: Icon(
                          editor == null
                              ? Icons.settings_outlined
                              : Icons.close,
                        ),
                        onPressed: toggle,
                      ),
                    if (editor != null)
                      Flexible(
                        child: ChangeNotifierProvider.value(
                          value: editor!,
                          child: const PublicationBar(),
                        ),
                      ),
                  ],
                ),
                if (editor != null)
                  ChangeNotifierProvider.value(
                    value: editor!,
                    child: const ImageStatus(),
                  ),
                SizedBox(height: gap),
                Wrap(
                  alignment: WrapAlignment.center,
                  spacing: gap,
                  runSpacing: gap,
                  children: [
                    for (final card in cards)
                      SizedBox(width: width, height: height, child: card),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _AcaoCaixaWeb extends StatefulWidget {
  const _AcaoCaixaWeb({
    super.key,
    required this.id,
    required this.label,
    required this.image,
    required this.total,
    required this.query,
    required this.onTap,
  });

  final VendasMobileCardPreferencia id;
  final String label;
  final Widget image;
  final int? total;
  final ReceivableQuery? query;
  final VoidCallback onTap;

  @override
  State<_AcaoCaixaWeb> createState() => _AcaoCaixaWebState();
}

class _AcaoCaixaWebState extends State<_AcaoCaixaWeb> {
  bool hovered = false;
  bool focused = false;

  @override
  Widget build(BuildContext context) {
    final tokens = WebThemeTokens.of(context);
    final active = hovered || focused;
    final icon = switch (widget.id) {
      VendasMobileCardPreferencia.novaVenda => Icons.shopping_cart_outlined,
      VendasMobileCardPreferencia.novaAssistencia => Icons.build_outlined,
      VendasMobileCardPreferencia.vendasAReceber => Icons.receipt_long_outlined,
      VendasMobileCardPreferencia.assistenciasAReceber =>
        Icons.assignment_outlined,
      VendasMobileCardPreferencia.consultarVendas => Icons.search,
    };
    final total = widget.total;
    return Card(
      margin: EdgeInsets.zero,
      color: tokens.cardBackground,
      elevation: active ? 5 : 1,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: active ? tokens.info : tokens.cardBorder,
          width: active ? 2 : 1,
        ),
      ),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: widget.onTap,
        onHover: (value) => setState(() => hovered = value),
        onFocusChange: (value) => setState(() => focused = value),
        hoverColor: tokens.hoverBackground,
        child: Column(
          children: [
            Expanded(child: SizedBox.expand(child: widget.image)),
            LayoutBuilder(
              builder: (context, bounds) {
                final large = bounds.maxWidth >= 460;
                final narrow = bounds.maxWidth < 300;
                return Padding(
                  padding: EdgeInsets.symmetric(
                    horizontal: large ? 20 : 12,
                    vertical: large ? 16 : 10,
                  ),
                  child: Row(
                    children: [
                      if (!narrow) ...[
                        Icon(icon, size: large ? 28 : 22, color: tokens.info),
                        const SizedBox(width: 10),
                      ],
                      Expanded(
                        child: Row(
                          children: [
                            Flexible(
                              child: Text(
                                widget.label,
                                maxLines: 2,
                                overflow: TextOverflow.ellipsis,
                                style: Theme.of(
                                  context,
                                ).textTheme.titleMedium?.copyWith(
                                  color: tokens.primaryText,
                                  fontSize: large ? 20 : 16,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                            ),
                            if (widget.query != null) ...[
                              const SizedBox(width: 8),
                              ReceivableCountBadge(
                                query: widget.query!,
                                count: total,
                                accent: tokens.info,
                                onAccent: tokens.onInfo,
                                emptyBackground: tokens.surfaceMuted,
                                emptyForeground: tokens.secondaryText,
                                border: tokens.cardBackground,
                              ),
                            ],
                          ],
                        ),
                      ),
                      const SizedBox(width: 6),
                      Icon(
                        Icons.arrow_forward,
                        size: large ? 26 : 20,
                        color: tokens.info,
                      ),
                    ],
                  ),
                );
              },
            ),
          ],
        ),
      ),
    );
  }
}
