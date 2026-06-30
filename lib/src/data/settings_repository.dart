import 'dart:async';

import '../models/app_settings.dart';

/// Abstract store for [AppSettings]. Backed by a mock in-memory implementation
/// for now; swap for Firestore/Supabase document persistence later.
abstract class SettingsRepository {
  Future<AppSettings> load();
  Future<void> save(AppSettings settings);
  Stream<AppSettings> watch();
}

/// In-memory [SettingsRepository] seeded with [AppSettings.defaults].
class MockSettingsRepository implements SettingsRepository {
  MockSettingsRepository([AppSettings? initial])
    : _settings = initial ?? AppSettings.defaults();

  AppSettings _settings;
  final StreamController<AppSettings> _changes =
      StreamController<AppSettings>.broadcast();

  @override
  Future<AppSettings> load() async => _settings;

  @override
  Future<void> save(AppSettings settings) async {
    _settings = settings;
    _changes.add(settings);
  }

  @override
  Stream<AppSettings> watch() => _changes.stream;

  void dispose() => _changes.close();
}
