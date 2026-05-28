import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import 'package:autitrustapp/chat/chat_repository.dart';
import 'package:autitrustapp/core/themes/app_colors.dart';

class DoctorChatListScreen extends StatelessWidget {
  final Function(int)? onTabChange;

  const DoctorChatListScreen({
    super.key,
    this.onTabChange,
  });

  void _handleBack(BuildContext context) {
    if (onTabChange != null) {
      onTabChange!(0);
    } else if (context.canPop()) {
      context.pop();
    } else {
      context.go('/doctor-shell');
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
          "Chats",
          style: TextStyle(
            color: titleColor,
            fontWeight: FontWeight.w800,
            fontSize: 20,
            letterSpacing: 0.2,
          ),
        ),
      ),
      body: SafeArea(
        child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: repo.myChatRooms(),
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
                    subtitle: "Continue chat with parents",
                    icon: Icons.chat_bubble_rounded,
                    titleColor: titleColor,
                    subtitleColor: subtitleColor,
                  ),

                  const SizedBox(height: 14),

                  if (rooms.isEmpty)
                    _buildEmptyStateCard(
                      isDark: isDark,
                      cardColor: cardColor,
                      borderColor: borderColor,
                      titleColor: titleColor,
                      subtitleColor: subtitleColor,
                    )
                  else
                    Column(
                      children: List.generate(rooms.length, (index) {
                        final roomDoc = rooms[index];
                        final room = roomDoc.data();

                        final parentId = (room['parentId'] ?? '').toString();
                        final doctorId = (room['doctorId'] ?? '').toString();
                        final otherUid = myUid == doctorId ? parentId : doctorId;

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
                          stream: repo.userStream(otherUid),
                          builder: (context, userSnap) {
                            String otherName = 'User';
                            String subtitle =
                            myUid == doctorId ? 'Parent' : 'Doctor';

                            if (userSnap.hasData && userSnap.data!.exists) {
                              final u = userSnap.data!.data();
                              otherName = (u?['name'] ?? 'User').toString();

                              final specialty =
                              (u?['specialty'] ?? '').toString();

                              if (myUid != doctorId && specialty.isNotEmpty) {
                                subtitle = specialty;
                              }
                            }

                            return _AnimatedChatCard(
                              otherName: otherName,
                              subtitle: subtitle,
                              lastMessage: lastMessage,
                              timeText: timeText,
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
                                    'title': otherName,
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
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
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
                  Icons.forum_rounded,
                  color: Colors.white,
                  size: 30,
                ),
              ),
              const SizedBox(width: 16),
              const Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "Doctor Chat Center",
                      style: TextStyle(
                        color: Colors.white,
                        fontSize: 20,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    SizedBox(height: 4),
                    Text(
                      "Private conversations with parents",
                      style: TextStyle(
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

          const SizedBox(height: 20),

          Row(
            children: [
              Expanded(
                child: _HeaderInfoChip(
                  icon: Icons.chat_bubble_outline_rounded,
                  title: "Total Chats",
                  value: chatCount.toString(),
                  color: AppColors.medicalTeal,
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: _HeaderInfoChip(
                  icon: Icons.verified_user_rounded,
                  title: "Status",
                  value: "Protected",
                  color: Colors.greenAccent,
                ),
              ),
            ],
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
            child: const Icon(
              Icons.mark_chat_unread_outlined,
              color: AppColors.medicalTeal,
              size: 34,
            ),
          ),
          const SizedBox(height: 18),
          Text(
            "No chats yet",
            textAlign: TextAlign.center,
            style: TextStyle(
              color: titleColor,
              fontSize: 17,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 7),
          Text(
            "Chats will appear here after a doctor confirms an appointment.",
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
                "Unable to load chats",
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

class _AnimatedChatCard extends StatefulWidget {
  final String otherName;
  final String subtitle;
  final String lastMessage;
  final String timeText;
  final bool isDark;
  final Color cardColor;
  final Color borderColor;
  final Color titleColor;
  final Color subtitleColor;
  final VoidCallback onTap;

  const _AnimatedChatCard({
    required this.otherName,
    required this.subtitle,
    required this.lastMessage,
    required this.timeText,
    required this.isDark,
    required this.cardColor,
    required this.borderColor,
    required this.titleColor,
    required this.subtitleColor,
    required this.onTap,
  });

  @override
  State<_AnimatedChatCard> createState() => _AnimatedChatCardState();
}

class _AnimatedChatCardState extends State<_AnimatedChatCard> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final initial = widget.otherName.isNotEmpty
        ? widget.otherName[0].toUpperCase()
        : '?';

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
                Stack(
                  clipBehavior: Clip.none,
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
                    Positioned(
                      right: -2,
                      bottom: -2,
                      child: Container(
                        height: 18,
                        width: 18,
                        decoration: BoxDecoration(
                          color: Colors.green,
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: widget.cardColor,
                            width: 3,
                          ),
                        ),
                      ),
                    ),
                  ],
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
                              widget.otherName,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: widget.titleColor,
                                fontSize: 16,
                                fontWeight: FontWeight.w900,
                              ),
                            ),
                          ),
                          if (widget.timeText.isNotEmpty) ...[
                            const SizedBox(width: 8),
                            Text(
                              widget.timeText,
                              style: TextStyle(
                                color: widget.subtitleColor,
                                fontSize: 10.8,
                                fontWeight: FontWeight.w700,
                              ),
                            ),
                          ],
                        ],
                      ),

                      const SizedBox(height: 5),

                      Row(
                        children: [
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 9,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.medicalTeal.withOpacity(0.11),
                              borderRadius: BorderRadius.circular(30),
                              border: Border.all(
                                color: AppColors.medicalTeal.withOpacity(0.18),
                              ),
                            ),
                            child: Text(
                              widget.subtitle,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: const TextStyle(
                                color: AppColors.medicalTeal,
                                fontSize: 11,
                                fontWeight: FontWeight.w800,
                              ),
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 9),

                      Row(
                        children: [
                          Icon(
                            Icons.done_all_rounded,
                            size: 16,
                            color: widget.subtitleColor.withOpacity(0.8),
                          ),
                          const SizedBox(width: 6),
                          Expanded(
                            child: Text(
                              widget.lastMessage,
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: TextStyle(
                                color: widget.subtitleColor,
                                fontSize: 13.2,
                                fontWeight: FontWeight.w500,
                                height: 1.3,
                              ),
                            ),
                          ),
                        ],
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

class _HeaderInfoChip extends StatefulWidget {
  final IconData icon;
  final String title;
  final String value;
  final Color color;

  const _HeaderInfoChip({
    required this.icon,
    required this.title,
    required this.value,
    required this.color,
  });

  @override
  State<_HeaderInfoChip> createState() => _HeaderInfoChipState();
}

class _HeaderInfoChipState extends State<_HeaderInfoChip> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
      transform: Matrix4.translationValues(
        0,
        _pressed ? -5 : 0,
        0,
      ),
      decoration: BoxDecoration(
        color: Colors.white.withOpacity(_pressed ? 0.18 : 0.12),
        borderRadius: BorderRadius.circular(_pressed ? 22 : 18),
        border: Border.all(
          color: Colors.white.withOpacity(_pressed ? 0.28 : 0.14),
          width: _pressed ? 1.4 : 1,
        ),
        boxShadow: _pressed
            ? [
          BoxShadow(
            color: Colors.black.withOpacity(0.16),
            blurRadius: 16,
            offset: const Offset(0, 8),
          ),
        ]
            : [],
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
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 13),
            child: Row(
              children: [
                Container(
                  height: 34,
                  width: 34,
                  decoration: BoxDecoration(
                    color: widget.color.withOpacity(0.16),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    widget.icon,
                    color: widget.color,
                    size: 18,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 10.5,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 3),
                      Text(
                        widget.value,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 13,
                          fontWeight: FontWeight.w900,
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
}