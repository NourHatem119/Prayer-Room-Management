import 'package:flutter/material.dart';
import 'package:intl/intl.dart' hide TextDirection;
import 'package:provider/provider.dart';

import '../../services/clock_service.dart';
import '../board_format.dart';
import '../widgets/analog_clock.dart';

/// Big analog + digital clock screen.
class ClockScreen extends StatelessWidget {
  const ClockScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final clock = context.watch<ClockService>();
    final now = clock.now;

    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 12),
              child: AspectRatio(
                aspectRatio: 1,
                child: AnalogClock(
                  hour: now.hour,
                  minute: now.minute,
                  second: now.second,
                ),
              ),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            boardClock12(now),
            style: const TextStyle(
              color: Colors.white,
              fontSize: 56,
              fontWeight: FontWeight.w700,
              height: 1,
              fontFeatures: [FontFeature.tabularFigures()],
            ),
          ),
          Text(
            DateFormat('EEE d/M/yyyy').format(now),
            style: const TextStyle(color: Colors.white70, fontSize: 24),
          ),
        ],
      ),
    );
  }
}
