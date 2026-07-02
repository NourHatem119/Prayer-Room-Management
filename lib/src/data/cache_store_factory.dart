import 'cache_store.dart';
import 'cache_store_factory_io.dart'
    if (dart.library.js_interop) 'cache_store_factory_web.dart'
    as platform;

/// Returns the best persistent [CacheStore] for the current platform: a file
/// under the app-support directory on desktop/mobile, or a non-persistent
/// in-memory store on web (where the browser has no filesystem).
CacheStore persistentCacheStore(String fileName) =>
    platform.createCacheStore(fileName);
