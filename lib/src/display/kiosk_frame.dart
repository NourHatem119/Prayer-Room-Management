import 'package:flutter/material.dart';
import 'package:intl/intl.dart' hide TextDirection;
import 'package:provider/provider.dart';

import '../models/day_time.dart';
import '../services/clock_service.dart';
import '../services/hijri_service.dart';
import '../theme/app_theme.dart';
import 'board_format.dart';
import 'display_controller.dart';

/// The persistent IDS-style board chrome: maroon gradient field, the left
/// Jama'at sidebar, frame separators, a scrolling ticker and the footer. Each
/// rotation/event screen supplies only its [main] content for the right pane.
class KioskFrame extends StatelessWidget {
  const KioskFrame({super.key, required this.main});

  /// The per-screen content shown in the large right-hand pane.
  final Widget main;

  @override
  Widget build(BuildContext context) {
    final config = context.watch<DisplayController>().config;
    return Material(
      // A Material ancestor gives every Text a proper default style (without it
      // Flutter paints the yellow "no Material" debug underline). Transparent so
      // the maroon gradient below shows through.
      type: MaterialType.transparency,
      child: DecoratedBox(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [config.bgTop, config.bgBottom],
          ),
        ),
        child: SafeArea(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            const _Separator.horizontal(),
            Expanded(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  const Expanded(flex: 22, child: _BoardSidebar()),
                  const _Separator.vertical(),
                  Expanded(flex: 78, child: _MainSlot(child: main)),
                ],
              ),
            ),
          ],
        ),
        ),
      ),
    );
  }
}

class _MainSlot extends StatelessWidget {
  const _MainSlot({required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(28, 18, 28, 8),
          child: Column(
            children: [
              Expanded(child: child),
              const SizedBox(height: 8),
              const _Marquee(),
              const SizedBox(height: 6),
              const _Separator.horizontal(),
              const _Footer(),
            ],
          ),
        ),
        // Hand-drawn ornamental curl where the frame turns the bottom-left
        // corner of the panel.
        const Positioned(left: 2, bottom: 30, child: _CornerFlourish()),
      ],
    );
  }
}

// --- Left sidebar: live clock, dual date, Jama'ah times ----------------------

class _BoardSidebar extends StatelessWidget {
  const _BoardSidebar();

  @override
  Widget build(BuildContext context) {
    final day = context.watch<DisplayController>().today;
    final rows = <({String label, DayTime? time})>[
      (label: 'Fajr', time: day?.fajrJamaah),
      (label: 'Zuhr', time: day?.zuhrJamaah),
      (label: 'Asr', time: day?.asrJamaah),
      (label: 'Mag.', time: day?.maghribJamaah),
      (label: 'Isha', time: day?.ishaJamaah),
      (label: 'Jum.', time: day?.jumuahJamaah),
    ];

    return Container(
      color: AppTheme.paneAdhan,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Expanded(flex: 4, child: _ClockCell()),
          for (var i = 0; i < rows.length; i++)
            Expanded(
              flex: 2,
              child: _JamaahCell(
                label: rows[i].label,
                time: boardTime12(rows[i].time),
                band: i.isEven,
              ),
            ),
        ],
      ),
    );
  }
}

class _ClockCell extends StatelessWidget {
  const _ClockCell();

  @override
  Widget build(BuildContext context) {
    final clock = context.watch<ClockService>();
    const hijri = HijriService();
    final date = clock.today;

    return Container(
      color: AppTheme.paneJamaah,
      padding: const EdgeInsets.fromLTRB(18, 14, 14, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              boardClock12(clock.now),
              style: const TextStyle(
                color: Colors.white,
                fontSize: 56,
                fontWeight: FontWeight.w700,
                height: 1,
                fontFeatures: [FontFeature.tabularFigures()],
              ),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            '${hijri.formatNumeric(date)} Hijri',
            style: const TextStyle(color: AppTheme.displayCream, fontSize: 14),
          ),
          Text(
            hijri.monthName(date),
            style: const TextStyle(color: AppTheme.displayCream, fontSize: 14),
          ),
          Text(
            DateFormat('d/M/yyyy').format(date),
            style: const TextStyle(color: Colors.white70, fontSize: 14),
          ),
          const SizedBox(height: 4),
          const Text(
            'صلاة الجماعة',
            textDirection: TextDirection.rtl,
            style: TextStyle(
              color: Colors.white,
              fontSize: 16,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _JamaahCell extends StatelessWidget {
  const _JamaahCell({
    required this.label,
    required this.time,
    required this.band,
  });

  final String label;
  final String time;
  final bool band;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: band ? AppTheme.paneJamaah : AppTheme.paneAdhan,
        border: Border(
          bottom: BorderSide(color: Colors.white.withValues(alpha: 0.10)),
        ),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            label,
            style: const TextStyle(color: AppTheme.displayCream, fontSize: 18),
          ),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              time,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 34,
                fontWeight: FontWeight.w700,
                height: 1.1,
                fontFeatures: [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// --- Scrolling ticker --------------------------------------------------------

class _Marquee extends StatefulWidget {
  const _Marquee();

  @override
  State<_Marquee> createState() => _MarqueeState();
}

class _MarqueeState extends State<_Marquee> {
  final ScrollController _sc = ScrollController();
  bool _looping = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _startLoop());
  }

  Future<void> _startLoop() async {
    if (_looping) return;
    _looping = true;
    while (mounted) {
      if (!_sc.hasClients) {
        await Future<void>.delayed(const Duration(milliseconds: 300));
        continue;
      }
      final max = _sc.position.maxScrollExtent;
      if (max <= 0) {
        await Future<void>.delayed(const Duration(milliseconds: 500));
        continue;
      }
      await _sc.animateTo(
        max,
        duration: Duration(milliseconds: (max * 18).round().clamp(8000, 60000)),
        curve: Curves.linear,
      );
      if (!mounted || !_sc.hasClients) return;
      _sc.jumpTo(0);
    }
  }

  @override
  void dispose() {
    _sc.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final config = context.watch<DisplayController>().config;
    final en = config.tickerText;
    final ar = config.tickerTextAr;
    final segment = '$ar      •      $en';
    return Container(
      height: 34,
      decoration: BoxDecoration(
        color: Colors.black.withValues(alpha: 0.22),
        borderRadius: BorderRadius.circular(4),
      ),
      alignment: Alignment.centerLeft,
      child: ClipRect(
        child: SingleChildScrollView(
          controller: _sc,
          scrollDirection: Axis.horizontal,
          physics: const NeverScrollableScrollPhysics(),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            child: Row(
              children: [
                for (var i = 0; i < 3; i++)
                  Text(
                    '$segment            ',
                    textDirection: TextDirection.rtl,
                    style: TextStyle(
                      color: config.mainTextColor,
                      fontSize: 16,
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

// --- Footer ------------------------------------------------------------------

class _Footer extends StatelessWidget {
  const _Footer();

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<DisplayController>();
    return Padding(
      padding: const EdgeInsets.only(top: 6),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Text(
            '© ${controller.settings.mosqueName}',
            style: const TextStyle(color: Colors.white54, fontSize: 13),
          ),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
            decoration: BoxDecoration(
              color: const Color(0xFF2E5DA8),
              borderRadius: BorderRadius.circular(4),
            ),
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'إدارة اللوحة',
                  textDirection: TextDirection.rtl,
                  style: TextStyle(color: Colors.white, fontSize: 11),
                ),
                SizedBox(width: 6),
                Text(
                  'Admin access',
                  style: TextStyle(color: Colors.white, fontSize: 11),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// --- Frame separators + corner flourish --------------------------------------

/// An engraved hairline used for the board's frame separators: a faint shadow
/// edge under a pale highlight, which over the maroon reads as a soft groove.
class _Separator extends StatelessWidget {
  const _Separator.horizontal() : _vertical = false;
  const _Separator.vertical() : _vertical = true;

  final bool _vertical;

  @override
  Widget build(BuildContext context) {
    if (_vertical) {
      return const Row(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 1,
            child: ColoredBox(color: AppTheme.displayDividerShadow),
          ),
          SizedBox(width: 2, child: ColoredBox(color: AppTheme.displayDivider)),
        ],
      );
    }
    return const Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SizedBox(
          height: 1,
          child: ColoredBox(color: AppTheme.displayDividerShadow),
        ),
        SizedBox(height: 2, child: ColoredBox(color: AppTheme.displayDivider)),
      ],
    );
  }
}

class _CornerFlourish extends StatelessWidget {
  const _CornerFlourish();

  @override
  Widget build(BuildContext context) {
    return const IgnorePointer(
      child: SizedBox(
        width: 48,
        height: 40,
        child: CustomPaint(painter: _FlourishPainter()),
      ),
    );
  }
}

class _FlourishPainter extends CustomPainter {
  const _FlourishPainter();

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = AppTheme.displayFlourish
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.2
      ..strokeCap = StrokeCap.round
      ..strokeJoin = StrokeJoin.round;

    final w = size.width;
    final h = size.height;
    final path = Path()
      ..moveTo(w * 0.08, h * 0.98)
      ..cubicTo(w * -0.02, h * 0.52, w * 0.30, h * 0.26, w * 0.46, h * 0.44)
      ..cubicTo(w * 0.60, h * 0.60, w * 0.40, h * 0.86, w * 0.30, h * 0.68)
      ..cubicTo(w * 0.21, h * 0.52, w * 0.46, h * 0.30, w * 0.64, h * 0.36)
      ..cubicTo(w * 0.86, h * 0.44, w * 0.94, h * 0.78, w * 0.82, h * 0.98);
    canvas.drawPath(path, paint);
  }

  @override
  bool shouldRepaint(covariant _FlourishPainter oldDelegate) => false;
}
