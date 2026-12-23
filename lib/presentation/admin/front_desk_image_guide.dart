import 'package:flutter/material.dart';

import '../../data/models/admin_visual_assets_models.dart';
import '../theme/web_theme_tokens.dart';

extension FrontDeskImageSlot on AdminVisualAssetSlotPanel {
  bool get isFrontDeskImage =>
      slot.startsWith('PDV_FRENTE_WEB_') ||
      slot.startsWith('PDV_FRENTE_MOBILE_');
}

class FrontDeskImageGuide extends StatelessWidget {
  const FrontDeskImageGuide({super.key, required this.slot});

  final AdminVisualAssetSlotPanel slot;

  @override
  Widget build(BuildContext context) {
    final width = slot.recommendedWidth;
    final height = slot.recommendedHeight;
    if (width <= 0 || height <= 0) return const SizedBox.shrink();
    final divisor = width.gcd(height);
    final ratio = '${width ~/ divisor}:${height ~/ divisor}';
    final mobile = slot.platform == 'MOBILE';
    final hint = switch (Localizations.localeOf(context).languageCode) {
      'en' =>
        mobile
            ? 'Keep the subject centered. Leave the top corners clear for the drag handle and counter.'
            : 'Keep the subject centered. The edges may be cropped on different screens.',
      'es' =>
        mobile
            ? 'Centra el motivo principal. Deja libres las esquinas superiores para el control de arrastre y el contador.'
            : 'Centra el motivo principal. Los bordes pueden recortarse según la pantalla.',
      _ =>
        mobile
            ? 'Centralize o assunto principal. Deixe os cantos superiores livres para a alça e o contador.'
            : 'Centralize o assunto principal. As bordas podem ser cortadas conforme a tela.',
    };
    final tokens = WebThemeTokens.of(context);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          '${slot.platform} · $width × $height px · $ratio',
          style: Theme.of(context).textTheme.labelLarge?.copyWith(
            color: tokens.primaryText,
            fontWeight: FontWeight.w700,
          ),
        ),
        const SizedBox(height: 4),
        Text(
          hint,
          style: Theme.of(
            context,
          ).textTheme.bodySmall?.copyWith(color: tokens.secondaryText),
        ),
      ],
    );
  }
}
