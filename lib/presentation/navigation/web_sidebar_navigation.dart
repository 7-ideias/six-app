import 'package:sixpos/presentation/components/novo_acesso.dart';
import '../../data/models/permissao_colaborador.dart' show GrupoPermissao;
import '../../l10n/super_panel_texts.dart';
import 'package:flutter/material.dart';
import 'package:sixpos/l10n/six_i18n.dart';
import 'package:sixpos/presentation/components/sixoapp_brand_mark.dart';
import 'package:sixpos/presentation/theme/web_theme_tokens.dart';

import 'web_navigation_item.dart';
import '../components/onboarding_shortcuts.dart';
import 'web_navigation_registry.dart';

class WebSidebarNavigation extends StatelessWidget {
  const WebSidebarNavigation({
    super.key,
    required this.items,
    required this.activeDestination,
    required this.expanded,
    required this.expandedGroupIds,
    required this.onToggleGroup,
    required this.onDestinationSelected,
    required this.appVersion,
    this.isSuperUser = false,
    this.showAllModules = false,
    this.onToggleModules,
  });

  final List<WebNavigationItem> items;
  final WebNavigationDestination? activeDestination;
  final bool expanded;
  final Set<String> expandedGroupIds;
  final ValueChanged<String> onToggleGroup;
  final ValueChanged<WebNavigationDestination> onDestinationSelected;
  final String appVersion;
  final bool isSuperUser;
  final bool showAllModules;
  final VoidCallback? onToggleModules;

  static const double expandedWidth = 248;
  static const double collapsedWidth = 72;

  @override
  Widget build(BuildContext context) {
    final WebThemeTokens tokens = WebThemeTokens.of(context);
    final Color sidebarBackground = tokens.navigationBackground;
    final List<WebNavigationItem> mainItems = _mainNavigationItems(items);
    final WebNavigationItem? settingsItem = _settingsNavigationItem(items);

    return Material(
      color: sidebarBackground,
      child: Container(
        key: const Key('web-sidebar-container'),
        decoration: BoxDecoration(
          color: sidebarBackground,
          border: Border(right: BorderSide(color: tokens.sidebarBorder)),
        ),
        child: SafeArea(
          child: Column(
            children: <Widget>[
              _SidebarBrand(expanded: expanded),
              Expanded(
                child: SingleChildScrollView(
                  key: const Key('web-sidebar-main-scroll'),
                  padding: EdgeInsets.fromLTRB(10, expanded ? 8 : 6, 10, 12),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: <Widget>[
                      for (final WebNavigationItem item
                          in mainItems) ...<Widget>[
                        _SidebarItem(
                          item: item,
                          activeDestination: activeDestination,
                          expanded: expanded,
                          expandedGroupIds: expandedGroupIds,
                          onToggleGroup: onToggleGroup,
                          onDestinationSelected: onDestinationSelected,
                        ),
                        const SizedBox(height: 4),
                      ],
                    ],
                  ),
                ),
              ),
              if (onToggleModules != null)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                  child: expanded
                      ? TextButton.icon(onPressed: onToggleModules,
                          icon: Icon(showAllModules ? Icons.visibility_off_outlined : Icons.visibility_outlined),
                          label: Text(moduleToggleLabel(context, showAllModules), maxLines: 2, overflow: TextOverflow.ellipsis))
                      : IconButton(tooltip: moduleToggleLabel(context, showAllModules),
                          onPressed: onToggleModules, icon: Icon(showAllModules ? Icons.visibility_off_outlined : Icons.visibility_outlined)),
                ),
              _SidebarFooter(
                settingsItem: settingsItem,
                activeDestination: activeDestination,
                expanded: expanded,
                expandedGroupIds: expandedGroupIds,
                onToggleGroup: onToggleGroup,
                onDestinationSelected: onDestinationSelected,
                appVersion: appVersion,
                isSuperUser: isSuperUser,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _SidebarFooter extends StatelessWidget {
  const _SidebarFooter({
    required this.settingsItem,
    required this.activeDestination,
    required this.expanded,
    required this.expandedGroupIds,
    required this.onToggleGroup,
    required this.onDestinationSelected,
    required this.appVersion,
    required this.isSuperUser,
  });

  final WebNavigationItem? settingsItem;
  final WebNavigationDestination? activeDestination;
  final bool expanded;
  final Set<String> expandedGroupIds;
  final ValueChanged<String> onToggleGroup;
  final ValueChanged<WebNavigationDestination> onDestinationSelected;
  final String appVersion;
  final bool isSuperUser;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final WebThemeTokens tokens = WebThemeTokens.of(context);
    final bool brandedSidebar = _useBrandedSidebar(theme.colorScheme);
    final WebNavigationItem? item = settingsItem;
    final Color dividerColor =
        brandedSidebar
            ? theme.colorScheme.onPrimary.withValues(alpha: 0.14)
            : tokens.divider;

    return Padding(
      key: const Key('web-sidebar-footer'),
      padding: EdgeInsets.fromLTRB(10, expanded ? 2 : 4, 10, 8),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: <Widget>[
          Divider(height: 14, color: dividerColor),
          if (item != null) ...<Widget>[
            _SidebarItem(
              item: item,
              activeDestination: activeDestination,
              expanded: expanded,
              expandedGroupIds: expandedGroupIds,
              onToggleGroup: onToggleGroup,
              onDestinationSelected: onDestinationSelected,
            ),
            const SizedBox(height: 8),
          ],
          _SidebarVersionPill(
            expanded: expanded,
            appVersion: appVersion,
            isSuperUser: isSuperUser,
          ),
        ],
      ),
    );
  }
}

class _SidebarBrand extends StatelessWidget {
  const _SidebarBrand({required this.expanded});

  final bool expanded;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colorScheme = theme.colorScheme;
    final WebThemeTokens tokens = WebThemeTokens.of(context);
    final bool brandedSidebar = _useBrandedSidebar(colorScheme);
    final Color brandBackground =
        brandedSidebar
            ? colorScheme.onPrimary.withValues(alpha: 0.14)
            : Color.alphaBlend(
              colorScheme.primary.withValues(alpha: 0.10),
              tokens.surfaceMuted,
            );
    final Color badgeBorder =
        brandedSidebar
            ? colorScheme.onPrimary.withValues(alpha: 0.18)
            : tokens.selectedBorder;
    final Color titleColor =
        brandedSidebar ? colorScheme.onPrimary : tokens.primaryText;

    return SizedBox(
      height: 62,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12),
        child: LayoutBuilder(
          builder: (BuildContext context, BoxConstraints constraints) {
            final bool compact = constraints.maxWidth < 84;
            final double badgeSize = compact ? constraints.maxWidth : 40;
            final Widget badge = Container(
              width: badgeSize.clamp(0, 40),
              height: badgeSize.clamp(0, 40),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color: brandBackground,
                borderRadius: BorderRadius.circular(compact ? 10 : 12),
                border: Border.all(color: badgeBorder),
              ),
              child: SixoAppBrandMark(size: compact ? 24 : 29),
            );

            if (compact) {
              return Center(child: badge);
            }

            return Row(
              mainAxisAlignment:
                  expanded ? MainAxisAlignment.start : MainAxisAlignment.center,
              children: <Widget>[
                badge,
                if (expanded) ...<Widget>[
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'SixoApp',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleMedium?.copyWith(
                        color: titleColor,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                ],
              ],
            );
          },
        ),
      ),
    );
  }
}

class _SidebarItem extends StatelessWidget {
  const _SidebarItem({
    required this.item,
    required this.activeDestination,
    required this.expanded,
    required this.expandedGroupIds,
    required this.onToggleGroup,
    required this.onDestinationSelected,
  });

  final WebNavigationItem item;
  final WebNavigationDestination? activeDestination;
  final bool expanded;
  final Set<String> expandedGroupIds;
  final ValueChanged<String> onToggleGroup;
  final ValueChanged<WebNavigationDestination> onDestinationSelected;

  @override
  Widget build(BuildContext context) {
    if (!expanded) {
      return _CollapsedSidebarItem(
        item: item,
        activeDestination: activeDestination,
        onDestinationSelected: onDestinationSelected,
      );
    }

    final bool active = _containsActiveDestination(item, activeDestination);
    final bool groupExpanded = active || expandedGroupIds.contains(item.id);
    final String label = _navigationLabel(context, item);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: <Widget>[
        _SidebarTile(
          icon: item.icon,
          permissoes:
              item.hasChildren && groupExpanded
                  ? const []
                  : _permissoesDoItem(item),
          label: label,
          active: active && !item.hasChildren,
          groupActive: active && item.hasChildren,
          trailing:
              item.hasChildren
                  ? AnimatedRotation(
                    turns: groupExpanded ? 0.5 : 0,
                    duration: const Duration(milliseconds: 160),
                    child: const Icon(Icons.expand_more_rounded, size: 18),
                  )
                  : null,
          onTap: () {
            if (item.hasChildren) {
              onToggleGroup(item.id);
              if (!groupExpanded) {
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  if (context.mounted) _revealExpandedGroup(context);
                });
              }
              return;
            }

            final WebNavigationDestination? destination = item.destination;
            if (destination != null) {
              onDestinationSelected(destination);
            }
          },
        ),
        if (item.hasChildren)
          AnimatedSwitcher(
            duration: const Duration(milliseconds: 160),
            switchInCurve: Curves.easeOutCubic,
            switchOutCurve: Curves.easeInCubic,
            child:
                groupExpanded
                    ? Padding(
                      key: ValueKey<String>('${item.id}.expanded'),
                      padding: const EdgeInsets.only(left: 12, top: 4),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: <Widget>[
                          for (final WebNavigationItem child in item.children)
                            Padding(
                              padding: const EdgeInsets.only(bottom: 4),
                              child: _SidebarChildTile(
                                item: child,
                                active: _containsActiveDestination(
                                  child,
                                  activeDestination,
                                ),
                                onDestinationSelected: onDestinationSelected,
                              ),
                            ),
                        ],
                      ),
                    )
                    : const SizedBox.shrink(key: ValueKey<String>('collapsed')),
          ),
      ],
    );
  }

  void _revealExpandedGroup(BuildContext context) {
    final position = Scrollable.maybeOf(context)?.position;
    final group = context.findRenderObject();
    if (position == null ||
        !position.hasContentDimensions ||
        group is! RenderBox ||
        !group.hasSize)
      return;

    // A tall group opens at its heading so the first options stay in view.
    final fits = group.size.height <= position.viewportDimension;
    position.ensureVisible(
      group,
      alignmentPolicy:
          fits
              ? ScrollPositionAlignmentPolicy.keepVisibleAtEnd
              : ScrollPositionAlignmentPolicy.explicit,
      duration:
          MediaQuery.disableAnimationsOf(context)
              ? Duration.zero
              : const Duration(milliseconds: 200),
      curve: Curves.easeOutCubic,
    );
  }
}

class _CollapsedSidebarItem extends StatelessWidget {
  const _CollapsedSidebarItem({
    required this.item,
    required this.activeDestination,
    required this.onDestinationSelected,
  });

  final WebNavigationItem item;
  final WebNavigationDestination? activeDestination;
  final ValueChanged<WebNavigationDestination> onDestinationSelected;

  @override
  Widget build(BuildContext context) {
    final bool active = _containsActiveDestination(item, activeDestination);
    final String label = _navigationLabel(context, item);

    return Builder(
      builder:
          (BuildContext tileContext) => Tooltip(
            message: label,
            waitDuration: const Duration(milliseconds: 350),
            child: _SidebarIconButton(
              permissoes: _permissoesDoItem(item),
              icon: item.icon,
              active: active,
              onTap: () {
                if (item.hasChildren) {
                  _showChildrenMenu(tileContext);
                  return;
                }

                final WebNavigationDestination? destination = item.destination;
                if (destination != null) {
                  onDestinationSelected(destination);
                }
              },
            ),
          ),
    );
  }

  Future<void> _showChildrenMenu(BuildContext context) async {
    final RenderObject? renderObject = context.findRenderObject();
    if (renderObject is! RenderBox) return;
    final RenderObject? overlayObject =
        Navigator.of(context).overlay?.context.findRenderObject();
    if (overlayObject is! RenderBox) return;
    final WebThemeTokens tokens = WebThemeTokens.of(context);

    final Offset offset = renderObject.localToGlobal(Offset.zero);
    final Size size = renderObject.size;
    final WebNavigationItem? selected = await showMenu<WebNavigationItem>(
      context: context,
      color: tokens.menuBackground,
      position: RelativeRect.fromRect(
        Rect.fromLTWH(offset.dx + size.width + 6, offset.dy, 1, size.height),
        Offset.zero & overlayObject.size,
      ),
      items: <PopupMenuEntry<WebNavigationItem>>[
        for (final WebNavigationItem child in item.children)
          PopupMenuItem<WebNavigationItem>(
            value: child,
            child: _CollapsedChildMenuEntry(
              item: child,
              active: _containsActiveDestination(child, activeDestination),
            ),
          ),
      ],
    );

    if (!context.mounted) return;
    selected?.onActivate?.call();
    final WebNavigationDestination? destination = selected?.destination;
    if (destination != null) {
      onDestinationSelected(destination);
    }
  }
}

class _SidebarTile extends StatelessWidget {
  const _SidebarTile({
    required this.icon,
    required this.label,
    required this.active,
    required this.groupActive,
    required this.onTap,
    required this.permissoes,
    this.trailing,
  });

  final IconData icon;
  final String label;
  final bool active;
  final bool groupActive;
  final VoidCallback onTap;
  final List<PermissaoColaborador> permissoes;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colorScheme = theme.colorScheme;
    final WebThemeTokens tokens = WebThemeTokens.of(context);
    final bool brandedSidebar = _useBrandedSidebar(colorScheme);
    final bool highlighted = active || groupActive;
    final Color accent =
        brandedSidebar
            ? colorScheme.onPrimary
            : colorScheme.brightness == Brightness.dark
            ? tokens.info
            : colorScheme.primary;
    final Color foreground =
        brandedSidebar
            ? (highlighted
                ? accent
                : colorScheme.onPrimary.withValues(alpha: 0.82))
            : (highlighted ? accent : tokens.secondaryText);
    final Color tileBackground =
        brandedSidebar
            ? (active
                ? colorScheme.onPrimary.withValues(alpha: 0.16)
                : groupActive
                ? colorScheme.onPrimary.withValues(alpha: 0.10)
                : Colors.transparent)
            : (active
                ? tokens.selectedBackground
                : groupActive
                ? tokens.hoverBackground
                : Colors.transparent);
    final Color tileBorder =
        brandedSidebar
            ? (active
                ? colorScheme.onPrimary.withValues(alpha: 0.20)
                : Colors.transparent)
            : (active ? tokens.selectedBorder : Colors.transparent);
    final Color textColor =
        brandedSidebar
            ? (highlighted
                ? colorScheme.onPrimary
                : colorScheme.onPrimary.withValues(alpha: 0.82))
            : (highlighted ? tokens.primaryText : tokens.secondaryText);

    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        overlayColor: _sidebarOverlayColor(
          brandedSidebar: brandedSidebar,
          tokens: tokens,
        ),
        onTap: onTap,
        child: AnimatedContainer(
          key: ValueKey<String>('web-sidebar-tile-$label'),
          duration: const Duration(milliseconds: 160),
          height: 42,
          padding: const EdgeInsets.symmetric(horizontal: 10),
          decoration: BoxDecoration(
            color: tileBackground,
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: tileBorder),
          ),
          child: LayoutBuilder(
            builder: (BuildContext context, BoxConstraints constraints) {
              final bool compact = constraints.maxWidth < 120;

              if (compact) {
                return Stack(
                  alignment: Alignment.center,
                  children: <Widget>[
                    Icon(icon, size: 19, color: foreground),
                    Positioned(
                      left: 0,
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 160),
                        width: 3,
                        height: active ? 24 : 0,
                        decoration: BoxDecoration(
                          color: accent,
                          borderRadius: BorderRadius.circular(999),
                        ),
                      ),
                    ),
                  ],
                );
              }

              return Row(
                children: <Widget>[
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 160),
                    width: 3,
                    height: active ? 24 : 0,
                    decoration: BoxDecoration(
                      color: accent,
                      borderRadius: BorderRadius.circular(999),
                    ),
                  ),
                  const SizedBox(width: 9),
                  Icon(icon, size: 19, color: foreground),
                  const SizedBox(width: 10),
                  Expanded(
                    child: NovoAcesso.grupo(
                      permissoes,
                      child: Text(
                        label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.labelLarge?.copyWith(
                          color: textColor,
                          fontWeight:
                              highlighted ? FontWeight.w800 : FontWeight.w700,
                        ),
                      ),
                    ),
                  ),
                  if (trailing != null) ...<Widget>[
                    const SizedBox(width: 6),
                    IconTheme(
                      data: IconThemeData(color: foreground),
                      child: trailing!,
                    ),
                  ],
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _SidebarChildTile extends StatelessWidget {
  const _SidebarChildTile({
    required this.item,
    required this.active,
    required this.onDestinationSelected,
  });

  final WebNavigationItem item;
  final bool active;
  final ValueChanged<WebNavigationDestination> onDestinationSelected;

  @override
  Widget build(BuildContext context) {
    return _SidebarTile(
      icon: item.icon,
      permissoes: _permissoesDoItem(item),
      label: _navigationLabel(context, item),
      active: active,
      groupActive: false,
      onTap: () {
        item.onActivate?.call();
        final WebNavigationDestination? destination = item.destination;
        if (destination != null) {
          onDestinationSelected(destination);
        }
      },
    );
  }
}

class _SidebarIconButton extends StatelessWidget {
  const _SidebarIconButton({
    required this.icon,
    required this.permissoes,
    required this.active,
    required this.onTap,
  });

  final IconData icon;
  final List<PermissaoColaborador> permissoes;
  final bool active;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colorScheme = theme.colorScheme;
    final WebThemeTokens tokens = WebThemeTokens.of(context);
    final bool brandedSidebar = _useBrandedSidebar(colorScheme);
    final Color accent =
        brandedSidebar
            ? colorScheme.onPrimary
            : colorScheme.brightness == Brightness.dark
            ? tokens.info
            : colorScheme.primary;
    final Color buttonBackground =
        brandedSidebar
            ? colorScheme.onPrimary.withValues(alpha: 0.16)
            : tokens.selectedBackground;
    final Color buttonBorder =
        brandedSidebar
            ? colorScheme.onPrimary.withValues(alpha: 0.20)
            : tokens.selectedBorder;
    final Color iconColor =
        brandedSidebar
            ? colorScheme.onPrimary.withValues(alpha: 0.82)
            : tokens.secondaryText;

    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        overlayColor: _sidebarOverlayColor(
          brandedSidebar: brandedSidebar,
          tokens: tokens,
        ),
        onTap: onTap,
        child: AnimatedContainer(
          key: ValueKey<String>('web-sidebar-icon-${icon.codePoint}'),
          duration: const Duration(milliseconds: 160),
          height: 46,
          decoration: BoxDecoration(
            color: active ? buttonBackground : Colors.transparent,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(
              color: active ? buttonBorder : Colors.transparent,
            ),
          ),
          child: Stack(
            alignment: Alignment.center,
            children: <Widget>[
              NovoAcesso.grupo(
                permissoes,
                compacto: true,
                child: Icon(icon, size: 21, color: active ? accent : iconColor),
              ),
              Positioned(
                left: 4,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 160),
                  width: 3,
                  height: active ? 24 : 0,
                  decoration: BoxDecoration(
                    color: accent,
                    borderRadius: BorderRadius.circular(999),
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

class _CollapsedChildMenuEntry extends StatelessWidget {
  const _CollapsedChildMenuEntry({required this.item, required this.active});

  final WebNavigationItem item;
  final bool active;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colorScheme = theme.colorScheme;
    final WebThemeTokens tokens = WebThemeTokens.of(context);
    final Color accent =
        colorScheme.brightness == Brightness.dark
            ? tokens.info
            : colorScheme.primary;
    final Color foreground = tokens.secondaryText;
    final Color textColor = tokens.primaryText;

    return Container(
      decoration: BoxDecoration(
        color: active ? tokens.selectedBackground : Colors.transparent,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: active ? tokens.selectedBorder : Colors.transparent,
        ),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 8),
      child: Row(
        children: <Widget>[
          Icon(item.icon, size: 18, color: active ? accent : foreground),
          const SizedBox(width: 10),
          Expanded(
            child: NovoAcesso.grupo(
              _permissoesDoItem(item),
              child: Text(
                _navigationLabel(context, item),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.labelLarge?.copyWith(
                  color: active ? tokens.primaryText : textColor,
                  fontWeight: active ? FontWeight.w800 : FontWeight.w600,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _SidebarVersionPill extends StatelessWidget {
  const _SidebarVersionPill({
    required this.expanded,
    required this.appVersion,
    required this.isSuperUser,
  });

  final bool expanded;
  final String appVersion;
  final bool isSuperUser;

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final ColorScheme colorScheme = theme.colorScheme;
    final WebThemeTokens tokens = WebThemeTokens.of(context);
    final bool brandedSidebar = _useBrandedSidebar(colorScheme);
    final String label = _navigationText(
      context,
      'web.shell.version',
      'Versão',
    );
    final String versionText = 'v$appVersion';
    final Color foregroundColor =
        brandedSidebar
            ? colorScheme.onPrimary.withValues(alpha: 0.84)
            : tokens.mutedText;
    final Color superBackground =
        brandedSidebar ? const Color(0xFFD14A4A) : const Color(0xFFD84D4D);
    final Color superForeground = Colors.white;

    return Padding(
      padding: EdgeInsets.zero,
      child: Tooltip(
        message:
            isSuperUser ? '$label $versionText · SUPER' : '$label $versionText',
        child: LayoutBuilder(
          builder: (BuildContext context, BoxConstraints constraints) {
            final double minExpandedWidth = isSuperUser ? 150 : 96;
            final bool showExpandedContent =
                expanded && constraints.maxWidth >= minExpandedWidth;

            return Container(
              width: double.infinity,
              padding: EdgeInsets.symmetric(
                horizontal: showExpandedContent ? 12 : 0,
                vertical: 7,
              ),
              alignment: Alignment.center,
              decoration: BoxDecoration(
                color:
                    brandedSidebar
                        ? colorScheme.onPrimary.withValues(alpha: 0.10)
                        : tokens.surfaceMuted,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(
                  color:
                      brandedSidebar
                          ? colorScheme.onPrimary.withValues(alpha: 0.14)
                          : tokens.cardBorder,
                ),
              ),
              child:
                  showExpandedContent
                      ? Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        mainAxisSize: MainAxisSize.min,
                        children: <Widget>[
                          Flexible(
                            child: Text(
                              '$label $versionText',
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.labelMedium?.copyWith(
                                color: foregroundColor,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                          if (isSuperUser) ...<Widget>[
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 9,
                                vertical: 4,
                              ),
                              decoration: BoxDecoration(
                                color: superBackground,
                                borderRadius: BorderRadius.circular(999),
                              ),
                              child: Text(
                                'SUPER',
                                style: theme.textTheme.labelSmall?.copyWith(
                                  color: superForeground,
                                  fontWeight: FontWeight.w900,
                                  letterSpacing: 0,
                                ),
                              ),
                            ),
                          ],
                        ],
                      )
                      : Stack(
                        clipBehavior: Clip.none,
                        alignment: Alignment.center,
                        children: <Widget>[
                          Icon(
                            Icons.info_outline_rounded,
                            size: 18,
                            color: foregroundColor,
                          ),
                          if (isSuperUser)
                            Positioned(
                              top: -2,
                              right: 14,
                              child: Container(
                                width: 10,
                                height: 10,
                                decoration: BoxDecoration(
                                  color: superBackground,
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color:
                                        brandedSidebar
                                            ? colorScheme.primary
                                            : tokens.surfaceMuted,
                                    width: 1.2,
                                  ),
                                ),
                              ),
                            ),
                        ],
                      ),
            );
          },
        ),
      ),
    );
  }
}

List<PermissaoColaborador> _permissoesDoItem(WebNavigationItem item) {
  if (item.hasChildren) {
    return [for (final filho in item.children) ..._permissoesDoItem(filho)];
  }
  return switch (item.destination) {
    WebNavigationDestination.peopleSuppliers =>
      PermissaoColaborador.values
          .where((p) => p.grupo == GrupoPermissao.fornecedores)
          .toList(),
    WebNavigationDestination.operationsPurchases =>
      PermissaoColaborador.values
          .where((p) => p.grupo == GrupoPermissao.compras)
          .toList(),
    WebNavigationDestination.peopleCustomers => const [
      PermissaoColaborador.clientes,
      PermissaoColaborador.solicitarRevisao,
      PermissaoColaborador.aprovarRevisao,
    ],
    WebNavigationDestination.catalogProducts => const [
      PermissaoColaborador.produtos,
    ],
    WebNavigationDestination.catalogServices => const [
      PermissaoColaborador.servicos,
    ],
    WebNavigationDestination.catalogLabels => const [
      PermissaoColaborador.etiquetas,
    ],
    WebNavigationDestination.operationsSales => const [
      PermissaoColaborador.resumo,
    ],
    WebNavigationDestination.financialAgenda => const [PermissaoColaborador.financeiroEmpresa],
    WebNavigationDestination.personalAgenda => const [PermissaoColaborador.agendaPessoal],
    WebNavigationDestination.cash => const [PermissaoColaborador.receber, PermissaoColaborador.estornar],
    WebNavigationDestination.reports => const [PermissaoColaborador.relatorios],
    WebNavigationDestination.operationsPointOfSale => const [
      PermissaoColaborador.vendas,
    ],
    WebNavigationDestination.operationsTechnicalServices => const [
      PermissaoColaborador.assistencia,
    ],
    _ => const [],
  };
}

String _navigationLabel(BuildContext context, WebNavigationItem item) {
  if (item.destination == WebNavigationDestination.productIdeas) {
    return superPanelText(context, 'productIdeas');
  }
  if (item.destination == WebNavigationDestination.superPanel) {
    return superPanelText(context, 'title');
  }
  return _navigationText(context, item.labelKey, item.labelFallback);
}

String _navigationText(BuildContext context, String key, String fallback) {
  final String resolved = context.t(key);
  return resolved == key ? fallback : resolved;
}

List<WebNavigationItem> _mainNavigationItems(List<WebNavigationItem> items) {
  return <WebNavigationItem>[
    for (final WebNavigationItem item in items)
      if (item.id != WebNavigationIds.settings) item,
  ];
}

WebNavigationItem? _settingsNavigationItem(List<WebNavigationItem> items) {
  for (final WebNavigationItem item in items) {
    if (item.id == WebNavigationIds.settings) {
      return item;
    }
  }

  return null;
}

bool _containsActiveDestination(
  WebNavigationItem item,
  WebNavigationDestination? activeDestination,
) {
  if (activeDestination == null) return false;
  if (item.destination == activeDestination) return true;
  return item.children.any(
    (WebNavigationItem child) =>
        _containsActiveDestination(child, activeDestination),
  );
}

bool _useBrandedSidebar(ColorScheme colorScheme) {
  return colorScheme.brightness != Brightness.dark;
}

WidgetStateProperty<Color?> _sidebarOverlayColor({
  required bool brandedSidebar,
  required WebThemeTokens tokens,
}) {
  return WidgetStateProperty.resolveWith((Set<WidgetState> states) {
    if (states.contains(WidgetState.pressed)) {
      return brandedSidebar
          ? Colors.white.withValues(alpha: 0.12)
          : tokens.selectedBackground;
    }
    if (states.contains(WidgetState.hovered) ||
        states.contains(WidgetState.focused)) {
      return brandedSidebar
          ? Colors.white.withValues(alpha: 0.08)
          : tokens.hoverBackground;
    }
    return null;
  });
}
