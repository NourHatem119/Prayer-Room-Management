import '../models/day_time.dart';
import '../models/prayer_day.dart';

/// Formats a [DayTime] as a 12-hour clock without the AM/PM suffix (e.g.
/// `5:29`, `11:56`, `1:55`), matching the IDS board.
String boardTime12(DayTime? t) {
  if (t == null) return '--:--';
  var h = t.hour % 12;
  if (h == 0) h = 12;
  return '$h:${t.minute.toString().padLeft(2, '0')}';
}

/// Formats a live [DateTime] the same way (used by the sidebar/clock screens).
String boardClock12(DateTime now) {
  var h = now.hour % 12;
  if (h == 0) h = 12;
  return '$h:${now.minute.toString().padLeft(2, '0')}';
}

/// Short Arabic prayer name without the definite article (فجر, شروق, ظهر …),
/// as printed on the board.
String boardArabicName(Prayer p) => p.ar.replaceFirst('ال', '');
