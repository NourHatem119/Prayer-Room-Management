import '../models/app_settings.dart';
import '../models/prayer_day.dart';
import 'aladhan_api.dart';
import 'prayer_repository.dart';

/// Populates a month of the shared schedule from the Aladhan API.
///
/// Only writes days that are **absent** from the repository, so admin/CSV
/// corrections (any existing document) always win over the API — that's the
/// precedence rule: API fills the gaps, humans override. Past-dated days that
/// hit the repository's past-time lock are skipped.
class MonthlyScheduleFiller {
  MonthlyScheduleFiller({required PrayerRepository prayers, required AladhanApi api})
    : _prayers = prayers,
      _api = api;

  final PrayerRepository _prayers;
  final AladhanApi _api;

  /// Ensures every day of [month] exists in the repository, fetching missing
  /// ones from Aladhan. Returns the number of days newly written.
  Future<int> ensureMonthFilled(DateTime month, AppSettings settings) async {
    final first = DateTime(month.year, month.month, 1);
    final last = DateTime(month.year, month.month + 1, 0);

    final existing = await _prayers.getRange(first, last);
    final present = existing.map((d) => d.key).toSet();

    var filled = 0;
    for (
      var day = first;
      !day.isAfter(last);
      day = day.add(const Duration(days: 1))
    ) {
      if (present.contains(PrayerDay.dateKey(day))) continue;
      final timings = await _api.timingsFor(day, settings);
      if (timings == null) continue;
      try {
        await _prayers.upsertDay(
          AladhanApi.toPrayerDay(day, timings, settings),
        );
        filled++;
      } catch (_) {
        // Past-time lock (or transient write failure): skip this day.
      }
    }
    return filled;
  }
}
