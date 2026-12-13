import 'package:flutter/material.dart';

import '../../theme/web_theme_tokens.dart';
import 'settings_page_storage.dart';

class CardRegraOperacional extends StatefulWidget {
  const CardRegraOperacional({
    super.key,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.child,
    this.trailing,
  });

  final String title;
  final String subtitle;
  final IconData icon;
  final Widget child;
  final Widget? trailing;

  @override
  State<CardRegraOperacional> createState() => _CardRegraOperacionalState();
}

class _CardRegraOperacionalState extends State<CardRegraOperacional> {
  // Carrega os controles na primeira abertura e mantém edições ao recolher.
  bool _abertoAntes = false;

  @override
  Widget build(BuildContext context) {
    final tokens = WebThemeTokens.of(context);
    final shape = RoundedRectangleBorder(
      borderRadius: BorderRadius.circular(20),
      side: BorderSide(color: tokens.cardBorder),
    );
    return Material(
      color: tokens.cardBackground,
      shape: shape,
      clipBehavior: Clip.antiAlias,
      child: SettingsPageStorage(
        child: ExpansionTile(
          maintainState: true,
          onExpansionChanged: (aberto) {
            if (aberto && !_abertoAntes) setState(() => _abertoAntes = true);
          },
          shape: const Border(),
          collapsedShape: const Border(),
          tilePadding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
          childrenPadding: const EdgeInsets.fromLTRB(18, 0, 18, 18),
          expandedCrossAxisAlignment: CrossAxisAlignment.stretch,
          iconColor: tokens.info,
          collapsedIconColor: tokens.secondaryText,
          leading: Icon(widget.icon, color: tokens.info),
          title: Text(
            widget.title,
            style: Theme.of(context).textTheme.titleMedium?.copyWith(
              color: tokens.primaryText,
              fontWeight: FontWeight.w700,
            ),
          ),
          subtitle: Text(
            widget.subtitle,
            style: Theme.of(
              context,
            ).textTheme.bodySmall?.copyWith(color: tokens.secondaryText),
          ),
          children: [
            if (_abertoAntes) ...[
              Divider(color: tokens.cardBorder, height: 24),
              if (widget.trailing != null) ...[
                Align(alignment: Alignment.centerLeft, child: widget.trailing!),
                const SizedBox(height: 16),
              ],
              widget.child,
            ],
          ],
        ),
      ),
    );
  }
}
