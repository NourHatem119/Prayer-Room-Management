import 'dart:async';
import 'dart:math';

import '../models/day_time.dart';
import '../models/prayer_day.dart';
import 'prayer_repository.dart';

/// In-memory [PrayerRepository] used for local/mock-first development.
///
/// Seeds ~45 days of plausible data around "today" so both the display and the
/// admin grid have something to render immediately. All past-time and retention
/// rules are enforced here exactly as a real backend would, so swapping in
/// Firestore/Supabase later only changes persistence, not behaviour.
class MockPrayerRepository implements PrayerRepository {
  MockPrayerRepository({DateTime Function()? now})
    : _now = now ?? DateTime.now {
    _seed();
  }

  final DateTime Function() _now;
  final Map<String, PrayerDay> _store = {};
  final StreamController<void> _changes = StreamController<void>.broadcast();

  static const int retentionDays = 365;

  DateTime get _today {
    final n = _now();
    return DateTime(n.year, n.month, n.day);
  }

  /// True if [date] (date-only) is strictly before today. A schedule for today
  /// is still considered editable at the day granularity; individual past
  /// *times* within today are guarded separately in the admin layer.
  bool _isPastDate(DateTime date) {
    final d = DateTime(date.year, date.month, date.day);
    return d.isBefore(_today);
  }

  @override
  Future<PrayerDay?> getDay(DateTime date) async => _store[PrayerDay.dateKey(date)];

  @override
  Future<List<PrayerDay>> getRange(DateTime start, DateTime end) async {
    final s = DateTime(start.year, start.month, start.day);
    final e = DateTime(end.year, end.month, end.day);
    final out = _store.values.where((d) {
      final dd = DateTime(d.date.year, d.date.month, d.date.day);
      return !dd.isBefore(s) && !dd.isAfter(e);
    }).toList()..sort((a, b) => a.date.compareTo(b.date));
    return out;
  }

  @override
  Future<void> upsertDay(PrayerDay day) async {
    if (_isPastDate(day.date)) {
      throw PastTimeLockException(
        'Cannot modify ${day.key}: that date has already passed.',
      );
    }
    _store[day.key] = day;
    _changes.add(null);
  }

  @override
  Future<ImportResult> importDays(Iterable<PrayerDay> days) async {
    var imported = 0;
    var skippedPast = 0;
    final errors = <String>[];
    for (final day in days) {
      if (_isPastDate(day.date)) {
        skippedPast++;
        continue;
      }
      _store[day.key] = day;
      imported++;
    }
    if (imported > 0) _changes.add(null);
    return ImportResult(
      imported: imported,
      skippedPast: skippedPast,
      errors: errors,
    );
  }

  @override
  Future<void> deleteDay(DateTime date) async {
    if (_isPastDate(date)) {
      throw PastTimeLockException(
        'Cannot delete ${PrayerDay.dateKey(date)}: that date has already passed.',
      );
    }
    if (_store.remove(PrayerDay.dateKey(date)) != null) _changes.add(null);
  }

  @override
  Future<int> purgeExpired() async {
    final cutoff = _today.subtract(const Duration(days: retentionDays));
    final expired = _store.values
        .where((d) => d.date.isBefore(cutoff))
        .map((d) => d.key)
        .toList();
    for (final key in expired) {
      _store.remove(key);
    }
    if (expired.isNotEmpty) _changes.add(null);
    return expired.length;
  }

  @override
  Stream<void> watch() => _changes.stream;

  void dispose() => _changes.close();

  // --- Seed data -----------------------------------------------------------

  void _seed() {
    final today = _today;
    // Seed from 5 days ago to 40 days ahead so the grid and display have data,
    // including some past rows to exercise the past-time lock visuals.
    for (var offset = -5; offset <= 40; offset++) {
      final date = today.add(Duration(days: offset));
      _store[PrayerDay.dateKey(date)] = _syntheticDay(date);
    }
  }

  /// Generates believable times that drift slightly across the month so the
  /// display doesn't look static. Not astronomically accurate — that's the job
  /// of the real CSV import / Aladhan fallback.
  PrayerDay _syntheticDay(DateTime date) {
    // Gentle seasonal-ish drift driven by day-of-year.
    final doy = date.difference(DateTime(date.year)).inDays;
    final drift = (sin(doy / 58.0) * 35).round(); // +/- ~35 min

    DayTime t(int baseHour, int baseMin, [int extra = 0]) {
      final total = (baseHour * 60 + baseMin + drift + extra)
          .clamp(0, 24 * 60 - 1);
      return DayTime(total ~/ 60, total % 60);
    }

    final fajrAdhan = t(5, 0);
    final zuhrAdhan = t(13, 0, -drift); // anchor midday roughly fixed
    final asrAdhan = t(16, 30, -drift);
    final maghribAdhan = t(20, 15);
    final ishaAdhan = t(21, 45);

    return PrayerDay(
      date: date,
      fajrAdhan: fajrAdhan,
      fajrJamaah: fajrAdhan.addMinutes(20),
      shorouq: t(6, 30),
      zuhrAdhan: zuhrAdhan,
      zuhrJamaah: zuhrAdhan.addMinutes(10),
      asrAdhan: asrAdhan,
      asrJamaah: asrAdhan.addMinutes(10),
      maghribAdhan: maghribAdhan,
      maghribJamaah: maghribAdhan.addMinutes(5),
      ishaAdhan: ishaAdhan,
      ishaJamaah: ishaAdhan.addMinutes(10),
      jumuahJamaah: date.weekday == DateTime.friday
          ? const DayTime(13, 30)
          : null,
      source: PrayerSource.csv,
    );
  }
}
