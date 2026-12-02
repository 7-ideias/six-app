import 'dart:ui' show ImageFilter;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';

const _scrim = Color(0x8A0B1324);
final _blur = ImageFilter.blur(sigmaX: 12, sigmaY: 12);

/// Keep the filter on the route barrier so focus, outside taps and nested
/// routes keep their normal Material behavior.
Future<T?> showSixWebDialog<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool barrierDismissible = true,
  Color? barrierColor,
}) {
  if (!kIsWeb) {
    return showDialog<T>(
      context: context,
      builder: builder,
      barrierDismissible: barrierDismissible,
      barrierColor: barrierColor,
    );
  }
  final navigator = Navigator.of(context, rootNavigator: true);
  return navigator.push<T>(_FilteredDialogRoute<T>(
    context: context,
    builder: builder,
    themes: InheritedTheme.capture(from: context, to: navigator.context),
    barrierColor: _scrim.withValues(alpha: barrierColor?.a ?? _scrim.a),
    barrierDismissible: barrierDismissible,
    traversalEdgeBehavior: TraversalEdgeBehavior.closedLoop,
  ));
}

class _FilteredDialogRoute<T> extends DialogRoute<T> {
  _FilteredDialogRoute({
    required super.context,
    required super.builder,
    required super.themes,
    required super.barrierColor,
    required super.barrierDismissible,
    required super.traversalEdgeBehavior,
  });

  @override
  ImageFilter get filter => _blur;
}

Future<T?> showSixWebModalSheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  bool isScrollControlled = false,
  bool useSafeArea = false,
  bool? showDragHandle,
  Color? backgroundColor,
  ShapeBorder? shape,
}) {
  if (!kIsWeb) {
    return showModalBottomSheet<T>(
      context: context,
      builder: builder,
      isScrollControlled: isScrollControlled,
      useSafeArea: useSafeArea,
      showDragHandle: showDragHandle,
      backgroundColor: backgroundColor,
      shape: shape,
    );
  }
  final navigator = Navigator.of(context);
  final labels = MaterialLocalizations.of(context);
  return navigator.push<T>(_FilteredSheetRoute<T>(
    builder: builder,
    capturedThemes: InheritedTheme.capture(from: context, to: navigator.context),
    isScrollControlled: isScrollControlled,
    useSafeArea: useSafeArea,
    showDragHandle: showDragHandle,
    backgroundColor: backgroundColor,
    shape: shape,
    barrierLabel: labels.scrimLabel,
    barrierOnTapHint: labels.scrimOnTapHint(labels.bottomSheetLabel),
    modalBarrierColor: _scrim,
  ));
}

class _FilteredSheetRoute<T> extends ModalBottomSheetRoute<T> {
  _FilteredSheetRoute({
    required super.builder,
    required super.capturedThemes,
    required super.isScrollControlled,
    required super.useSafeArea,
    required super.showDragHandle,
    required super.backgroundColor,
    required super.shape,
    required super.barrierLabel,
    required super.barrierOnTapHint,
    required super.modalBarrierColor,
  });

  @override
  ImageFilter get filter => _blur;
}

/// Material pickers and custom transitions expose their page through a builder.
Widget sixWebModalBackdrop(BuildContext context, Widget? child) {
  final panel = child ?? const SizedBox.shrink();
  if (!kIsWeb) return panel;
  return Stack(
    fit: StackFit.passthrough,
    children: [
      Positioned.fill(
        child: IgnorePointer(
          child: ClipRect(
            child: BackdropFilter(filter: _blur, child: const SizedBox.expand()),
          ),
        ),
      ),
      panel,
    ],
  );
}
