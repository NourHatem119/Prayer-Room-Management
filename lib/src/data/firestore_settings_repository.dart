import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/app_settings.dart';
import 'settings_repository.dart';

/// [SettingsRepository] backed by a single Firestore document `settings/app`.
/// Admin writes here; the display listens via [watch] and reacts live.
class FirestoreSettingsRepository implements SettingsRepository {
  FirestoreSettingsRepository({FirebaseFirestore? firestore})
    : _doc = (firestore ?? FirebaseFirestore.instance)
          .collection('settings')
          .doc('app');

  final DocumentReference<Map<String, dynamic>> _doc;

  @override
  Future<AppSettings> load() async {
    final snap = await _doc.get();
    final data = snap.data();
    return data == null ? AppSettings.defaults() : AppSettings.fromMap(data);
  }

  @override
  Future<void> save(AppSettings settings) async {
    await _doc.set(settings.toMap());
  }

  @override
  Stream<AppSettings> watch() => _doc.snapshots().map((snap) {
    final data = snap.data();
    return data == null ? AppSettings.defaults() : AppSettings.fromMap(data);
  });
}
