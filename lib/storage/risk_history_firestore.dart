import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:autitrustapp/storage/risk_history_entry.dart';

class RiskHistoryFirestore {
  static final FirebaseFirestore _db = FirebaseFirestore.instance;

  static CollectionReference<Map<String, dynamic>> _col(String patientUid) {
    return _db.collection("users").doc(patientUid).collection("risk_history");
  }

  // Add one entry
  static Future<void> add(String patientUid, RiskHistoryEntry entry) async {
    await _col(patientUid).add(entry.toMap());
  }

  // Read all entries (Newest first)
  static Future<List<RiskHistoryEntry>> allNewestFirst(String patientUid) async {
    final snap = await _col(patientUid)
        .orderBy("createdAt", descending: true)
        .get();

    return snap.docs.map((d) => RiskHistoryEntry.fromMap(d.data())).toList();
  }

  // Real-time stream (optional but best for doctor screen)
  static Stream<List<RiskHistoryEntry>> streamNewestFirst(String patientUid) {
    return _col(patientUid)
        .orderBy("createdAt", descending: true)
        .snapshots()
        .map((snap) => snap.docs.map((d) => RiskHistoryEntry.fromMap(d.data())).toList());
  }

  // Delete all entries (optional)
  static Future<void> clear(String patientUid) async {
    final snap = await _col(patientUid).get();
    for (final doc in snap.docs) {
      await doc.reference.delete();
    }
  }
}