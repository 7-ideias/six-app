import 'dart:math' as math;

import 'package:flutter/material.dart';

/// Horizontal space reserved for the content, inside the page scrollbar.
class SixWebPageInsets extends InheritedWidget {
  const SixWebPageInsets({
    super.key,
    required this.horizontal,
    required super.child,
  });

  final double horizontal;

  static double of(BuildContext context) =>
      context
          .dependOnInheritedWidgetOfExactType<SixWebPageInsets>()
          ?.horizontal ??
      0;

  static double contentWidth(
    BuildContext context,
    BoxConstraints constraints,
  ) => (constraints.maxWidth - 2 * of(context))
      .clamp(0, double.infinity)
      .toDouble();

  @override
  bool updateShouldNotify(SixWebPageInsets oldWidget) =>
      oldWidget.horizontal != horizontal;
}

/// A fixed header, footer or empty state aligned with the scrolling content.
class SixWebPageInset extends StatelessWidget {
  const SixWebPageInset({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) => Padding(
    padding: EdgeInsets.symmetric(horizontal: SixWebPageInsets.of(context)),
    child: SixWebPageInsets(horizontal: 0, child: child),
  );
}

/// Apply directly to the main vertical viewport. Nested lists and text fields
/// inherit their original scroll behavior and keep their own controllers.
class SixWebPageScrollArea extends StatelessWidget {
  const SixWebPageScrollArea({
    super.key,
    this.maxContentWidth,
    required this.child,
  });

  final double? maxContentWidth;

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final original = ScrollConfiguration.of(context);
    final gutter = SixWebPageInsets.of(context);
    Widget viewport(double inset) => ScrollConfiguration(
      behavior: _PageScrollBehavior(original, inset),
      child: child,
    );
    final limit = maxContentWidth;
    if (limit == null) return viewport(gutter);
    return LayoutBuilder(
      builder: (context, constraints) =>
          viewport(math.max(gutter, (constraints.maxWidth - limit) / 2)),
    );
  }
}

class _PageScrollBehavior extends MaterialScrollBehavior {
  const _PageScrollBehavior(this.original, this.horizontal);

  final ScrollBehavior original;
  final double horizontal;

  @override
  Widget buildScrollbar(
    BuildContext context,
    Widget child,
    ScrollableDetails details,
  ) {
    final content = Padding(
      padding: EdgeInsets.symmetric(horizontal: horizontal),
      child: SixWebPageInsets(
        horizontal: 0,
        child: ScrollConfiguration(behavior: original, child: child),
      ),
    );
    switch (getPlatform(context)) {
      case TargetPlatform.windows:
      case TargetPlatform.linux:
      case TargetPlatform.macOS:
        return Scrollbar(
          controller: details.controller,
          scrollbarOrientation: ScrollbarOrientation.right,
          thumbVisibility: true,
          trackVisibility: true,
          interactive: true,
          child: content,
        );
      default:
        return original.buildScrollbar(context, content, details);
    }
  }

  @override
  bool shouldNotify(covariant _PageScrollBehavior oldDelegate) =>
      original != oldDelegate.original || horizontal != oldDelegate.horizontal;
}
