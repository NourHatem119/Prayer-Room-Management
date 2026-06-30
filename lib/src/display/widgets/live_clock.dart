import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../services/clock_service.dart';

/// High-visibility digital clock that ticks every second. Reads the shared
/// [ClockService] so it stays in sync with the day-rollover logic.
class LiveClock extends StatelessWidget {
  const LiveClock({super.key, this.fontSize = 64});

  final double fontSize;

  @override
  Widget build(BuildContext context) {
    final clock = context.watch<ClockService>();
    final now = clock.now;
    final hh = now.hour.toString().padLeft(2, '0');
    final mm = now.minute.toString().padLeft(2, '0');
    final ss = now.second.toString().padLeft(2, '0');

    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      children: [
        Text(
          '$hh:$mm',
          style: TextStyle(
            fontSize: fontSize,
            fontWeight: FontWeight.w700,
            color: Colors.white,
            fontFeatures: const [FontFeature.tabularFigures()],
            height: 1,
          ),
        ),
        const SizedBox(width: 6),
        Text(
          ss,
          style: TextStyle(
            fontSize: fontSize * 0.45,
            fontWeight: FontWeight.w500,
            color: Colors.white70,
            fontFeatures: const [FontFeature.tabularFigures()],
          ),
        ),
      ],
    );
  }
}
