import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import 'package:autitrustapp/chat/chat_repository.dart';
import 'package:autitrustapp/core/themes/app_colors.dart';

class ParentChatListScreen extends StatelessWidget {
  final Function(int)? onTabChange;

  const ParentChatListScreen({
    super.key,
    this.onTabChange,
  });

  void _handleBack(BuildContext context) {
    if (onTabChange != null) {
      onTabChange!(0);
    } else if (context.canPop()) {
      context.pop();
    } else {
      context.go('/parent-shell');
    }
  }

  @override
  Widget build(BuildContext context) {
    final repo = ChatRepository();
    final myUid = FirebaseAuth.instance.currentUser!.uid;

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
          "My Doctor Chats",
          style: TextStyle(
            color: titleColor,
            fontWeight: FontWeight.w800,
            fontSize: 20,
          ),
        ),
      ),
      body: SafeArea(
        child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: repo.myChatRooms(),
          builder: (context, snap) {
            if (snap.hasError) {
              return Center(
                child: Text(
                  "Error: ${snap.error}",
                  style: TextStyle(color: titleColor),
                ),
              );
            }

            if (!snap.hasData) {
              return const Center(
                child: CircularProgressIndicator(
                  color: AppColors.medicalTeal,
                ),
              );
            }

            final rooms = snap.data!.docs;

            return SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 100),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildHeaderCard(
                    isDark: isDark,
                    chatCount: rooms.length,
                  ),

                  const SizedBox(height: 24),

                  _buildSectionTitle(
                    title: "Chats",
                    subtitle: "Your active chats with confirmed doctors",
                    icon: Icons.medical_services_rounded,
                    titleColor: titleColor,
                    subtitleColor: subtitleColor,
                  ),

                  const SizedBox(height: 14),

                  if (rooms.isEmpty)
                    _buildEmptyStateCard(
                      cardColor: cardColor,
                      borderColor: borderColor,
                      titleColor: titleColor,
                      subtitleColor: subtitleColor,
                      isDark: isDark,
                    )
                  else
                    Column(
                      children: List.generate(rooms.length, (index) {
                        final roomDoc = rooms[index];
                        final room = roomDoc.data();

                        final doctorId = (room['doctorId'] ?? '').toString();

                        final lastMessage =
                        (room['lastMessage'] ?? 'Start conversation')
                            .toString();

                        final lastAt = room['lastMessageAt'] as Timestamp?;
                        final timeText = lastAt == null
                            ? ''
                            : DateFormat('d MMM • hh:mm a')
                            .format(lastAt.toDate());

                        return StreamBuilder<
                            DocumentSnapshot<Map<String, dynamic>>>(
                          stream: repo.userStream(doctorId),
                          builder: (context, userSnap) {
                            String doctorName = 'Doctor';
                            String subtitle = 'Medical Specialist';

                            if (userSnap.hasData && userSnap.data!.exists) {
                              final u = userSnap.data!.data();

                              doctorName =
                                  (u?['name'] ?? 'Doctor').toString();

                              final specialty =
                              (u?['specialty'] ?? '').toString();

                              if (specialty.isNotEmpty) {
                                subtitle = specialty;
                              }
                            }

                            return _ChatCard(
                              name: doctorName,
                              subtitle: subtitle,
                              lastMessage: lastMessage,
                              timeText: timeText,
                              icon: Icons.medical_services_rounded,
                              isDark: isDark,
                              cardColor: cardColor,
                              borderColor: borderColor,
                              titleColor: titleColor,
                              subtitleColor: subtitleColor,
                              onTap: () {
                                context.push(
                                  '/chat',
                                  extra: {
                                    'roomId': roomDoc.id,
                                    'title': doctorName,
                                    'subtitle': subtitle,
                                  },
                                );
                              },
                            );
                          },
                        );
                      }),
                    ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildHeaderCard({
    required bool isDark,
    required int chatCount,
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
            child: const Icon(
              Icons.health_and_safety_rounded,
              color: Colors.white,
              size: 30,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  "Parent Chat Center",
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  "$chatCount active doctor chats",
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
    required Color cardColor,
    required Color borderColor,
    required Color titleColor,
    required Color subtitleColor,
    required bool isDark,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: _cardDecoration(
        cardColor: cardColor,
        borderColor: borderColor,
        isDark: isDark,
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
            child: const Icon(
              Icons.mark_chat_unread_outlined,
              color: AppColors.medicalTeal,
              size: 34,
            ),
          ),
          const SizedBox(height: 18),
          Text(
            "No doctor chats yet",
            style: TextStyle(
              color: titleColor,
              fontSize: 17,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 7),
          Text(
            "Chats will appear here after a doctor confirms your appointment.",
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

  BoxDecoration _cardDecoration({
    required Color cardColor,
    required Color borderColor,
    required bool isDark,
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

class _ChatCard extends StatefulWidget {
  final String name;
  final String subtitle;
  final String lastMessage;
  final String timeText;
  final IconData icon;
  final bool isDark;
  final Color cardColor;
  final Color borderColor;
  final Color titleColor;
  final Color subtitleColor;
  final VoidCallback onTap;

  const _ChatCard({
    required this.name,
    required this.subtitle,
    required this.lastMessage,
    required this.timeText,
    required this.icon,
    required this.isDark,
    required this.cardColor,
    required this.borderColor,
    required this.titleColor,
    required this.subtitleColor,
    required this.onTap,
  });

  @override
  State<_ChatCard> createState() => _ChatCardState();
}

class _ChatCardState extends State<_ChatCard> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final initial = widget.name.isNotEmpty ? widget.name[0].toUpperCase() : '?';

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
          onTap: widget.onTap,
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
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              widget.name,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: widget.titleColor,
                                fontSize: 16,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ),
                          if (widget.timeText.isNotEmpty)
                            Text(
                              widget.timeText,
                              style: TextStyle(
                                color: widget.subtitleColor,
                                fontSize: 10.8,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                        ],
                      ),
                      const SizedBox(height: 5),
                      Text(
                        widget.subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: AppColors.medicalTeal,
                          fontSize: 12,
                          fontWeight: FontWeight.w800,
                        ),
                      ),
                      const SizedBox(height: 9),
                      Text(
                        widget.lastMessage,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: widget.subtitleColor,
                          fontSize: 13.2,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                Container(
                  height: 34,
                  width: 34,
                  decoration: BoxDecoration(
                    color: AppColors.medicalTeal.withOpacity(0.10),
                    borderRadius: BorderRadius.circular(13),
                  ),
                  child: const Icon(
                    Icons.arrow_forward_ios_rounded,
                    color: AppColors.medicalTeal,
                    size: 15,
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