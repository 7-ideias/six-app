import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';

/// Short confirmations inherit the same dismissal policy as their barrier.
class SixWebAlertTitle extends StatelessWidget {
  const SixWebAlertTitle({super.key, required this.child, this.onClose, this.enabled = true});

  final Widget child;
  final VoidCallback? onClose;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final route = ModalRoute.of(context);
    if (!kIsWeb || (onClose == null && route?.barrierDismissible != true)) return child;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(child: child),
        const SizedBox(width: 8),
        SixWebModalClose(
          onPressed: enabled ? onClose ?? () => Navigator.of(context).maybePop() : null,
        ),
      ],
    );
  }
}

class SixWebModalClose extends StatelessWidget {
  const SixWebModalClose({super.key, required this.onPressed});

  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) => IconButton(
    tooltip: MaterialLocalizations.of(context).closeButtonTooltip,
    onPressed: onPressed,
    icon: const Icon(Icons.close_rounded),
  );
}

/// Keep a form's close action on screen while the fields scroll underneath.
class SixWebModalBody extends StatelessWidget {
  const SixWebModalBody({
    super.key,
    required this.title,
    required this.onClose,
    required this.body,
  });

  final Widget title;
  final VoidCallback? onClose;
  final Widget body;

  @override
  Widget build(BuildContext context) => Column(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [
      Padding(
        padding: const EdgeInsetsDirectional.fromSTEB(20, 8, 12, 8),
        child: Row(
          children: [
            Expanded(child: title),
            SixWebModalClose(onPressed: onClose),
          ],
        ),
      ),
      const Divider(height: 1),
      Flexible(child: body),
    ],
  );
}
