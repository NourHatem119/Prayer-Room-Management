import 'dart:math' as math;

import 'package:flutter/material.dart';

/// An icon inside a red "prohibited" circle-slash, used by the Shorouq/Zawaal
/// (no prayer) and salah-in-progress (silence phones) screens.
class CrossedIcon extends StatelessWidget {
  const CrossedIcon({super.key, required this.icon, this.size = 120});

  final IconData icon;
  final double size;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: size,
      height: size,
      child: Stack(
        alignment: Alignment.center,
        children: [
          Icon(icon, size: size * 0.62, color: Colors.white),
          CustomPaint(size: Size.square(size), painter: _ProhibitPainter()),
        ],
      ),
    );
  }
}

class _ProhibitPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final radius = size.width / 2 - 4;
    final paint = Paint()
      ..color = const Color(0xFFD32F2F)
      ..style = PaintingStyle.stroke
      ..strokeWidth = size.width * 0.08
      ..strokeCap = StrokeCap.round;
    canvas.drawCircle(center, radius, paint);
    final d = radius * math.cos(math.pi / 4);
    canvas.drawLine(
      center + Offset(-d, -d),
      center + Offset(d, d),
      paint,
    );
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
