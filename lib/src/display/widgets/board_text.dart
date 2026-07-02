import 'package:flutter/material.dart';

import '../../theme/app_theme.dart';

/// The bilingual screen title row used at the top of most board screens
/// (English left, Arabic right), e.g. "Athan times … أوقات الأذان".
class BoardTitle extends StatelessWidget {
  const BoardTitle({super.key, required this.en, required this.ar});

  final String en;
  final String ar;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Flexible(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              en,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 38,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
        const SizedBox(width: 16),
        Flexible(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerRight,
            child: Text(
              ar,
              textDirection: TextDirection.rtl,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 38,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// A centered Arabic-over-English message block used by the prohibition, call
/// and du'a screens.
class BoardMessage extends StatelessWidget {
  const BoardMessage({
    super.key,
    required this.ar,
    required this.en,
    this.icon,
    this.arFontSize = 56,
    this.enFontSize = 34,
    this.accent = false,
  });

  final String ar;
  final String en;
  final Widget? icon;
  final double arFontSize;
  final double enFontSize;
  final bool accent;

  @override
  Widget build(BuildContext context) {
    final enColor = accent ? AppTheme.accent : Colors.white;
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          if (icon != null) ...[icon!, const SizedBox(height: 24)],
          Text(
            ar,
            textAlign: TextAlign.center,
            textDirection: TextDirection.rtl,
            style: TextStyle(
              color: Colors.white,
              fontSize: arFontSize,
              fontWeight: FontWeight.w700,
              height: 1.3,
            ),
          ),
          const SizedBox(height: 18),
          Text(
            en,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: enColor,
              fontSize: enFontSize,
              fontWeight: FontWeight.w600,
              height: 1.25,
            ),
          ),
        ],
      ),
    );
  }
}
