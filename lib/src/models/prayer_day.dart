import 'day_time.dart';

/// The five daily prayers plus Sunrise (Shorouq), used as stable identifiers
/// for UI rows and lookups. Jumu'ah is modelled as a Friday override of Zuhr
/// rather than a separate slot (see [PrayerDay.zuhrLabel]).
enum Prayer { fajr, shorouq, zuhr, asr, maghrib, isha }

extension PrayerLabels on Prayer {
  /// English display label.
  String get en => switch (this) {
    Prayer.fajr => 'Fajr',
    Prayer.shorouq => 'Sunrise',
    Prayer.zuhr => 'Zuhr',
    Prayer.asr => 'Asr',
    Prayer.maghrib => 'Maghrib',
    Prayer.isha => 'Isha',
  };

  /// Arabic display label.
  String get ar => switch (this) {
    Prayer.fajr => 'الفجر',
    Prayer.shorouq => 'الشروق',
    Prayer.zuhr => 'الظهر',
    Prayer.asr => 'العصر',
    Prayer.maghrib => 'المغرب',
    Prayer.isha => 'العشاء',
  };

  /// Sunrise has no congregation; it only marks the end of Fajr.
  bool get hasJamaah => this != Prayer.shorouq;
}

/// How a [PrayerDay] entered the system. Surfaced in the admin UI and used to
/// decide whether a row can be safely overwritten by a re-import.
enum PrayerSource { csv, manual, api }

/// Explicit prayer schedule for a single calendar date.
///
/// The model stores both Adhan ("Beginning") and Jama'ah (congregation) times
/// explicitly rather than deriving them, per the spec, to avoid frontend
/// calculation drift. All times are local wall-clock [DayTime]s.
class PrayerDay {
  const PrayerDay({
    required this.date,
    required this.fajrAdhan,
    required this.fajrJamaah,
    required this.shorouq,
    required this.zuhrAdhan,
    required this.zuhrJamaah,
    required this.asrAdhan,
    required this.asrJamaah,
    required this.maghribAdhan,
    required this.maghribJamaah,
    required this.ishaAdhan,
    required this.ishaJamaah,
    this.jumuahJamaah,
    this.source = PrayerSource.manual,
  });

  /// Date-only key (time component should be midnight, local).
  final DateTime date;

  final DayTime? fajrAdhan;
  final DayTime? fajrJamaah;
  final DayTime? shorouq;
  final DayTime? zuhrAdhan;
  final DayTime? zuhrJamaah;
  final DayTime? asrAdhan;
  final DayTime? asrJamaah;
  final DayTime? maghribAdhan;
  final DayTime? maghribJamaah;
  final DayTime? ishaAdhan;
  final DayTime? ishaJamaah;

  /// Friday congregation time. When the [date] is a Friday this replaces the
  /// Zuhr Jama'ah on the display.
  final DayTime? jumuahJamaah;

  final PrayerSource source;

  bool get isFriday => date.weekday == DateTime.friday;

  /// The label shown for the Zuhr slot: "Jumu'ah" on Fridays, else "Zuhr".
  String get zuhrLabel => isFriday ? "Jumu'ah" : Prayer.zuhr.en;
  String get zuhrLabelAr => isFriday ? 'الجمعة' : Prayer.zuhr.ar;

  /// Effective Jama'ah time for the Zuhr slot, applying the Jumu'ah override.
  DayTime? get effectiveZuhrJamaah =>
      isFriday ? (jumuahJamaah ?? zuhrJamaah) : zuhrJamaah;

  /// Adhan (beginning) time for a given prayer.
  DayTime? adhanFor(Prayer p) => switch (p) {
    Prayer.fajr => fajrAdhan,
    Prayer.shorouq => shorouq,
    Prayer.zuhr => zuhrAdhan,
    Prayer.asr => asrAdhan,
    Prayer.maghrib => maghribAdhan,
    Prayer.isha => ishaAdhan,
  };

  /// Jama'ah time for a given prayer (with Jumu'ah override applied for Zuhr).
  DayTime? jamaahFor(Prayer p) => switch (p) {
    Prayer.fajr => fajrJamaah,
    Prayer.shorouq => null,
    Prayer.zuhr => effectiveZuhrJamaah,
    Prayer.asr => asrJamaah,
    Prayer.maghrib => maghribJamaah,
    Prayer.isha => ishaJamaah,
  };

  PrayerDay copyWith({
    DateTime? date,
    DayTime? fajrAdhan,
    DayTime? fajrJamaah,
    DayTime? shorouq,
    DayTime? zuhrAdhan,
    DayTime? zuhrJamaah,
    DayTime? asrAdhan,
    DayTime? asrJamaah,
    DayTime? maghribAdhan,
    DayTime? maghribJamaah,
    DayTime? ishaAdhan,
    DayTime? ishaJamaah,
    DayTime? jumuahJamaah,
    PrayerSource? source,
  }) {
    return PrayerDay(
      date: date ?? this.date,
      fajrAdhan: fajrAdhan ?? this.fajrAdhan,
      fajrJamaah: fajrJamaah ?? this.fajrJamaah,
      shorouq: shorouq ?? this.shorouq,
      zuhrAdhan: zuhrAdhan ?? this.zuhrAdhan,
      zuhrJamaah: zuhrJamaah ?? this.zuhrJamaah,
      asrAdhan: asrAdhan ?? this.asrAdhan,
      asrJamaah: asrJamaah ?? this.asrJamaah,
      maghribAdhan: maghribAdhan ?? this.maghribAdhan,
      maghribJamaah: maghribJamaah ?? this.maghribJamaah,
      ishaAdhan: ishaAdhan ?? this.ishaAdhan,
      ishaJamaah: ishaJamaah ?? this.ishaJamaah,
      jumuahJamaah: jumuahJamaah ?? this.jumuahJamaah,
      source: source ?? this.source,
    );
  }

  /// Canonical `YYYY-MM-DD` key used for storage lookups.
  static String dateKey(DateTime d) =>
      '${d.year.toString().padLeft(4, '0')}-'
      '${d.month.toString().padLeft(2, '0')}-'
      '${d.day.toString().padLeft(2, '0')}';

  String get key => dateKey(date);
}
