import 'package:flutter/material.dart';

/// Every screen the kiosk board can show. Rotation screens cycle on a timer;
/// event screens are injected when a prayer's adhan/jama'ah time is reached.
enum DisplayScreenId {
  // Rotation screens (shown in this order when their duration > 0).
  clock,
  athan,
  salahClocks,
  shorouq,
  zawal,
  announcements,
  committee,
  idsInfo,
  monthly,
  duaDonation,
  duaTasbeeh,
  generalDua,
  // Event screens (triggered by prayer times, not part of the rotation list).
  athanCall,
  afterAthan,
  salahCall,
  afterSalah,
}

/// Display-side configuration for the kiosk board, mirroring IDS's
/// `gen_set_src.ieb`: per-screen rotation durations (seconds; 0 = disabled),
/// the maroon background colours, and the editable text content.
///
/// Deliberately decoupled from any file format — an importer can populate this
/// from IDS files, a backend document, or the defaults below.
@immutable
class DisplayConfig {
  const DisplayConfig({
    required this.durations,
    required this.bgTop,
    required this.bgBottom,
    required this.titleColor,
    required this.mainTextColor,
    required this.sidebarTextColor,
    required this.athanTableColor,
    required this.announcements,
    required this.tickerText,
    required this.tickerTextAr,
  });

  /// Seconds each screen is shown. A screen with `0` (or absent) is skipped in
  /// the rotation. Event-screen entries give their on-screen duration.
  final Map<DisplayScreenId, int> durations;

  final Color bgTop; // IDS fontColBG1
  final Color bgBottom; // IDS fontColBG2
  final Color titleColor; // IDS screenTitles
  final Color mainTextColor; // IDS fontColMain
  final Color sidebarTextColor; // IDS fontColLeft
  final Color athanTableColor; // IDS fontAthanTable

  /// Announcement lines cycled on the announcements screen.
  final List<String> announcements;

  /// Bottom marquee text (English + Arabic).
  final String tickerText;
  final String tickerTextAr;

  int seconds(DisplayScreenId id) => durations[id] ?? 0;
  bool isEnabled(DisplayScreenId id) => seconds(id) > 0;

  /// Rotation screens in IDS display order, filtered to those enabled.
  List<DisplayScreenId> get rotation => _rotationOrder
      .where(isEnabled)
      .toList(growable: false);

  static const List<DisplayScreenId> _rotationOrder = [
    DisplayScreenId.clock,
    DisplayScreenId.athan,
    DisplayScreenId.salahClocks,
    DisplayScreenId.shorouq,
    DisplayScreenId.zawal,
    DisplayScreenId.announcements,
    DisplayScreenId.committee,
    DisplayScreenId.idsInfo,
    DisplayScreenId.monthly,
    DisplayScreenId.duaDonation,
    DisplayScreenId.duaTasbeeh,
    DisplayScreenId.generalDua,
  ];

  DisplayConfig copyWith({Map<DisplayScreenId, int>? durations}) {
    return DisplayConfig(
      durations: durations ?? this.durations,
      bgTop: bgTop,
      bgBottom: bgBottom,
      titleColor: titleColor,
      mainTextColor: mainTextColor,
      sidebarTextColor: sidebarTextColor,
      athanTableColor: athanTableColor,
      announcements: announcements,
      tickerText: tickerText,
      tickerTextAr: tickerTextAr,
    );
  }

  static const List<String> _defaultAnnouncements = [
    'Welcome to the house of Allah.',
    'Please silence your mobile phones whilst inside the prayer room.',
    'Do not litter in the house of Allah.',
    'Please be mindful of those who are still praying or praying sunnah.',
    'Please return any books to their correct places.',
    'JazakumAllah khayran.',
  ];

  /// Colours + content faithful to this IDS install's `gen_set_src.ieb`.
  static const Color _idsBgTop = Color(0xFF6F3737); // fontColBG1
  static const Color _idsBgBottom = Color(0xFF4B161D); // fontColBG2

  /// Faithful IDS defaults: the durations actually configured on the board
  /// (athan/shorouq/zawal/announcements/du'a enabled; clock/salah/weekly off).
  factory DisplayConfig.idsDefaults() => const DisplayConfig(
    durations: {
      DisplayScreenId.clock: 0,
      DisplayScreenId.athan: 160,
      DisplayScreenId.salahClocks: 0,
      DisplayScreenId.shorouq: 15,
      DisplayScreenId.zawal: 5,
      DisplayScreenId.announcements: 4,
      DisplayScreenId.committee: 0,
      DisplayScreenId.idsInfo: 0,
      DisplayScreenId.monthly: 0,
      DisplayScreenId.duaDonation: 7,
      DisplayScreenId.duaTasbeeh: 12,
      DisplayScreenId.generalDua: 0,
      DisplayScreenId.athanCall: 30,
      DisplayScreenId.afterAthan: 120,
      DisplayScreenId.salahCall: 600,
      DisplayScreenId.afterSalah: 300,
    },
    bgTop: _idsBgTop,
    bgBottom: _idsBgBottom,
    titleColor: Colors.white,
    mainTextColor: Colors.white,
    sidebarTextColor: Colors.white,
    athanTableColor: Color(0xFF96DBFC),
    announcements: _defaultAnnouncements,
    tickerText:
        'The next meeting will be held in the prayer room — '
        'please keep an eye on this screen for details.',
    tickerTextAr: 'نسأل الله أن يتقبل منا ومنكم صالح الأعمال',
  );

  /// Dev/demo config: every screen enabled at a short, watchable duration so
  /// the full rotation can be exercised at a glance. Same look as IDS.
  factory DisplayConfig.demoAllScreens() {
    final ids = DisplayConfig.idsDefaults();
    return ids.copyWith(
      durations: {
        DisplayScreenId.clock: 7,
        DisplayScreenId.athan: 10,
        DisplayScreenId.salahClocks: 8,
        DisplayScreenId.shorouq: 6,
        DisplayScreenId.zawal: 6,
        DisplayScreenId.announcements: 8,
        DisplayScreenId.committee: 7,
        DisplayScreenId.idsInfo: 6,
        DisplayScreenId.monthly: 9,
        DisplayScreenId.duaDonation: 7,
        DisplayScreenId.duaTasbeeh: 7,
        DisplayScreenId.generalDua: 7,
        DisplayScreenId.athanCall: 12,
        DisplayScreenId.afterAthan: 12,
        DisplayScreenId.salahCall: 12,
        DisplayScreenId.afterSalah: 12,
      },
    );
  }
}
