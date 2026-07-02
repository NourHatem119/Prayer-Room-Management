/// A simple value type representing a wall-clock time of day (HH:MM, 24-hour).
///
/// Used throughout the app for prayer Adhan/Jama'ah times. Kept deliberately
/// lightweight (no timezone, no date) because prayer times in the schema are
/// expressed as local wall-clock times in `HH:MM` format.
class DayTime implements Comparable<DayTime> {
  const DayTime(this.hour, this.minute)
    : assert(hour >= 0 && hour < 24),
      assert(minute >= 0 && minute < 60);

  final int hour;
  final int minute;

  /// Minutes elapsed since midnight. Useful for ordering / "next prayer" logic.
  int get minutesOfDay => hour * 60 + minute;

  /// Parses a strict `HH:MM` 24-hour string. Returns null if malformed.
  ///
  /// Accepts an optional leading/trailing whitespace and single-digit hours
  /// (e.g. `5:03`) for resilience against hand-edited CSV cells.
  static DayTime? tryParse(String? raw) {
    if (raw == null) return null;
    final value = raw.trim();
    if (value.isEmpty) return null;
    final match = RegExp(r'^(\d{1,2}):(\d{2})$').firstMatch(value);
    if (match == null) return null;
    final h = int.parse(match.group(1)!);
    final m = int.parse(match.group(2)!);
    if (h < 0 || h > 23 || m < 0 || m > 59) return null;
    return DayTime(h, m);
  }

  /// Formats as zero-padded `HH:MM` (e.g. `05:03`).
  String format() =>
      '${hour.toString().padLeft(2, '0')}:${minute.toString().padLeft(2, '0')}';

  /// JSON form: the `HH:MM` string (used for the cache file + Firestore docs).
  String toJson() => format();

  /// Parses the JSON form; null-safe (returns null for null/blank/malformed).
  static DayTime? fromJson(Object? value) =>
      value is String ? DayTime.tryParse(value) : null;

  /// Formats as 12-hour clock with am/pm for friendlier display, e.g. `5:03 AM`.
  String format12() {
    final period = hour < 12 ? 'AM' : 'PM';
    var h = hour % 12;
    if (h == 0) h = 12;
    return '$h:${minute.toString().padLeft(2, '0')} $period';
  }

  /// Returns a new DayTime offset by [minutes], clamped within a single day.
  DayTime addMinutes(int minutes) {
    final total = (minutesOfDay + minutes).clamp(0, 24 * 60 - 1);
    return DayTime(total ~/ 60, total % 60);
  }

  @override
  int compareTo(DayTime other) => minutesOfDay.compareTo(other.minutesOfDay);

  @override
  bool operator ==(Object other) =>
      other is DayTime && other.hour == hour && other.minute == minute;

  @override
  int get hashCode => Object.hash(hour, minute);

  @override
  String toString() => format();
}
