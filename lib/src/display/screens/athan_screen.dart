import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/day_time.dart';
import '../../models/prayer_day.dart';
import '../../theme/app_theme.dart';
import '../board_format.dart';
import '../display_controller.dart';
import '../widgets/board_text.dart';

/// "Athan times / أوقات الأذان" — the 3×2 beginning-times grid.
class AthanScreen extends StatelessWidget {
  const AthanScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final day = context.watch<DisplayController>().today!;
    final cells = Prayer.values; // fajr, shorouq, zuhr, asr, maghrib, isha

    return Column(
      children: [
        const BoardTitle(en: 'Athan times', ar: 'أوقات الأذان'),
        const SizedBox(height: 12),
        Expanded(
          child: Column(
            children: [
              for (var r = 0; r < 2; r++)
                Expanded(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (var c = 0; c < 3; c++)
                        Expanded(
                          child: _AdhanCell(
                            prayer: cells[r * 3 + c],
                            time: day.adhanFor(cells[r * 3 + c]),
                          ),
                        ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}

class _AdhanCell extends StatelessWidget {
  const _AdhanCell({required this.prayer, required this.time});

  final Prayer prayer;
  final DayTime? time;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.baseline,
          textBaseline: TextBaseline.alphabetic,
          children: [
            Text(
              prayer.en,
              style: const TextStyle(
                color: AppTheme.displayCream,
                fontSize: 30,
                fontWeight: FontWeight.w600,
              ),
            ),
            const SizedBox(width: 16),
            Text(
              boardArabicName(prayer),
              textDirection: TextDirection.rtl,
              style: const TextStyle(
                color: AppTheme.displayCream,
                fontSize: 30,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
        const SizedBox(height: 6),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            boardTime12(time),
            style: const TextStyle(
              color: Colors.white,
              fontSize: 64,
              fontWeight: FontWeight.w700,
              height: 1,
              fontFeatures: [FontFeature.tabularFigures()],
            ),
          ),
        ),
      ],
    );
  }
}
