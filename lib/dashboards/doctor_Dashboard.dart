import 'dart:async';
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';

import 'package:autitrustapp/auth/auth_cubit.dart';
import 'package:autitrustapp/core/themes/app_colors.dart';
import 'package:autitrustapp/core/themes/theme_cubit.dart';
import 'package:autitrustapp/dashboards/widgets/top_popup.dart';
import 'package:autitrustapp/storage/doctor_profile_prefs.dart';

class DoctorDashboard extends StatefulWidget {
  final Function(int) onTabChange;

  const DoctorDashboard({
    super.key,
    required this.onTabChange,
  });

  @override
  State<DoctorDashboard> createState() => _DoctorDashboardState();
}

class _DoctorDashboardState extends State<DoctorDashboard> {
  String _doctorName = "";
  String _doctorEmail = "";
  String _specialty = "";
  String _expYears = "";
  String _patients = "";
  String _rating = "";
  String _about = "";
  String? _imagePath;

  int _highRiskCount = 0;
  int _appointmentCount = 0;
  int _chatCount = 0;
  bool _summaryLoading = true;

  List<_PatientRiskItem> _patientRiskItems = [];
  bool _patientRiskLoading = true;

  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>?
  _appointmentsSubscription;
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>?
  _chatRoomsSubscription;

  final Set<String> _shownChatMessagePopups = {};
  final Map<String, StreamSubscription<QuerySnapshot<Map<String, dynamic>>>>
  _messagePopupSubscriptions = {};
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>?
  _chatPopupRoomsSubscription;

  int _dashboardRefreshToken = 0;

  String get _uid => FirebaseAuth.instance.currentUser!.uid;

  @override
  void initState() {
    super.initState();
    _loadDoctorProfile();
    _startDashboardListeners();
    _listenForIncomingChatMessages();
  }

  @override
  void dispose() {
    _appointmentsSubscription?.cancel();
    _chatRoomsSubscription?.cancel();
    _chatPopupRoomsSubscription?.cancel();

    for (final sub in _messagePopupSubscriptions.values) {
      sub.cancel();
    }

    _messagePopupSubscriptions.clear();
    super.dispose();
  }

  String _safeText(dynamic value) {
    final text = (value ?? "").toString().trim();
    if (text.isEmpty) return "Unknown";
    return text;
  }

  String _extractChildName(Map<String, dynamic> data) {
    return _safeText(
      data["childName"] ??
          data["child_name"] ??
          data["childFullName"] ??
          data["child_full_name"] ??
          data["name"],
    );
  }

  String _extractChildAge(Map<String, dynamic> data) {
    return _safeText(
      data["childAge"] ??
          data["child_age"] ??
          data["age"],
    );
  }

  String _extractChildGender(Map<String, dynamic> data) {
    return _safeText(
      data["childGender"] ??
          data["child_gender"] ??
          data["gender"],
    );
  }

  String _extractRiskLevel(Map<String, dynamic> data) {
    return _safeText(
      data["risk"] ??
          data["riskLevel"] ??
          data["risk_level"] ??
          data["riskCategory"] ??
          data["risk_category"] ??
          data["riskStatus"] ??
          data["risk_status"] ??
          data["category"],
    );
  }

  bool _isConfirmedAppointment(Map<String, dynamic> data) {
    final status = (data["status"] ??
        data["appointmentStatus"] ??
        data["appointment_status"] ??
        "")
        .toString()
        .trim()
        .toLowerCase();

    return status == "confirmed";
  }

  String _riskSentence(String riskLevel) {
    final risk = riskLevel.toLowerCase();

    if (risk.contains("high")) {
      return "This child needs close attention. Review the latest assessment and guide the parent with a proper therapy plan.";
    }

    if (risk.contains("medium")) {
      return "This child shows some areas that need support. Regular monitoring and guided activities can help improve progress.";
    }

    if (risk.contains("low")) {
      return "This child is currently showing stable signs. Keep following suggested activities and continue normal monitoring.";
    }

    return "No clear risk result is available yet. Ask the parent to complete an assessment so progress can be reviewed.";
  }

  Color _riskColor(String riskLevel) {
    final risk = riskLevel.toLowerCase();

    if (risk.contains("high")) return Colors.redAccent;
    if (risk.contains("medium")) return AppColors.accentOrange;
    if (risk.contains("low")) return Colors.green;

    return AppColors.medicalTeal;
  }

  IconData _riskIcon(String riskLevel) {
    final risk = riskLevel.toLowerCase();

    if (risk.contains("high")) {
      return Icons.warning_amber_rounded;
    }

    if (risk.contains("medium")) {
      return Icons.report_problem_rounded;
    }

    if (risk.contains("low")) {
      return Icons.verified_rounded;
    }

    return Icons.help_outline_rounded;
  }

  int _riskRank(String riskLevel) {
    final risk = riskLevel.toLowerCase();

    if (risk.contains("high")) return 0;
    if (risk.contains("medium")) return 1;
    if (risk.contains("low")) return 2;

    return 3;
  }

  Future<void> _loadDoctorProfile() async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) return;

    final uid = user.uid;

    final localData = await DoctorProfilePrefs.load(uid);

    final doc =
    await FirebaseFirestore.instance.collection("users").doc(uid).get();

    final firestoreData = doc.data();

    final firestoreName = (firestoreData?["name"] ?? "").toString();
    final firestoreEmail =
    (firestoreData?["email"] ?? user.email ?? "").toString();
    final firestoreSpecialty =
    (firestoreData?["specialty"] ?? "").toString();
    final firestoreExpYears =
    (firestoreData?["expYears"] ?? "").toString();
    final firestorePatients =
    (firestoreData?["patients"] ?? "").toString();
    final firestoreRating = (firestoreData?["rate"] ?? "").toString();
    final firestoreAbout = (firestoreData?["about"] ?? "").toString();
    final firestoreImagePath =
    (firestoreData?["doctorImagePath"] ?? "").toString();

    if (!mounted) return;

    setState(() {
      _doctorName =
      localData.name.isNotEmpty ? localData.name : firestoreName;

      _doctorEmail =
      localData.email.isNotEmpty ? localData.email : firestoreEmail;

      _specialty = localData.specialty.isNotEmpty
          ? localData.specialty
          : firestoreSpecialty;

      _expYears = localData.expYears.isNotEmpty
          ? localData.expYears
          : firestoreExpYears;

      _patients = localData.patients.isNotEmpty
          ? localData.patients
          : firestorePatients;

      _rating =
      localData.rating.isNotEmpty ? localData.rating : firestoreRating;

      _about = localData.about.isNotEmpty ? localData.about : firestoreAbout;

      _imagePath = localData.imagePath?.isNotEmpty == true
          ? localData.imagePath
          : firestoreImagePath;
    });
  }

  void _startDashboardListeners() {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      if (mounted) {
        setState(() {
          _summaryLoading = false;
          _patientRiskLoading = false;
        });
      }
      return;
    }

    final doctorId = user.uid;

    if (mounted) {
      setState(() {
        _summaryLoading = true;
        _patientRiskLoading = true;
      });
    }

    _appointmentsSubscription?.cancel();
    _appointmentsSubscription = FirebaseFirestore.instance
        .collection("appointments")
        .where("doctorId", isEqualTo: doctorId)
        .snapshots()
        .listen(
          (appointmentSnap) {
        _handleAppointmentsSnapshot(appointmentSnap);
      },
      onError: (error) {
        debugPrint("Appointments listener error: $error");

        if (!mounted) return;

        setState(() {
          _appointmentCount = 0;
          _highRiskCount = 0;
          _patientRiskItems = [];
          _summaryLoading = false;
          _patientRiskLoading = false;
        });
      },
    );

    _chatRoomsSubscription?.cancel();
    _chatRoomsSubscription = FirebaseFirestore.instance
        .collection("chatRooms")
        .where("participants", arrayContains: doctorId)
        .snapshots()
        .listen(
          (chatSnap) {
        if (!mounted) return;

        setState(() {
          _chatCount = chatSnap.docs.length;
        });
      },
      onError: (error) {
        debugPrint("Chat rooms listener error: $error");
      },
    );
  }

  void _listenForIncomingChatMessages() {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) return;

    final doctorId = user.uid;

    _chatPopupRoomsSubscription?.cancel();
    _chatPopupRoomsSubscription = FirebaseFirestore.instance
        .collection("chatRooms")
        .where("participants", arrayContains: doctorId)
        .snapshots()
        .listen(
          (roomSnapshot) {
        final activeRoomIds = roomSnapshot.docs.map((doc) => doc.id).toSet();

        final removedRoomIds = _messagePopupSubscriptions.keys
            .where((roomId) => !activeRoomIds.contains(roomId))
            .toList();

        for (final roomId in removedRoomIds) {
          _messagePopupSubscriptions[roomId]?.cancel();
          _messagePopupSubscriptions.remove(roomId);
        }

        for (final roomDoc in roomSnapshot.docs) {
          final roomId = roomDoc.id;

          if (_messagePopupSubscriptions.containsKey(roomId)) continue;

          _messagePopupSubscriptions[roomId] = FirebaseFirestore.instance
              .collection("chatRooms")
              .doc(roomId)
              .collection("messages")
              .where("receiverId", isEqualTo: doctorId)
              .where("sendStatus", isEqualTo: "sent")
              .orderBy("createdAt", descending: true)
              .limit(1)
              .snapshots()
              .listen(
                (messageSnapshot) async {
              if (messageSnapshot.docs.isEmpty) return;

              final latestDoc = messageSnapshot.docs.first;
              final data = latestDoc.data();
              final popupKey = "$roomId/${latestDoc.id}";

              if (_shownChatMessagePopups.contains(popupKey)) return;

              final senderId = (data["senderId"] ?? "").toString().trim();
              final receiverId = (data["receiverId"] ?? "").toString().trim();
              final sendStatus = (data["sendStatus"] ?? "sent").toString();
              final readStatus = (data["readStatus"] ?? "unread").toString();
              final isVisibleToReceiver = data["isVisibleToReceiver"] != false;
              final popupAlreadyShown = data["doctorDashboardPopupShown"] == true;

              if (senderId.isEmpty) return;
              if (senderId == doctorId) return;
              if (receiverId != doctorId) return;
              if (sendStatus != "sent") return;
              if (readStatus == "read") return;
              if (!isVisibleToReceiver) return;
              if (popupAlreadyShown) return;

              _shownChatMessagePopups.add(popupKey);

              String senderName = "Parent";

              try {
                final senderDoc = await FirebaseFirestore.instance
                    .collection("users")
                    .doc(senderId)
                    .get();

                final senderData = senderDoc.data() ?? {};
                final name = (senderData["name"] ??
                    senderData["childName"] ??
                    senderData["child_name"] ??
                    senderData["email"] ??
                    "")
                    .toString()
                    .trim();

                if (name.isNotEmpty) {
                  senderName = name;
                }
              } catch (e) {
                debugPrint("Failed to fetch chat sender name: $e");
              }

              final messageType = (data["messageType"] ?? "text").toString();

              String popupMessage;

              if (messageType == "image") {
                popupMessage = "$senderName sent you an image.";
              } else if (messageType == "video") {
                popupMessage = "$senderName sent you a video.";
              } else {
                popupMessage = "$senderName sent you a new message.";
              }

              WidgetsBinding.instance.addPostFrameCallback((_) {
                if (!mounted) return;

                TopPopup.showSuccess(
                  context,
                  title: "New Chat Message",
                  message: popupMessage,
                );
              });

              try {
                await FirebaseFirestore.instance
                    .collection("chatRooms")
                    .doc(roomId)
                    .collection("messages")
                    .doc(latestDoc.id)
                    .update({
                  "doctorDashboardPopupShown": true,
                });
              } catch (e) {
                debugPrint("Failed to mark doctorDashboardPopupShown: $e");
              }
            },
            onError: (error) {
              debugPrint("Doctor chat message popup listener error: $error");
            },
          );
        }
      },
      onError: (error) {
        debugPrint("Doctor chat rooms popup listener error: $error");
      },
    );
  }

  Future<void> _manualRefreshDashboard() async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) return;

    final appointmentSnap = await FirebaseFirestore.instance
        .collection("appointments")
        .where("doctorId", isEqualTo: user.uid)
        .get();

    await _handleAppointmentsSnapshot(appointmentSnap);

    final chatSnap = await FirebaseFirestore.instance
        .collection("chatRooms")
        .where("participants", arrayContains: user.uid)
        .get();

    if (!mounted) return;

    setState(() {
      _chatCount = chatSnap.docs.length;
    });
  }

  Future<void> _handleAppointmentsSnapshot(
      QuerySnapshot<Map<String, dynamic>> appointmentSnap,
      ) async {
    final int currentToken = ++_dashboardRefreshToken;

    final Set<String> patientIds = {};
    int confirmedAppointmentTotal = 0;

    for (final doc in appointmentSnap.docs) {
      final data = doc.data();

      if (!_isConfirmedAppointment(data)) continue;

      confirmedAppointmentTotal++;

      final parentId = (data["parentId"] ?? "").toString().trim();

      if (parentId.isNotEmpty) {
        patientIds.add(parentId);
      }
    }

    if (mounted) {
      setState(() {
        _summaryLoading = true;
        _patientRiskLoading = true;
        _appointmentCount = confirmedAppointmentTotal;
      });
    }

    try {
      final loadedPatients = await _loadPatientRiskItems(patientIds);

      if (!mounted || currentToken != _dashboardRefreshToken) return;

      final highRiskTotal = loadedPatients.where((patient) {
        return patient.riskLevel.toLowerCase().contains("high");
      }).length;

      setState(() {
        _appointmentCount = confirmedAppointmentTotal;
        _highRiskCount = highRiskTotal;
        _patientRiskItems = loadedPatients;
        _summaryLoading = false;
        _patientRiskLoading = false;
      });
    } catch (e) {
      debugPrint("Dashboard live refresh error: $e");

      if (!mounted || currentToken != _dashboardRefreshToken) return;

      setState(() {
        _appointmentCount = confirmedAppointmentTotal;
        _highRiskCount = 0;
        _patientRiskItems = [];
        _summaryLoading = false;
        _patientRiskLoading = false;
      });
    }
  }

  Future<List<_PatientRiskItem>> _loadPatientRiskItems(
      Set<String> patientIds,
      ) async {
    final List<_PatientRiskItem> loadedPatients = [];

    for (final patientId in patientIds) {
      final userDoc = await FirebaseFirestore.instance
          .collection("users")
          .doc(patientId)
          .get();

      final userData = userDoc.data() ?? {};

      final childName = _extractChildName(userData);
      final childAge = _extractChildAge(userData);
      final childGender = _extractChildGender(userData);

      String riskLevel = "Unknown";
      Timestamp? latestRiskTime;

      final riskSnap = await FirebaseFirestore.instance
          .collection("users")
          .doc(patientId)
          .collection("risk_history")
          .orderBy("createdAt", descending: true)
          .limit(1)
          .get();

      if (riskSnap.docs.isNotEmpty) {
        final riskData = riskSnap.docs.first.data();
        riskLevel = _extractRiskLevel(riskData);

        final createdAt = riskData["createdAt"];
        if (createdAt is Timestamp) {
          latestRiskTime = createdAt;
        }
      }

      loadedPatients.add(
        _PatientRiskItem(
          patientId: patientId,
          childName: childName,
          childAge: childAge,
          childGender: childGender,
          riskLevel: riskLevel,
          subtitle: _riskSentence(riskLevel),
          latestRiskTime: latestRiskTime,
        ),
      );
    }

    loadedPatients.sort((a, b) {
      final riskCompare = _riskRank(a.riskLevel).compareTo(
        _riskRank(b.riskLevel),
      );

      if (riskCompare != 0) return riskCompare;

      final aTime = a.latestRiskTime?.millisecondsSinceEpoch ?? 0;
      final bTime = b.latestRiskTime?.millisecondsSinceEpoch ?? 0;

      return bTime.compareTo(aTime);
    });

    return loadedPatients;
  }

  Map<String, String> get _doctorMap {
    return {
      "name": _doctorName,
      "email": _doctorEmail,
      "specialty": _specialty,
      "expYears": _expYears,
      "patients": _patients,
      "rate": _rating,
      "about": _about,
      "imagePath": _imagePath ?? "",
      "source": "doctor_dashboard",
    };
  }

  Future<void> _saveDoctorProfile() async {
    await DoctorProfilePrefs.save(
      _uid,
      DoctorProfileData(
        name: _doctorName,
        email: _doctorEmail,
        specialty: _specialty,
        expYears: _expYears,
        patients: _patients,
        rating: _rating,
        about: _about,
        imagePath: _imagePath,
      ),
    );
  }

  Future<void> _pickDoctorImage(StateSetter setDialogState) async {
    final picker = ImagePicker();

    final image = await picker.pickImage(
      source: ImageSource.gallery,
      imageQuality: 80,
    );

    if (image != null) {
      setDialogState(() {
        _imagePath = image.path;
      });

      setState(() {
        _imagePath = image.path;
      });
    }
  }

  Future<void> _removeDoctorImage(StateSetter setDialogState) async {
    setDialogState(() {
      _imagePath = null;
    });

    setState(() {
      _imagePath = null;
    });

    await DoctorProfilePrefs.save(
      _uid,
      DoctorProfileData(
        name: _doctorName,
        email: _doctorEmail,
        specialty: _specialty,
        expYears: _expYears,
        patients: _patients,
        rating: _rating,
        about: _about,
        imagePath: null,
      ),
    );
  }

  void _showEditDoctorProfileDialog(BuildContext context, bool isDark) {
    final nameController = TextEditingController(text: _doctorName);

    showDialog(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              backgroundColor: isDark ? AppColors.darkSurface : Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(28),
              ),
              titlePadding: const EdgeInsets.fromLTRB(22, 22, 22, 8),
              contentPadding: const EdgeInsets.fromLTRB(22, 10, 22, 8),
              actionsPadding: const EdgeInsets.fromLTRB(16, 6, 16, 16),
              title: Row(
                children: [
                  Container(
                    height: 42,
                    width: 42,
                    decoration: BoxDecoration(
                      color: AppColors.medicalTeal.withOpacity(0.12),
                      borderRadius: BorderRadius.circular(15),
                    ),
                    child: const Icon(
                      Icons.edit_note_rounded,
                      color: AppColors.medicalTeal,
                      size: 24,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      "Edit Profile",
                      style: TextStyle(
                        color: isDark ? Colors.white : AppColors.navyPrimary,
                        fontWeight: FontWeight.w900,
                        fontSize: 20,
                      ),
                    ),
                  ),
                ],
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "Profile Photo",
                      style: TextStyle(
                        color: isDark ? Colors.white70 : AppColors.textMuted,
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Center(
                      child: Stack(
                        alignment: Alignment.bottomRight,
                        children: [
                          Container(
                            padding: const EdgeInsets.all(4),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              gradient: const LinearGradient(
                                colors: [
                                  Color(0xFF007CC2),
                                  Color(0xFF00AFC1),
                                ],
                              ),
                              boxShadow: [
                                BoxShadow(
                                  color:
                                  AppColors.medicalTeal.withOpacity(0.22),
                                  blurRadius: 18,
                                  offset: const Offset(0, 8),
                                ),
                              ],
                            ),
                            child: CircleAvatar(
                              radius: 48,
                              backgroundColor:
                              isDark ? AppColors.darkSurface2 : Colors.white,
                              backgroundImage:
                              (_imagePath != null && _imagePath!.isNotEmpty)
                                  ? FileImage(File(_imagePath!))
                                  : null,
                              child:
                              (_imagePath == null || _imagePath!.isEmpty)
                                  ? const Icon(
                                Icons.camera_alt_rounded,
                                color: AppColors.medicalTeal,
                                size: 34,
                              )
                                  : null,
                            ),
                          ),
                          InkWell(
                            onTap: () => _pickDoctorImage(setDialogState),
                            borderRadius: BorderRadius.circular(999),
                            child: Container(
                              height: 36,
                              width: 36,
                              decoration: BoxDecoration(
                                color: AppColors.medicalTeal,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color:
                                  isDark ? AppColors.darkSurface : Colors.white,
                                  width: 3,
                                ),
                              ),
                              child: const Icon(
                                Icons.camera_alt_rounded,
                                color: Colors.white,
                                size: 18,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        TextButton.icon(
                          onPressed: () => _pickDoctorImage(setDialogState),
                          icon: const Icon(
                            Icons.image_rounded,
                            color: AppColors.medicalTeal,
                            size: 19,
                          ),
                          label: const Text(
                            "Select Image",
                            style: TextStyle(
                              color: AppColors.medicalTeal,
                              fontWeight: FontWeight.w800,
                            ),
                          ),
                        ),
                        if (_imagePath != null && _imagePath!.isNotEmpty) ...[
                          const SizedBox(width: 6),
                          TextButton.icon(
                            onPressed: () => _removeDoctorImage(setDialogState),
                            icon: const Icon(
                              Icons.delete_outline_rounded,
                              color: Colors.redAccent,
                              size: 19,
                            ),
                            label: const Text(
                              "Remove",
                              style: TextStyle(
                                color: Colors.redAccent,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 18),
                    Text(
                      "Doctor Name",
                      style: TextStyle(
                        color: isDark ? Colors.white70 : AppColors.textMuted,
                        fontSize: 13,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    const SizedBox(height: 8),
                    TextField(
                      controller: nameController,
                      textInputAction: TextInputAction.done,
                      decoration: InputDecoration(
                        hintText: "Enter doctor name",
                        prefixIcon: const Icon(
                          Icons.person_outline_rounded,
                          color: AppColors.medicalTeal,
                        ),
                        filled: true,
                        fillColor: isDark
                            ? AppColors.darkSurface2
                            : const Color(0xFFF7F9FC),
                        hintStyle: TextStyle(
                          color:
                          isDark ? AppColors.darkTextSecondary : Colors.grey,
                        ),
                        contentPadding: const EdgeInsets.symmetric(
                          horizontal: 16,
                          vertical: 15,
                        ),
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(18),
                          borderSide: BorderSide(
                            color: isDark
                                ? AppColors.darkBorder
                                : Colors.grey.shade200,
                          ),
                        ),
                        enabledBorder: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(18),
                          borderSide: BorderSide(
                            color: isDark
                                ? AppColors.darkBorder
                                : Colors.grey.shade200,
                          ),
                        ),
                        focusedBorder: const OutlineInputBorder(
                          borderRadius: BorderRadius.all(Radius.circular(18)),
                          borderSide: BorderSide(
                            color: AppColors.medicalTeal,
                            width: 1.4,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Container(
                      width: double.infinity,
                      padding: const EdgeInsets.all(13),
                      decoration: BoxDecoration(
                        color: AppColors.medicalTeal.withOpacity(
                          isDark ? 0.12 : 0.07,
                        ),
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(
                          color: AppColors.medicalTeal.withOpacity(0.14),
                        ),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          const Icon(
                            Icons.info_outline_rounded,
                            color: AppColors.medicalTeal,
                            size: 19,
                          ),
                          const SizedBox(width: 9),
                          Expanded(
                            child: Text(
                              "Only profile image and doctor name can be changed from here.",
                              style: TextStyle(
                                color:
                                isDark ? Colors.white70 : AppColors.textMuted,
                                fontSize: 12,
                                fontWeight: FontWeight.w600,
                                height: 1.35,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: Text(
                    "Cancel",
                    style: TextStyle(
                      color: isDark ? Colors.white70 : AppColors.textMuted,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                ),
                ElevatedButton.icon(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.medicalTeal,
                    elevation: 0,
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 12,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(15),
                    ),
                  ),
                  onPressed: () async {
                    setState(() {
                      _doctorName = nameController.text.trim();
                    });

                    await _saveDoctorProfile();

                    if (!context.mounted) return;

                    Navigator.pop(dialogContext);
                  },
                  icon: const Icon(
                    Icons.check_rounded,
                    color: Colors.white,
                    size: 19,
                  ),
                  label: const Text(
                    "Save",
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  Widget _doctorInput(String hint, TextEditingController controller) {
    return TextField(
      controller: controller,
      decoration: _doctorInputDecoration(hint),
    );
  }

  InputDecoration _doctorInputDecoration(String hint) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return InputDecoration(
      hintText: hint,
      filled: true,
      fillColor: isDark ? AppColors.darkSurface2 : const Color(0xFFF7F9FC),
      hintStyle: TextStyle(
        color: isDark ? AppColors.darkTextSecondary : Colors.grey,
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(
          color: isDark ? AppColors.darkBorder : Colors.grey.shade200,
        ),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(
          color: isDark ? AppColors.darkBorder : Colors.grey.shade200,
        ),
      ),
      focusedBorder: const OutlineInputBorder(
        borderRadius: BorderRadius.all(Radius.circular(16)),
        borderSide: BorderSide(
          color: AppColors.medicalTeal,
          width: 1.3,
        ),
      ),
    );
  }

  String get _displayName {
    if (_doctorName.trim().isNotEmpty) return _doctorName.trim();
    return "Complete Doctor Profile";
  }

  String get _displaySpecialty {
    if (_specialty.trim().isNotEmpty) return _specialty.trim();
    return "Specialty not added";
  }

  String get _displayRating {
    if (_rating.trim().isNotEmpty) return "$_rating Rating";
    return "Rating not added";
  }

  bool get _hasDoctorProfile {
    return _doctorName.trim().isNotEmpty ||
        _specialty.trim().isNotEmpty ||
        _about.trim().isNotEmpty;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final titleColor = isDark ? Colors.white : AppColors.navyPrimary;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        elevation: 0,
        centerTitle: false,
        backgroundColor: theme.appBarTheme.backgroundColor,
        title: Text(
          "Doctor Dashboard",
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: titleColor,
            fontWeight: FontWeight.w800,
            fontSize: 20,
          ),
        ),
        actions: [
          IconButton(
            icon: const Icon(
              Icons.notifications_none_rounded,
              color: AppColors.medicalTeal,
            ),
            onPressed: () => widget.onTabChange(4),
          ),
          PopupMenuButton<String>(
            icon: Icon(Icons.more_vert_rounded, color: titleColor),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
            ),
            offset: const Offset(0, 50),
            onSelected: (value) async {
              if (value == 'theme') {
                _showThemeDialog(context, isDark);
              } else if (value == 'logout') {
                await context.read<AuthCubit>().logout();
                await context.read<ThemeCubit>().resetTheme();

                if (!context.mounted) return;
                context.go('/login');
              }
            },
            itemBuilder: (BuildContext context) => [
              const PopupMenuItem(
                value: 'theme',
                child: Row(
                  children: [
                    Icon(Icons.palette_outlined, size: 20),
                    SizedBox(width: 12),
                    Text("App Theme"),
                  ],
                ),
              ),
              const PopupMenuItem(
                value: 'support',
                child: Row(
                  children: [
                    Icon(Icons.help_outline, size: 20),
                    SizedBox(width: 12),
                    Text("Help & Support"),
                  ],
                ),
              ),
              const PopupMenuDivider(),
              const PopupMenuItem(
                value: 'logout',
                child: Row(
                  children: [
                    Icon(
                      Icons.logout_rounded,
                      size: 20,
                      color: Colors.redAccent,
                    ),
                    SizedBox(width: 12),
                    Text(
                      "Logout",
                      style: TextStyle(
                        color: Colors.redAccent,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ],
      ),
      body: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) {
            final bool isSmallScreen = constraints.maxWidth < 370;

            final double horizontalPadding = isSmallScreen ? 14 : 20;
            final double contentWidth =
                constraints.maxWidth - (horizontalPadding * 2);

            return RefreshIndicator(
              color: AppColors.medicalTeal,
              onRefresh: () async {
                await _loadDoctorProfile();
                await _manualRefreshDashboard();
              },
              child: SingleChildScrollView(
                physics: const BouncingScrollPhysics(),
                padding: EdgeInsets.fromLTRB(
                  horizontalPadding,
                  10,
                  horizontalPadding,
                  120,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _buildHeroHeader(context, isDark, isSmallScreen),
                    const SizedBox(height: 24),
                    _buildSectionHeader("Dashboard Summary", titleColor),
                    const SizedBox(height: 14),
                    _buildResponsiveSummaryCards(
                      isDark,
                      contentWidth,
                    ),
                    const SizedBox(height: 24),
                    _buildSectionHeader("Patient Risk Overview", titleColor),
                    const SizedBox(height: 12),
                    _buildPatientRiskOverviewList(isDark),
                    const SizedBox(height: 24),
                    _buildSectionHeader("Clinical Management", titleColor),
                    const SizedBox(height: 14),
                    _buildResponsiveActionTiles(
                      context,
                      isDark,
                      contentWidth,
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildHeroHeader(
      BuildContext context,
      bool isDark,
      bool isSmallScreen,
      ) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(isSmallScreen ? 16 : 18),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurface : Colors.white,
        borderRadius: BorderRadius.circular(30),
        border: Border.all(
          color: isDark ? AppColors.darkBorder : AppColors.lightCardBorder,
        ),
        boxShadow: isDark
            ? []
            : [
          BoxShadow(
            color: Colors.black.withOpacity(0.055),
            blurRadius: 20,
            offset: const Offset(0, 10),
          ),
        ],
      ),
      child: Column(
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [
                  Color(0xFF007CC2),
                  Color(0xFF00AFC1),
                ],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
              borderRadius: BorderRadius.circular(24),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    color: Colors.white.withOpacity(0.16),
                    border: Border.all(
                      color: Colors.white.withOpacity(0.25),
                    ),
                  ),
                  child: CircleAvatar(
                    radius: isSmallScreen ? 32 : 38,
                    backgroundColor: Colors.white.withOpacity(0.18),
                    backgroundImage:
                    (_imagePath != null && _imagePath!.isNotEmpty)
                        ? FileImage(File(_imagePath!))
                        : null,
                    child: (_imagePath == null || _imagePath!.isEmpty)
                        ? const Icon(
                      Icons.camera_alt_rounded,
                      color: Colors.white,
                      size: 34,
                    )
                        : null,
                  ),
                ),
                const SizedBox(width: 15),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        _hasDoctorProfile
                            ? "Clinical Workspace"
                            : "Setup Required",
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: Colors.white.withOpacity(0.78),
                          fontSize: 12.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        _displayName,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: isSmallScreen ? 20 : 22,
                          fontWeight: FontWeight.w900,
                          height: 1.1,
                          letterSpacing: -0.3,
                        ),
                      ),
                      const SizedBox(height: 7),
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          _doctorChip(
                            icon: Icons.badge_outlined,
                            text: _displaySpecialty,
                          ),
                          _doctorChip(
                            icon: Icons.star_rounded,
                            text: _displayRating,
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: InkWell(
                  onTap: () => _showEditDoctorProfileDialog(context, isDark),
                  borderRadius: BorderRadius.circular(18),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 13,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.medicalTeal.withOpacity(
                        isDark ? 0.14 : 0.08,
                      ),
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: AppColors.medicalTeal.withOpacity(0.16),
                      ),
                    ),
                    child: const Row(
                      children: [
                        Icon(
                          Icons.edit_note_rounded,
                          color: AppColors.medicalTeal,
                          size: 22,
                        ),
                        SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            "Edit profile",
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: AppColors.medicalTeal,
                              fontWeight: FontWeight.w800,
                              fontSize: 13.5,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: InkWell(
                  onTap: () => context.push(
                    '/doctordetails',
                    extra: _doctorMap,
                  ),
                  borderRadius: BorderRadius.circular(18),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 14,
                      vertical: 13,
                    ),
                    decoration: BoxDecoration(
                      color: AppColors.accentOrange.withOpacity(
                        isDark ? 0.14 : 0.08,
                      ),
                      borderRadius: BorderRadius.circular(18),
                      border: Border.all(
                        color: AppColors.accentOrange.withOpacity(0.16),
                      ),
                    ),
                    child: const Row(
                      children: [
                        Icon(
                          Icons.person_search_rounded,
                          color: AppColors.accentOrange,
                          size: 22,
                        ),
                        SizedBox(width: 10),
                        Expanded(
                          child: Text(
                            "View details",
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: AppColors.accentOrange,
                              fontWeight: FontWeight.w800,
                              fontSize: 13.5,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _doctorChip({
    required IconData icon,
    required String text,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(0.16),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: Colors.white.withOpacity(0.18),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            color: Colors.white,
            size: 14,
          ),
          const SizedBox(width: 5),
          Flexible(
            child: Text(
              text,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 11.5,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildResponsiveSummaryCards(bool isDark, double maxWidth) {
    final double spacing = maxWidth < 360 ? 8 : 10;
    final double cardWidth = (maxWidth - (spacing * 2)) / 3;

    final String highRiskValue =
    _summaryLoading ? "..." : _highRiskCount.toString().padLeft(2, "0");

    final String appointmentValue = _summaryLoading
        ? "..."
        : _appointmentCount.toString().padLeft(2, "0");

    final String chatValue =
    _summaryLoading ? "..." : _chatCount.toString().padLeft(2, "0");

    return Row(
      children: [
        SizedBox(
          width: cardWidth,
          child: _buildMiniStatCard(
            isDark: isDark,
            title: "High Risk",
            value: highRiskValue,
            icon: Icons.priority_high_rounded,
            color: Colors.redAccent,
          ),
        ),
        SizedBox(width: spacing),
        SizedBox(
          width: cardWidth,
          child: _buildMiniStatCard(
            isDark: isDark,
            title: "Appointments",
            value: appointmentValue,
            icon: Icons.event_available_rounded,
            color: AppColors.medicalTeal,
          ),
        ),
        SizedBox(width: spacing),
        SizedBox(
          width: cardWidth,
          child: _buildMiniStatCard(
            isDark: isDark,
            title: "Chats",
            value: chatValue,
            icon: Icons.chat_rounded,
            color: Colors.green,
          ),
        ),
      ],
    );
  }

  Widget _buildPatientRiskOverviewList(bool isDark) {
    if (_patientRiskLoading) {
      return Column(
        children: List.generate(
          2,
              (index) => Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                color: isDark ? AppColors.darkSurface : Colors.white,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(
                  color:
                  isDark ? AppColors.darkBorder : AppColors.lightCardBorder,
                ),
              ),
              child: Row(
                children: [
                  Container(
                    height: 54,
                    width: 54,
                    decoration: BoxDecoration(
                      color: AppColors.medicalTeal.withOpacity(0.10),
                      borderRadius: BorderRadius.circular(18),
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Container(
                          height: 12,
                          width: 140,
                          decoration: BoxDecoration(
                            color: Colors.grey.withOpacity(0.25),
                            borderRadius: BorderRadius.circular(99),
                          ),
                        ),
                        const SizedBox(height: 10),
                        Container(
                          height: 10,
                          width: double.infinity,
                          decoration: BoxDecoration(
                            color: Colors.grey.withOpacity(0.18),
                            borderRadius: BorderRadius.circular(99),
                          ),
                        ),
                        const SizedBox(height: 8),
                        Container(
                          height: 10,
                          width: 180,
                          decoration: BoxDecoration(
                            color: Colors.grey.withOpacity(0.18),
                            borderRadius: BorderRadius.circular(99),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
    }

    if (_patientRiskItems.isEmpty) {
      return Container(
        width: double.infinity,
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: isDark ? AppColors.darkSurface : Colors.white,
          borderRadius: BorderRadius.circular(24),
          border: Border.all(
            color: isDark ? AppColors.darkBorder : AppColors.lightCardBorder,
          ),
        ),
        child: Row(
          children: [
            Container(
              height: 52,
              width: 52,
              decoration: BoxDecoration(
                color: AppColors.medicalTeal.withOpacity(0.12),
                borderRadius: BorderRadius.circular(18),
              ),
              child: const Icon(
                Icons.people_outline_rounded,
                color: AppColors.medicalTeal,
              ),
            ),
            const SizedBox(width: 13),
            Expanded(
              child: Text(
                "No patient risk history found yet.",
                style: TextStyle(
                  color: isDark ? Colors.white70 : AppColors.textMuted,
                  fontWeight: FontWeight.w700,
                  height: 1.35,
                ),
              ),
            ),
          ],
        ),
      );
    }

    return Column(
      children: _patientRiskItems.map((patient) {
        return Padding(
          padding: const EdgeInsets.only(bottom: 12),
          child: _buildDynamicPatientRiskCard(
            patient: patient,
            isDark: isDark,
          ),
        );
      }).toList(),
    );
  }

  Widget _buildDynamicPatientRiskCard({
    required _PatientRiskItem patient,
    required bool isDark,
  }) {
    final riskColor = _riskColor(patient.riskLevel);
    final riskIcon = _riskIcon(patient.riskLevel);

    final Color cardColor = isDark ? AppColors.darkSurface : Colors.white;
    final Color titleColor = isDark ? Colors.white : AppColors.navyPrimary;
    final Color subtitleColor =
    isDark ? Colors.white.withOpacity(0.66) : AppColors.textMuted;

    return Container(
      width: double.infinity,
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: isDark ? AppColors.darkBorder : AppColors.lightCardBorder,
        ),
        boxShadow: isDark
            ? [
          BoxShadow(
            color: Colors.black.withOpacity(0.16),
            blurRadius: 12,
            offset: const Offset(0, 6),
          ),
        ]
            : [
          BoxShadow(
            color: Colors.black.withOpacity(0.045),
            blurRadius: 16,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(24),
        child: Stack(
          children: [
            Positioned(
              left: 0,
              top: 0,
              bottom: 0,
              child: Container(
                width: 6,
                color: riskColor,
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(18, 16, 16, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        height: 56,
                        width: 56,
                        decoration: BoxDecoration(
                          color: riskColor.withOpacity(isDark ? 0.16 : 0.10),
                          borderRadius: BorderRadius.circular(19),
                          border: Border.all(
                            color: riskColor.withOpacity(0.22),
                          ),
                        ),
                        child: Icon(
                          riskIcon,
                          color: riskColor,
                          size: 28,
                        ),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              patient.childName,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: titleColor,
                                fontSize: 16.5,
                                fontWeight: FontWeight.w900,
                                height: 1.15,
                                letterSpacing: -0.2,
                              ),
                            ),
                            const SizedBox(height: 7),
                            Wrap(
                              spacing: 8,
                              runSpacing: 8,
                              children: [
                                _patientInfoChip(
                                  isDark: isDark,
                                  icon: Icons.cake_outlined,
                                  text: "Age: ${patient.childAge}",
                                ),
                                _patientInfoChip(
                                  isDark: isDark,
                                  icon: Icons.person_outline_rounded,
                                  text: "Gender: ${patient.childGender}",
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 12,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: riskColor.withOpacity(isDark ? 0.16 : 0.09),
                      borderRadius: BorderRadius.circular(999),
                      border: Border.all(
                        color: riskColor.withOpacity(0.22),
                      ),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Container(
                          height: 7,
                          width: 7,
                          decoration: BoxDecoration(
                            color: riskColor,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const SizedBox(width: 7),
                        Text(
                          patient.riskLevel,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            color: riskColor,
                            fontWeight: FontWeight.w900,
                            fontSize: 11.5,
                            letterSpacing: 0.1,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 10),
                  Text(
                    patient.subtitle,
                    softWrap: true,
                    overflow: TextOverflow.visible,
                    style: TextStyle(
                      color: subtitleColor,
                      fontSize: 12.7,
                      fontWeight: FontWeight.w600,
                      height: 1.42,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _patientInfoChip({
    required bool isDark,
    required IconData icon,
    required String text,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
      decoration: BoxDecoration(
        color: isDark
            ? Colors.white.withOpacity(0.06)
            : AppColors.medicalTeal.withOpacity(0.06),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: isDark
              ? Colors.white.withOpacity(0.08)
              : AppColors.medicalTeal.withOpacity(0.12),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            size: 13.5,
            color: isDark ? Colors.white70 : AppColors.medicalTeal,
          ),
          const SizedBox(width: 5),
          Text(
            text,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: isDark ? Colors.white70 : AppColors.textMuted,
              fontSize: 11.5,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildResponsiveActionTiles(
      BuildContext context,
      bool isDark,
      double maxWidth,
      ) {
    final double spacing = maxWidth < 360 ? 10 : 14;
    final double itemWidth = (maxWidth - spacing) / 2;

    return Wrap(
      spacing: spacing,
      runSpacing: spacing,
      children: [
        SizedBox(
          width: itemWidth,
          child: _buildActionTile(
            context,
            "Progress Charts",
            "Patient analytics",
            Icons.analytics_rounded,
            Colors.blueAccent,
            isDark,
                () => widget.onTabChange(1),
          ),
        ),
        SizedBox(
          width: itemWidth,
          child: _buildActionTile(
            context,
            "Appointments",
            "Manage requests",
            Icons.event_available_rounded,
            AppColors.medicalTeal,
            isDark,
                () => widget.onTabChange(2),
          ),
        ),
        SizedBox(
          width: itemWidth,
          child: _buildActionTile(
            context,
            "Secure Chat",
            "Doctor-parent chat",
            Icons.chat_bubble_outline_rounded,
            Colors.green,
            isDark,
                () => widget.onTabChange(3),
          ),
        ),
        SizedBox(
          width: itemWidth,
          child: _buildActionTile(
            context,
            "Doctor Details",
            "Profile settings",
            Icons.badge_rounded,
            AppColors.accentOrange,
            isDark,
                () => context.push('/doctordetails', extra: _doctorMap),
          ),
        ),
      ],
    );
  }

  void _showThemeDialog(BuildContext context, bool isDark) {
    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: isDark ? AppColors.darkSurface : Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
        ),
        title: const Text(
          "Select App Theme",
          softWrap: true,
          overflow: TextOverflow.visible,
        ),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            _themeTile(
              context,
              "Light Mode",
              Icons.wb_sunny_outlined,
              ThemeMode.light,
            ),
            _themeTile(
              context,
              "Dark Mode",
              Icons.nightlight_round_outlined,
              ThemeMode.dark,
            ),
            _themeTile(
              context,
              "System Default",
              Icons.settings_suggest_outlined,
              ThemeMode.system,
            ),
          ],
        ),
      ),
    );
  }

  Widget _themeTile(
      BuildContext context,
      String title,
      IconData icon,
      ThemeMode mode,
      ) {
    return ListTile(
      leading: Icon(icon, color: AppColors.medicalTeal),
      title: Text(
        title,
        softWrap: true,
        overflow: TextOverflow.visible,
      ),
      onTap: () async {
        await context.read<ThemeCubit>().updateTheme(mode);

        if (!context.mounted) return;

        Navigator.pop(context);
      },
    );
  }

  Widget _buildSectionHeader(String title, Color color) {
    return Text(
      title,
      softWrap: true,
      overflow: TextOverflow.visible,
      style: TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.w800,
        color: color,
        height: 1.15,
        letterSpacing: -0.2,
      ),
    );
  }

  Widget _buildMiniStatCard({
    required bool isDark,
    required String title,
    required String value,
    required IconData icon,
    required Color color,
  }) {
    return _AnimatedMiniStatCard(
      isDark: isDark,
      title: title,
      value: value,
      icon: icon,
      color: color,
    );
  }

  Widget _buildActionTile(
      BuildContext context,
      String title,
      String subtitle,
      IconData icon,
      Color color,
      bool isDark,
      VoidCallback onTap,
      ) {
    return _AnimatedActionTile(
      isDark: isDark,
      title: title,
      subtitle: subtitle,
      icon: icon,
      color: color,
      onTap: onTap,
    );
  }
}

class _PatientRiskItem {
  final String patientId;
  final String childName;
  final String childAge;
  final String childGender;
  final String riskLevel;
  final String subtitle;
  final Timestamp? latestRiskTime;

  const _PatientRiskItem({
    required this.patientId,
    required this.childName,
    required this.childAge,
    required this.childGender,
    required this.riskLevel,
    required this.subtitle,
    required this.latestRiskTime,
  });
}

class _AnimatedMiniStatCard extends StatefulWidget {
  final bool isDark;
  final String title;
  final String value;
  final IconData icon;
  final Color color;

  const _AnimatedMiniStatCard({
    required this.isDark,
    required this.title,
    required this.value,
    required this.icon,
    required this.color,
  });

  @override
  State<_AnimatedMiniStatCard> createState() => _AnimatedMiniStatCardState();
}

class _AnimatedMiniStatCardState extends State<_AnimatedMiniStatCard> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(
        minHeight: 132,
      ),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
        transform: Matrix4.translationValues(
          0,
          _pressed ? -4 : 0,
          0,
        ),
        decoration: BoxDecoration(
          color: widget.isDark ? AppColors.darkSurface : Colors.white,
          borderRadius: BorderRadius.circular(_pressed ? 22 : 18),
          border: Border.all(
            color: _pressed
                ? widget.color.withOpacity(0.45)
                : widget.isDark
                ? AppColors.darkBorder
                : AppColors.lightCardBorder,
            width: _pressed ? 1.4 : 1,
          ),
          boxShadow: widget.isDark
              ? []
              : [
            BoxShadow(
              color: Colors.black.withOpacity(_pressed ? 0.08 : 0.035),
              blurRadius: _pressed ? 18 : 10,
              offset: Offset(0, _pressed ? 10 : 5),
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(_pressed ? 22 : 18),
            onTapDown: (_) {
              setState(() {
                _pressed = true;
              });
            },
            onTapCancel: () {
              setState(() {
                _pressed = false;
              });
            },
            onTapUp: (_) {
              Future.delayed(const Duration(milliseconds: 120), () {
                if (mounted) {
                  setState(() {
                    _pressed = false;
                  });
                }
              });
            },
            child: Padding(
              padding: const EdgeInsets.all(10),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  AnimatedContainer(
                    duration: const Duration(milliseconds: 220),
                    curve: Curves.easeOutCubic,
                    height: _pressed ? 40 : 38,
                    width: _pressed ? 40 : 38,
                    decoration: BoxDecoration(
                      color: widget.color.withOpacity(_pressed ? 0.18 : 0.12),
                      borderRadius: BorderRadius.circular(_pressed ? 15 : 13),
                    ),
                    child: Icon(
                      widget.icon,
                      color: widget.color,
                      size: _pressed ? 22 : 20,
                    ),
                  ),
                  const SizedBox(height: 18),
                  Text(
                    widget.title,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color:
                      widget.isDark ? Colors.white60 : AppColors.textMuted,
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      height: 1.15,
                    ),
                  ),
                  const SizedBox(height: 5),
                  Text(
                    widget.value,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color:
                      widget.isDark ? Colors.white : AppColors.navyPrimary,
                      fontSize: 15,
                      fontWeight: FontWeight.w800,
                      height: 1.2,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _AnimatedActionTile extends StatefulWidget {
  final bool isDark;
  final String title;
  final String subtitle;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const _AnimatedActionTile({
    required this.isDark,
    required this.title,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  @override
  State<_AnimatedActionTile> createState() => _AnimatedActionTileState();
}

class _AnimatedActionTileState extends State<_AnimatedActionTile> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final Color titleColor =
    widget.isDark ? Colors.white : AppColors.navyPrimary;

    final Color subtitleColor =
    widget.isDark ? Colors.white.withOpacity(0.62) : AppColors.textMuted;

    final Color cardColor =
    widget.isDark ? AppColors.darkSurface : Colors.white;

    return SizedBox(
      height: 165,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
        transform: Matrix4.translationValues(0, _pressed ? -4 : 0, 0),
        decoration: BoxDecoration(
          color: cardColor,
          borderRadius: BorderRadius.circular(_pressed ? 26 : 22),
          border: Border.all(
            color: _pressed
                ? widget.color.withOpacity(0.48)
                : widget.isDark
                ? AppColors.darkBorder
                : AppColors.lightCardBorder,
            width: _pressed ? 1.4 : 1,
          ),
          boxShadow: widget.isDark
              ? [
            BoxShadow(
              color: Colors.black.withOpacity(0.16),
              blurRadius: 12,
              offset: const Offset(0, 6),
            ),
          ]
              : [
            BoxShadow(
              color: Colors.black.withOpacity(_pressed ? 0.08 : 0.04),
              blurRadius: _pressed ? 20 : 14,
              offset: Offset(0, _pressed ? 10 : 6),
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: widget.onTap,
            borderRadius: BorderRadius.circular(_pressed ? 26 : 22),
            onTapDown: (_) => setState(() => _pressed = true),
            onTapCancel: () => setState(() => _pressed = false),
            onTapUp: (_) {
              Future.delayed(const Duration(milliseconds: 120), () {
                if (mounted) setState(() => _pressed = false);
              });
            },
            child: ClipRRect(
              borderRadius: BorderRadius.circular(_pressed ? 26 : 22),
              child: Padding(
                padding: const EdgeInsets.all(14),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 220),
                          curve: Curves.easeOutCubic,
                          height: _pressed ? 48 : 46,
                          width: _pressed ? 48 : 46,
                          decoration: BoxDecoration(
                            color: widget.color.withOpacity(
                              widget.isDark ? 0.16 : 0.11,
                            ),
                            borderRadius: BorderRadius.circular(
                              _pressed ? 18 : 16,
                            ),
                            border: Border.all(
                              color: widget.color.withOpacity(0.18),
                            ),
                          ),
                          child: Icon(
                            widget.icon,
                            color: widget.color,
                            size: _pressed ? 25 : 23,
                          ),
                        ),
                        const Spacer(),
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 220),
                          height: _pressed ? 34 : 32,
                          width: _pressed ? 34 : 32,
                          decoration: BoxDecoration(
                            color: widget.color.withOpacity(
                              widget.isDark ? 0.14 : 0.09,
                            ),
                            borderRadius: BorderRadius.circular(13),
                            border: Border.all(
                              color: widget.color.withOpacity(0.16),
                            ),
                          ),
                          child: Icon(
                            Icons.arrow_forward_rounded,
                            color: widget.color,
                            size: 18,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 18),
                    Text(
                      widget.title,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: titleColor,
                        fontSize: 14.5,
                        fontWeight: FontWeight.w900,
                        height: 1.18,
                        letterSpacing: -0.2,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      widget.subtitle,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: subtitleColor,
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                        height: 1.3,
                      ),
                    ),
                    const SizedBox(height: 10),
                    Container(
                      height: 4,
                      width: 42,
                      decoration: BoxDecoration(
                        color: widget.color.withOpacity(
                          widget.isDark ? 0.55 : 0.65,
                        ),
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}