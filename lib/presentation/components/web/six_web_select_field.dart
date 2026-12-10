import 'package:flutter/material.dart';

import '../../theme/web_theme_tokens.dart';

class SixWebSelectField extends StatefulWidget {
  const SixWebSelectField({
    super.key,
    required this.label,
    required this.value,
    required this.items,
    required this.onSelected,
    this.icon,
    this.leadingBuilder,
    this.displayValue,
    this.itemLabel,
    this.itemEnabled,
    this.beforeOpen,
    this.addLabel,
    this.onAdd,
    this.editLabel,
    this.onEdit,
    this.width,
    this.tooltip,
    this.enabled = true,
    this.showInlineLabel = true,
    this.compact = false,
  });

  final String label;
  final String value;
  final List<String> items;
  final ValueChanged<String> onSelected;
  final IconData? icon;
  final Widget Function(String value, bool selected)? leadingBuilder;
  final String? displayValue;
  final Future<bool> Function()? beforeOpen;
  final bool Function(String value)? itemEnabled;
  final String Function(String value)? itemLabel;
  final String? addLabel;
  final VoidCallback? onAdd;
  final String? editLabel;
  final ValueChanged<String>? onEdit;
  final double? width;
  final String? tooltip;
  final bool enabled;
  final bool showInlineLabel;
  final bool compact;

  @override
  State<SixWebSelectField> createState() => _SixWebSelectFieldState();
}

class _SixWebSelectFieldState extends State<SixWebSelectField> {
  static final Object _addAction = Object();

  bool _hovered = false;
  bool _open = false;

  Future<void> _openMenu() async {
    final canEdit = widget.onEdit != null && widget.editLabel != null;
    final canAdd = widget.onAdd != null && widget.addLabel != null;
    if (!widget.enabled || (widget.items.isEmpty && !canAdd)) return;

    if (_open) return;
    final beforeOpen = widget.beforeOpen;
    if (beforeOpen != null) {
      _open = true;
      try {
        if (!await beforeOpen() || !mounted) return;
        await WidgetsBinding.instance.endOfFrame;
        if (!mounted) return;
      } finally {
        _open = false;
      }
    }

    final WebThemeTokens tokens = WebThemeTokens.of(context);
    final bool dark = Theme.of(context).brightness == Brightness.dark;

    final RenderBox? fieldBox = context.findRenderObject() as RenderBox?;
    final RenderBox? overlayBox =
        Overlay.of(context).context.findRenderObject() as RenderBox?;
    if (fieldBox == null || overlayBox == null) return;

    final Offset fieldOffset = fieldBox.localToGlobal(
      Offset.zero,
      ancestor: overlayBox,
    );
    final Size fieldSize = fieldBox.size;
    final RelativeRect position = RelativeRect.fromLTRB(
      fieldOffset.dx,
      fieldOffset.dy + fieldSize.height + 6,
      overlayBox.size.width - fieldOffset.dx - fieldSize.width,
      0,
    );

    setState(() => _open = true);
    final Object? selected = await showMenu<Object>(
      context: context,
      position: position,
      color: dark ? tokens.surfaceElevated : tokens.menuBackground,
      elevation: 10,
      constraints: BoxConstraints(
        minWidth: fieldSize.width,
        maxWidth: fieldSize.width,
      ),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: tokens.cardBorder),
      ),
      items: <PopupMenuEntry<Object>>[
          ...widget.items.map((String item) {
            final bool selected = item == widget.value;
            final ThemeData theme = Theme.of(context);

            return PopupMenuItem<String>(
              value: item,
              enabled: widget.itemEnabled?.call(item) ?? true,
              height: widget.compact ? 38 : 50,
              padding: widget.compact ? const EdgeInsets.symmetric(horizontal: 4) : const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              child: Container(
                padding: widget.compact ? const EdgeInsets.symmetric(horizontal: 6, vertical: 3) : const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 9,
                ),
                decoration: BoxDecoration(
                  color:
                      selected ? tokens.selectedBackground : Colors.transparent,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color:
                        selected ? tokens.selectedBorder : Colors.transparent,
                  ),
                ),
                child: Row(
                  children: [
                    widget.leadingBuilder?.call(item, selected) ??
                        Icon(
                          selected
                              ? Icons.check_circle_rounded
                              : Icons.circle_outlined,
                          size: 18,
                          color: selected ? tokens.info : tokens.mutedText,
                        ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        widget.itemLabel?.call(item) ?? item,
                        maxLines: widget.compact ? 1 : null,
                        overflow: widget.compact ? TextOverflow.ellipsis : null,
                        style: theme.textTheme.bodyMedium?.copyWith(
                          color: tokens.primaryText,
                          fontWeight:
                              selected ? FontWeight.w800 : FontWeight.w600,
                          height: 1.2,
                        ),
                      ),
                    ),
                    if (canEdit)
                      Builder(builder: (menuContext) => IconButton(
                        tooltip: '${widget.editLabel} · ${widget.itemLabel?.call(item) ?? item}',
                        icon: const Icon(Icons.edit_outlined, size: 18),
                        onPressed: () => Navigator.of(menuContext).pop((edit: item)),
                      )),
                  ],
                ),
              ),
            );
          }),
          if (canAdd && widget.items.isNotEmpty) const PopupMenuDivider(),
          if (canAdd) ...[
            PopupMenuItem<Object>(
              value: _addAction,
              child: Row(children: [
                Icon(Icons.add_rounded, size: 18, color: tokens.info),
                const SizedBox(width: 10),
                Expanded(child: Text(widget.addLabel!)),
              ]),
            ),
          ],
      ],
    );

    if (!mounted) return;
    setState(() => _open = false);
    if (selected case (edit: final String id)) {
      widget.onEdit?.call(id);
    } else if (identical(selected, _addAction)) {
      widget.onAdd?.call();
    } else if (selected is String && selected != widget.value) {
      widget.onSelected(selected);
    }
  }

  @override
  Widget build(BuildContext context) {
    final ThemeData theme = Theme.of(context);
    final WebThemeTokens tokens = WebThemeTokens.of(context);
    final bool dark = theme.brightness == Brightness.dark;
    final bool active = widget.enabled && (_hovered || _open);

    final Widget field = Semantics(
      button: true,
      enabled: widget.enabled,
      label: widget.label,
      value: widget.displayValue ?? widget.itemLabel?.call(widget.value) ?? widget.value,
      child: AnimatedOpacity(
        duration: WebThemeTokens.transitionDuration,
        curve: WebThemeTokens.transitionCurve,
        opacity: widget.enabled ? 1 : 0.55,
        child: MouseRegion(
          onEnter: (_) => setState(() => _hovered = true),
          onExit: (_) => setState(() => _hovered = false),
          child: Material(
            color: Colors.transparent,
            child: InkWell(
              borderRadius: BorderRadius.circular(18),
              onTap: widget.enabled ? _openMenu : null,
              child: Tooltip(
                message: widget.tooltip ?? '${widget.label}: ${widget.displayValue ?? widget.itemLabel?.call(widget.value) ?? widget.value}',
                waitDuration: const Duration(milliseconds: 450),
                child: AnimatedContainer(
                  duration: WebThemeTokens.transitionDuration,
                  curve: WebThemeTokens.transitionCurve,
                  constraints: BoxConstraints(
                    minHeight: widget.compact ? 36 : widget.showInlineLabel ? 64 : 52,
                  ),
                  padding: widget.compact ? const EdgeInsets.symmetric(horizontal: 9, vertical: 3) : const EdgeInsets.fromLTRB(14, 11, 12, 11),
                  decoration: BoxDecoration(
                    color:
                        active
                            ? (dark
                                ? tokens.surfaceElevated
                                : tokens.surfaceMuted)
                            : (dark
                                ? tokens.surfaceElevated.withValues(alpha: 0.92)
                                : tokens.inputBackground),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: active ? tokens.selectedBorder : tokens.cardBorder,
                      width: active ? 1.4 : 1,
                    ),
                    boxShadow:
                        active
                            ? <BoxShadow>[
                              BoxShadow(
                                color: tokens.info.withValues(
                                  alpha: dark ? 0.14 : 0.10,
                                ),
                                blurRadius: dark ? 20 : 16,
                                offset: const Offset(0, 8),
                              ),
                            ]
                            : null,
                  ),
                  child: Row(
                    children: <Widget>[
                      if (widget.leadingBuilder != null ||
                          widget.icon != null) ...<Widget>[
                        widget.leadingBuilder?.call(widget.value, false) ??
                            Icon(
                              widget.icon,
                              size: 18,
                              color:
                                  active ? tokens.info : tokens.secondaryText,
                            ),
                        const SizedBox(width: 10),
                      ],
                      Expanded(
                        child: Column(
                          mainAxisSize: widget.compact ? MainAxisSize.min : MainAxisSize.max,
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: <Widget>[
                            if (widget.showInlineLabel) ...[
                              Text(
                                widget.label,
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                                style: theme.textTheme.labelMedium?.copyWith(
                                  color: tokens.secondaryText,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              const SizedBox(height: 4),
                            ],
                            Text(
                              widget.displayValue ?? widget.itemLabel?.call(widget.value) ?? widget.value,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.bodyLarge?.copyWith(
                                color: tokens.primaryText,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(width: 10),
                      AnimatedRotation(
                        turns: _open ? 0.5 : 0,
                        duration: WebThemeTokens.transitionDuration,
                        curve: WebThemeTokens.transitionCurve,
                        child: Icon(
                          Icons.keyboard_arrow_down_rounded,
                          color: active ? tokens.info : tokens.secondaryText,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );

    if (widget.width == null) {
      return field;
    }
    return SizedBox(width: widget.width, child: field);
  }
}
