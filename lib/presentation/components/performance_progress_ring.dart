import 'package:flutter/material.dart';

class PerformanceProgressRing extends StatelessWidget {
  const PerformanceProgressRing({
    super.key,
    required this.percent,
    required this.formattedPercent,
    required this.label,
    required this.size,
    required this.color,
    required this.trackColor,
    required this.textColor,
  });

  final double percent;
  final String formattedPercent;
  final String label;
  final double size;
  final Color color;
  final Color trackColor;
  final Color textColor;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: label,
      value: formattedPercent,
      excludeSemantics: true,
      child: SizedBox.square(
        dimension: size,
        child: Stack(
          fit: StackFit.expand,
          children: <Widget>[
            CircularProgressIndicator(
              value: (percent / 100).clamp(0.0, 1.0).toDouble(),
              color: color,
              backgroundColor: trackColor,
              strokeWidth: size * .09,
              strokeAlign: CircularProgressIndicator.strokeAlignInside,
              strokeCap: StrokeCap.butt,
              trackGap: 0,
              padding: EdgeInsets.zero,
            ),
            Padding(
              padding: EdgeInsets.all(size * .13),
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  formattedPercent,
                  style: TextStyle(
                    color: textColor,
                    fontSize: size * .26,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
