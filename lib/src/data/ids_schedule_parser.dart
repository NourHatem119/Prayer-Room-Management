import '../models/day_time.dart';
import '../models/prayer_day.dart';

/// Parses IDS schedule exports into the app's [PrayerDay] model.
///
/// Deliberately format-agnostic: each known IDS layout has its own entry point
/// (monthly `.idst` tab-separated tables, per-day `DailyTimes` XML), and every
/// one yields plain [PrayerDay]s. Adding another source (CSV, JSON, a backend
/// document) is a new method here — nothing downstream changes.
class IdsScheduleParser {
  const IdsScheduleParser._();

  /// Parses one IDS monthly `.idst` table (tab-separated) into a [PrayerDay]
  /// per day-of-month, stamped with [year]/[month].
  ///
  /// Layout (per data row): day, Fajr/Shorouq/Dhuhr/Asr/Maghrib/Isha athan,
  /// a blank column, then Fajr/Dhuhr/Asr/Maghrib/Isha salah, Friday prayer and
  /// Zawaal. Athan times are `H:MM` (24h); salah times `HH:MM:SS`; a `00:00:00`
  /// value means "unset".
  static List<PrayerDay> parseIdstMonth(
    String content, {
    required int year,
    required int month,
  }) {
    final out = <PrayerDay>[];
    final lines = content.split(RegExp(r'\r\n|\r|\n'));
    for (final line in lines) {
      if (line.trim().isEmpty) continue;
      final cols = line.split('\t').map(_clean).toList();
      // Data rows start with a bare day number; header/title rows don't.
      final day = int.tryParse(cols.isEmpty ? '' : cols.first);
      if (day == null || day < 1 || day > 31) continue;
      if (cols.length < 13) continue;

      DayTime? at(int i) => i < cols.length ? _athan(cols[i]) : null;
      DayTime? sa(int i) => i < cols.length ? _salah(cols[i]) : null;

      out.add(
        PrayerDay(
          date: DateTime(year, month, day),
          fajrAdhan: at(1),
          shorouq: at(2),
          zuhrAdhan: at(3),
          asrAdhan: at(4),
          maghribAdhan: at(5),
          ishaAdhan: at(6),
          fajrJamaah: sa(8),
          zuhrJamaah: sa(9),
          asrJamaah: sa(10),
          maghribJamaah: sa(11),
          ishaJamaah: sa(12),
          jumuahJamaah: sa(13),
          source: PrayerSource.csv,
        ),
      );
    }
    return out;
  }

  /// Parses a single IDS per-day `DailyTimes` XML document into a [PrayerDay].
  /// Tag-scraped rather than DOM-parsed to avoid an XML dependency.
  static PrayerDay? parseDailyXml(String xml, DateTime date) {
    int? tag(String name) => int.tryParse(_between(xml, name) ?? '');
    DayTime? hm(String h, String m) {
      final hh = tag(h);
      final mm = tag(m);
      if (hh == null || mm == null) return null;
      if (hh < 0 || hh > 23 || mm < 0 || mm > 59) return null;
      return DayTime(hh, mm);
    }

    final fajrA = hm('fAthanH', 'fAthanM');
    if (fajrA == null) return null; // not a DailyTimes document
    return PrayerDay(
      date: date,
      fajrAdhan: fajrA,
      fajrJamaah: hm('fSalahH', 'fSalahM'),
      shorouq: hm('ShorouqH', 'ShorouqM'),
      zuhrAdhan: hm('dAthanH', 'dAthanM'),
      zuhrJamaah: hm('dSalahH', 'dSalahM'),
      asrAdhan: hm('aAthanH', 'aAthanM'),
      asrJamaah: hm('aSalahH', 'aSalahM'),
      maghribAdhan: hm('mAthanH', 'mAthanM'),
      maghribJamaah: hm('mSalahH', 'mSalahM'),
      ishaAdhan: hm('iAthanH', 'iAthanM'),
      ishaJamaah: hm('iSalahH', 'iSalahM'),
      jumuahJamaah: hm('jSalahH', 'jSalahM'),
      source: PrayerSource.csv,
    );
  }

  // --- helpers ---------------------------------------------------------------

  static String _clean(String s) => s.trim().replaceAll('"', '');

  /// Athan times: `H:MM` / `HH:MM`, 24-hour.
  static DayTime? _athan(String raw) => DayTime.tryParse(_clean(raw));

  /// Salah times: `HH:MM:SS`; `00:00:00` means unset.
  static DayTime? _salah(String raw) {
    final s = _clean(raw);
    final m = RegExp(r'^(\d{1,2}):(\d{2})(?::\d{2})?$').firstMatch(s);
    if (m == null) return null;
    final h = int.parse(m.group(1)!);
    final mm = int.parse(m.group(2)!);
    if (h == 0 && mm == 0) return null;
    if (h > 23 || mm > 59) return null;
    return DayTime(h, mm);
  }

  static String? _between(String xml, String tag) {
    final open = '<$tag>';
    final close = '</$tag>';
    final i = xml.indexOf(open);
    if (i < 0) return null;
    final j = xml.indexOf(close, i + open.length);
    if (j < 0) return null;
    return xml.substring(i + open.length, j).trim();
  }
}
