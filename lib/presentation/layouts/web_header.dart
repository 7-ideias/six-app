import 'package:flutter/material.dart';
import 'package:sixpos/l10n/six_i18n.dart';
import 'package:sixpos/presentation/theme/web_theme_tokens.dart';

class WebHeader extends StatelessWidget {
  const WebHeader({
    super.key,
    required this.title,
    required this.sidebarExpanded,
    required this.workspaceWidth,
    required this.onToggleSidebar,
    this.currentCommerceName,
    this.commerceSelector,
    this.actions = const <Widget>[],
  });

  final String title;
  final bool sidebarExpanded;
  final double workspaceWidth;
  final VoidCallback onToggleSidebar;
  final String? currentCommerceName;
  final Widget? commerceSelector;
  final List<Widget> actions;

  static const double height = 56;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final WebThemeTokens tokens = WebThemeTokens.of(context);

    return Container(
      key: const Key('web-header-container'),
      height: height,
      padding: const EdgeInsets.symmetric(horizontal: 16),
      decoration: BoxDecoration(
        color: tokens.headerBackground,
        border: Border(bottom: BorderSide(color: tokens.headerBorder)),
      ),
      child: LayoutBuilder(
        builder: (BuildContext context, BoxConstraints constraints) {
          final bool compact = constraints.maxWidth < 900;
          final String commerceName = currentCommerceName?.trim() ?? '';
          final bool showCommerceContext = !compact && (commerceName.isNotEmpty || commerceSelector != null);

          final leading = Row(
            children: <Widget>[
              IconButton(
                style: IconButton.styleFrom(
                  foregroundColor: tokens.secondaryText,
                  hoverColor: tokens.hoverBackground,
                  focusColor: tokens.hoverBackground,
                  highlightColor: tokens.selectedBackground,
                ),
                tooltip: _headerText(
                  context,
                  sidebarExpanded
                      ? 'web.shell.collapseSidebar'
                      : 'web.shell.expandSidebar',
                  sidebarExpanded ? 'Recolher navegação' : 'Expandir navegação',
                ),
                onPressed: onToggleSidebar,
                icon: Icon(
                  sidebarExpanded
                      ? Icons.menu_open_rounded
                      : Icons.menu_rounded,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleMedium?.copyWith(
                    color: tokens.primaryText,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
            ],
          );

          return Row(
            children: <Widget>[
              if (showCommerceContext) ...<Widget>[
                // The workspace includes the animated sidebar to the left.
                SizedBox(
                  width: constraints.maxWidth + 16 - workspaceWidth / 2 -
                      _CommerceContextPill.maxWidth / 2,
                  child: leading,
                ),
                SizedBox(
                  width: _CommerceContextPill.maxWidth,
                  child: Center(
                    child: commerceSelector ?? _CommerceContextPill(currentCommerceName: commerceName),
                  ),
                ),
                const Spacer(),
              ] else
                Expanded(child: leading),
              for (int index = 0; index < actions.length; index++)
                Padding(
                  padding: EdgeInsets.only(left: index == 0 ? 16 : 8),
                  child: actions[index],
                ),
            ],
          );
        },
      ),
    );
  }
}

class _CommerceContextPill extends StatelessWidget {
  const _CommerceContextPill({required this.currentCommerceName});

  static const double maxWidth = 260;
  final String currentCommerceName;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final WebThemeTokens tokens = WebThemeTokens.of(context);

    return Container(
      key: const Key('web-header-commerce'),
      constraints: const BoxConstraints(maxWidth: maxWidth),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: tokens.surfaceMuted,
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: tokens.cardBorder),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(
            Icons.storefront_outlined,
            size: 16,
            color: tokens.secondaryText,
          ),
          const SizedBox(width: 8),
          Flexible(
            child: Text(
              currentCommerceName,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.labelMedium?.copyWith(
                color: tokens.primaryText,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

String _headerText(BuildContext context, String key, String fallback) {
  final String resolved = context.t(key);
  return resolved == key ? fallback : resolved;
}
