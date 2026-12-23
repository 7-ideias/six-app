part of '../frente_caixa_cards.dart';

class _AcaoCaixaMobile extends StatelessWidget {
  const _AcaoCaixaMobile({
    required this.id,
    required this.height,
    required this.label,
    required this.image,
    required this.total,
    required this.onTap,
  });

  final VendasMobileCardPreferencia id;
  final double height;
  final String label;
  final Widget image;
  final int? total;
  final VoidCallback onTap;

  IconData get icon => switch (id) {
    VendasMobileCardPreferencia.novaVenda => Icons.shopping_cart_outlined,
    VendasMobileCardPreferencia.novaAssistencia => Icons.build_outlined,
    VendasMobileCardPreferencia.vendasAReceber => Icons.receipt_long_outlined,
    VendasMobileCardPreferencia.assistenciasAReceber => Icons.assignment_outlined,
    VendasMobileCardPreferencia.consultarVendas => Icons.search,
  };

  @override
  Widget build(BuildContext context) {
    final colors = context.sixMobileColors;
    final count = total;
    final textTheme = Theme.of(context).textTheme;
    final lineHeight = MediaQuery.textScalerOf(context).scale(15) * 1.2;
    return SizedBox(
      height: height,
      child: Card(
        margin: EdgeInsets.zero,
        color: colors.surface,
        elevation: 2,
        shadowColor: colors.navigationShadow,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
          side: BorderSide(color: colors.border),
        ),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: Column(
            children: [
              Expanded(
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    image,
                    if (count != null)
                      PositionedDirectional(
                        end: 8,
                        top: 8,
                        child: Container(
                          alignment: Alignment.center,
                          constraints: const BoxConstraints(
                            minWidth: 30,
                            minHeight: 30,
                          ),
                          padding: const EdgeInsets.symmetric(horizontal: 7),
                          decoration: ShapeDecoration(
                            color: count > 0 ? colors.accent : colors.surfaceElevated,
                            shape: StadiumBorder(
                              side: BorderSide(color: colors.surface, width: 1.5),
                            ),
                          ),
                          child: Text(
                            context.watch<LocaleSettingsProvider>().formatInteger(count),
                            style: textTheme.labelLarge?.copyWith(
                              fontWeight: FontWeight.w800,
                              color: count > 0 ? colors.onAccent : colors.titleText,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 10),
                child: ConstrainedBox(
                  constraints: BoxConstraints(minHeight: lineHeight * 2),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(icon, color: colors.accent, size: 22),
                      const SizedBox(width: 6),
                      Flexible(
                        child: Text(
                          label,
                          maxLines: 3,
                          overflow: TextOverflow.ellipsis,
                          style: textTheme.titleSmall?.copyWith(
                            color: colors.titleText,
                            fontSize: 15,
                            height: 1.2,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
