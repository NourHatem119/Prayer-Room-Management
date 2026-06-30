import 'package:flutter/material.dart';
import 'package:intl/intl.dart' hide TextDirection;
import 'package:provider/provider.dart';

import '../models/day_time.dart';
import '../models/prayer_day.dart';
import '../services/clock_service.dart';
import '../services/hijri_service.dart';
import '../theme/app_theme.dart';
import 'display_controller.dart';
import 'widgets/live_clock.dart';

/// The 24/7 kiosk board: header (mosque name, live clock, dual date) over a
/// split layout of Beginning (Adhan) times and Jama'ah (congregation) times.
class DisplayScreen extends StatelessWidget {
  const DisplayScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<DisplayController>();
    return Scaffold(
      backgroundColor: AppTheme.displayBg,
      body: SafeArea(
        child: Column(
          children: [
            const _Header(),
            Expanded(
              child: controller.loading && controller.today == null
                  ? const Center(
                      child: CircularProgressIndicator(color: Colors.white),
                    )
                  : controller.today == null
                  ? const _NoData()
                  : const _Body(),
            ),
            const _Footer(),
          ],
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header();

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<DisplayController>();
    final clock = context.watch<ClockService>();
    const hijri = HijriService();
    final date = clock.today;

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 18),
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          colors: [AppTheme.primaryDark, AppTheme.primary],
        ),
      ),
      child: Row(
        children: [
          // Mosque name (EN over AR).
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  controller.settings.mosqueName,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 26,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                Text(
                  controller.settings.mosqueNameAr,
                  textDirection: TextDirection.rtl,
                  style: const TextStyle(color: AppTheme.accent, fontSize: 20),
                ),
              ],
            ),
          ),
          const LiveClock(fontSize: 60),
          // Dual calendar.
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.end,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  DateFormat('EEEE, d MMMM yyyy').format(date),
                  style: const TextStyle(color: Colors.white, fontSize: 20),
                ),
                Text(
                  hijri.format(date),
                  style: const TextStyle(color: AppTheme.accent, fontSize: 18),
                ),
                Text(
                  hijri.formatArabic(date),
                  textDirection: TextDirection.rtl,
                  style: const TextStyle(color: Colors.white70, fontSize: 16),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Body extends StatelessWidget {
  const _Body();

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<DisplayController>();
    final clock = context.watch<ClockService>();
    final day = controller.today!;
    final next = controller.nextPrayer(clock.now);

    return Padding(
      padding: const EdgeInsets.all(24),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // Larger pane: Beginning (Adhan) times.
          Expanded(
            flex: 3,
            child: _PrayerPane(
              titleEn: 'Beginning Times',
              titleAr: 'وقت الأذان',
              color: AppTheme.paneAdhan,
              day: day,
              highlight: next,
              useJamaah: false,
            ),
          ),
          const SizedBox(width: 24),
          // Smaller pane: Jama'ah (congregation) times.
          Expanded(
            flex: 2,
            child: _PrayerPane(
              titleEn: "Jama'ah",
              titleAr: 'الجماعة',
              color: AppTheme.paneJamaah,
              day: day,
              highlight: next,
              useJamaah: true,
            ),
          ),
        ],
      ),
    );
  }
}

class _PrayerPane extends StatelessWidget {
  const _PrayerPane({
    required this.titleEn,
    required this.titleAr,
    required this.color,
    required this.day,
    required this.highlight,
    required this.useJamaah,
  });

  final String titleEn;
  final String titleAr;
  final Color color;
  final PrayerDay day;
  final Prayer? highlight;
  final bool useJamaah;

  @override
  Widget build(BuildContext context) {
    // Jama'ah pane omits Sunrise (no congregation).
    final prayers = useJamaah
        ? Prayer.values.where((p) => p.hasJamaah).toList()
        : Prayer.values;

    return Container(
      decoration: BoxDecoration(
        color: color,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.white.withValues(alpha: 0.06)),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 28, vertical: 22),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                titleEn,
                style: const TextStyle(
                  color: AppTheme.accent,
                  fontSize: 30,
                  fontWeight: FontWeight.w700,
                ),
              ),
              Text(
                titleAr,
                textDirection: TextDirection.rtl,
                style: const TextStyle(
                  color: AppTheme.accent,
                  fontSize: 26,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ],
          ),
          Divider(color: Colors.white.withValues(alpha: 0.15), height: 28),
          Expanded(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              children: [
                for (final p in prayers)
                  _PrayerRow(
                    labelEn: p == Prayer.zuhr ? day.zuhrLabel : p.en,
                    labelAr: p == Prayer.zuhr ? day.zuhrLabelAr : p.ar,
                    time: useJamaah ? day.jamaahFor(p) : day.adhanFor(p),
                    highlighted: useJamaah && p == highlight,
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PrayerRow extends StatelessWidget {
  const _PrayerRow({
    required this.labelEn,
    required this.labelAr,
    required this.time,
    required this.highlighted,
  });

  final String labelEn;
  final String labelAr;
  final DayTime? time;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    final base = highlighted ? AppTheme.accent : Colors.white;
    return Container(
      margin: const EdgeInsets.symmetric(vertical: 4),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: highlighted
            ? AppTheme.accent.withValues(alpha: 0.16)
            : Colors.transparent,
        borderRadius: BorderRadius.circular(12),
        border: highlighted
            ? Border.all(color: AppTheme.accent.withValues(alpha: 0.6))
            : null,
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              labelEn,
              style: TextStyle(
                color: base,
                fontSize: 34,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          Text(
            time?.format() ?? '--:--',
            style: TextStyle(
              color: base,
              fontSize: 40,
              fontWeight: FontWeight.w700,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          const SizedBox(width: 18),
          SizedBox(
            width: 90,
            child: Text(
              labelAr,
              textAlign: TextAlign.right,
              textDirection: TextDirection.rtl,
              style: TextStyle(
                color: base.withValues(alpha: 0.85),
                fontSize: 30,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Footer extends StatelessWidget {
  const _Footer();

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<DisplayController>();
    final clock = context.watch<ClockService>();
    final cd = controller.countdown(clock.now);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 32, vertical: 14),
      color: Colors.black.withValues(alpha: 0.25),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          if (cd != null)
            Text(
              'Next: ${cd.prayer == Prayer.zuhr ? controller.today!.zuhrLabel : cd.prayer.en}'
              ' at ${cd.at.format()}  ·  in ${_humanize(cd.minutesLeft)}',
              style: const TextStyle(color: Colors.white, fontSize: 20),
            )
          else
            const Text(
              'All congregations complete for today',
              style: TextStyle(color: Colors.white70, fontSize: 20),
            ),
          if (controller.usingFallback)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
              decoration: BoxDecoration(
                color: AppTheme.accent.withValues(alpha: 0.2),
                borderRadius: BorderRadius.circular(6),
              ),
              child: const Text(
                'Estimated times (API fallback)',
                style: TextStyle(color: AppTheme.accent, fontSize: 14),
              ),
            ),
        ],
      ),
    );
  }

  String _humanize(int minutes) {
    if (minutes <= 0) return 'now';
    final h = minutes ~/ 60;
    final m = minutes % 60;
    if (h == 0) return '$m min';
    return '${h}h ${m}m';
  }
}

class _NoData extends StatelessWidget {
  const _NoData();

  @override
  Widget build(BuildContext context) {
    return const Center(
      child: Text(
        'No prayer times available for today.\nPlease upload a schedule from the admin dashboard.',
        textAlign: TextAlign.center,
        style: TextStyle(color: Colors.white70, fontSize: 24),
      ),
    );
  }
}
