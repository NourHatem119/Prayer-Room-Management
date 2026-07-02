import 'dart:async';
import 'dart:convert';

import '../models/prayer_day.dart';
import 'cache_store.dart';
import 'prayer_repository.dart';

/// Wraps a remote [PrayerRepository] with a locally-persisted cache.
///
/// - On startup it loads the on-disk cache first, so the kiosk shows the last
///   known schedule immediately and even while offline.
/// - It subscribes to the remote's [watch] stream (the live listener); each
///   push refreshes a bounded window from the remote, rewrites the cache file,
///   and re-emits on its own [watch] so the UI updates.
/// - Reads are served from the cache (fast, offline-safe). Writes go through to
///   the remote and update the cache optimistically.
class CachingPrayerRepository implements PrayerRepository {
  CachingPrayerRepository({
    required PrayerRepository remote,
    required CacheStore store,
    Duration window = const Duration(days: 400),
    DateTime Function() now = DateTime.now,
  }) : _remote = remote,
       _store = store,
       _window = window,
       _now = now {
    _ready = _init();
  }

  final PrayerRepository _remote;
  final CacheStore _store;
  final Duration _window;
  final DateTime Function() _now;

  final Map<String, PrayerDay> _cache = {};
  final StreamController<void> _changes = StreamController<void>.broadcast();
  StreamSubscription<void>? _remoteSub;
  late final Future<void> _ready;

  Future<void> _init() async {
    await _loadFromDisk();
    // Announce the cached data is available, then start live sync.
    _changes.add(null);
    _remoteSub = _remote.watch().listen((_) => _refreshFromRemote());
    await _refreshFromRemote();
  }

  /// Completes once the initial disk load + first remote sync attempt finish.
  Future<void> get ready => _ready;

  Future<void> _loadFromDisk() async {
    final raw = await _store.read();
    if (raw == null || raw.isEmpty) return;
    try {
      final decoded = jsonDecode(raw) as Map<String, dynamic>;
      _cache
        ..clear()
        ..addAll(
          decoded.map(
            (k, v) => MapEntry(
              k,
              PrayerDay.fromMap((v as Map).cast<String, dynamic>()),
            ),
          ),
        );
    } catch (_) {
      // Corrupt cache file: ignore and let the remote refresh repopulate it.
    }
  }

  Future<void> _persist() async {
    final map = {for (final e in _cache.entries) e.key: e.value.toMap()};
    await _store.write(jsonEncode(map));
  }

  Future<void> _refreshFromRemote() async {
    try {
      final now = _now();
      final days = await _remote.getRange(
        now.subtract(_window),
        now.add(_window),
      );
      _cache
        ..clear()
        ..addEntries(days.map((d) => MapEntry(d.key, d)));
      await _persist();
      _changes.add(null);
    } catch (_) {
      // Remote unreachable (offline): keep serving the existing cache.
    }
  }

  @override
  Future<PrayerDay?> getDay(DateTime date) async =>
      _cache[PrayerDay.dateKey(date)];

  @override
  Future<List<PrayerDay>> getRange(DateTime start, DateTime end) async {
    final s = DateTime(start.year, start.month, start.day);
    final e = DateTime(end.year, end.month, end.day);
    final out = _cache.values.where((d) {
      final dd = DateTime(d.date.year, d.date.month, d.date.day);
      return !dd.isBefore(s) && !dd.isAfter(e);
    }).toList()..sort((a, b) => a.date.compareTo(b.date));
    return out;
  }

  @override
  Future<void> upsertDay(PrayerDay day) async {
    await _remote.upsertDay(day);
    _cache[day.key] = day;
    await _persist();
    _changes.add(null);
  }

  @override
  Future<ImportResult> importDays(Iterable<PrayerDay> days) async {
    final result = await _remote.importDays(days);
    await _refreshFromRemote();
    return result;
  }

  @override
  Future<void> deleteDay(DateTime date) async {
    await _remote.deleteDay(date);
    _cache.remove(PrayerDay.dateKey(date));
    await _persist();
    _changes.add(null);
  }

  @override
  Future<int> purgeExpired() async {
    final purged = await _remote.purgeExpired();
    await _refreshFromRemote();
    return purged;
  }

  @override
  Stream<void> watch() => _changes.stream;

  Future<void> dispose() async {
    await _remoteSub?.cancel();
    await _changes.close();
  }
}
