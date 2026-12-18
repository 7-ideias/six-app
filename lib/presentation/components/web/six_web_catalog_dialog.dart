import 'package:flutter/material.dart';
import 'package:sixpos/l10n/six_i18n.dart';
import '../../theme/web_theme_tokens.dart';

class SixWebCatalogDialog extends StatelessWidget {
  const SixWebCatalogDialog({
    super.key,
    required this.title,
    this.icon,
    this.content,
    this.actions = const [],
    this.scrollable = true,
    this.width = 560,
    this.accent,
  });

  final Widget title;
  final Widget? icon;
  final Widget? content;
  final List<Widget> actions;
  final bool scrollable;
  final double width;
  final Color? accent;

  @override
  Widget build(BuildContext context) {
    final colors = WebThemeTokens.of(context);
    final theme = Theme.of(context);
    final tone = accent ?? colors.info;
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(12),
      borderSide: BorderSide(color: colors.cardBorder),
    );
    final body = Padding(
      padding: const EdgeInsets.all(20),
      child: content,
    );
    return Dialog(
      insetPadding: EdgeInsets.zero,
      backgroundColor: colors.surfaceElevated,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(22),
        side: BorderSide(color: colors.cardBorder),
      ),
      child: Theme(
        data: theme.copyWith(
          inputDecorationTheme: theme.inputDecorationTheme.copyWith(
            filled: true,
            fillColor: colors.inputBackground,
            enabledBorder: border,
            focusedBorder: border.copyWith(borderSide: BorderSide(color: colors.info, width: 2)),
            labelStyle: TextStyle(color: colors.secondaryText),
            hintStyle: TextStyle(color: colors.mutedText),
          ),
        ),
        child: SizedBox(
          width: width,
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
            Container(height: 3, color: tone),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 12, 16),
              child: Row(children: [
                TweenAnimationBuilder<double>(
                  tween: Tween(begin: .88, end: 1),
                  duration: MediaQuery.disableAnimationsOf(context)
                      ? Duration.zero : const Duration(milliseconds: 240),
                  builder: (_, scale, child) => Transform.scale(scale: scale, child: child),
                  child: Container(
                    padding: const EdgeInsets.all(10),
                    decoration: BoxDecoration(
                      color: tone.withValues(alpha: .12),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: IconTheme(
                      data: IconThemeData(color: tone, size: 24),
                      child: icon ?? const Icon(Icons.inventory_2_outlined),
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(child: Semantics(
                  namesRoute: true,
                  header: true,
                  child: DefaultTextStyle(
                    maxLines: 3,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleLarge!.copyWith(color: colors.primaryText, fontWeight: FontWeight.w700),
                    child: title,
                  ),
                )),
                IconButton(
                  tooltip: context.t('common.close'),
                  color: colors.secondaryText,
                  onPressed: () => Navigator.of(context).maybePop(),
                  icon: const Icon(Icons.close),
                ),
              ]),
            ),
            Divider(height: 1, color: colors.divider),
            if (content != null)
              Flexible(child: scrollable ? SingleChildScrollView(child: body) : body),
            if (actions.isNotEmpty) ...[
              if (content != null) Divider(height: 1, color: colors.divider),
              ConstrainedBox(
                constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * .35),
                child: SingleChildScrollView(
                  padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                  child: Wrap(alignment: WrapAlignment.end, spacing: 8, runSpacing: 8, children: actions),
                ),
              ),
            ],
          ]),
        ),
      ),
    );
  }
}

class SixWebCatalogCard extends StatelessWidget {
  const SixWebCatalogCard({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final colors = WebThemeTokens.of(context);
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      color: colors.cardBackground,
      elevation: 0,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: colors.cardBorder),
      ),
      child: child,
    );
  }
}
