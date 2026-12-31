import 'package:flutter/material.dart';

import '../../design_system/helpers/six_color_contrast.dart';

enum _Action { copy, delete }

class SupportMessageBubble extends StatelessWidget {
  const SupportMessageBubble({
    super.key,
    required this.mine,
    required this.read,
    required this.time,
    required this.text,
    required this.sender,
    required this.images,
    required this.background,
    required this.foreground,
    required this.muted,
    required this.accent,
    required this.deletedLabel,
    required this.copyLabel,
    required this.deleteLabel,
    required this.onCopy,
    required this.onDelete,
    this.selectable = false,
  });
  final bool mine, read, selectable;
  final String time, deletedLabel, copyLabel, deleteLabel;
  final String? sender, text;
  final List<Widget> images;
  final Color background, foreground, muted, accent;
  final VoidCallback? onCopy, onDelete;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final secondary = SixColorContrast.ensureForeground(muted, background);
    final highlight = SixColorContrast.ensureForeground(accent, background);
    final style = theme.textTheme.bodyMedium?.copyWith(
      color: SixColorContrast.ensureForeground(foreground, background),
      height: 1.38,
    );
    final actions = text != null && (onCopy != null || onDelete != null);
    final receipt = Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          time,
          style: theme.textTheme.labelSmall?.copyWith(color: secondary),
        ),
        if (mine) ...[
          const SizedBox(width: 4),
          Icon(
            read ? Icons.done_all_rounded : Icons.done_rounded,
            size: 16,
            color: read ? highlight : secondary,
          ),
        ],
        if (actions)
          Icon(Icons.keyboard_arrow_down_rounded, size: 18, color: secondary),
      ],
    );
    return LayoutBuilder(
      builder:
          (context, box) => Align(
            heightFactor: 1,
            alignment: mine ? Alignment.centerRight : Alignment.centerLeft,
            child: Container(
              constraints: BoxConstraints(
                maxWidth: (box.maxWidth * .88).clamp(0.0, 540.0).toDouble(),
              ),
              margin: const EdgeInsets.only(bottom: 7),
              padding: EdgeInsets.fromLTRB(13, 8, actions ? 6 : 12, 8),
              decoration: BoxDecoration(
                color: background,
                borderRadius: BorderRadius.only(
                  topLeft: const Radius.circular(18),
                  topRight: const Radius.circular(18),
                  bottomLeft: Radius.circular(mine ? 18 : 4),
                  bottomRight: Radius.circular(mine ? 4 : 18),
                ),
                boxShadow: [
                  BoxShadow(
                    color: theme.shadowColor.withValues(alpha: .08),
                    blurRadius: 3,
                    offset: const Offset(0, 1),
                  ),
                ],
              ),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (sender != null)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 3),
                      child: Text(
                        sender!,
                        style: theme.textTheme.labelMedium?.copyWith(
                          color: highlight,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                    ),
                  for (final image in images)
                    Padding(
                      padding: const EdgeInsets.only(bottom: 5),
                      child: image,
                    ),
                  Wrap(
                    spacing: 10,
                    alignment: WrapAlignment.end,
                    crossAxisAlignment: WrapCrossAlignment.center,
                    children: [
                      if (text != null)
                        if (selectable)
                          SelectableText(text!, style: style)
                        else
                          GestureDetector(
                            onLongPress: onCopy,
                            child: Text(text!, style: style),
                          )
                      else if (images.isEmpty)
                        Text(
                          deletedLabel,
                          style: theme.textTheme.bodySmall?.copyWith(
                            fontStyle: FontStyle.italic,
                            color: secondary,
                          ),
                        ),
                      if (actions)
                        PopupMenuButton<_Action>(
                          tooltip:
                              MaterialLocalizations.of(
                                context,
                              ).moreButtonTooltip,
                          onSelected:
                              (action) =>
                                  action == _Action.copy
                                      ? onCopy?.call()
                                      : onDelete?.call(),
                          itemBuilder:
                              (_) => [
                                if (onCopy != null)
                                  PopupMenuItem(
                                    value: _Action.copy,
                                    child: Text(copyLabel),
                                  ),
                                if (onDelete != null)
                                  PopupMenuItem(
                                    value: _Action.delete,
                                    child: Text(deleteLabel),
                                  ),
                              ],
                          child: SizedBox(height: 32, child: receipt),
                        )
                      else
                        receipt,
                    ],
                  ),
                ],
              ),
            ),
          ),
    );
  }
}
