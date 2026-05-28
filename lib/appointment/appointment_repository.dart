import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

class AppointmentRepository {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  String get currentParentId => _parentId;

  String get _parentId {
    final user = _auth.currentUser;
    if (user == null) {
      throw Exception("User not logged in.");
    }
    return user.uid;
  }

  String _slotKeyUtc(DateTime utc) {
    final y = utc.year.toString().padLeft(4, '0');
    final m = utc.month.toString().padLeft(2, '0');
    final d = utc.day.toString().padLeft(2, '0');
    final hh = utc.hour.toString().padLeft(2, '0');
    final mm = utc.minute.toString().padLeft(2, '0');

    return "${y}-${m}-${d}_${hh}-${mm}";
  }

  String _chatRoomId({
    required String doctorId,
    required String parentId,
  }) {
    return "${doctorId}_$parentId";
  }

  String parentDoctorChatRoomId({
    required String doctorId,
  }) {
    final parentId = _parentId;

    return _chatRoomId(
      doctorId: doctorId,
      parentId: parentId,
    );
  }

  Stream<DocumentSnapshot<Map<String, dynamic>>> parentDoctorChatRoom({
    required String doctorId,
  }) {
    final roomId = parentDoctorChatRoomId(
      doctorId: doctorId,
    );

    return _db.collection("chatRooms").doc(roomId).snapshots();
  }

  bool _isValidFixedSlot(DateTime localDateTime) {
    final isInsideWorkingHours =
        localDateTime.hour >= 9 && localDateTime.hour < 17;

    final isFixedMinute =
        localDateTime.minute == 0 || localDateTime.minute == 30;

    return isInsideWorkingHours && isFixedMinute;
  }

  Future<String> requestAppointment({
    required String doctorId,
    required DateTime startAtLocal,
    int durationMin = 30,
  }) async {
    if (doctorId.trim().isEmpty) {
      throw Exception("Doctor not found.");
    }

    if (durationMin != 30) {
      throw Exception("Only 30 minute appointments are supported right now.");
    }

    if (!_isValidFixedSlot(startAtLocal)) {
      throw Exception("Please select a valid 30-minute slot.");
    }

    final parentId = _parentId;

    final startUtc = startAtLocal.toUtc();
    final endUtc = startUtc.add(Duration(minutes: durationMin));

    final slotKey = _slotKeyUtc(startUtc);
    final slotDocId = "${doctorId}_$slotKey";

    final slotRef = _db.collection("doctorSlots").doc(slotDocId);
    final apptRef = _db.collection("appointments").doc();

    final chatRoomId = _chatRoomId(
      doctorId: doctorId,
      parentId: parentId,
    );

    await _db.runTransaction((tx) async {
      final slotSnap = await tx.get(slotRef);

      if (slotSnap.exists) {
        throw Exception("This time is already booked. Choose another slot.");
      }

      tx.set(slotRef, {
        "doctorId": doctorId,
        "parentId": parentId,
        "appointmentId": apptRef.id,
        "startAt": Timestamp.fromDate(startUtc),
        "endAt": Timestamp.fromDate(endUtc),
        "durationMin": durationMin,
        "status": "pending",
        "createdAt": FieldValue.serverTimestamp(),
        "updatedAt": FieldValue.serverTimestamp(),
      });

      tx.set(apptRef, {
        "doctorId": doctorId,
        "parentId": parentId,
        "startAt": Timestamp.fromDate(startUtc),
        "endAt": Timestamp.fromDate(endUtc),
        "durationMin": durationMin,
        "status": "pending",
        "chatRoomId": chatRoomId,
        "slotDocId": slotDocId,
        "parentPopupShown": false,
        "createdAt": FieldValue.serverTimestamp(),
        "updatedAt": FieldValue.serverTimestamp(),
      });
    });

    return apptRef.id;
  }

  Stream<DocumentSnapshot<Map<String, dynamic>>> appointmentById(
      String appointmentId,
      ) {
    return _db.collection("appointments").doc(appointmentId).snapshots();
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> latestParentAppointmentForDoctor({
    required String doctorId,
  }) {
    final parentId = _parentId;

    return _db
        .collection("appointments")
        .where("doctorId", isEqualTo: doctorId)
        .where("parentId", isEqualTo: parentId)
        .orderBy("updatedAt", descending: true)
        .limit(1)
        .snapshots();
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> bookedSlotsForDoctorDate({
    required String doctorId,
    required DateTime selectedDateLocal,
  }) {
    final startOfDayLocal = DateTime(
      selectedDateLocal.year,
      selectedDateLocal.month,
      selectedDateLocal.day,
    );

    final endOfDayLocal = startOfDayLocal.add(const Duration(days: 1));

    return _db
        .collection("doctorSlots")
        .where("doctorId", isEqualTo: doctorId)
        .where(
      "startAt",
      isGreaterThanOrEqualTo: Timestamp.fromDate(startOfDayLocal.toUtc()),
    )
        .where(
      "startAt",
      isLessThan: Timestamp.fromDate(endOfDayLocal.toUtc()),
    )
        .snapshots();
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> doctorPending(String doctorId) {
    return _db
        .collection("appointments")
        .where("doctorId", isEqualTo: doctorId)
        .where("status", isEqualTo: "pending")
        .orderBy("startAt")
        .snapshots();
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> doctorConfirmed(String doctorId) {
    return _db
        .collection("appointments")
        .where("doctorId", isEqualTo: doctorId)
        .where("status", isEqualTo: "confirmed")
        .orderBy("startAt")
        .snapshots();
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> doctorCompleted(String doctorId) {
    return _db
        .collection("appointments")
        .where("doctorId", isEqualTo: doctorId)
        .where("status", isEqualTo: "completed")
        .orderBy("startAt", descending: true)
        .snapshots();
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> parentAppointments(
      String parentId,
      ) {
    return _db
        .collection("appointments")
        .where("parentId", isEqualTo: parentId)
        .orderBy("updatedAt", descending: true)
        .snapshots();
  }

  Future<void> acceptAppointment({
    required String appointmentId,
    required String doctorId,
  }) async {
    final apptRef = _db.collection("appointments").doc(appointmentId);

    await _db.runTransaction((tx) async {
      final snap = await tx.get(apptRef);

      if (!snap.exists) {
        throw Exception("Appointment not found.");
      }

      final data = snap.data() as Map<String, dynamic>;

      if (data["status"] != "pending") {
        throw Exception("Already handled.");
      }

      final parentId = (data["parentId"] ?? "").toString();
      final savedDoctorId = (data["doctorId"] ?? doctorId).toString();

      if (parentId.isEmpty) {
        throw Exception("Parent not found.");
      }

      if (savedDoctorId.isEmpty) {
        throw Exception("Doctor not found.");
      }

      final endAt = data["endAt"];
      if (endAt is Timestamp && endAt.toDate().isBefore(DateTime.now())) {
        throw Exception("This appointment request has expired.");
      }

      final roomId = _chatRoomId(
        doctorId: savedDoctorId,
        parentId: parentId,
      );

      final roomRef = _db.collection("chatRooms").doc(roomId);
      final roomSnap = await tx.get(roomRef);

      tx.update(apptRef, {
        "status": "confirmed",
        "chatRoomId": roomId,
        "parentPopupShown": false,
        "updatedAt": FieldValue.serverTimestamp(),
      });

      if (roomSnap.exists) {
        tx.update(roomRef, {
          "doctorId": savedDoctorId,
          "parentId": parentId,
          "participants": [savedDoctorId, parentId],
          "status": "active",
          "lastAppointmentId": appointmentId,
          "updatedAt": FieldValue.serverTimestamp(),
        });
      } else {
        tx.set(roomRef, {
          "roomId": roomId,
          "doctorId": savedDoctorId,
          "parentId": parentId,
          "participants": [savedDoctorId, parentId],
          "status": "active",
          "createdAt": FieldValue.serverTimestamp(),
          "updatedAt": FieldValue.serverTimestamp(),
          "lastAppointmentId": appointmentId,
          "lastMessage": null,
          "lastMessageSenderId": null,
          "lastMessageAt": null,
        });
      }
    });
  }

  Future<void> declineAppointment({
    required String appointmentId,
    required String doctorId,
  }) async {
    final apptRef = _db.collection("appointments").doc(appointmentId);

    await _db.runTransaction((tx) async {
      final snap = await tx.get(apptRef);

      if (!snap.exists) {
        throw Exception("Appointment not found.");
      }

      final data = snap.data() as Map<String, dynamic>;

      if (data["status"] != "pending") {
        throw Exception("Already handled.");
      }

      final slotDocId = (data["slotDocId"] ?? "").toString();

      if (slotDocId.isNotEmpty) {
        tx.delete(_db.collection("doctorSlots").doc(slotDocId));
      } else {
        final ts = data["startAt"] as Timestamp;
        final savedDoctorId = (data["doctorId"] ?? doctorId).toString();
        final startUtc = ts.toDate().toUtc();
        final slotKey = _slotKeyUtc(startUtc);
        final oldSlotDocId = "${savedDoctorId}_$slotKey";

        tx.delete(_db.collection("doctorSlots").doc(oldSlotDocId));
      }

      tx.update(apptRef, {
        "status": "declined",
        "updatedAt": FieldValue.serverTimestamp(),
      });
    });
  }

  Future<void> cleanupExpiredAppointmentsForDoctor(String doctorId) async {
    if (doctorId.trim().isEmpty) return;

    final now = DateTime.now();

    await _cleanupStatusForDoctor(
      doctorId: doctorId,
      status: "pending",
      expiredStatus: "expired",
      now: now,
      deleteSlot: true,
    );

    await _cleanupStatusForDoctor(
      doctorId: doctorId,
      status: "confirmed",
      expiredStatus: "completed",
      now: now,
      deleteSlot: true,
    );
  }

  Future<void> _cleanupStatusForDoctor({
    required String doctorId,
    required String status,
    required String expiredStatus,
    required DateTime now,
    required bool deleteSlot,
  }) async {
    final snap = await _db
        .collection("appointments")
        .where("doctorId", isEqualTo: doctorId)
        .where("status", isEqualTo: status)
        .get();

    WriteBatch batch = _db.batch();
    int operations = 0;

    for (final doc in snap.docs) {
      final data = doc.data();
      final endAt = data["endAt"];

      if (endAt is! Timestamp) continue;

      final endDate = endAt.toDate();

      if (endDate.isAfter(now)) continue;

      batch.update(doc.reference, {
        "status": expiredStatus,
        "updatedAt": FieldValue.serverTimestamp(),
      });

      operations++;

      if (deleteSlot) {
        final slotDocId = (data["slotDocId"] ?? "").toString();

        if (slotDocId.isNotEmpty) {
          batch.delete(_db.collection("doctorSlots").doc(slotDocId));
          operations++;
        }
      }

      if (operations >= 450) {
        await batch.commit();
        batch = _db.batch();
        operations = 0;
      }
    }

    if (operations > 0) {
      await batch.commit();
    }
  }
}