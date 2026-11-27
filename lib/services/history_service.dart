import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/alert_event.dart';

/// Notification history at users/{uid}/alerts. Firestore's offline cache means
/// writes made with no connection are synced automatically later.
class HistoryService {
  HistoryService([FirebaseFirestore? db]) : _db = db ?? FirebaseFirestore.instance;
  final FirebaseFirestore _db;

  CollectionReference<Map<String, dynamic>> _col(String uid) =>
      _db.collection('users').doc(uid).collection('alerts');

  Stream<List<AlertEvent>> watch(String uid, {int limit = 300}) => _col(uid)
      .orderBy('receivedAt', descending: true)
      .limit(limit)
      .snapshots()
      .map((s) => s.docs.map(AlertEvent.fromDoc).toList());

  /// Saves events from the native alarm engine. Acknowledgement-only records
  /// (alarm stopped after the event was already saved) merge into the existing doc.
  Future<void> saveAll(String uid, List<AlertEvent> events) async {
    if (events.isEmpty) return;
    final batch = _db.batch();
    for (final e in events) {
      final data = e.toFirestore();
      if (e.receivedAt.millisecondsSinceEpoch == 0) {
        data.remove('receivedAt');
        data.remove('title');
        data.remove('message');
        data.remove('sourceApp');
        data.remove('isTest');
      }
      batch.set(_col(uid).doc(e.id), data, SetOptions(merge: true));
    }
    await batch.commit();
  }

  Future<void> delete(String uid, String id) => _col(uid).doc(id).delete();

  Future<void> clearAll(String uid) async {
    while (true) {
      final snap = await _col(uid).limit(400).get();
      if (snap.docs.isEmpty) return;
      final batch = _db.batch();
      for (final d in snap.docs) {
        batch.delete(d.reference);
      }
      await batch.commit();
    }
  }
}
