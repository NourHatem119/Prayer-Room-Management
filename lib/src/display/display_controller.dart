import 'dart:async';

import 'package:flutter/foundation.dart';

import '../data/aladhan_api.dart';
import '../data/monthly_schedule_filler.dart';
import '../data/prayer_repository.dart';
import '../data/settings_repository.dart';
import '../models/app_settings.dart';
import '../models/day_time.dart';
import '../models/prayer_day.dart';
import '../services/clock_service.dart';
import 'display_config.dart';

/// Drives the kiosk display: resolves the schedule for the current day
/// (database first, Aladhan API fallback second), advances at midnight, and
/// runs the IDS-style screen rotation + prayer-time event state machine.
class DisplayController extends ChangeNotifier {
  DisplayController({
    required PrayerRepository prayers,
    required SettingsRepository settings,
    required AladhanApi api,
    required ClockService clock,
    required DisplayConfig config,
    bool autoFillFromApi = false,
  }) : _prayers = prayers,
       _settingsRepo = settings,
       _api = api,
       _clock = clock,
       _config = config,
       _autoFill = autoFillFromApi {
    _settings = AppSettings.defaults();
    _current = _config.rotation.isEmpty
        ? DisplayScreenId.athan
        : _config.rotation.first;
    _clock.addDayChangeListener(_onDayChange);
    _repoSub = _prayers.watch().listen((_) => _reload());
    _settingsSub = _settingsRepo.watch().listen((s) {
      _settings = s;
      _reload();
    });
    _rotationTimer = Timer.periodic(const Duration(seconds: 1), _tick);
    _bootstrap();
  }

  final PrayerRepository _prayers;
  final SettingsRepository _settingsRepo;
  final AladhanApi _api;
  final ClockService _clock;
  final DisplayConfig _config;

  /// When true (Firestore backend), fill the shared DB from Aladhan for any
  /// missing days of the current/next month on startup and month rollover.
  final bool _autoFill;

  late AppSettings _settings;
  StreamSubscription<void>? _repoSub;
  StreamSubscription<AppSettings>? _settingsSub;
  Timer? _rotationTimer;

  PrayerDay? _today;
  List<PrayerDay> _month = const [];
  bool _loading = true;
  bool _usingFallback = false;

  AppSettings get settings => _settings;
  DisplayConfig get config => _config;
  PrayerDay? get today => _today;

  /// Every day of the current calendar month that exists in the repository
  /// (for the monthly table screen).
  List<PrayerDay> get monthDays => _month;
  bool get loading => _loading;

  /// True when the displayed data came from the Aladhan API rather than the DB.
  bool get usingFallback => _usingFallback;

  DateTime get date => _clock.today;

  // --- Screen rotation / event state machine -------------------------------

  /// Prayers that trigger athan-call and salah-call event screens.
  static const List<Prayer> _eventPrayers = [
    Prayer.fajr,
    Prayer.zuhr,
    Prayer.asr,
    Prayer.maghrib,
    Prayer.isha,
  ];

  late DisplayScreenId _current;
  int _rotIndex = 0;
  int _elapsed = 0;

  /// Pending event screens (e.g. athanCall then afterAthan), played in order.
  final List<({DisplayScreenId id, int seconds, Prayer? prayer})> _eventQueue =
      [];
  ({DisplayScreenId id, int left, Prayer? prayer})? _activeEvent;

  /// Guards so each prayer event fires at most once per day.
  final Set<String> _firedToday = {};

  /// The screen currently on the board.
  DisplayScreenId get currentScreen => _current;

  /// The prayer an event screen refers to (e.g. which adhan is "due").
  Prayer? get eventPrayer => _activeEvent?.prayer;

  /// True while an event screen (athan/salah call or its du'a) is showing.
  bool get inEvent => _activeEvent != null;

  Future<void> _bootstrap() async {
    _settings = await _settingsRepo.load();
    await _reload();
    if (_autoFill) await _fillMonths();
  }

  void _onDayChange() {
    _firedToday.clear();
    _eventQueue.clear();
    _activeEvent = null;
    if (_autoFill) {
      _fillMonths();
    } else {
      _reload();
    }
  }

  /// Fills the current and next month's missing days from Aladhan into the
  /// shared repository, then reloads. Existing (admin/CSV) days are untouched.
  Future<void> _fillMonths() async {
    final filler = MonthlyScheduleFiller(prayers: _prayers, api: _api);
    final now = _clock.today;
    try {
      await filler.ensureMonthFilled(now, _settings);
      await filler.ensureMonthFilled(
        DateTime(now.year, now.month + 1, 1),
        _settings,
      );
    } catch (_) {
      // Network/permission failure: leave the DB as-is and just reload.
    }
    await _reload();
  }

  Future<void> _reload() async {
    _loading = true;
    notifyListeners();

    final date = _clock.today;

    Future<PrayerDay?> fromApi() async {
      final timings = await _api.timingsFor(date, _settings);
      return timings == null
          ? null
          : AladhanApi.toPrayerDay(date, timings, _settings);
    }

    // Source priority is a setting: API-first (the tuned Aladhan request) or
    // schedule-first with the API as the spec §7 fallback.
    final PrayerDay? day = _settings.preferApi
        ? (await fromApi() ?? await _prayers.getDay(date))
        : (await _prayers.getDay(date) ?? await fromApi());
    _usingFallback = day?.source == PrayerSource.api;

    _today = day;
    // Whole current calendar month for the monthly table screen.
    final firstOfMonth = DateTime(date.year, date.month, 1);
    final lastOfMonth = DateTime(date.year, date.month + 1, 0);
    _month = await _prayers.getRange(firstOfMonth, lastOfMonth);
    _loading = false;
    notifyListeners();
  }

  /// One-second tick: inject due events, then advance whichever state is live.
  void _tick(Timer _) {
    final day = _today;
    if (day != null) _detectEvents(day);

    // Promote the next queued event when idle.
    if (_activeEvent == null && _eventQueue.isNotEmpty) {
      final e = _eventQueue.removeAt(0);
      _activeEvent = (id: e.id, left: e.seconds, prayer: e.prayer);
      _elapsed = 0;
    }

    if (_activeEvent != null) {
      _setCurrent(_activeEvent!.id, prayer: _activeEvent!.prayer);
      final left = _activeEvent!.left - 1;
      _activeEvent = left <= 0
          ? null
          : (id: _activeEvent!.id, left: left, prayer: _activeEvent!.prayer);
      return;
    }

    // Rotation.
    final rotation = _config.rotation;
    if (rotation.isEmpty) {
      _setCurrent(DisplayScreenId.athan);
      return;
    }
    if (_rotIndex >= rotation.length) _rotIndex = 0;
    _elapsed++;
    if (_elapsed >= _config.seconds(rotation[_rotIndex])) {
      _elapsed = 0;
      _rotIndex = (_rotIndex + 1) % rotation.length;
    }
    _setCurrent(rotation[_rotIndex]);
  }

  /// Enqueues athan/salah call sequences as their prayer times are reached.
  void _detectEvents(PrayerDay day) {
    final now = _clock.now;
    final nowMin = now.hour * 60 + now.minute;
    for (final p in _eventPrayers) {
      final a = day.adhanFor(p);
      if (a != null && a.minutesOfDay == nowMin && _firedToday.add('a-${p.name}')) {
        _enqueueEvent(DisplayScreenId.athanCall, p);
        _enqueueEvent(DisplayScreenId.afterAthan, p);
      }
      final j = day.jamaahFor(p);
      if (j != null && j.minutesOfDay == nowMin && _firedToday.add('s-${p.name}')) {
        _enqueueEvent(DisplayScreenId.salahCall, p);
        _enqueueEvent(DisplayScreenId.afterSalah, p);
      }
    }
  }

  void _enqueueEvent(DisplayScreenId id, Prayer prayer) {
    final s = _config.seconds(id);
    if (s > 0) _eventQueue.add((id: id, seconds: s, prayer: prayer));
  }

  void _setCurrent(DisplayScreenId id, {Prayer? prayer}) {
    if (_current == id && _activeEvent?.prayer == prayer) return;
    _current = id;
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
    _rotationTimer?.cancel();
    _repoSub?.cancel();
    _settingsSub?.cancel();
    super.dispose();
  }
}
