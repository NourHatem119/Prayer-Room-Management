import 'package:flutter/material.dart';
import 'package:intl/intl.dart' hide TextDirection;
import 'package:provider/provider.dart';

import '../../models/prayer_day.dart';
import '../../theme/app_theme.dart';
import '../board_format.dart';
import '../display_controller.dart';
import '../widgets/board_text.dart';

/// "Monthly prayer times / أوقات الصلاة الشهرية" — the whole calendar month's
/// Jama'ah times, split into two side-by-side halves so ~31 days fit on screen.
class MonthlyScreen extends StatelessWidget {
  const MonthlyScreen({super.key});

  static const _heads = [
    'Date',
    'Fajr',
    'Shorouq',
    'Zuhr',
    'Asr',
    'Maghrib',
    'Isha',
  ];

  @override
  Widget build(BuildContext context) {
    final days = context.watch<DisplayController>().monthDays;
    final half = (days.length / 2).ceil();
    final left = days.take(half).toList();
    final right = days.skip(half).toList();

    return Column(
      children: [
        const BoardTitle(
          en: 'Monthly prayer times',
          ar: 'أوقات الصلاة الشهرية',
        ),
        const SizedBox(height: 10),
        Expanded(
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(child: _MonthTable(days: left)),
              const SizedBox(width: 20),
              Expanded(child: _MonthTable(days: right)),
            ],
          ),
        ),
      ],
    );
  }
}

class _MonthTable extends StatelessWidget {
  const _MonthTable({required this.days});

  final List<PrayerDay> days;

  @override
  Widget build(BuildContext context) {
    if (days.isEmpty) return const SizedBox.shrink();
    return Table(
      border: TableBorder.symmetric(
        inside: BorderSide(color: Colors.white.withValues(alpha: 0.15)),
      ),
      defaultVerticalAlignment: TableCellVerticalAlignment.middle,
      columnWidths: const {0: FlexColumnWidth(1.4)},
      children: [
        TableRow(
          decoration: BoxDecoration(
            color: Colors.black.withValues(alpha: 0.18),
          ),
          children: [for (final h in MonthlyScreen._heads) _cell(h, head: true)],
        ),
        for (final day in days)
          TableRow(
            decoration: day.isFriday
                ? BoxDecoration(color: AppTheme.accent.withValues(alpha: 0.12))
                : null,
            children: [
              _cell(DateFormat('d/M').format(day.date)),
              _cell(boardTime12(day.fajrJamaah)),
              _cell(boardTime12(day.shorouq)),
              _cell(boardTime12(day.zuhrJamaah)),
              _cell(boardTime12(day.asrJamaah)),
              _cell(boardTime12(day.maghribJamaah)),
              _cell(boardTime12(day.ishaJamaah)),
            ],
          ),
      ],
    );
  }

  Widget _cell(String text, {bool head = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3, horizontal: 3),
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: TextStyle(
          color: head ? AppTheme.accent : Colors.white,
          fontSize: 14,
          fontWeight: head ? FontWeight.w700 : FontWeight.w500,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
    );
  }
}
