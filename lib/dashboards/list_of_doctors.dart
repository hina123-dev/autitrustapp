import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';
import 'package:autitrustapp/core/themes/app_colors.dart';
import 'package:go_router/go_router.dart';

class DoctorSelectionScreen extends StatelessWidget {
  final Function(int)? onTabChange;

  const DoctorSelectionScreen({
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

  String _readText(Map<String, dynamic> data, List<String> keys, String fallback) {
    for (final key in keys) {
      final value = data[key];
      if (value != null && value.toString().trim().isNotEmpty) {
        return value.toString().trim();
      }
    }
    return fallback;
  }

  String _readExp(Map<String, dynamic> data) {
    final value = data["expYears"] ?? data["experience"] ?? data["exp"];
    if (value == null) return "0 Years";

    final text = value.toString().trim();
    if (text.toLowerCase().contains("year")) return text;

    return "$text Years";
  }

  String _readRating(Map<String, dynamic> data) {
    final value = data["rating"] ?? data["rate"];
    if (value == null) return "0.0";
    return value.toString();
  }

  Map<String, String> _doctorMapFromDoc(QueryDocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;

    return <String, String>{
      "doctorId": doc.id,
      "name": _readText(data, ["name", "fullName", "displayName"], "Doctor"),
      "email": _readText(data, ["email"], ""),
      "specialty": _readText(
        data,
        ["specialty", "specialization", "profession"],
        "Child Specialist",
      ),
      "exp": _readExp(data),
      "rate": _readRating(data),
      "patients": _readText(data, ["patients", "totalPatients"], "—"),
      "about": _readText(
        data,
        ["about", "bio", "description"],
        "This specialist provides child care, therapy guidance, consultation support, and progress tracking.",
      ),
      "available": _readText(data, ["available", "status"], "Available"),
    };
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
        backgroundColor: theme.appBarTheme.backgroundColor,
        elevation: isDark ? 0 : 0.5,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_ios_new_rounded,
            color: AppColors.medicalTeal,
            size: 20,
          ),
          onPressed: () => _handleBack(context),
        ),
        title: Text(
          "Select Specialist",
          style: TextStyle(
            color: titleColor,
            fontWeight: FontWeight.w800,
            fontSize: 20,
          ),
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 14),
              child: _buildHeaderCard(isDark: isDark),
            ),
            Expanded(
              child: StreamBuilder<QuerySnapshot>(
                stream: FirebaseFirestore.instance
                    .collection('users')
                    .where('role', isEqualTo: 'doctor')
                    .limit(5)
                    .snapshots(),
                builder: (context, snap) {
                  if (snap.connectionState == ConnectionState.waiting) {
                    return _buildLoadingState(
                      isDark: isDark,
                      cardColor: cardColor,
                      borderColor: borderColor,
                      subtitleColor: subtitleColor,
                    );
                  }

                  if (snap.hasError) {
                    return _buildErrorState(
                      isDark: isDark,
                      cardColor: cardColor,
                      borderColor: borderColor,
                      titleColor: titleColor,
                      subtitleColor: subtitleColor,
                      message: "Unable to load doctors right now.",
                    );
                  }

                  if (!snap.hasData || snap.data!.docs.isEmpty) {
                    return _buildEmptyState(
                      isDark: isDark,
                      cardColor: cardColor,
                      borderColor: borderColor,
                      titleColor: titleColor,
                      subtitleColor: subtitleColor,
                    );
                  }

                  final docs = snap.data!.docs;

                  return ListView.builder(
                    physics: const BouncingScrollPhysics(),
                    padding: const EdgeInsets.fromLTRB(20, 4, 20, 100),
                    itemCount: docs.length,
                    itemBuilder: (context, i) {
                      final docMap = _doctorMapFromDoc(docs[i]);

                      return _DoctorCard(
                        doc: docMap,
                        isDark: isDark,
                        cardColor: cardColor,
                        borderColor: borderColor,
                        titleColor: titleColor,
                        subtitleColor: subtitleColor,
                        onTap: () => context.push(
                          '/doctordetails',
                          extra: docMap,
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildHeaderCard({
    required bool isDark,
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
            color: Colors.black.withOpacity(0.035),
            blurRadius: 12,
            offset: const Offset(0, 6),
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
            child: const Icon(
              Icons.medical_services_rounded,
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
                  "Available Doctors",
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  "Choose a specialist for consultation",
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    height: 1.3,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildLoadingState({
    required bool isDark,
    required Color cardColor,
    required Color borderColor,
    required Color subtitleColor,
  }) {
    return Center(
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 20),
        padding: const EdgeInsets.all(18),
        decoration: _cardDecoration(
          isDark: isDark,
          cardColor: cardColor,
          borderColor: borderColor,
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(
              height: 22,
              width: 22,
              child: CircularProgressIndicator(
                strokeWidth: 2.2,
                color: AppColors.medicalTeal,
              ),
            ),
            const SizedBox(width: 12),
            Text(
              "Loading doctors...",
              style: TextStyle(
                color: subtitleColor,
                fontSize: 13,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildEmptyState({
    required bool isDark,
    required Color cardColor,
    required Color borderColor,
    required Color titleColor,
    required Color subtitleColor,
  }) {
    return Center(
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 20),
        padding: const EdgeInsets.all(24),
        decoration: _cardDecoration(
          isDark: isDark,
          cardColor: cardColor,
          borderColor: borderColor,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              height: 64,
              width: 64,
              decoration: BoxDecoration(
                color: AppColors.medicalTeal.withOpacity(0.12),
                borderRadius: BorderRadius.circular(22),
              ),
              child: const Icon(
                Icons.person_search_rounded,
                color: AppColors.medicalTeal,
                size: 34,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              "No doctors found",
              style: TextStyle(
                color: titleColor,
                fontSize: 17,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              "Doctors will appear here once they are added to the system.",
              textAlign: TextAlign.center,
              style: TextStyle(
                color: subtitleColor,
                fontSize: 13,
                fontWeight: FontWeight.w500,
                height: 1.4,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildErrorState({
    required bool isDark,
    required Color cardColor,
    required Color borderColor,
    required Color titleColor,
    required Color subtitleColor,
    required String message,
  }) {
    return Center(
      child: Container(
        margin: const EdgeInsets.symmetric(horizontal: 20),
        padding: const EdgeInsets.all(24),
        decoration: _cardDecoration(
          isDark: isDark,
          cardColor: cardColor,
          borderColor: borderColor,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              height: 64,
              width: 64,
              decoration: BoxDecoration(
                color: Colors.redAccent.withOpacity(0.12),
                borderRadius: BorderRadius.circular(22),
              ),
              child: const Icon(
                Icons.error_outline_rounded,
                color: Colors.redAccent,
                size: 34,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              "Something went wrong",
              style: TextStyle(
                color: titleColor,
                fontSize: 17,
                fontWeight: FontWeight.w900,
              ),
            ),
            const SizedBox(height: 6),
            Text(
              message,
              textAlign: TextAlign.center,
              style: TextStyle(
                color: subtitleColor,
                fontSize: 13,
                fontWeight: FontWeight.w500,
                height: 1.4,
              ),
            ),
          ],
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

class _DoctorCard extends StatelessWidget {
  final Map<String, String> doc;
  final bool isDark;
  final Color cardColor;
  final Color borderColor;
  final Color titleColor;
  final Color subtitleColor;
  final VoidCallback onTap;

  const _DoctorCard({
    required this.doc,
    required this.isDark,
    required this.cardColor,
    required this.borderColor,
    required this.titleColor,
    required this.subtitleColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final email = doc['email'] ?? "";

    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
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
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(18, 20, 18, 16),
        child: Column(
          children: [
            Container(
              height: 62,
              width: 62,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.medicalTeal.withOpacity(
                  isDark ? 0.16 : 0.10,
                ),
                border: Border.all(
                  color: AppColors.medicalTeal.withOpacity(
                    isDark ? 0.28 : 0.18,
                  ),
                  width: 1.3,
                ),
              ),
              child: const Icon(
                Icons.person_rounded,
                size: 34,
                color: AppColors.medicalTeal,
              ),
            ),
            const SizedBox(height: 14),
            Text(
              doc['name'] ?? "Doctor",
              maxLines: 2,
              textAlign: TextAlign.center,
              softWrap: true,
              overflow: TextOverflow.visible,
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w900,
                color: titleColor,
                height: 1.2,
              ),
            ),
            const SizedBox(height: 5),
            Text(
              doc['specialty'] ?? "Specialist",
              maxLines: 2,
              textAlign: TextAlign.center,
              softWrap: true,
              overflow: TextOverflow.visible,
              style: TextStyle(
                fontSize: 13,
                color: subtitleColor,
                fontWeight: FontWeight.w600,
                height: 1.25,
              ),
            ),
            if (email.isNotEmpty) ...[
              const SizedBox(height: 6),
              Text(
                email,
                maxLines: 2,
                textAlign: TextAlign.center,
                softWrap: true,
                overflow: TextOverflow.visible,
                style: TextStyle(
                  fontSize: 12.2,
                  color: subtitleColor,
                  fontWeight: FontWeight.w500,
                  height: 1.25,
                ),
              ),
            ],
            const SizedBox(height: 14),
            Wrap(
              alignment: WrapAlignment.center,
              spacing: 8,
              runSpacing: 8,
              children: [
                _InfoBadge(
                  icon: Icons.star_rounded,
                  text: doc['rate'] ?? "0.0",
                  color: Colors.amber,
                  isDark: isDark,
                ),
                _InfoBadge(
                  icon: Icons.work_rounded,
                  text: doc['exp'] ?? "0 Years",
                  color: AppColors.medicalTeal,
                  isDark: isDark,
                ),
                _InfoBadge(
                  icon: Icons.verified_rounded,
                  text: doc['available'] ?? "Available",
                  color: Colors.green,
                  isDark: isDark,
                ),
              ],
            ),
            const SizedBox(height: 16),
            _AnimatedViewDetailsButton(
              isDark: isDark,
              onTap: onTap,
            ),
          ],
        ),
      ),
    );
  }
}

class _AnimatedViewDetailsButton extends StatefulWidget {
  final bool isDark;
  final VoidCallback onTap;

  const _AnimatedViewDetailsButton({
    required this.isDark,
    required this.onTap,
  });

  @override
  State<_AnimatedViewDetailsButton> createState() =>
      _AnimatedViewDetailsButtonState();
}

class _AnimatedViewDetailsButtonState
    extends State<_AnimatedViewDetailsButton> {
  bool _pressed = false;

  void _setPressed(bool value) {
    if (!mounted) return;
    setState(() {
      _pressed = value;
    });
  }

  @override
  Widget build(BuildContext context) {
    return AnimatedScale(
      scale: _pressed ? 0.96 : 1,
      duration: const Duration(milliseconds: 160),
      curve: Curves.easeOut,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOutCubic,
        width: double.infinity,
        decoration: BoxDecoration(
          color: AppColors.medicalTeal.withOpacity(
            widget.isDark ? 0.20 : 0.12,
          ),
          borderRadius: BorderRadius.circular(_pressed ? 18 : 16),
          border: Border.all(
            color: AppColors.medicalTeal.withOpacity(
              widget.isDark ? 0.34 : 0.20,
            ),
            width: _pressed ? 1.4 : 1,
          ),
        ),
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            onTap: widget.onTap,
            onTapDown: (_) => _setPressed(true),
            onTapCancel: () => _setPressed(false),
            onTapUp: (_) {
              Future.delayed(const Duration(milliseconds: 120), () {
                _setPressed(false);
              });
            },
            borderRadius: BorderRadius.circular(_pressed ? 18 : 16),
            child: const Padding(
              padding: EdgeInsets.symmetric(
                horizontal: 14,
                vertical: 11,
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(
                    "View Details",
                    style: TextStyle(
                      color: AppColors.medicalTeal,
                      fontSize: 13,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  SizedBox(width: 6),
                  Icon(
                    Icons.arrow_forward_rounded,
                    color: AppColors.medicalTeal,
                    size: 18,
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

class _InfoBadge extends StatelessWidget {
  final IconData icon;
  final String text;
  final Color color;
  final bool isDark;

  const _InfoBadge({
    required this.icon,
    required this.text,
    required this.color,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 9,
        vertical: 6,
      ),
      decoration: BoxDecoration(
        color: color.withOpacity(isDark ? 0.14 : 0.10),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: color.withOpacity(isDark ? 0.24 : 0.14),
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            size: 14,
            color: color,
          ),
          const SizedBox(width: 5),
          Text(
            text,
            maxLines: 1,
            softWrap: false,
            overflow: TextOverflow.clip,
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w800,
              color: isDark ? Colors.white70 : Colors.blueGrey.shade700,
            ),
          ),
        ],
      ),
    );
  }
}