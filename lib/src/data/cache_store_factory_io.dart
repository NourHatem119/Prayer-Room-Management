import 'dart:io';

import 'package:path_provider/path_provider.dart';

import 'cache_store.dart';

CacheStore createCacheStore(String fileName) => _FileCacheStore(fileName);

/// Persists the cache blob to a file under the app-support directory (works on
/// Windows/macOS/Linux/mobile). All I/O is guarded so a read/write failure
/// degrades to "no cache" rather than crashing the kiosk.
class _FileCacheStore implements CacheStore {
  _FileCacheStore(this.fileName);

  final String fileName;
  File? _cached;

  Future<File> _file() async {
    final existing = _cached;
    if (existing != null) return existing;
    final dir = await getApplicationSupportDirectory();
    return _cached = File('${dir.path}${Platform.pathSeparator}$fileName');
  }

  @override
  Future<String?> read() async {
    try {
      final f = await _file();
      return await f.exists() ? await f.readAsString() : null;
    } catch (_) {
      return null;
    }
  }

  @override
  Future<void> write(String data) async {
    try {
      final f = await _file();
      await f.create(recursive: true);
      await f.writeAsString(data, flush: true);
    } catch (_) {
      // Best-effort: a failed persist just means the next launch re-syncs.
    }
  }
}
