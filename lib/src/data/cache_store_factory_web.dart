import 'cache_store.dart';

/// Web has no filesystem here, so the persistent cache degrades to in-memory.
/// (On web, Firestore's own IndexedDB persistence would cover offline reads.)
CacheStore createCacheStore(String fileName) => InMemoryCacheStore();
