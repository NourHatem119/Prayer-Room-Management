import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../theme/app_theme.dart';
import '../display_controller.dart';
import '../widgets/board_text.dart';
import '../widgets/crossed_icon.dart';

/// Shorouq / Zawaal prohibition screens ("impermissible to pray at this time").
class ProhibitionScreen extends StatelessWidget {
  const ProhibitionScreen.shorouq({super.key}) : _shorouq = true;
  const ProhibitionScreen.zawal({super.key}) : _shorouq = false;

  final bool _shorouq;

  @override
  Widget build(BuildContext context) {
    return BoardMessage(
      icon: const CrossedIcon(icon: Icons.self_improvement, size: 130),
      ar: _shorouq ? 'وقت الشروق' : 'وقت الزوال',
      en: _shorouq
          ? 'Shorouq time\nImpermissible to perform prayer at this time'
          : 'Zawaal time\nImpermissible to perform prayer at this time',
      arFontSize: 60,
    );
  }
}

/// Scrolling list of announcements (from the display config).
class AnnouncementsScreen extends StatelessWidget {
  const AnnouncementsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final anns = context.watch<DisplayController>().config.announcements;
    return Column(
      children: [
        const BoardTitle(en: 'Announcements', ar: 'الإعلانات'),
        const SizedBox(height: 8),
        Expanded(
          child: Center(
            child: ListView.separated(
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              padding: const EdgeInsets.symmetric(vertical: 8),
              itemCount: anns.length,
              separatorBuilder: (_, _) => const SizedBox(height: 14),
              itemBuilder: (_, i) => Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text(
                    '•  ',
                    style: TextStyle(color: AppTheme.accent, fontSize: 26),
                  ),
                  Expanded(
                    child: Text(
                      anns[i],
                      style: const TextStyle(color: Colors.white, fontSize: 26),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Committee members list.
class CommitteeScreen extends StatelessWidget {
  const CommitteeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    // The committee roster isn't part of the prayer model; show a titled
    // placeholder until it's wired to settings/import.
    return const Column(
      children: [
        BoardTitle(en: 'Committee', ar: 'اللجنة'),
        Expanded(
          child: Center(
            child: Text(
              'Committee members',
              style: TextStyle(color: Colors.white70, fontSize: 28),
            ),
          ),
        ),
      ],
    );
  }
}

/// About / IDS info screen.
class IdsInfoScreen extends StatelessWidget {
  const IdsInfoScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final name = context.watch<DisplayController>().settings.mosqueName;
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Text(
            name,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 40,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 12),
          const Text(
            'Prayer times display',
            style: TextStyle(color: Colors.white70, fontSize: 24),
          ),
        ],
      ),
    );
  }
}
