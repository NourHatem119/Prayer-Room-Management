import 'dart:async';

import 'package:flutter/foundation.dart';

import '../data/aladhan_api.dart';
import '../data/prayer_repository.dart';
import '../data/settings_repository.dart';
import '../models/app_settings.dart';
import '../models/day_time.dart';
import '../models/prayer_day.dart';
import '../services/clock_service.dart';

/// Drives the kiosk display: resolves the schedule for the current day
/// (database first, Aladhan API fallback second), advances at midnight, and
/// exposes the "next prayer" highlight.
class DisplayController extends ChangeNotifier {
  DisplayController({
    required PrayerRepository prayers,
    required SettingsRepository settings,
    required AladhanApi api,
    required ClockService clock,
  }) : _prayers = prayers,
       _settingsRepo = settings,
       _api = api,
       _clock = clock {
    _settings = AppSettings.defaults();
    _clock.addDayChangeListener(_onDayChange);
    _repoSub = _prayers.watch().listen((_) => _reload());
    _settingsSub = _settingsRepo.watch().listen((s) {
      _settings = s;
      _reload();
    });
    _bootstrap();
  }

  final PrayerRepository _prayers;
  final SettingsRepository _settingsRepo;
  final AladhanApi _api;
  final ClockService _clock;

  late AppSettings _settings;
  StreamSubscription<void>? _repoSub;
  StreamSubscription<AppSettings>? _settingsSub;

  PrayerDay? _today;
  bool _loading = true;
  bool _usingFallback = false;

  AppSettings get settings => _settings;
  PrayerDay? get today => _today;
  bool get loading => _loading;

  /// True when the displayed data came from the Aladhan API rather than the DB.
  bool get usingFallback => _usingFallback;

  DateTime get date => _clock.today;

  Future<void> _bootstrap() async {
    _settings = await _settingsRepo.load();
    await _reload();
  }

  void _onDayChange() => _reload();

  Future<void> _reload() async {
    _loading = true;
    notifyListeners();

    final date = _clock.today;
    var day = await _prayers.getDay(date);
    _usingFallback = false;

    // Spec §7: fall back to the Aladhan API when no record exists for the date.
    if (day == null) {
      final timings = await _api.timingsFor(date, _settings);
      if (timings != null) {
        day = AladhanApi.toPrayerDay(date, timings, _settings);
        _usingFallback = true;
      }
    }

    _today = day;
    _loading = false;
    notifyListeners();
  }

  /// Identifies the next upcoming prayer (by Jama'ah time) relative to the live
  /// clock, so the display can highlight it. Returns null after Isha.
  Prayer? nextPrayer(DateTime now) {
    final day = _today;
    if (day == null) return null;
    final nowMin = now.hour * 60 + now.minute;
    Prayer? best;
    int? bestMin;
    for (final p in Prayer.values) {
      if (!p.hasJamaah) continue;
      final t = day.jamaahFor(p) ?? day.adhanFor(p);
      if (t == null) continue;
      if (t.minutesOfDay >= nowMin) {
        if (bestMin == null || t.minutesOfDay < bestMin) {
          bestMin = t.minutesOfDay;
          best = p;
        }
      }
    }
    return best;
  }

  /// Minutes (and the target time) until the next prayer, for a countdown.
  ({Prayer prayer, DayTime at, int minutesLeft})? countdown(DateTime now) {
    final p = nextPrayer(now);
    if (p == null || _today == null) return null;
    final t = _today!.jamaahFor(p) ?? _today!.adhanFor(p);
    if (t == null) return null;
    final nowMin = now.hour * 60 + now.minute;
    return (prayer: p, at: t, minutesLeft: t.minutesOfDay - nowMin);
  }

  @override
  void dispose() {
    _clock.removeDayChangeListener(_onDayChange);
    _repoSub?.cancel();
    _settingsSub?.cancel();
    super.dispose();
  }
}
