import 'dart:async';
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:autitrustapp/auth/auth_cubit.dart';
import 'package:autitrustapp/core/bloc/assessment_cubit.dart';
import 'package:autitrustapp/core/models/model.dart';
import 'package:autitrustapp/core/themes/app_colors.dart';
import 'package:autitrustapp/core/themes/theme_cubit.dart';
import 'package:autitrustapp/dashboards/widgets/top_popup.dart';
import 'package:autitrustapp/storage/prediction_saving_sharedpref.dart';
import 'package:autitrustapp/storage/profile_saving_sharedpref.dart';

import 'widgets/meter.dart';

class ParentDashboard extends StatefulWidget {
  final Function(int) onTabChange;

  const ParentDashboard({
    super.key,
    required this.onTabChange,
  });

  @override
  State<ParentDashboard> createState() => _ParentDashboardState();
}

class _ParentDashboardState extends State<ParentDashboard> {
  String _childName = "";
  String _childAge = "";
  String _childGender = "";
  String? _imagePath;

  double _savedGaugeValue = 0.0;
  String _savedRiskLevel = "unknown";
  double _savedConfidencePercent = 0.0;

  final Set<String> _shownConfirmedPopups = {};
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _appointmentSub;

  final Set<String> _shownChatMessagePopups = {};
  final Map<String, StreamSubscription<QuerySnapshot<Map<String, dynamic>>>>
  _messageSubs = {};
  StreamSubscription<QuerySnapshot<Map<String, dynamic>>>? _chatRoomsSub;

  final ScrollController _videoScrollController = ScrollController();

  final List<String> _videoLinks = [
    "https://www.youtube.com/watch?v=2YRjTO6DHqw",
    "https://www.youtube.com/watch?v=c4KD4VxlpHM",
    "https://www.youtube.com/watch?v=0076ZF4jg3o",
    "https://www.youtube.com/watch?v=8jmK6C3Q6ys",
    "https://www.youtube.com/watch?v=B9Me_qVt8Jg",
    "https://www.youtube.com/watch?v=N20vIzM2n-w",
    "https://www.youtube.com/watch?v=KivttwaXQZ4",
    "https://www.youtube.com/watch?v=yrAFXphbwgg",
    "https://www.youtube.com/watch?v=nvOrzh5in8o",
    "https://www.youtube.com/watch?v=qJOXoxAcB3E",
    "https://www.youtube.com/watch?v=-J7HcVLsCrY",
    "https://www.youtube.com/watch?v=4ROrW727q_s",
    "https://www.youtube.com/watch?v=Oi5whB2WGeE",
    "https://www.youtube.com/watch?v=GBbEA8Y8q2U",
    "https://www.youtube.com/watch?v=axu6BhJfS8A",
    "https://www.youtube.com/watch?v=eVu1BcIRrZs",
    "https://www.youtube.com/watch?v=gCXeAhvqi8A",
    "https://www.youtube.com/watch?v=fDx4cuSVXI4",
    "https://www.youtube.com/watch?v=klT-37ZM-lA",
    "https://www.youtube.com/watch?v=TT4E2lonoBs",
    "https://www.youtube.com/watch?v=wDrdqPfKPAY",
    "https://www.youtube.com/watch?v=rLCg_lXL3bY",
    "https://www.youtube.com/watch?v=eMOnyPxE_w8",
    "https://www.youtube.com/watch?v=1CryCojY6yw",
    "https://www.youtube.com/watch?v=eNWP1ZW2bNg",
    "https://www.youtube.com/watch?v=NnMOuU6HZeY",
    "https://www.youtube.com/watch?v=7BlFQDbWgOI",
    "https://www.youtube.com/watch?v=GROi--OqhfI",
    "https://www.youtube.com/watch?v=feuv909OS-M",
    "https://www.youtube.com/watch?v=xXbc6LJuOzY",
    "https://www.youtube.com/watch?v=wq8R3kFM3VQ",
    "https://www.youtube.com/watch?v=biEg0l_GGr4",
    "https://www.youtube.com/watch?v=GLISZpThzSg",
    "https://www.youtube.com/watch?v=qCMZYEIlztY",
    "https://www.youtube.com/watch?v=DsYysemeIyw",
    "https://www.youtube.com/watch?v=A_FjfPoXDHI",
    "https://www.youtube.com/watch?v=oN5az3OvmS4",
    "https://www.youtube.com/watch?v=wInmY6PyYxU",
    "https://www.youtube.com/watch?v=GQFWg0hafIA",
    "https://youtu.be/BIJ9uWc5Nu0?si=SCThgIu_KYHhzbuV",
    "https://youtube.com/watch?v=Dl79ZADT0Zg&feature=shared",
  ];

  String get _uid => FirebaseAuth.instance.currentUser!.uid;

  @override
  void initState() {
    super.initState();
    _loadProfile();
    _loadLastPrediction();
    _listenForConfirmedAppointments();
    _listenForIncomingChatMessages();
  }

  @override
  void dispose() {
    _appointmentSub?.cancel();
    _chatRoomsSub?.cancel();

    for (final sub in _messageSubs.values) {
      sub.cancel();
    }

    _messageSubs.clear();
    _videoScrollController.dispose();
    super.dispose();
  }

  Future<void> _loadProfile() async {
    final data = await ProfilePrefs.load(_uid);

    if (!mounted) return;

    setState(() {
      _childName = data.childName;
      _childAge = data.childAge;
      _childGender = data.childGender;
      _imagePath = data.imagePath;
    });
  }

  Future<void> _loadLastPrediction() async {
    final pred = await PredictionPrefs.load(_uid);

    if (!mounted) return;

    setState(() {
      _savedGaugeValue = pred.gaugeValue;
      _savedRiskLevel = pred.riskLevel;
      _savedConfidencePercent = pred.confidencePercent;
    });
  }

  void _listenForConfirmedAppointments() {
    _appointmentSub = FirebaseFirestore.instance
        .collection('appointments')
        .where('parentId', isEqualTo: _uid)
        .where('status', isEqualTo: 'confirmed')
        .snapshots()
        .listen((snapshot) async {
      for (final doc in snapshot.docs) {
        final data = doc.data();

        final parentPopupShown = data['parentPopupShown'] == true;

        if (parentPopupShown) continue;
        if (_shownConfirmedPopups.contains(doc.id)) continue;

        _shownConfirmedPopups.add(doc.id);

        final doctorId = (data['doctorId'] ?? '').toString();
        String doctorName = "";

        if (doctorId.isNotEmpty) {
          try {
            final doctorDoc = await FirebaseFirestore.instance
                .collection('users')
                .doc(doctorId)
                .get();

            doctorName = (doctorDoc.data()?['name'] ?? '').toString().trim();
          } catch (e) {
            debugPrint("Failed to fetch doctor name for popup: $e");
          }
        }

        final popupMessage = doctorName.isNotEmpty
            ? '$doctorName confirmed your appointment.'
            : 'Your appointment has been confirmed by the doctor.';

        WidgetsBinding.instance.addPostFrameCallback((_) {
          if (!mounted) return;

          TopPopup.showSuccess(
            context,
            title: "Appointment Confirmed",
            message: popupMessage,
          );
        });

        try {
          await FirebaseFirestore.instance
              .collection('appointments')
              .doc(doc.id)
              .update({
            'parentPopupShown': true,
          });
        } catch (e) {
          debugPrint("Failed to mark parentPopupShown: $e");
        }
      }
    });
  }

  void _listenForIncomingChatMessages() {
    _chatRoomsSub = FirebaseFirestore.instance
        .collection('chatRooms')
        .where('participants', arrayContains: _uid)
        .snapshots()
        .listen((roomSnapshot) {
      final activeRoomIds = roomSnapshot.docs.map((doc) => doc.id).toSet();

      final removedRoomIds = _messageSubs.keys
          .where((roomId) => !activeRoomIds.contains(roomId))
          .toList();

      for (final roomId in removedRoomIds) {
        _messageSubs[roomId]?.cancel();
        _messageSubs.remove(roomId);
      }

      for (final roomDoc in roomSnapshot.docs) {
        final roomId = roomDoc.id;

        if (_messageSubs.containsKey(roomId)) continue;

        _messageSubs[roomId] = FirebaseFirestore.instance
            .collection('chatRooms')
            .doc(roomId)
            .collection('messages')
            .where('receiverId', isEqualTo: _uid)
            .where('sendStatus', isEqualTo: 'sent')
            .orderBy('createdAt', descending: true)
            .limit(1)
            .snapshots()
            .listen((messageSnapshot) async {
          if (messageSnapshot.docs.isEmpty) return;

          final latestDoc = messageSnapshot.docs.first;
          final data = latestDoc.data();
          final popupKey = '$roomId/${latestDoc.id}';

          if (_shownChatMessagePopups.contains(popupKey)) return;

          final senderId = (data['senderId'] ?? '').toString();
          final receiverId = (data['receiverId'] ?? '').toString();
          final readStatus = (data['readStatus'] ?? 'unread').toString();
          final isVisibleToReceiver = data['isVisibleToReceiver'] != false;
          final popupShown = data['parentDashboardPopupShown'] == true;

          if (senderId == _uid) return;
          if (receiverId != _uid) return;
          if (readStatus == 'read') return;
          if (!isVisibleToReceiver) return;
          if (popupShown) return;

          _shownChatMessagePopups.add(popupKey);

          String senderName = "Doctor";

          if (senderId.isNotEmpty) {
            try {
              final senderDoc = await FirebaseFirestore.instance
                  .collection('users')
                  .doc(senderId)
                  .get();

              final name =
              (senderDoc.data()?['name'] ?? '').toString().trim();

              if (name.isNotEmpty) {
                senderName = name;
              }
            } catch (e) {
              debugPrint("Failed to fetch chat sender name: $e");
            }
          }

          final messageType = (data['messageType'] ?? 'text').toString();

          String popupMessage;

          if (messageType == 'image') {
            popupMessage = '$senderName sent you an image.';
          } else if (messageType == 'video') {
            popupMessage = '$senderName sent you a video.';
          } else {
            popupMessage = '$senderName sent you a new message.';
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
            await latestDoc.reference.update({
              'parentDashboardPopupShown': true,
            });
          } catch (e) {
            debugPrint("Failed to mark parentDashboardPopupShown: $e");
          }
        }, onError: (error) {
          debugPrint("Incoming chat popup listener error: $error");
        });
      }
    }, onError: (error) {
      debugPrint("Chat room popup listener error: $error");
    });
  }

  Future<void> _saveProfileToPrefs() async {
    await ProfilePrefs.save(
      _uid,
      ProfileData(
        childName: _childName,
        childAge: _childAge,
        childGender: _childGender,
        imagePath: _imagePath,
      ),
    );
  }

  Future<void> _pickImage(StateSetter setDialogState) async {
    final ImagePicker picker = ImagePicker();
    final XFile? image = await picker.pickImage(source: ImageSource.gallery);

    if (image != null) {
      setDialogState(() {
        _imagePath = image.path;
      });
    }
  }

  String? _getYoutubeVideoId(String url) {
    final uri = Uri.tryParse(url);
    if (uri == null) return null;

    if (uri.host.contains('youtu.be') && uri.pathSegments.isNotEmpty) {
      return uri.pathSegments.first;
    }

    if (uri.host.contains('youtube.com')) {
      return uri.queryParameters['v'];
    }

    return null;
  }

  String _getYoutubeThumbnail(String url) {
    final videoId = _getYoutubeVideoId(url);
    if (videoId == null || videoId.isEmpty) return "";

    return "https://img.youtube.com/vi/$videoId/hqdefault.jpg";
  }

  Future<void> _openVideo(String url) async {
    final uri = Uri.parse(url);
    await launchUrl(uri, mode: LaunchMode.externalApplication);
  }

  void _scrollVideosLeft() {
    _videoScrollController.animateTo(
      _videoScrollController.offset - 260,
      duration: const Duration(milliseconds: 400),
      curve: Curves.easeInOut,
    );
  }

  void _scrollVideosRight() {
    _videoScrollController.animateTo(
      _videoScrollController.offset + 260,
      duration: const Duration(milliseconds: 400),
      curve: Curves.easeInOut,
    );
  }

  @override
  Widget build(BuildContext context) {
    final AssessmentResult? result =
        context.watch<AssessmentCubit>().state.result;

    final String riskLevel = result?.riskLevel ?? _savedRiskLevel;
    final double confidencePercent =
        result?.confidencePercent ?? _savedConfidencePercent;
    final double gaugeValue = result?.gaugeValue ?? _savedGaugeValue;

    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final titleColor = isDark ? Colors.white : AppColors.navyPrimary;

    final displayName = _childName.isEmpty ? "Add Child Name" : _childName;
    final displayAge = _childAge.isEmpty ? "--" : _childAge;
    final displayGender = _childGender.isEmpty ? "--" : _childGender;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        backgroundColor: theme.appBarTheme.backgroundColor,
        elevation: 0,
        centerTitle: false,
        title: Text(
          "Parent Dashboard",
          softWrap: true,
          overflow: TextOverflow.visible,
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
            onPressed: () => context.push('/notifications'),
          ),
          PopupMenuButton<String>(
            icon: Icon(Icons.more_vert_rounded, color: titleColor),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
            ),
            offset: const Offset(0, 50),
            onSelected: (value) async {
              if (value == 'theme') {
                _showThemeDialog(context);
              } else if (value == 'logout') {
                await context.read<ThemeCubit>().resetTheme();
                await context.read<AuthCubit>().logout();
                context.read<AssessmentCubit>().reset();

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
        child: RefreshIndicator(
          color: AppColors.medicalTeal,
          onRefresh: () async {
            await _loadProfile();
            await _loadLastPrediction();
          },
          child: SingleChildScrollView(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.fromLTRB(20, 10, 20, 28),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _buildHeroHeader(
                  context,
                  isDark,
                  displayName,
                  displayAge,
                  displayGender,
                  gaugeValue,
                ),
                const SizedBox(height: 22),
                _buildSectionHeader("Current Risk Overview", titleColor),
                const SizedBox(height: 14),
                _buildRiskCard(
                  context,
                  theme,
                  isDark,
                  gaugeValue: gaugeValue,
                  riskLevel: riskLevel,
                  confidencePercent: confidencePercent,
                ),
                const SizedBox(height: 24),
                _buildSectionHeader("Quick Summary", titleColor),
                const SizedBox(height: 14),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: _buildMiniStatCard(
                        isDark: isDark,
                        title: "Risk",
                        value: _formatRisk(riskLevel),
                        icon: Icons.health_and_safety_rounded,
                        color: _riskColor(riskLevel),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _buildMiniStatCard(
                        isDark: isDark,
                        title: "Risk Score",
                        value: "${confidencePercent.toStringAsFixed(0)}%",
                        icon: Icons.speed_rounded,
                        color: AppColors.medicalTeal,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _buildMiniStatCard(
                        isDark: isDark,
                        title: "Profile",
                        value: _childName.isEmpty ? "Pending" : "Ready",
                        icon: Icons.person_2_rounded,
                        color: AppColors.accentOrange,
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 26),
                _buildSectionHeader("Care Actions", titleColor),
                const SizedBox(height: 14),
                _buildWideActionButton(
                  context,
                  isDark,
                  titleColor,
                  label: "Book Appointment",
                  subtitle: "Schedule a visit with your specialist",
                  icon: Icons.calendar_month_rounded,
                  color: AppColors.medicalTeal,
                  badge: "Doctors",
                  onTap: () => widget.onTabChange(2),
                ),
                const SizedBox(height: 14),
                _buildWideActionButton(
                  context,
                  isDark,
                  titleColor,
                  label: "Secure Chat",
                  subtitle: "Chat opens after appointment confirmation",
                  icon: Icons.chat_bubble_outline_rounded,
                  color: AppColors.accentGreen,
                  badge: "Safe",
                  onTap: () => widget.onTabChange(4),
                ),
                const SizedBox(height: 14),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: _buildSquareActionButton(
                        context,
                        isDark,
                        titleColor,
                        label: "Input Data",
                        subtitle: "Update risk check",
                        icon: Icons.edit_note_rounded,
                        color: AppColors.accentOrange,
                        onTap: () async {
                          await context.push('/inputdata');
                          await _loadLastPrediction();
                        },
                      ),
                    ),
                    const SizedBox(width: 14),
                    Expanded(
                      child: _buildSquareActionButton(
                        context,
                        isDark,
                        titleColor,
                        label: "Therapy Tips",
                        subtitle: "Helpful suggestions",
                        icon: Icons.menu_book_rounded,
                        color: AppColors.accentGreen,
                        onTap: () => widget.onTabChange(3),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 14),
                _buildAutiBuddyButton(
                  context,
                  isDark,
                  titleColor,
                  onTap: () => context.push('/therapy-games'),
                ),
                const SizedBox(height: 26),
                _buildVideoSection(context, isDark, titleColor),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeroHeader(
      BuildContext context,
      bool isDark,
      String displayName,
      String displayAge,
      String displayGender,
      double gaugeValue,
      ) {
    final hasProfile = _childName.trim().isNotEmpty;

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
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
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              gradient: const LinearGradient(
                colors: [
                  Color(0xFF00A6A6),
                  Color(0xFF007CC2),
                  Color(0xFF123C69),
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
                    radius: 36,
                    backgroundColor: Colors.white.withOpacity(0.18),
                    backgroundImage:
                    (_imagePath != null && _imagePath!.isNotEmpty)
                        ? FileImage(File(_imagePath!))
                        : null,
                    child: (_imagePath == null || _imagePath!.isEmpty)
                        ? const Icon(
                      Icons.child_care_rounded,
                      color: Colors.white,
                      size: 36,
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
                        hasProfile ? "Child Profile" : "Complete Child Profile",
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
                        displayName,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 22,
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
                          _profileChip(
                            icon: Icons.cake_outlined,
                            text: displayAge == "--"
                                ? "Age not added"
                                : "$displayAge Years",
                          ),
                          _profileChip(
                            icon: Icons.person_outline_rounded,
                            text: displayGender == "--"
                                ? "Gender not added"
                                : displayGender,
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
          InkWell(
            onTap: () => _showEditProfileDialog(context, isDark),
            borderRadius: BorderRadius.circular(18),
            child: Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 13),
              decoration: BoxDecoration(
                color: AppColors.medicalTeal.withOpacity(isDark ? 0.14 : 0.08),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: AppColors.medicalTeal.withOpacity(0.16),
                ),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.edit_note_rounded,
                    color: AppColors.medicalTeal,
                    size: 22,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      hasProfile
                          ? "Edit child profile details"
                          : "Add child profile details",
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: AppColors.medicalTeal,
                        fontWeight: FontWeight.w800,
                        fontSize: 13.5,
                      ),
                    ),
                  ),
                  const Icon(
                    Icons.arrow_forward_rounded,
                    color: AppColors.medicalTeal,
                    size: 20,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _profileChip({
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
          Text(
            text,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 11.5,
              fontWeight: FontWeight.w800,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRiskCard(
      BuildContext context,
      ThemeData theme,
      bool isDark, {
        required double gaugeValue,
        required String riskLevel,
        required double confidencePercent,
      }) {
    return GestureDetector(
      onTap: () => context.push('/Progress'),
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 18, horizontal: 16),
        decoration: _cardDecoration(theme, isDark),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.analytics_rounded,
                  color: _riskColor(riskLevel),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    "Tap to view progress details",
                    softWrap: true,
                    overflow: TextOverflow.visible,
                    style: TextStyle(
                      color: isDark ? Colors.white60 : AppColors.textMuted,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      height: 1.35,
                    ),
                  ),
                ),
                const Icon(
                  Icons.chevron_right_rounded,
                  color: AppColors.medicalTeal,
                ),
              ],
            ),
            const SizedBox(height: 8),
            SizedBox(
              height: 290,
              child: RiskGauge(
                gaugeValue: gaugeValue,
                riskLevel: riskLevel,
                confidencePercent: confidencePercent,
              ),
            ),
          ],
        ),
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

  Widget _buildSectionHeader(String title, Color color) {
    return Text(
      title,
      softWrap: true,
      overflow: TextOverflow.visible,
      style: TextStyle(
        fontSize: 18,
        fontWeight: FontWeight.w800,
        color: color,
      ),
    );
  }

  Widget _buildWideActionButton(
      BuildContext context,
      bool isDark,
      Color titleColor, {
        required String label,
        required String subtitle,
        required IconData icon,
        required Color color,
        required String badge,
        required VoidCallback onTap,
      }) {
    return _AnimatedWideCareCard(
      isDark: isDark,
      titleColor: titleColor,
      label: label,
      subtitle: subtitle,
      icon: icon,
      color: color,
      badge: badge,
      onTap: onTap,
    );
  }

  Widget _buildSquareActionButton(
      BuildContext context,
      bool isDark,
      Color titleColor, {
        required String label,
        required String subtitle,
        required IconData icon,
        required Color color,
        required VoidCallback onTap,
      }) {
    return _AnimatedSquareCareCard(
      isDark: isDark,
      titleColor: titleColor,
      label: label,
      subtitle: subtitle,
      icon: icon,
      color: color,
      onTap: onTap,
    );
  }

  Widget _buildAutiBuddyButton(
      BuildContext context,
      bool isDark,
      Color titleColor, {
        required VoidCallback onTap,
      }) {
    return _AnimatedAutiBuddyCard(
      isDark: isDark,
      titleColor: titleColor,
      onTap: onTap,
    );
  }

  Widget _buildVideoSection(
      BuildContext context,
      bool isDark,
      Color titleColor,
      ) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurface : Colors.white,
        borderRadius: BorderRadius.circular(26),
        border: Border.all(
          color: isDark ? AppColors.darkBorder : AppColors.lightCardBorder,
        ),
        boxShadow: isDark
            ? []
            : [
          BoxShadow(
            color: Colors.black.withOpacity(0.045),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                height: 44,
                width: 44,
                decoration: BoxDecoration(
                  color: AppColors.medicalTeal.withOpacity(isDark ? 0.16 : 0.10),
                  borderRadius: BorderRadius.circular(16),
                  border: Border.all(
                    color: AppColors.medicalTeal.withOpacity(0.18),
                  ),
                ),
                child: const Icon(
                  Icons.smart_display_rounded,
                  color: AppColors.medicalTeal,
                  size: 24,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "Helpful animated therapy videos",
                      softWrap: true,
                      overflow: TextOverflow.visible,
                      style: TextStyle(
                        color: titleColor,
                        fontSize: 16.5,
                        fontWeight: FontWeight.w900,
                        height: 1.15,
                        letterSpacing: -0.2,
                      ),
                    ),
                    const SizedBox(height: 5),
                    Text(
                      "Tap any video card to open it on YouTube.",
                      softWrap: true,
                      overflow: TextOverflow.visible,
                      style: TextStyle(
                        color: isDark ? Colors.white60 : AppColors.textMuted,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w600,
                        height: 1.35,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          SizedBox(
            height: 164,
            child: Stack(
              children: [
                ListView.builder(
                  controller: _videoScrollController,
                  scrollDirection: Axis.horizontal,
                  physics: const BouncingScrollPhysics(),
                  padding: const EdgeInsets.symmetric(horizontal: 38),
                  itemCount: _videoLinks.length,
                  itemBuilder: (context, index) {
                    final url = _videoLinks[index];
                    final thumbnail = _getYoutubeThumbnail(url);

                    return _VideoLinkCard(
                      isDark: isDark,
                      index: index,
                      url: url,
                      thumbnail: thumbnail,
                      onTap: () => _openVideo(url),
                    );
                  },
                ),
                Positioned(
                  left: 0,
                  top: 0,
                  bottom: 0,
                  child: Center(
                    child: _videoArrowButton(
                      icon: Icons.arrow_back_ios_rounded,
                      onTap: _scrollVideosLeft,
                    ),
                  ),
                ),
                Positioned(
                  right: 0,
                  top: 0,
                  bottom: 0,
                  child: Center(
                    child: _videoArrowButton(
                      icon: Icons.arrow_forward_ios_rounded,
                      onTap: _scrollVideosRight,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: AppColors.medicalTeal.withOpacity(isDark ? 0.13 : 0.08),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: AppColors.medicalTeal.withOpacity(0.15),
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.tips_and_updates_outlined,
                  color: AppColors.medicalTeal,
                  size: 20,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    "Use these short animated videos as daily guided support. Pick one activity, watch it with your child, then repeat the same routine calmly.",
                    softWrap: true,
                    overflow: TextOverflow.visible,
                    style: TextStyle(
                      fontSize: 12.8,
                      color: isDark ? Colors.white70 : Colors.black87,
                      fontWeight: FontWeight.w600,
                      height: 1.4,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _videoArrowButton({
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(50),
        child: Container(
          padding: const EdgeInsets.all(8),
          decoration: BoxDecoration(
            color: AppColors.medicalTeal.withOpacity(0.15),
            shape: BoxShape.circle,
          ),
          child: Icon(
            icon,
            size: 18,
            color: AppColors.medicalTeal,
          ),
        ),
      ),
    );
  }

  BoxDecoration _cardDecoration(ThemeData theme, bool isDark) {
    return BoxDecoration(
      color: isDark ? AppColors.darkSurface : Colors.white,
      borderRadius: BorderRadius.circular(20),
      border: Border.all(
        color: isDark ? AppColors.darkBorder : AppColors.lightCardBorder,
      ),
    );
  }

  Color _riskColor(String riskLevel) {
    switch (riskLevel.toLowerCase()) {
      case 'low':
        return Colors.green;
      case 'medium':
        return Colors.orange;
      case 'high':
        return Colors.red;
      default:
        return AppColors.medicalTeal;
    }
  }

  String _formatRisk(String riskLevel) {
    final value = riskLevel.trim().toLowerCase();

    if (value.isEmpty || value == 'unknown') return 'Unknown';

    return "${value[0].toUpperCase()}${value.substring(1)}";
  }

  void _showThemeDialog(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    showDialog(
      context: context,
      builder: (dialogContext) => AlertDialog(
        backgroundColor: isDark ? AppColors.darkSurface : Colors.white,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(24),
        ),
        title: const Text("Select App Theme"),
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

  void _showEditProfileDialog(BuildContext context, bool isDark) {
    final nameController = TextEditingController(text: _childName);
    final ageController = TextEditingController(text: _childAge);
    String gender = _childGender;

    showDialog(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              backgroundColor: isDark ? AppColors.darkSurface : Colors.white,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(26),
              ),
              title: const Text(
                "Edit Child Profile",
                softWrap: true,
                overflow: TextOverflow.visible,
                style: TextStyle(fontWeight: FontWeight.w800),
              ),
              content: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    GestureDetector(
                      onTap: () => _pickImage(setDialogState),
                      child: CircleAvatar(
                        radius: 38,
                        backgroundColor:
                        AppColors.medicalTeal.withOpacity(0.12),
                        backgroundImage:
                        (_imagePath != null && _imagePath!.isNotEmpty)
                            ? FileImage(File(_imagePath!))
                            : null,
                        child: (_imagePath == null || _imagePath!.isEmpty)
                            ? const Icon(
                          Icons.camera_alt_rounded,
                          size: 28,
                          color: AppColors.medicalTeal,
                        )
                            : null,
                      ),
                    ),
                    const SizedBox(height: 18),
                    TextField(
                      controller: nameController,
                      decoration: _inputDecoration("Child Name"),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: ageController,
                      keyboardType: TextInputType.number,
                      decoration: _inputDecoration("Child Age"),
                    ),
                    const SizedBox(height: 12),
                    DropdownButtonFormField<String>(
                      value: gender.isEmpty ? null : gender,
                      decoration: _inputDecoration("Gender"),
                      items: const [
                        DropdownMenuItem(
                          value: "Male",
                          child: Text("Male"),
                        ),
                        DropdownMenuItem(
                          value: "Female",
                          child: Text("Female"),
                        ),
                        DropdownMenuItem(
                          value: "Other",
                          child: Text("Other"),
                        ),
                      ],
                      onChanged: (value) {
                        gender = value ?? "";
                      },
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.pop(dialogContext),
                  child: const Text("Cancel"),
                ),
                ElevatedButton(
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.medicalTeal,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(14),
                    ),
                  ),
                  onPressed: () async {
                    setState(() {
                      _childName = nameController.text.trim();
                      _childAge = ageController.text.trim();
                      _childGender = gender;
                    });

                    await _saveProfileToPrefs();

                    if (!context.mounted) return;

                    Navigator.pop(dialogContext);
                  },
                  child: const Text(
                    "Save",
                    style: TextStyle(color: Colors.white),
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  InputDecoration _inputDecoration(String hint) {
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
}

class _VideoLinkCard extends StatefulWidget {
  final bool isDark;
  final int index;
  final String url;
  final String thumbnail;
  final VoidCallback onTap;

  const _VideoLinkCard({
    required this.isDark,
    required this.index,
    required this.url,
    required this.thumbnail,
    required this.onTap,
  });

  @override
  State<_VideoLinkCard> createState() => _VideoLinkCardState();
}

class _VideoLinkCardState extends State<_VideoLinkCard> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
      width: 218,
      margin: const EdgeInsets.only(right: 14),
      transform: Matrix4.translationValues(0, _pressed ? -4 : 0, 0),
      decoration: BoxDecoration(
        color: widget.isDark ? AppColors.darkSurface2 : const Color(0xFFF8FBFC),
        borderRadius: BorderRadius.circular(_pressed ? 24 : 21),
        border: Border.all(
          color: _pressed
              ? AppColors.medicalTeal.withOpacity(0.42)
              : widget.isDark
              ? AppColors.darkBorder
              : AppColors.lightCardBorder,
          width: _pressed ? 1.4 : 1,
        ),
        boxShadow: widget.isDark
            ? []
            : [
          BoxShadow(
            color: Colors.black.withOpacity(_pressed ? 0.08 : 0.045),
            blurRadius: _pressed ? 16 : 10,
            offset: Offset(0, _pressed ? 8 : 5),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: widget.onTap,
          borderRadius: BorderRadius.circular(_pressed ? 24 : 21),
          onTapDown: (_) => setState(() => _pressed = true),
          onTapCancel: () => setState(() => _pressed = false),
          onTapUp: (_) {
            Future.delayed(const Duration(milliseconds: 120), () {
              if (mounted) setState(() => _pressed = false);
            });
          },
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Stack(
                children: [
                  ClipRRect(
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(21),
                    ),
                    child: widget.thumbnail.isEmpty
                        ? _videoFallback()
                        : Image.network(
                      widget.thumbnail,
                      height: 104,
                      width: double.infinity,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) => _videoFallback(),
                    ),
                  ),
                  Positioned.fill(
                    child: Container(
                      decoration: BoxDecoration(
                        borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(21),
                        ),
                        color: Colors.black.withOpacity(0.14),
                      ),
                      child: Center(
                        child: Container(
                          height: 46,
                          width: 46,
                          decoration: BoxDecoration(
                            color: Colors.white.withOpacity(0.92),
                            shape: BoxShape.circle,
                          ),
                          child: const Icon(
                            Icons.play_arrow_rounded,
                            color: AppColors.medicalTeal,
                            size: 32,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 10, 12, 0),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        "Open YouTube link",
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: widget.isDark ? Colors.white : AppColors.navyPrimary,
                          fontWeight: FontWeight.w900,
                          fontSize: 13,
                          height: 1.1,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Container(
                      height: 28,
                      width: 28,
                      decoration: BoxDecoration(
                        color: AppColors.medicalTeal.withOpacity(widget.isDark ? 0.16 : 0.10),
                        borderRadius: BorderRadius.circular(10),
                      ),
                      child: const Icon(
                        Icons.north_east_rounded,
                        color: AppColors.medicalTeal,
                        size: 16,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _videoFallback() {
    return Container(
      height: 104,
      width: double.infinity,
      color: AppColors.medicalTeal.withOpacity(0.10),
      child: const Center(
        child: Icon(
          Icons.smart_display_rounded,
          color: AppColors.medicalTeal,
          size: 34,
        ),
      ),
    );
  }
}

class _AnimatedAutiBuddyCard extends StatefulWidget {
  final bool isDark;
  final Color titleColor;
  final VoidCallback onTap;

  const _AnimatedAutiBuddyCard({
    required this.isDark,
    required this.titleColor,
    required this.onTap,
  });

  @override
  State<_AnimatedAutiBuddyCard> createState() => _AnimatedAutiBuddyCardState();
}

class _AnimatedAutiBuddyCardState extends State<_AnimatedAutiBuddyCard> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
      transform: Matrix4.translationValues(0, _pressed ? -5 : 0, 0),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(_pressed ? 30 : 26),
        gradient: const LinearGradient(
          colors: [
            Color(0xFF00A6A6),
            Color(0xFF007CC2),
            Color(0xFF123C69),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        boxShadow: widget.isDark
            ? [
          BoxShadow(
            color: const Color(0xFF00A6A6).withOpacity(0.14),
            blurRadius: 18,
            offset: const Offset(0, 8),
          ),
        ]
            : [
          BoxShadow(
            color: const Color(0xFF007CC2).withOpacity(_pressed ? 0.22 : 0.15),
            blurRadius: _pressed ? 24 : 18,
            offset: Offset(0, _pressed ? 12 : 8),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: widget.onTap,
          borderRadius: BorderRadius.circular(_pressed ? 30 : 26),
          onTapDown: (_) => setState(() => _pressed = true),
          onTapCancel: () => setState(() => _pressed = false),
          onTapUp: (_) {
            Future.delayed(const Duration(milliseconds: 120), () {
              if (mounted) setState(() => _pressed = false);
            });
          },
          child: Stack(
            children: [
              Positioned(
                right: -18,
                top: -24,
                child: Container(
                  height: 105,
                  width: 105,
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.08),
                    shape: BoxShape.circle,
                  ),
                ),
              ),
              Positioned(
                right: 24,
                bottom: -30,
                child: Container(
                  height: 90,
                  width: 90,
                  decoration: BoxDecoration(
                    color: Colors.white.withOpacity(0.06),
                    shape: BoxShape.circle,
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.all(18),
                child: Row(
                  children: [
                    Container(
                      height: 68,
                      width: 68,
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.18),
                        borderRadius: BorderRadius.circular(24),
                        border: Border.all(
                          color: Colors.white.withOpacity(0.22),
                        ),
                      ),
                      child: const Icon(
                        Icons.smart_toy_rounded,
                        color: Colors.white,
                        size: 38,
                      ),
                    ),
                    const SizedBox(width: 16),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Flexible(
                                child: Text(
                                  'AutiBuddy Games',
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    color: Colors.white,
                                    fontSize: 18,
                                    fontWeight: FontWeight.w900,
                                    height: 1.1,
                                    letterSpacing: -0.2,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 8,
                                  vertical: 4,
                                ),
                                decoration: BoxDecoration(
                                  color: Colors.white.withOpacity(0.18),
                                  borderRadius: BorderRadius.circular(999),
                                  border: Border.all(
                                    color: Colors.white.withOpacity(0.20),
                                  ),
                                ),
                                child: const Text(
                                  'Play',
                                  style: TextStyle(
                                    color: Colors.white,
                                    fontSize: 10.5,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 7),
                          Text(
                            'Fun activities for focus, speech, feelings, calm breathing and daily skills.',
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              color: Colors.white.withOpacity(0.82),
                              fontSize: 12.8,
                              fontWeight: FontWeight.w600,
                              height: 1.35,
                            ),
                          ),
                          const SizedBox(height: 12),
                          Row(
                            children: [
                              _AutiBuddyMiniChip(
                                icon: Icons.bubble_chart_rounded,
                                text: 'Bubbles',
                              ),
                              const SizedBox(width: 7),
                              _AutiBuddyMiniChip(
                                icon: Icons.record_voice_over_rounded,
                                text: 'Speech',
                              ),
                              const SizedBox(width: 7),
                              _AutiBuddyMiniChip(
                                icon: Icons.self_improvement_rounded,
                                text: 'Calm',
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(width: 10),
                    Container(
                      height: 42,
                      width: 42,
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.18),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(
                          color: Colors.white.withOpacity(0.20),
                        ),
                      ),
                      child: const Icon(
                        Icons.arrow_forward_rounded,
                        color: Colors.white,
                        size: 22,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AutiBuddyMiniChip extends StatelessWidget {
  final IconData icon;
  final String text;

  const _AutiBuddyMiniChip({
    required this.icon,
    required this.text,
  });

  @override
  Widget build(BuildContext context) {
    return Flexible(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
        decoration: BoxDecoration(
          color: Colors.white.withOpacity(0.13),
          borderRadius: BorderRadius.circular(999),
          border: Border.all(
            color: Colors.white.withOpacity(0.16),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              icon,
              color: Colors.white,
              size: 13,
            ),
            const SizedBox(width: 4),
            Flexible(
              child: Text(
                text,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 10.5,
                  fontWeight: FontWeight.w800,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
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
    final Color titleColor =
    widget.isDark ? Colors.white : AppColors.navyPrimary;

    final Color mutedColor =
    widget.isDark ? Colors.white.withOpacity(0.58) : AppColors.textMuted;

    return SizedBox(
      height: 138,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
        transform: Matrix4.translationValues(0, _pressed ? -4 : 0, 0),
        decoration: BoxDecoration(
          color: widget.isDark ? AppColors.darkSurface : Colors.white,
          borderRadius: BorderRadius.circular(_pressed ? 24 : 20),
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
              offset: Offset(0, _pressed ? 9 : 5),
            ),
          ],
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(_pressed ? 24 : 20),
            onTapDown: (_) => setState(() => _pressed = true),
            onTapCancel: () => setState(() => _pressed = false),
            onTapUp: (_) {
              Future.delayed(const Duration(milliseconds: 120), () {
                if (mounted) setState(() => _pressed = false);
              });
            },
            child: Padding(
              padding: const EdgeInsets.all(13),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    height: 42,
                    width: 42,
                    decoration: BoxDecoration(
                      color: widget.color.withOpacity(
                        widget.isDark ? 0.16 : 0.10,
                      ),
                      borderRadius: BorderRadius.circular(15),
                      border: Border.all(
                        color: widget.color.withOpacity(0.16),
                      ),
                    ),
                    child: Icon(
                      widget.icon,
                      color: widget.color,
                      size: 22,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    widget.value,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: titleColor,
                      fontSize: 17,
                      fontWeight: FontWeight.w900,
                      height: 1,
                      letterSpacing: -0.2,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    widget.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: mutedColor,
                      fontSize: 11.5,
                      fontWeight: FontWeight.w700,
                      height: 1.1,
                    ),
                  ),
                  const SizedBox(height: 9),
                  Container(
                    height: 4,
                    width: 34,
                    decoration: BoxDecoration(
                      color: widget.color.withOpacity(0.65),
                      borderRadius: BorderRadius.circular(999),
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

class _AnimatedWideCareCard extends StatefulWidget {
  final bool isDark;
  final Color titleColor;
  final String label;
  final String subtitle;
  final IconData icon;
  final Color color;
  final String badge;
  final VoidCallback onTap;

  const _AnimatedWideCareCard({
    required this.isDark,
    required this.titleColor,
    required this.label,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.badge,
    required this.onTap,
  });

  @override
  State<_AnimatedWideCareCard> createState() => _AnimatedWideCareCardState();
}

class _AnimatedWideCareCardState extends State<_AnimatedWideCareCard> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final Color subtitleColor =
    widget.isDark ? Colors.white.withOpacity(0.62) : AppColors.textMuted;

    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
      transform: Matrix4.translationValues(0, _pressed ? -4 : 0, 0),
      decoration: BoxDecoration(
        color: widget.isDark ? AppColors.darkSurface : Colors.white,
        borderRadius: BorderRadius.circular(_pressed ? 28 : 24),
        border: Border.all(
          color: _pressed
              ? widget.color.withOpacity(0.48)
              : widget.isDark
              ? AppColors.darkBorder
              : AppColors.lightCardBorder,
          width: _pressed ? 1.4 : 1,
        ),
        boxShadow: widget.isDark
            ? []
            : [
          BoxShadow(
            color: Colors.black.withOpacity(_pressed ? 0.08 : 0.04),
            blurRadius: _pressed ? 20 : 12,
            offset: Offset(0, _pressed ? 10 : 6),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: widget.onTap,
          borderRadius: BorderRadius.circular(_pressed ? 28 : 24),
          onTapDown: (_) => setState(() => _pressed = true),
          onTapCancel: () => setState(() => _pressed = false),
          onTapUp: (_) {
            Future.delayed(const Duration(milliseconds: 120), () {
              if (mounted) setState(() => _pressed = false);
            });
          },
          child: Padding(
            padding: const EdgeInsets.all(17),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                Container(
                  height: 62,
                  width: 62,
                  decoration: BoxDecoration(
                    color: widget.color.withOpacity(
                      widget.isDark ? 0.15 : 0.10,
                    ),
                    borderRadius: BorderRadius.circular(21),
                    border: Border.all(
                      color: widget.color.withOpacity(0.18),
                    ),
                  ),
                  child: Icon(
                    widget.icon,
                    color: widget.color,
                    size: 30,
                  ),
                ),
                const SizedBox(width: 15),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.label,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: widget.titleColor,
                          fontWeight: FontWeight.w900,
                          fontSize: 16,
                          height: 1.1,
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
                          fontWeight: FontWeight.w500,
                          fontSize: 12.5,
                          height: 1.35,
                        ),
                      ),
                      const SizedBox(height: 10),
                      Container(
                        height: 4,
                        width: 46,
                        decoration: BoxDecoration(
                          color: widget.color.withOpacity(0.65),
                          borderRadius: BorderRadius.circular(999),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 10,
                        vertical: 6,
                      ),
                      decoration: BoxDecoration(
                        color: widget.color.withOpacity(
                          widget.isDark ? 0.15 : 0.10,
                        ),
                        borderRadius: BorderRadius.circular(999),
                        border: Border.all(
                          color: widget.color.withOpacity(0.16),
                        ),
                      ),
                      child: Text(
                        widget.badge,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: widget.color,
                          fontWeight: FontWeight.w900,
                          fontSize: 10.5,
                        ),
                      ),
                    ),
                    const SizedBox(height: 12),
                    Container(
                      height: 34,
                      width: 34,
                      decoration: BoxDecoration(
                        color: widget.color.withOpacity(
                          widget.isDark ? 0.14 : 0.09,
                        ),
                        borderRadius: BorderRadius.circular(13),
                      ),
                      child: Icon(
                        Icons.arrow_forward_rounded,
                        color: widget.color,
                        size: 18,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _AnimatedSquareCareCard extends StatefulWidget {
  final bool isDark;
  final Color titleColor;
  final String label;
  final String subtitle;
  final IconData icon;
  final Color color;
  final VoidCallback onTap;

  const _AnimatedSquareCareCard({
    required this.isDark,
    required this.titleColor,
    required this.label,
    required this.subtitle,
    required this.icon,
    required this.color,
    required this.onTap,
  });

  @override
  State<_AnimatedSquareCareCard> createState() =>
      _AnimatedSquareCareCardState();
}

class _AnimatedSquareCareCardState extends State<_AnimatedSquareCareCard> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final Color subtitleColor =
    widget.isDark ? Colors.white.withOpacity(0.62) : AppColors.textMuted;

    return SizedBox(
      height: 172,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
        transform: Matrix4.translationValues(0, _pressed ? -4 : 0, 0),
        decoration: BoxDecoration(
          color: widget.isDark ? AppColors.darkSurface : Colors.white,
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
              ? []
              : [
            BoxShadow(
              color: Colors.black.withOpacity(_pressed ? 0.08 : 0.04),
              blurRadius: _pressed ? 18 : 12,
              offset: Offset(0, _pressed ? 9 : 5),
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
            child: Padding(
              padding: const EdgeInsets.all(15),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Container(
                        height: 48,
                        width: 48,
                        decoration: BoxDecoration(
                          color: widget.color.withOpacity(
                            widget.isDark ? 0.15 : 0.10,
                          ),
                          borderRadius: BorderRadius.circular(17),
                          border: Border.all(
                            color: widget.color.withOpacity(0.17),
                          ),
                        ),
                        child: Icon(
                          widget.icon,
                          color: widget.color,
                          size: 25,
                        ),
                      ),
                      const Spacer(),
                      Container(
                        height: 32,
                        width: 32,
                        decoration: BoxDecoration(
                          color: widget.color.withOpacity(
                            widget.isDark ? 0.13 : 0.08,
                          ),
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(
                          Icons.north_east_rounded,
                          color: widget.color,
                          size: 17,
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 18),
                  Text(
                    widget.label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: widget.titleColor,
                      fontWeight: FontWeight.w900,
                      fontSize: 15,
                      height: 1.1,
                      letterSpacing: -0.2,
                    ),
                  ),
                  const SizedBox(height: 7),
                  Text(
                    widget.subtitle,
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(
                      color: subtitleColor,
                      fontWeight: FontWeight.w500,
                      fontSize: 12.2,
                      height: 1.3,
                    ),
                  ),
                  const Spacer(),
                  Container(
                    height: 4,
                    width: 40,
                    decoration: BoxDecoration(
                      color: widget.color.withOpacity(0.65),
                      borderRadius: BorderRadius.circular(999),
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