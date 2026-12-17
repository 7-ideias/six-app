import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import '../../../design_system/themes/six_mobile_color_scheme.dart';
import '../novo_acesso.dart';
import '../six_cached_network_image.dart';
import '../six_visual_asset_shimmer.dart';
import 'six_imagem_canetinha.dart';

/// Mobile-only composition: neutral illustrated actions with the whole card tappable.
class SixMobileActionCard extends StatelessWidget {
  const SixMobileActionCard({
    super.key,
    required this.id,
    required this.title,
    required this.onTap,
    this.url,
    this.horizontal = false,
    this.subtitle,
    this.fallbackIcon,
    this.assetContorno,
    this.assetAcento,
    this.fullCard = true,
    this.permissao,
  });
  final String id;
  final String title;
  final VoidCallback? onTap;
  final IconData? fallbackIcon;
  final String? url, subtitle, assetContorno, assetAcento;
  final bool horizontal, fullCard;
  final PermissaoColaborador? permissao;

  @override
  Widget build(BuildContext context) {
    final colors = context.sixMobileColors;
    final enabled = onTap != null;
    final fallback = ColoredBox(
      color: const Color(0xFF25282C),
      child:
          assetContorno == null
              ? (fallbackIcon == null
                  ? null
                  : Center(child: Icon(fallbackIcon, size: 64, color: Colors.white70)))
              : Center(
                child: SixImagemCanetinha(
                  assetContorno: assetContorno!,
                  assetAcento: assetAcento!,
                  largura: 72,
                  altura: 72,
                  fit: BoxFit.contain,
                  corContorno: Colors.white70,
                  corAcento: Colors.white70,
                ),
              ),
    );
    final illustration =
        url == null || kIsWeb
            ? fallback
            : SixCachedNetworkImage(
              key: ValueKey<String>('$id-$url'),
              imageUrl: url!,
              fit: fullCard ? BoxFit.cover : BoxFit.contain,
              alignment:
                  horizontal ? const Alignment(0, -0.35) : Alignment.topCenter,
              placeholder: const SixVisualAssetShimmer(borderRadius: 0),
              errorBuilder: (_, __, ___) => fallback,
            );
    return Semantics(
      button: true,
      enabled: enabled,
      label: subtitle == null ? title : '$title. $subtitle',
      child: Opacity(
        opacity: enabled ? 1 : 0.55,
        child: Material(
          key: ValueKey<String>(id),
          color: const Color(0xFF202327),
          borderRadius: BorderRadius.circular(18),
          clipBehavior: Clip.antiAlias,
          child: Stack(
            fit: StackFit.expand,
            children: <Widget>[
              ExcludeSemantics(
                child:
                    horizontal
                        ? Row(
                          children: <Widget>[
                            const Spacer(flex: 4),
                            Expanded(
                              flex: 6,
                              child: SizedBox.expand(child: illustration),
                            ),
                          ],
                        )
                        : illustration,
              ),
              DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin:
                        horizontal ? Alignment.centerLeft : Alignment.topCenter,
                    end:
                        horizontal
                            ? Alignment.centerRight
                            : Alignment.bottomCenter,
                    colors:
                        horizontal
                            ? const <Color>[
                              Color(0xFF202327),
                              Color(0xF2202327),
                              Color(0x00202327),
                            ]
                            : const <Color>[
                              Colors.transparent,
                              Color(0x08000000),
                              Color(0xE6000000),
                            ],
                    stops:
                        horizontal
                            ? const <double>[0, .40, .85]
                            : const <double>[0, .45, 1],
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(16),
                child: Align(
                  alignment:
                      horizontal ? Alignment.centerLeft : Alignment.bottomLeft,
                  child: FractionallySizedBox(
                    widthFactor: horizontal ? .66 : 1,
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: <Widget>[
                        NovoAcesso(
                          permissao,
                          child: Text(
                            title,
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                              height: 1.12,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ),
                        if (subtitle != null) ...<Widget>[
                          const SizedBox(height: 6),
                          Text(
                            subtitle!,
                            style: const TextStyle(
                              color: Colors.white70,
                              fontSize: 12,
                              height: 1.3,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                ),
              ),
              // Ink above image keeps press feedback visible on the entire card.
              Positioned.fill(
                child: Material(
                  color: Colors.transparent,
                  child: InkWell(
                    onTap: enabled ? onTap : null,
                    splashColor: colors.titleText.withValues(alpha: .10),
                    highlightColor: Colors.white.withValues(alpha: .08),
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
