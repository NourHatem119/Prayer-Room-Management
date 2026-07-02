import 'package:firebase_core/firebase_core.dart';

import '../../firebase_options.dart';

/// Initializes Firebase using the `flutterfire configure`-generated
/// [DefaultFirebaseOptions]. If initialization fails (e.g. no network at
/// startup) it returns false so callers fall back to the local repositories;
/// once initialized, transient Firestore outages are handled by the
/// display's local cache.
class FirebaseBootstrap {
  FirebaseBootstrap._();

  static bool _initialized = false;

  static bool get isReady => _initialized;

  /// Returns whether Firebase is available for use.
  static Future<bool> ensureInitialized() async {
    if (_initialized) return true;
    try {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
      _initialized = true;
      return true;
    } catch (_) {
      // Firebase unavailable (unconfigured platform / init failure) — the
      // caller uses the local IDS/mock fallback instead.
      return false;
    }
  }
}
