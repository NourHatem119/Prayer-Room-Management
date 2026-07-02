import 'caching_prayer_repository.dart';
import 'cache_store_factory.dart';
import 'firebase_bootstrap.dart';
import 'firestore_prayer_repository.dart';
import 'firestore_settings_repository.dart';
import 'prayer_repository.dart';
import 'settings_repository.dart';

/// A resolved pair of repositories for a surface to inject.
class Backend {
  Backend({required this.prayers, required this.settings});

  final PrayerRepository prayers;
  final SettingsRepository settings;
}

/// Initializes Firebase (if `--dart-define` config was supplied) and returns
/// Firestore-backed repositories shared by both surfaces. Returns null when no
/// Firebase config is present, so callers fall back to local/mock repositories.
///
/// For the display, [cacheDisplay] wraps the shared Firestore repo in a
/// [CachingPrayerRepository]: a locally-persisted mirror that serves reads
/// offline and refreshes as Firestore pushes changes.
Future<Backend?> tryFirebaseBackend({required bool cacheDisplay}) async {
  final available = await FirebaseBootstrap.ensureInitialized();
  if (!available) return null;

  final remote = FirestorePrayerRepository();
  return Backend(
    prayers: cacheDisplay
        ? CachingPrayerRepository(
            remote: remote,
            store: persistentCacheStore('prayer_cache.json'),
          )
        : remote,
    settings: FirestoreSettingsRepository(),
  );
}
