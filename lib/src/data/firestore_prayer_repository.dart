import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/prayer_day.dart';
import 'prayer_repository.dart';

/// [PrayerRepository] backed by a Cloud Firestore `prayer_days` collection.
///
/// Documents are keyed by `YYYY-MM-DD` (see [PrayerDay.key]) and carry a `date`
/// field for range queries. Enforces the spec's past-time lock so any client
/// (admin) inherits it; the display wraps this in a [CachingPrayerRepository]
/// and never writes.
class FirestorePrayerRepository implements PrayerRepository {
  FirestorePrayerRepository({
    FirebaseFirestore? firestore,
    DateTime Function() now = DateTime.now,
  }) : _col = (firestore ?? FirebaseFirestore.instance).collection(
         'prayer_days',
       ),
       _now = now;

  final CollectionReference<Map<String, dynamic>> _col;
  final DateTime Function() _now;

  static const int retentionDays = 365;

  DateTime get _today {
    final n = _now();
    return DateTime(n.year, n.month, n.day);
  }

  bool _isPastDate(DateTime date) =>
      DateTime(date.year, date.month, date.day).isBefore(_today);

  @override
  Future<PrayerDay?> getDay(DateTime date) async {
    final snap = await _col.doc(PrayerDay.dateKey(date)).get();
    final data = snap.data();
    return data == null ? null : PrayerDay.fromMap(data);
  }

  @override
  Future<List<PrayerDay>> getRange(DateTime start, DateTime end) async {
    final snap = await _col
        .where('date', isGreaterThanOrEqualTo: PrayerDay.dateKey(start))
        .where('date', isLessThanOrEqualTo: PrayerDay.dateKey(end))
        .orderBy('date')
        .get();
    return snap.docs.map((d) => PrayerDay.fromMap(d.data())).toList();
  }

  @override
  Future<void> upsertDay(PrayerDay day) async {
    if (_isPastDate(day.date)) {
      throw PastTimeLockException(
        'Cannot modify ${day.key}: that date has already passed.',
      );
    }
    await _col.doc(day.key).set(day.toMap());
  }

  @override
  Future<ImportResult> importDays(Iterable<PrayerDay> days) async {
    var imported = 0;
    var skippedPast = 0;
    var batch = _col.firestore.batch();
    var pending = 0;
    for (final day in days) {
      if (_isPastDate(day.date)) {
        skippedPast++;
        continue;
      }
      batch.set(_col.doc(day.key), day.toMap());
      imported++;
      // Firestore batches cap at 500 writes.
      if (++pending == 500) {
        await batch.commit();
        batch = _col.firestore.batch();
        pending = 0;
      }
    }
    if (pending > 0) await batch.commit();
    return ImportResult(
      imported: imported,
      skippedPast: skippedPast,
      errors: const [],
    );
  }

  @override
  Future<void> deleteDay(DateTime date) async {
    if (_isPastDate(date)) {
      throw PastTimeLockException(
        'Cannot delete ${PrayerDay.dateKey(date)}: that date has already passed.',
      );
    }
    await _col.doc(PrayerDay.dateKey(date)).delete();
  }

  @override
  Future<int> purgeExpired() async {
    final cutoff = _today.subtract(const Duration(days: retentionDays));
    final snap = await _col
        .where('date', isLessThan: PrayerDay.dateKey(cutoff))
        .get();
    if (snap.docs.isEmpty) return 0;
    final batch = _col.firestore.batch();
    for (final doc in snap.docs) {
      batch.delete(doc.reference);
    }
    await batch.commit();
    return snap.docs.length;
  }

  @override
  Stream<void> watch() => _col.snapshots().map<void>((_) {});
}
