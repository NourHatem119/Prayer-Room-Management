import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/day_time.dart';
import '../../models/prayer_day.dart';
import '../../theme/app_theme.dart';
import '../board_format.dart';
import '../display_controller.dart';
import '../widgets/analog_clock.dart';
import '../widgets/board_text.dart';

/// "Jama'at times / أوقات صلاة الجماعة" — one analog clock face per prayer,
/// each set to that prayer's congregation time.
class SalahClocksScreen extends StatelessWidget {
  const SalahClocksScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final day = context.watch<DisplayController>().today!;
    final faces = <({String en, Prayer p, DayTime? t})>[
      (en: 'Fajr', p: Prayer.fajr, t: day.fajrJamaah),
      (en: 'Zuhr', p: Prayer.zuhr, t: day.zuhrJamaah),
      (en: 'Asr', p: Prayer.asr, t: day.asrJamaah),
      (en: 'Maghrib', p: Prayer.maghrib, t: day.maghribJamaah),
      (en: 'Isha', p: Prayer.isha, t: day.ishaJamaah),
      (en: "Jum'ah", p: Prayer.zuhr, t: day.jumuahJamaah),
    ];

    return Column(
      children: [
        const BoardTitle(en: "Jama'at times", ar: 'أوقات صلاة الجماعة'),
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
                          child: _ClockFace(
                            en: faces[r * 3 + c].en,
                            ar: faces[r * 3 + c].en == "Jum'ah"
                                ? 'الجمعة'
                                : boardArabicName(faces[r * 3 + c].p),
                            time: faces[r * 3 + c].t,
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

class _ClockFace extends StatelessWidget {
  const _ClockFace({required this.en, required this.ar, required this.time});

  final String en;
  final String ar;
  final DayTime? time;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(8),
      child: Column(
        children: [
          Expanded(
            child: AspectRatio(
              aspectRatio: 1,
              child: AnalogClock(
                hour: time?.hour ?? 12,
                minute: time?.minute ?? 0,
              ),
            ),
          ),
          const SizedBox(height: 6),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                '$en  ',
                style: const TextStyle(
                  color: AppTheme.displayCream,
                  fontSize: 22,
                  fontWeight: FontWeight.w600,
                ),
              ),
              Text(
                ar,
                textDirection: TextDirection.rtl,
                style: const TextStyle(
                  color: AppTheme.displayCream,
                  fontSize: 22,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}
