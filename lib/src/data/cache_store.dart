/// A tiny persistence sink for the display's local schedule cache: reads/writes
/// a single serialized blob. Implementations are platform-specific (a file on
/// desktop, in-memory on web/tests) — see `cache_store_factory.dart`.
abstract class CacheStore {
  Future<String?> read();
  Future<void> write(String data);
}

/// Non-persistent store (web fallback + tests). Survives only for the session.
class InMemoryCacheStore implements CacheStore {
  String? _data;

  @override
  Future<String?> read() async => _data;

  @override
  Future<void> write(String data) async => _data = data;
}
