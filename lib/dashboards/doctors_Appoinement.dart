import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import 'package:autitrustapp/core/themes/app_colors.dart';
import 'package:autitrustapp/appointment/appointment_repository.dart';

class DoctorAppointmentsScreen extends StatefulWidget {
  final void Function(int)? onTabChange;

  const DoctorAppointmentsScreen({
    super.key,
    this.onTabChange,
  });

  @override
  State<DoctorAppointmentsScreen> createState() =>
      _DoctorAppointmentsScreenState();
}

class _DoctorAppointmentsScreenState extends State<DoctorAppointmentsScreen>
    with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final AppointmentRepository _repo = AppointmentRepository();

  String? _processingAppointmentId;

  String get _doctorId => FirebaseAuth.instance.currentUser!.uid;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);

    Future.microtask(_runExpiryCleanup);
  }

  Future<void> _runExpiryCleanup() async {
    try {
      await _repo.cleanupExpiredAppointmentsForDoctor(_doctorId);
    } catch (e) {
      debugPrint("Doctor expiry cleanup failed: $e");
    }
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  void _handleBack(BuildContext context) {
    if (widget.onTabChange != null) {
      widget.onTabChange!(0);
    } else {
      if (context.canPop()) {
        context.pop();
      } else {
        context.go('/doctor-shell');
      }
    }
  }

  Future<void> _accept(String appointmentId) async {
    try {
      setState(() => _processingAppointmentId = appointmentId);

      await _repo.acceptAppointment(
        appointmentId: appointmentId,
        doctorId: _doctorId,
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text(
            "Appointment confirmed",
            style: TextStyle(fontWeight: FontWeight.w700),
          ),
          backgroundColor: Colors.green,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceAll("Exception:", "").trim()),
          backgroundColor: Colors.redAccent,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _processingAppointmentId = null);
      }
    }
  }

  Future<void> _decline(String appointmentId) async {
    try {
      setState(() => _processingAppointmentId = appointmentId);

      await _repo.declineAppointment(
        appointmentId: appointmentId,
        doctorId: _doctorId,
      );

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text(
            "Appointment declined",
            style: TextStyle(fontWeight: FontWeight.w700),
          ),
          backgroundColor: Colors.redAccent,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(e.toString().replaceAll("Exception:", "").trim()),
          backgroundColor: Colors.redAccent,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _processingAppointmentId = null);
      }
    }
  }

  void _openChat({
    required String chatRoomId,
    required String parentName,
  }) {
    if (chatRoomId.trim().isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text(
            "Chat room is not created yet.",
            style: TextStyle(fontWeight: FontWeight.w700),
          ),
          backgroundColor: Colors.orange,
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
      );
      return;
    }

    context.push(
      '/chat',
      extra: {
        'roomId': chatRoomId,
        'title': parentName,
        'subtitle': 'Secure Chat',
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    final titleColor = isDark ? Colors.white : AppColors.navyPrimary;
    final subtitleColor =
    isDark ? AppColors.darkTextSecondary : AppColors.textMuted;
    final cardColor = isDark ? AppColors.darkSurface : Colors.white;
    final borderColor =
    isDark ? AppColors.darkBorder : AppColors.lightCardBorder;

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        elevation: isDark ? 0 : 0.5,
        backgroundColor: theme.appBarTheme.backgroundColor,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_ios_new_rounded,
            color: AppColors.medicalTeal,
            size: 20,
          ),
          onPressed: () => _handleBack(context),
        ),
        title: Text(
          "Schedule Manager",
          style: TextStyle(
            color: titleColor,
            fontWeight: FontWeight.w800,
            letterSpacing: 0.2,
            fontSize: 20,
          ),
        ),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(58),
          child: Container(
            height: 46,
            margin: const EdgeInsets.fromLTRB(20, 0, 20, 12),
            padding: const EdgeInsets.all(5),
            decoration: BoxDecoration(
              color: isDark
                  ? AppColors.darkSurface
                  : AppColors.medicalTeal.withOpacity(0.08),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: borderColor,
                width: 1.1,
              ),
            ),
            child: TabBar(
              controller: _tabController,
              indicator: BoxDecoration(
                color: AppColors.medicalTeal,
                borderRadius: BorderRadius.circular(14),
              ),
              dividerColor: Colors.transparent,
              indicatorSize: TabBarIndicatorSize.tab,
              labelColor: Colors.white,
              unselectedLabelColor: subtitleColor,
              labelStyle: const TextStyle(
                fontWeight: FontWeight.w900,
                fontSize: 13,
              ),
              unselectedLabelStyle: const TextStyle(
                fontWeight: FontWeight.w700,
                fontSize: 13,
              ),
              tabs: const [
                Tab(text: "Confirmed"),
                Tab(text: "New Requests"),
              ],
            ),
          ),
        ),
      ),
      body: TabBarView(
        controller: _tabController,
        children: [
          _confirmedTab(
            isDark: isDark,
            cardColor: cardColor,
            borderColor: borderColor,
            titleColor: titleColor,
            subtitleColor: subtitleColor,
          ),
          _requestsTab(
            isDark: isDark,
            cardColor: cardColor,
            borderColor: borderColor,
            titleColor: titleColor,
            subtitleColor: subtitleColor,
          ),
        ],
      ),
    );
  }

  Widget _confirmedTab({
    required bool isDark,
    required Color cardColor,
    required Color borderColor,
    required Color titleColor,
    required Color subtitleColor,
  }) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: _repo.doctorConfirmed(_doctorId),
      builder: (context, snap) {
        if (snap.hasError) {
          return _buildErrorState(
            error: snap.error.toString(),
            isDark: isDark,
            cardColor: cardColor,
            borderColor: borderColor,
            titleColor: titleColor,
            subtitleColor: subtitleColor,
          );
        }

        if (!snap.hasData) {
          return const Center(
            child: CircularProgressIndicator(
              color: AppColors.medicalTeal,
            ),
          );
        }

        final docs = snap.data!.docs;

        return SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 100),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildHeaderCard(
                isDark: isDark,
                title: "Confirmed Schedule",
                subtitle: "${docs.length} confirmed appointments",
                icon: Icons.event_available_rounded,
              ),
              const SizedBox(height: 24),
              _buildSectionTitle(
                title: "Confirmed Appointments",
                subtitle: "Tap an appointment to open secure chat",
                icon: Icons.check_circle_rounded,
                titleColor: titleColor,
                subtitleColor: subtitleColor,
              ),
              const SizedBox(height: 14),
              if (docs.isEmpty)
                _buildEmptyStateCard(
                  isDark: isDark,
                  cardColor: cardColor,
                  borderColor: borderColor,
                  titleColor: titleColor,
                  subtitleColor: subtitleColor,
                  title: "No confirmed appointments yet",
                  subtitle:
                  "Accepted appointments will appear here with appointment time and parent details.",
                  icon: Icons.event_busy_rounded,
                )
              else
                Column(
                  children: List.generate(docs.length, (i) {
                    final data = docs[i].data();

                    final parentId = (data["parentId"] ?? "").toString();
                    final chatRoomId = (data["chatRoomId"] ?? "").toString();
                    final startAt = (data["startAt"] as Timestamp?)?.toDate();

                    final timeText = startAt == null
                        ? "Time not available"
                        : DateFormat("EEE, d MMM • hh:mm a").format(startAt);

                    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
                      stream: FirebaseFirestore.instance
                          .collection("users")
                          .doc(parentId)
                          .snapshots(),
                      builder: (context, parentSnap) {
                        String parentName = "Parent";

                        if (parentSnap.hasData && parentSnap.data!.exists) {
                          final p = parentSnap.data!.data();
                          parentName = (p?["name"] ??
                              p?["childName"] ??
                              p?["child_name"] ??
                              "Parent")
                              .toString();
                        }

                        return _AppointmentTile(
                          title: parentName,
                          subtitle: "Confirmed: $timeText",
                          chipText: "Confirmed",
                          statusColor: Colors.green,
                          leadingIcon: Icons.event_available_rounded,
                          isDark: isDark,
                          cardColor: cardColor,
                          borderColor: borderColor,
                          titleColor: titleColor,
                          subtitleColor: subtitleColor,
                          trailingIcon: Icons.chat_bubble_outline_rounded,
                          onTap: () => _openChat(
                            chatRoomId: chatRoomId,
                            parentName: parentName,
                          ),
                        );
                      },
                    );
                  }),
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _requestsTab({
    required bool isDark,
    required Color cardColor,
    required Color borderColor,
    required Color titleColor,
    required Color subtitleColor,
  }) {
    return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
      stream: _repo.doctorPending(_doctorId),
      builder: (context, snap) {
        if (snap.hasError) {
          return _buildErrorState(
            error: snap.error.toString(),
            isDark: isDark,
            cardColor: cardColor,
            borderColor: borderColor,
            titleColor: titleColor,
            subtitleColor: subtitleColor,
          );
        }

        if (!snap.hasData) {
          return const Center(
            child: CircularProgressIndicator(
              color: AppColors.medicalTeal,
            ),
          );
        }

        final docs = snap.data!.docs;

        return SingleChildScrollView(
          physics: const BouncingScrollPhysics(),
          padding: const EdgeInsets.fromLTRB(20, 16, 20, 100),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildHeaderCard(
                isDark: isDark,
                title: "New Requests",
                subtitle: "${docs.length} pending appointment requests",
                icon: Icons.notification_important_rounded,
              ),
              const SizedBox(height: 24),
              _buildSectionTitle(
                title: "Pending Requests",
                subtitle: "Review and respond to parent appointment requests",
                icon: Icons.pending_actions_rounded,
                titleColor: titleColor,
                subtitleColor: subtitleColor,
              ),
              const SizedBox(height: 14),
              if (docs.isEmpty)
                _buildEmptyStateCard(
                  isDark: isDark,
                  cardColor: cardColor,
                  borderColor: borderColor,
                  titleColor: titleColor,
                  subtitleColor: subtitleColor,
                  title: "No new requests",
                  subtitle:
                  "New appointment requests from parents will appear here.",
                  icon: Icons.notifications_none_rounded,
                )
              else
                Column(
                  children: List.generate(docs.length, (i) {
                    final doc = docs[i];
                    final data = doc.data();

                    final appointmentId = doc.id;
                    final parentId = (data["parentId"] ?? "").toString();
                    final startAt = (data["startAt"] as Timestamp?)?.toDate();

                    final timeText = startAt == null
                        ? "Time not available"
                        : DateFormat("EEE, d MMM • hh:mm a").format(startAt);

                    final isBusy = _processingAppointmentId == appointmentId;

                    return StreamBuilder<DocumentSnapshot<Map<String, dynamic>>>(
                      stream: FirebaseFirestore.instance
                          .collection("users")
                          .doc(parentId)
                          .snapshots(),
                      builder: (context, parentSnap) {
                        String parentName = "Parent";

                        if (parentSnap.hasData && parentSnap.data!.exists) {
                          final p = parentSnap.data!.data();
                          parentName = (p?["name"] ??
                              p?["childName"] ??
                              p?["child_name"] ??
                              "Parent")
                              .toString();
                        }

                        return _RequestCard(
                          parentName: parentName,
                          timeText: timeText,
                          isBusy: isBusy,
                          isDark: isDark,
                          cardColor: cardColor,
                          borderColor: borderColor,
                          titleColor: titleColor,
                          subtitleColor: subtitleColor,
                          onAccept: () => _accept(appointmentId),
                          onDecline: () => _decline(appointmentId),
                        );
                      },
                    );
                  }),
                ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildHeaderCard({
    required bool isDark,
    required String title,
    required String subtitle,
    required IconData icon,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        gradient: isDark
            ? null
            : const LinearGradient(
          colors: [
            Color(0xFF2EC4B6),
            Color(0xFF1B9AAA),
          ],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        color: isDark ? AppColors.darkSurface : null,
        borderRadius: BorderRadius.circular(28),
        border: Border.all(
          color: isDark ? AppColors.darkBorder : Colors.transparent,
          width: 1.2,
        ),
        boxShadow: isDark
            ? []
            : [
          BoxShadow(
            color: AppColors.medicalTeal.withOpacity(0.22),
            blurRadius: 16,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            height: 58,
            width: 58,
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(isDark ? 0.08 : 0.18),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(
                color: Colors.white.withOpacity(0.14),
              ),
            ),
            child: Icon(
              icon,
              color: Colors.white,
              size: 30,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  subtitle,
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSectionTitle({
    required String title,
    required String subtitle,
    required IconData icon,
    required Color titleColor,
    required Color subtitleColor,
  }) {
    return Row(
      children: [
        Container(
          height: 42,
          width: 42,
          decoration: BoxDecoration(
            color: AppColors.medicalTeal.withOpacity(0.12),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Icon(
            icon,
            color: AppColors.medicalTeal,
            size: 22,
          ),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                title,
                style: TextStyle(
                  color: titleColor,
                  fontSize: 18,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 2),
              Text(
                subtitle,
                style: TextStyle(
                  color: subtitleColor,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildEmptyStateCard({
    required bool isDark,
    required Color cardColor,
    required Color borderColor,
    required Color titleColor,
    required Color subtitleColor,
    required String title,
    required String subtitle,
    required IconData icon,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: _cardDecoration(
        isDark: isDark,
        cardColor: cardColor,
        borderColor: borderColor,
      ),
      child: Column(
        children: [
          Container(
            height: 68,
            width: 68,
            decoration: BoxDecoration(
              color: AppColors.medicalTeal.withOpacity(0.12),
              borderRadius: BorderRadius.circular(24),
            ),
            child: Icon(
              icon,
              color: AppColors.medicalTeal,
              size: 34,
            ),
          ),
          const SizedBox(height: 18),
          Text(
            title,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: titleColor,
              fontSize: 17,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 7),
          Text(
            subtitle,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: subtitleColor,
              fontSize: 13.5,
              fontWeight: FontWeight.w500,
              height: 1.45,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorState({
    required String error,
    required bool isDark,
    required Color cardColor,
    required Color borderColor,
    required Color titleColor,
    required Color subtitleColor,
  }) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.all(22),
          decoration: _cardDecoration(
            isDark: isDark,
            cardColor: cardColor,
            borderColor: borderColor,
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                height: 62,
                width: 62,
                decoration: BoxDecoration(
                  color: Colors.redAccent.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(22),
                ),
                child: const Icon(
                  Icons.error_outline_rounded,
                  color: Colors.redAccent,
                  size: 32,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                "Unable to load appointments",
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: titleColor,
                  fontSize: 17,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 7),
              Text(
                error,
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: subtitleColor,
                  fontSize: 13,
                  height: 1.4,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  BoxDecoration _cardDecoration({
    required bool isDark,
    required Color cardColor,
    required Color borderColor,
  }) {
    return BoxDecoration(
      color: cardColor,
      borderRadius: BorderRadius.circular(22),
      border: Border.all(
        color: borderColor,
        width: 1.2,
      ),
      boxShadow: isDark
          ? []
          : [
        BoxShadow(
          color: Colors.black.withOpacity(0.035),
          blurRadius: 12,
          offset: const Offset(0, 6),
        ),
      ],
    );
  }
}

class _AppointmentTile extends StatefulWidget {
  final String title;
  final String subtitle;
  final String chipText;
  final Color statusColor;
  final IconData leadingIcon;
  final IconData? trailingIcon;
  final bool isDark;
  final Color cardColor;
  final Color borderColor;
  final Color titleColor;
  final Color subtitleColor;
  final VoidCallback? onTap;

  const _AppointmentTile({
    required this.title,
    required this.subtitle,
    required this.chipText,
    required this.statusColor,
    required this.leadingIcon,
    required this.isDark,
    required this.cardColor,
    required this.borderColor,
    required this.titleColor,
    required this.subtitleColor,
    this.trailingIcon,
    this.onTap,
  });

  @override
  State<_AppointmentTile> createState() => _AppointmentTileState();
}

class _AppointmentTileState extends State<_AppointmentTile> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
      transform: Matrix4.translationValues(
        0,
        _pressed ? -4 : 0,
        0,
      ),
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: widget.cardColor,
        borderRadius: BorderRadius.circular(_pressed ? 26 : 22),
        border: Border.all(
          color: _pressed
              ? widget.statusColor.withOpacity(0.65)
              : widget.borderColor,
          width: _pressed ? 1.4 : 1.2,
        ),
        boxShadow: widget.isDark
            ? []
            : [
          BoxShadow(
            color: Colors.black.withOpacity(_pressed ? 0.07 : 0.035),
            blurRadius: _pressed ? 18 : 12,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: widget.onTap,
          borderRadius: BorderRadius.circular(_pressed ? 26 : 22),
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
            padding: const EdgeInsets.all(16),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  height: 52,
                  width: 52,
                  decoration: BoxDecoration(
                    color: widget.statusColor.withOpacity(0.12),
                    borderRadius: BorderRadius.circular(18),
                    border: Border.all(
                      color: widget.statusColor.withOpacity(0.22),
                      width: 1,
                    ),
                  ),
                  child: Icon(
                    widget.leadingIcon,
                    color: widget.statusColor,
                    size: 26,
                  ),
                ),
                const SizedBox(width: 15),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Expanded(
                            child: Text(
                              widget.title,
                              maxLines: 2,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: widget.titleColor,
                                fontSize: 16,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ),
                          const SizedBox(width: 8),
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 9,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: widget.statusColor.withOpacity(0.12),
                              borderRadius: BorderRadius.circular(30),
                              border: Border.all(
                                color: widget.statusColor.withOpacity(0.22),
                              ),
                            ),
                            child: Text(
                              widget.chipText,
                              style: TextStyle(
                                color: widget.statusColor,
                                fontSize: 10.5,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 8),
                      Text(
                        widget.subtitle,
                        style: TextStyle(
                          color: widget.subtitleColor,
                          fontSize: 13.2,
                          height: 1.45,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                      if (widget.trailingIcon != null) ...[
                        const SizedBox(height: 10),
                        Row(
                          children: [
                            Icon(
                              widget.trailingIcon,
                              color: AppColors.medicalTeal,
                              size: 16,
                            ),
                            const SizedBox(width: 6),
                            const Text(
                              "Tap to open chat",
                              style: TextStyle(
                                color: AppColors.medicalTeal,
                                fontSize: 12,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ],
                        ),
                      ],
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
}

class _RequestCard extends StatefulWidget {
  final String parentName;
  final String timeText;
  final bool isBusy;
  final bool isDark;
  final Color cardColor;
  final Color borderColor;
  final Color titleColor;
  final Color subtitleColor;
  final VoidCallback onAccept;
  final VoidCallback onDecline;

  const _RequestCard({
    required this.parentName,
    required this.timeText,
    required this.isBusy,
    required this.isDark,
    required this.cardColor,
    required this.borderColor,
    required this.titleColor,
    required this.subtitleColor,
    required this.onAccept,
    required this.onDecline,
  });

  @override
  State<_RequestCard> createState() => _RequestCardState();
}

class _RequestCardState extends State<_RequestCard> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final initial =
    widget.parentName.isNotEmpty ? widget.parentName[0].toUpperCase() : '?';

    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
      transform: Matrix4.translationValues(
        0,
        _pressed ? -4 : 0,
        0,
      ),
      margin: const EdgeInsets.only(bottom: 14),
      decoration: BoxDecoration(
        color: widget.cardColor,
        borderRadius: BorderRadius.circular(_pressed ? 26 : 22),
        border: Border.all(
          color: _pressed
              ? AppColors.medicalTeal.withOpacity(0.65)
              : widget.borderColor,
          width: _pressed ? 1.4 : 1.2,
        ),
        boxShadow: widget.isDark
            ? []
            : [
          BoxShadow(
            color: Colors.black.withOpacity(_pressed ? 0.07 : 0.035),
            blurRadius: _pressed ? 18 : 12,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          borderRadius: BorderRadius.circular(_pressed ? 26 : 22),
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
            padding: const EdgeInsets.all(18),
            child: Column(
              children: [
                Row(
                  children: [
                    Container(
                      height: 56,
                      width: 56,
                      decoration: BoxDecoration(
                        color: AppColors.medicalTeal.withOpacity(0.12),
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(
                          color: AppColors.medicalTeal.withOpacity(0.20),
                          width: 1,
                        ),
                      ),
                      child: Center(
                        child: Text(
                          initial,
                          style: const TextStyle(
                            color: AppColors.medicalTeal,
                            fontSize: 20,
                            fontWeight: FontWeight.w900,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 15),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            widget.parentName,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontWeight: FontWeight.w900,
                              fontSize: 16,
                              color: widget.titleColor,
                            ),
                          ),
                          const SizedBox(height: 6),
                          Text(
                            "Requested: ${widget.timeText}",
                            style: TextStyle(
                              color: widget.subtitleColor,
                              fontSize: 13,
                              height: 1.4,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                        ],
                      ),
                    ),
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 5,
                      ),
                      decoration: BoxDecoration(
                        color: Colors.orange.withOpacity(0.12),
                        borderRadius: BorderRadius.circular(30),
                        border: Border.all(
                          color: Colors.orange.withOpacity(0.22),
                        ),
                      ),
                      child: const Text(
                        "Pending",
                        style: TextStyle(
                          color: Colors.orange,
                          fontSize: 10.5,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton(
                        onPressed: widget.isBusy ? null : widget.onDecline,
                        style: OutlinedButton.styleFrom(
                          foregroundColor: Colors.redAccent,
                          disabledForegroundColor:
                          Colors.redAccent.withOpacity(0.35),
                          side: BorderSide(
                            color: Colors.redAccent.withOpacity(0.42),
                            width: 1.2,
                          ),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: widget.isBusy
                            ? const SizedBox(
                          height: 16,
                          width: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.redAccent,
                          ),
                        )
                            : const Text(
                          "Decline",
                          style: TextStyle(
                            fontWeight: FontWeight.w900,
                            fontSize: 13,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: ElevatedButton(
                        onPressed: widget.isBusy ? null : widget.onAccept,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.medicalTeal,
                          disabledBackgroundColor:
                          AppColors.medicalTeal.withOpacity(0.45),
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: widget.isBusy
                            ? const SizedBox(
                          height: 16,
                          width: 16,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                            : const Text(
                          "Accept",
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w900,
                            fontSize: 13,
                          ),
                        ),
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