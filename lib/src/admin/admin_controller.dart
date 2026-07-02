import 'dart:async';

import 'package:flutter/foundation.dart';

import '../data/aladhan_api.dart';
import '../data/monthly_schedule_filler.dart';
import '../data/prayer_repository.dart';
import '../data/settings_repository.dart';
import '../models/app_settings.dart';
import '../models/prayer_day.dart';

/// State for the admin dashboard: loaded settings, the month currently shown in
/// the grid, and the days within it. Wraps the repositories and re-exposes
/// their errors (e.g. past-time lock) to the UI.
class AdminController extends ChangeNotifier {
  AdminController({
    required PrayerRepository prayers,
    required SettingsRepository settings,
    AladhanApi? api,
    DateTime Function()? now,
  }) : _prayers = prayers,
       _settingsRepo = settings,
       _api = api,
       _now = now ?? DateTime.now {
    final n = _now();
    _visibleMonth = DateTime(n.year, n.month);
    _settings = AppSettings.defaults();
    _repoSub = _prayers.watch().listen((_) => _loadMonth());
    _bootstrap();
  }

  final PrayerRepository _prayers;
  final SettingsRepository _settingsRepo;
  final AladhanApi? _api;
  final DateTime Function() _now;
  StreamSubscription<void>? _repoSub;

  late AppSettings _settings;
  late DateTime _visibleMonth;
  Map<String, PrayerDay> _days = {};
  bool _loading = true;
  bool _fetching = false;

  AppSettings get settings => _settings;
  DateTime get visibleMonth => _visibleMonth;
  bool get loading => _loading;

  /// Whether the "Fetch from Aladhan" action is available (API client wired in).
  bool get canFetchFromApi => _api != null;

  /// True while an Aladhan fetch is running.
  bool get fetching => _fetching;

  DateTime get today {
    final n = _now();
    return DateTime(n.year, n.month, n.day);
  }

  /// The schedule for a specific date in the visible month, if loaded.
  PrayerDay? dayFor(DateTime date) => _days[PrayerDay.dateKey(date)];

  bool isPast(DateTime date) {
    final d = DateTime(date.year, date.month, date.day);
    return d.isBefore(today);
  }

  Future<void> _bootstrap() async {
    _settings = await _settingsRepo.load();
    await _loadMonth();
  }

  Future<void> _loadMonth() async {
    _loading = true;
    notifyListeners();
    final start = DateTime(_visibleMonth.year, _visibleMonth.month, 1);
    final end = DateTime(_visibleMonth.year, _visibleMonth.month + 1, 0);
    final list = await _prayers.getRange(start, end);
    _days = {for (final d in list) d.key: d};
    _loading = false;
    notifyListeners();
  }

  void goToMonth(DateTime month) {
    _visibleMonth = DateTime(month.year, month.month);
    _loadMonth();
  }

  void previousMonth() =>
      goToMonth(DateTime(_visibleMonth.year, _visibleMonth.month - 1));
  void nextMonth() =>
      goToMonth(DateTime(_visibleMonth.year, _visibleMonth.month + 1));

  /// Saves a manual edit. Returns null on success, or an error message.
  Future<String?> saveDay(PrayerDay day) async {
    try {
      await _prayers.upsertDay(day);
      return null;
    } on PastTimeLockException catch (e) {
      return e.message;
    } catch (e) {
      return 'Failed to save: $e';
    }
  }

  Future<String?> deleteDay(DateTime date) async {
    try {
      await _prayers.deleteDay(date);
      return null;
    } on PastTimeLockException catch (e) {
      return e.message;
    } catch (e) {
      return 'Failed to delete: $e';
    }
  }

  /// Bulk import (already-parsed rows). Skips past-dated rows per the spec.
  Future<ImportResult> importDays(Iterable<PrayerDay> days) =>
      _prayers.importDays(days);

  /// Fills the visible month's **missing** days from the Aladhan API. Existing
  /// days (manual edits / CSV imports) are kept, so they take precedence over
  /// the API. Returns a status message for the UI.
  Future<String> fetchVisibleMonthFromApi() async {
    final api = _api;
    if (api == null) return 'Aladhan fetch is not available.';
    _fetching = true;
    notifyListeners();
    try {
      final filler = MonthlyScheduleFiller(prayers: _prayers, api: api);
      final added = await filler.ensureMonthFilled(_visibleMonth, _settings);
      await _loadMonth();
      return added == 0
          ? 'Nothing to fetch — every day this month already has times.'
          : 'Fetched $added day(s) from Aladhan.';
    } catch (e) {
      return 'Fetch failed: $e';
    } finally {
      _fetching = false;
      notifyListeners();
    }
  }

  Future<void> saveSettings(AppSettings settings) async {
    await _settingsRepo.save(settings);
    _settings = settings;
    notifyListeners();
  }

  @override
  void dispose() {
    _repoSub?.cancel();
    super.dispose();
  }
}
