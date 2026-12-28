import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../l10n/six_i18n.dart';
import '../../providers/locale_settings_provider.dart';

/// Only report visible progress for requests that last at least 300 ms.
class ReceivableQuery extends ValueNotifier<bool> {
  ReceivableQuery() : super(false);

  Timer? _delay;
  bool get pending => _delay != null;

  void start() {
    if (pending) return;
    _delay = Timer(const Duration(milliseconds: 300), () => value = true);
  }

  void finish() {
    _delay?.cancel();
    _delay = null;
    value = false;
  }

  @override
  void dispose() {
    _delay?.cancel();
    super.dispose();
  }
}

class ReceivableCountBadge extends StatelessWidget {
  const ReceivableCountBadge({
    super.key,
    required this.query,
    required this.count,
    required this.accent,
    required this.onAccent,
    required this.emptyBackground,
    required this.emptyForeground,
    required this.border,
  });

  final ReceivableQuery query;
  final int? count;
  final Color accent, onAccent, emptyBackground, emptyForeground, border;

  @override
  Widget build(BuildContext context) {
    final total = count;
    final empty = total == 0;
    final foreground = empty ? emptyForeground : onAccent;
    return ValueListenableBuilder<bool>(
      valueListenable: query,
      builder: (context, loading, _) {
        if (!loading && total == null) return const SizedBox.shrink();
        final label =
            total == null
                ? null
                : context.watch<LocaleSettingsProvider>().formatInteger(total);
        final motion = loading && !MediaQuery.disableAnimationsOf(context);
        return Semantics(
          excludeSemantics: true,
          label: label ?? context.t('space.loading'),
          value:
              loading && total != null ? context.t('homeToday.updating') : null,
          child: _CountPulse(
            animate: motion,
            builder:
                (context, intensity) => Container(
                  alignment: Alignment.center,
                  constraints: const BoxConstraints(
                    minWidth: 30,
                    minHeight: 30,
                  ),
                  padding: const EdgeInsets.symmetric(horizontal: 6),
                  decoration: ShapeDecoration(
                    color: empty ? emptyBackground : accent,
                    shape: StadiumBorder(
                      side: BorderSide(
                        width: 1.5,
                        color:
                            loading && total != null
                                ? Color.lerp(
                                  empty ? accent : onAccent,
                                  empty ? emptyBackground : accent,
                                  intensity * .8,
                                )!
                                : border,
                      ),
                    ),
                  ),
                  child:
                      label != null
                          ? Text(
                            label,
                            style: Theme.of(
                              context,
                            ).textTheme.labelLarge?.copyWith(
                              fontWeight: FontWeight.w800,
                              color: foreground,
                            ),
                          )
                          : Opacity(
                            opacity: .4 + .6 * intensity,
                            child: Row(
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                for (int i = 0; i < 3; i++)
                                  Padding(
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 1,
                                    ),
                                    child: DecoratedBox(
                                      decoration: BoxDecoration(
                                        shape: BoxShape.circle,
                                        color: onAccent,
                                      ),
                                      child: const SizedBox.square(
                                        dimension: 3,
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                ),
          ),
        );
      },
    );
  }
}

class _CountPulse extends StatefulWidget {
  const _CountPulse({required this.animate, required this.builder});
  final bool animate;
  final Widget Function(BuildContext, double) builder;

  @override
  State<_CountPulse> createState() => _CountPulseState();
}

class _CountPulseState extends State<_CountPulse>
    with SingleTickerProviderStateMixin {
  late final AnimationController _animation;

  @override
  void initState() {
    super.initState();
    _animation = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 700),
    );
    if (widget.animate) _animation.repeat(reverse: true);
  }

  @override
  void didUpdateWidget(_CountPulse oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.animate == widget.animate) return;
    if (widget.animate) {
      _animation.repeat(reverse: true);
    } else {
      _animation.stop();
    }
  }

  @override
  void dispose() {
    _animation.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      widget.animate
          ? AnimatedBuilder(
            animation: _animation,
            builder:
                (context, _) => widget.builder(
                  context,
                  Curves.easeInOut.transform(_animation.value),
                ),
          )
          : widget.builder(context, .85);
}
