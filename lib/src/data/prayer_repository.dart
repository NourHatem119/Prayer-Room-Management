import '../models/prayer_day.dart';

/// Thrown when an edit/delete is attempted on a date+time that has already
/// passed, enforcing the spec's "Past Time Lock" rule.
class PastTimeLockException implements Exception {
  PastTimeLockException(this.message);
  final String message;
  @override
  String toString() => 'PastTimeLockException: $message';
}

/// The result of attempting to import a batch of [PrayerDay]s from CSV.
class ImportResult {
  ImportResult({
    required this.imported,
    required this.skippedPast,
    required this.errors,
  });

  /// Number of rows successfully written.
  final int imported;

  /// Rows skipped because their date had already passed (past-time lock).
  final int skippedPast;

  /// Human-readable per-row validation errors (row number -> message).
  final List<String> errors;

  bool get hasErrors => errors.isNotEmpty;
}

/// Abstract data source for prayer schedules. Implementations may be backed by
/// an in-memory mock, Firestore, Supabase, etc. The UI depends only on this
/// interface so the backend can be swapped without touching presentation code.
abstract class PrayerRepository {
  /// Returns the stored schedule for [date], or null if none exists.
  /// Implementations must NOT perform API fallback here — that is the caller's
  /// (display layer's) responsibility so fallback can stay UI-aware.
  Future<PrayerDay?> getDay(DateTime date);

  /// Returns all stored days within the inclusive range [start]..[end],
  /// ordered by date. Used by the monthly grid.
  Future<List<PrayerDay>> getRange(DateTime start, DateTime end);

  /// Inserts or replaces a single day's schedule.
  /// Throws [PastTimeLockException] if [day] is in the past.
  Future<void> upsertDay(PrayerDay day);

  /// Bulk import (typically from CSV). Past-dated rows are skipped, not thrown.
  Future<ImportResult> importDays(Iterable<PrayerDay> days);

  /// Deletes the schedule for [date]. Throws [PastTimeLockException] if past.
  Future<void> deleteDay(DateTime date);

  /// Removes records older than the retention window (365 days). Returns the
  /// number of purged records. Mirrors the scheduled backend cleanup job.
  Future<int> purgeExpired();

  /// Emits whenever the underlying data changes, so the display client can
  /// react in real time (mirrors Firestore/Supabase realtime streams).
  Stream<void> watch();
}
