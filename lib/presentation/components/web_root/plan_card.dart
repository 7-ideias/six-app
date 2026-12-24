import 'package:sixpos/l10n/six_i18n.dart';
import 'package:sixpos/design_system/helpers/six_theme_resolver.dart';
import 'package:sixpos/design_system/tokens/web_root_scheme.dart';
import 'package:sixpos/design_system/tokens/web_root_tokens.dart';
import 'package:sixpos/presentation/components/web_root/responsive_button.dart';
import 'package:sixpos/providers/theme_provider.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

class PlanData {
  const PlanData({
    required this.name,
    required this.price,
    required this.cadence,
    required this.pitch,
    required this.features,
    required this.cta,
    this.featured = false,
  });

  final String name;
  final String price;
  final String cadence;
  final String pitch;
  final List<String> features;
  final String cta;
  final bool featured;
}

// Card de plano da seção "Planos". O featured fica elevado (translateY -8 no
// desktop) e tem fundo ink + CTA accent. Os demais são brancos com borda.
//
// Stateful pra suportar hover no desktop: scale 1.02 + lift extra de 4px
// + sombra mais densa nos não-featured (featured já vem com a sombra forte).
class PlanCard extends StatefulWidget {
  const PlanCard({
    super.key,
    required this.plan,
    required this.isDesktop,
    this.onChoose,
    this.emphasizeFeatured = true,
  });

  final PlanData plan;
  final bool isDesktop;
  final VoidCallback? onChoose;

  /// Quando true (default), aplica o translateY(-8) no card featured do
  /// desktop. No mobile-perspective desligamos isso para não conflitar
  /// com o transform do PageView.
  final bool emphasizeFeatured;

  @override
  State<PlanCard> createState() => _PlanCardState();
}

class _PlanCardState extends State<PlanCard> {
  bool _hover = false;

  // Aliases pra reduzir verbosidade — todos os helpers continuam usando
  // os mesmos nomes sem se preocupar com widget.x.
  PlanData get plan => widget.plan;
  bool get isDesktop => widget.isDesktop;
  VoidCallback? get onChoose => widget.onChoose;
  bool get emphasizeFeatured => widget.emphasizeFeatured;

  @override
  Widget build(BuildContext context) {
    context.watch<ThemeProvider>();
    final scheme = WebRootScheme(isDark: SixThemeResolver().isDark);

    final featured = plan.featured;
    final bg = featured ? WebRootTokens.ink : scheme.cardBg;
    final radius = isDesktop
        ? WebRootTokens.radiusBig
        : 20.0; // mobile usa 20 no plan (CSS)

    // Base translateY: featured no desktop começa -8 (elevado no grid).
    final baseDy =
        (emphasizeFeatured && featured && isDesktop) ? -8.0 : 0.0;
    // Hover (só desktop): +4px de lift sobre o base.
    final hoverDy = (isDesktop && _hover) ? -4.0 : 0.0;
    // Hover scale: sutil pra não brigar com layout/grid.
    final hoverScale = (isDesktop && _hover) ? 1.02 : 1.0;

    // Hover sobe a sombra nos não-featured pra um nível "featured".
    final boxShadow = featured
        ? WebRootTokens.featuredPlanShadow
        : (isDesktop && _hover
            ? WebRootTokens.featuredPlanShadow
            : WebRootTokens.cardShadow);

    final card = AnimatedScale(
      duration: const Duration(milliseconds: 180),
      curve: Curves.easeOut,
      scale: hoverScale,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 180),
        curve: Curves.easeOut,
        transform: Matrix4.translationValues(0, baseDy + hoverDy, 0),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(radius),
          border: featured ? null : Border.all(color: scheme.border),
          boxShadow: boxShadow,
        ),
        padding: EdgeInsets.all(isDesktop ? 28 : 22),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: isDesktop ? MainAxisSize.max : MainAxisSize.min,
          children: [
            _header(featured, scheme),
            const SizedBox(height: 16),
            _price(featured, scheme),
            const SizedBox(height: 12),
            Text(
              plan.pitch,
              style: WebRootTokens.featureBody.copyWith(
                color: featured
                    ? const Color(0xBFFFFFFF) // 0.75
                    : scheme.textSoft,
                fontSize: isDesktop ? 14 : 13,
              ),
            ),
            const SizedBox(height: 20),
            Container(
              height: 1,
              color: featured ? const Color(0x1AFFFFFF) : scheme.border,
            ),
            const SizedBox(height: 20),
            ...plan.features.map((f) => _featureRow(f, featured, scheme)),
            if (isDesktop) const Spacer(),
            if (!isDesktop) const SizedBox(height: 20),
            _cta(featured),
          ],
        ),
      ),
    );

    // Hover só faz sentido no desktop (web). No mobile não envolve MouseRegion.
    if (!isDesktop) return card;

    return MouseRegion(
      cursor: SystemMouseCursors.basic,
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: card,
    );
  }

  Widget _header(bool featured, WebRootScheme scheme) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Expanded(
          child: Text(
            plan.name,
            style: WebRootTokens.planName.copyWith(
              color: featured ? WebRootTokens.accent : scheme.textPrimary,
            ),
          ),
        ),
        if (featured)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: WebRootTokens.accent,
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              context.t('interface.maisEscolhido', fallback: 'MAIS ESCOLHIDO'),
              style: TextStyle(
                fontFamily: WebRootTokens.fontFamily,
                fontFamilyFallback: WebRootTokens.fontFamilyFallback,
                fontSize: 10,
                fontWeight: FontWeight.w700,
                letterSpacing: 0.6,
                color: WebRootTokens.ink,
              ),
            ),
          ),
      ],
    );
  }

  Widget _price(bool featured, WebRootScheme scheme) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          plan.price,
          style: (isDesktop
                  ? WebRootTokens.planPriceDesktop
                  : WebRootTokens.planPriceMobile)
              .copyWith(color: featured ? Colors.white : scheme.textPrimary),
        ),
        const SizedBox(width: 8),
        Flexible(
          child: Text(
            plan.cadence,
            style: TextStyle(
              fontFamily: WebRootTokens.fontFamily,
              fontFamilyFallback: WebRootTokens.fontFamilyFallback,
              fontSize: 13,
              color: featured
                  ? const Color(0xA6FFFFFF)
                  : scheme.textMuted,
            ),
          ),
        ),
      ],
    );
  }

  Widget _featureRow(String text, bool featured, WebRootScheme scheme) {
    final checkColor =
        featured ? WebRootTokens.accent : WebRootTokens.success;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.only(top: 2),
            child: Icon(Icons.check, size: 16, color: checkColor),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              text,
              style: TextStyle(
                fontFamily: WebRootTokens.fontFamily,
                fontFamilyFallback: WebRootTokens.fontFamilyFallback,
                fontSize: isDesktop ? 14 : 13,
                height: 1.45,
                color: featured
                    ? const Color(0xEBFFFFFF) // 0.92
                    : scheme.textSoft,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _cta(bool featured) {
    if (featured) {
      // Accent solid CTA
      return _AccentCta(label: plan.cta, onPressed: onChoose);
    }
    return ResponsiveButton(
      label: plan.cta,
      onPressed: onChoose,
      variant: WebButtonVariant.secondary,
      size: WebButtonSize.md,
      expand: true,
      trailing: const Icon(Icons.arrow_forward, size: 16),
    );
  }
}

class _AccentCta extends StatefulWidget {
  const _AccentCta({required this.label, this.onPressed});
  final String label;
  final VoidCallback? onPressed;

  @override
  State<_AccentCta> createState() => _AccentCtaState();
}

class _AccentCtaState extends State<_AccentCta> {
  bool _hover = false;
  @override
  Widget build(BuildContext context) {
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      onEnter: (_) => setState(() => _hover = true),
      onExit: (_) => setState(() => _hover = false),
      child: GestureDetector(
        onTap: widget.onPressed,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 120),
          height: 52,
          decoration: BoxDecoration(
            color: _hover
                ? const Color(0xFFE69423)
                : WebRootTokens.accent,
            borderRadius: BorderRadius.circular(WebRootTokens.radiusBtn),
          ),
          padding: const EdgeInsets.symmetric(horizontal: 22),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                widget.label,
                style: WebRootTokens.buttonMd
                    .copyWith(color: WebRootTokens.ink),
              ),
              const SizedBox(width: 8),
              const Icon(Icons.arrow_forward,
                  size: 16, color: WebRootTokens.ink),
            ],
          ),
        ),
      ),
    );
  }
}
