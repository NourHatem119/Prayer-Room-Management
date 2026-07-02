import 'dart:math' as math;

import 'package:flutter/material.dart';

/// A classic round clock face with hour numerals and hands, used by the clock
/// screen (live, with a second hand) and the Jama'at-times screen (one static
/// face per prayer).
class AnalogClock extends StatelessWidget {
  const AnalogClock({
    super.key,
    required this.hour,
    required this.minute,
    this.second,
    this.faceColor = const Color(0xFFF3ECD9),
    this.numeralColor = const Color(0xFF1B5E20),
    this.rimColor = const Color(0xFF0B3D14),
  });

  final int hour;
  final int minute;

  /// When non-null a red second hand is drawn (live clock).
  final int? second;

  final Color faceColor;
  final Color numeralColor;
  final Color rimColor;

  @override
  Widget build(BuildContext context) {
    return CustomPaint(
      painter: _ClockPainter(
        hour: hour,
        minute: minute,
        second: second,
        faceColor: faceColor,
        numeralColor: numeralColor,
        rimColor: rimColor,
      ),
      child: const SizedBox.expand(),
    );
  }
}

class _ClockPainter extends CustomPainter {
  _ClockPainter({
    required this.hour,
    required this.minute,
    required this.second,
    required this.faceColor,
    required this.numeralColor,
    required this.rimColor,
  });

  final int hour;
  final int minute;
  final int? second;
  final Color faceColor;
  final Color numeralColor;
  final Color rimColor;

  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = math.min(size.width, size.height) / 2;

    // Face + rim.
    canvas.drawCircle(center, radius, Paint()..color = faceColor);
    canvas.drawCircle(
      center,
      radius - 1,
      Paint()
        ..color = rimColor
        ..style = PaintingStyle.stroke
        ..strokeWidth = radius * 0.06,
    );

    // Hour numerals (1..12).
    final fontSize = radius * 0.22;
    for (var n = 1; n <= 12; n++) {
      final angle = (n / 12) * 2 * math.pi - math.pi / 2;
      final r = radius * 0.78;
      final tp = TextPainter(
        text: TextSpan(
          text: '$n',
          style: TextStyle(
            color: numeralColor,
            fontSize: fontSize,
            fontWeight: FontWeight.w700,
          ),
        ),
        textDirection: TextDirection.ltr,
      )..layout();
      final pos = Offset(
        center.dx + r * math.cos(angle) - tp.width / 2,
        center.dy + r * math.sin(angle) - tp.height / 2,
      );
      tp.paint(canvas, pos);
    }

    // Hands.
    final minuteAngle = (minute / 60) * 2 * math.pi - math.pi / 2;
    final hourAngle =
        ((hour % 12 + minute / 60) / 12) * 2 * math.pi - math.pi / 2;

    void hand(double angle, double length, double width, Color color) {
      canvas.drawLine(
        center,
        center + Offset(math.cos(angle), math.sin(angle)) * length,
        Paint()
          ..color = color
          ..strokeWidth = width
          ..strokeCap = StrokeCap.round,
      );
    }

    hand(hourAngle, radius * 0.5, radius * 0.07, numeralColor);
    hand(minuteAngle, radius * 0.72, radius * 0.05, numeralColor);
    if (second != null) {
      final secondAngle = (second! / 60) * 2 * math.pi - math.pi / 2;
      hand(secondAngle, radius * 0.78, radius * 0.02, const Color(0xFFC62828));
    }
    canvas.drawCircle(center, radius * 0.05, Paint()..color = numeralColor);
  }

  @override
  bool shouldRepaint(covariant _ClockPainter old) =>
      old.hour != hour || old.minute != minute || old.second != second;
}
