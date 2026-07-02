import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/prayer_day.dart';
import '../board_format.dart';
import '../display_controller.dart';
import '../widgets/board_text.dart';
import '../widgets/crossed_icon.dart';

/// "… adhan time due" event screen, shown when a prayer's adhan time arrives.
class AthanCallScreen extends StatelessWidget {
  const AthanCallScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<DisplayController>();
    final p = controller.eventPrayer ?? Prayer.fajr;
    final (en, ar) = _label(controller, p);
    return BoardMessage(
      ar: 'حان الآن موعد أذان $ar',
      en: '$en adhan time due',
      arFontSize: 56,
      enFontSize: 36,
      accent: true,
    );
  }
}

/// "… prayer in progress / silence your phones" event screen, shown at the
/// jama'ah (iqama) time.
class SalahCallScreen extends StatelessWidget {
  const SalahCallScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<DisplayController>();
    final p = controller.eventPrayer ?? Prayer.fajr;
    final (en, ar) = _label(controller, p);
    return BoardMessage(
      icon: const CrossedIcon(icon: Icons.smartphone, size: 120),
      ar: 'موعد صلاة $ar',
      en: '$en prayer in progress\nPlease silence your phones',
      arFontSize: 56,
      enFontSize: 34,
    );
  }
}

(String, String) _label(DisplayController c, Prayer p) {
  if (p == Prayer.zuhr) {
    final day = c.today;
    if (day != null) return (day.zuhrLabel, day.zuhrLabelAr.replaceFirst('ال', ''));
  }
  return (p.en, boardArabicName(p));
}
