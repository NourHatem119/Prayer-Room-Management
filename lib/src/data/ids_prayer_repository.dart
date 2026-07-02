import 'dart:async';

import 'package:flutter/services.dart' show rootBundle;

import '../models/prayer_day.dart';
import 'ids_schedule_parser.dart';
import 'prayer_repository.dart';

/// A [PrayerRepository] backed by schedules imported from IDS data.
///
/// Built once from parsed [PrayerDay]s (see [IdsScheduleParser]) and held in
/// memory. The kiosk display is read-only, but the mutation methods remain
/// functional so the same store can back the admin grid if desired.
class IdsPrayerRepository implements PrayerRepository {
  IdsPrayerRepository(Iterable<PrayerDay> days) {
    for (final d in days) {
      _store[d.key] = d;
    }
  }

  final Map<String, PrayerDay> _store = {};
  final StreamController<void> _changes = StreamController<void>.broadcast();

  static const int retentionDays = 365;

  @override
  Future<PrayerDay?> getDay(DateTime date) async =>
      _store[PrayerDay.dateKey(date)];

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
    _store[day.key] = day;
    _changes.add(null);
  }

  @override
  Future<ImportResult> importDays(Iterable<PrayerDay> days) async {
    var imported = 0;
    for (final day in days) {
      _store[day.key] = day;
      imported++;
    }
    if (imported > 0) _changes.add(null);
    return ImportResult(imported: imported, skippedPast: 0, errors: const []);
  }

  @override
  Future<void> deleteDay(DateTime date) async {
    if (_store.remove(PrayerDay.dateKey(date)) != null) _changes.add(null);
  }

  @override
  Future<int> purgeExpired() async {
    final cutoff = DateTime.now().subtract(
      const Duration(days: retentionDays),
    );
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

  /// Loads the bundled IDS monthly `.idst` tables (`assets/ids/1.idst` …
  /// `12.idst`) and builds a repository for [year]. Months with no asset are
  /// skipped; returns an empty repository if none are present.
  static Future<IdsPrayerRepository> loadFromAssets({
    int? year,
    String dir = 'assets/ids',
  }) async {
    final y = year ?? DateTime.now().year;
    final days = <PrayerDay>[];
    for (var month = 1; month <= 12; month++) {
      try {
        final content = await rootBundle.loadString('$dir/$month.idst');
        days.addAll(
          IdsScheduleParser.parseIdstMonth(content, year: y, month: month),
        );
      } catch (_) {
        // Asset for this month not bundled — skip.
      }
    }
    return IdsPrayerRepository(days);
  }
}
