import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'package:autitrustapp/core/themes/app_colors.dart';

class DoctorDetailsScreen extends StatelessWidget {
  const DoctorDetailsScreen({super.key});

  void _handleBack(BuildContext context, String role) {
    if (context.canPop()) {
      context.pop();
    } else {
      if (role == "doctor") {
        context.go('/doctor-shell');
      } else {
        context.go('/parent-shell');
      }
    }
  }

  Map<String, String> _readDoctor(BuildContext context) {
    final extra = GoRouterState.of(context).extra;

    if (extra is Map<String, String>) {
      return extra;
    }

    if (extra is Map) {
      return extra.map(
            (key, value) => MapEntry(
          key.toString(),
          value?.toString() ?? "",
        ),
      );
    }

    return <String, String>{};
  }

  Future<String> _getCurrentUserRole() async {
    final user = FirebaseAuth.instance.currentUser;

    if (user == null) {
      return "parent";
    }

    final doc = await FirebaseFirestore.instance
        .collection("users")
        .doc(user.uid)
        .get();

    final data = doc.data();

    return (data?["role"] ?? "parent").toString().toLowerCase();
  }

  String _readExperience(Map<String, String> doc) {
    final value = doc["expYears"] ?? doc["exp"] ?? doc["experience"];

    if (value == null) return "0 Years";

    final text = value.trim();

    if (text.isEmpty) return "0 Years";

    if (text.toLowerCase().contains("year")) {
      return text;
    }

    return "$text Years";
  }

  String _readRating(Map<String, String> doc) {
    final value = doc["rate"] ?? doc["rating"];

    if (value == null) return "0.0";

    final text = value.trim();

    if (text.isEmpty) return "0.0";

    return text;
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<String>(
      future: _getCurrentUserRole(),
      builder: (context, roleSnapshot) {
        final role = roleSnapshot.data ?? "parent";
        final isDoctor = role == "doctor";

        final theme = Theme.of(context);
        final isDark = theme.brightness == Brightness.dark;

        final titleColor = isDark ? Colors.white : AppColors.navyPrimary;
        final subtitleColor =
        isDark ? AppColors.darkTextSecondary : AppColors.textMuted;
        final cardColor = isDark ? AppColors.darkSurface : Colors.white;
        final borderColor =
        isDark ? AppColors.darkBorder : AppColors.lightCardBorder;

        final doc = _readDoctor(context);

        final name = doc["name"]?.trim().isNotEmpty == true
            ? doc["name"]!.trim()
            : "Doctor";

        final email = doc["email"]?.trim() ?? "";

        final specialty = doc["specialty"]?.trim().isNotEmpty == true
            ? doc["specialty"]!.trim()
            : "Specialist";

        final imagePath = doc["imagePath"]?.trim() ?? "";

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
              onPressed: () => _handleBack(context, role),
            ),
            title: Text(
              "Doctor Profile",
              style: TextStyle(
                color: titleColor,
                fontWeight: FontWeight.w800,
                letterSpacing: 0.2,
                fontSize: 20,
              ),
            ),
          ),
          body: SafeArea(
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 100),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildProfileHeaderCard(
                    isDark: isDark,
                    name: name,
                    specialty: specialty,
                    email: email,
                    imagePath: imagePath,
                  ),
                  const SizedBox(height: 24),
                  _buildSectionTitle(
                    title: "Specialist Overview",
                    subtitle: isDoctor
                        ? "Your professional profile information"
                        : "Professional details and consultation information",
                    icon: Icons.medical_services_rounded,
                    titleColor: titleColor,
                    subtitleColor: subtitleColor,
                  ),
                  const SizedBox(height: 14),
                  _buildStatsCard(
                    isDark: isDark,
                    cardColor: cardColor,
                    borderColor: borderColor,
                    subtitleColor: subtitleColor,
                    doc: doc,
                  ),
                  const SizedBox(height: 20),
                  _buildAboutCard(
                    isDark: isDark,
                    cardColor: cardColor,
                    borderColor: borderColor,
                    titleColor: titleColor,
                    subtitleColor: subtitleColor,
                    name: name,
                    about: doc["about"] ?? "",
                  ),
                  const SizedBox(height: 20),
                  if (email.isNotEmpty)
                    _buildContactCard(
                      isDark: isDark,
                      cardColor: cardColor,
                      borderColor: borderColor,
                      titleColor: titleColor,
                      subtitleColor: subtitleColor,
                      email: email,
                    ),
                  if (!isDoctor) ...[
                    const SizedBox(height: 24),
                    _buildBookingButton(
                      context: context,
                      isDark: isDark,
                      doc: doc,
                    ),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildProfileHeaderCard({
    required bool isDark,
    required String name,
    required String specialty,
    required String email,
    required String imagePath,
  }) {
    final bool hasImage = imagePath.isNotEmpty && File(imagePath).existsSync();

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        gradient: isDark
            ? null
            : const LinearGradient(
          colors: [
            Color(0xFF007CC2),
            Color(0xFF00AFC1),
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
        children: [
          Stack(
            clipBehavior: Clip.none,
            children: [
              Container(
                padding: const EdgeInsets.all(5),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: Colors.white.withOpacity(isDark ? 0.08 : 0.16),
                  border: Border.all(
                    color: Colors.white.withOpacity(0.18),
                    width: 1.4,
                  ),
                ),
                child: CircleAvatar(
                  radius: 48,
                  backgroundColor: Colors.white.withOpacity(0.15),
                  backgroundImage: hasImage ? FileImage(File(imagePath)) : null,
                  child: hasImage
                      ? null
                      : const Icon(
                    Icons.person_rounded,
                    size: 58,
                    color: Colors.white,
                  ),
                ),
              ),
              Positioned(
                bottom: 6,
                right: 4,
                child: Container(
                  height: 32,
                  width: 32,
                  decoration: BoxDecoration(
                    color: Colors.green,
                    shape: BoxShape.circle,
                    border: Border.all(
                      color: isDark ? AppColors.darkSurface : Colors.white,
                      width: 3,
                    ),
                  ),
                  child: const Icon(
                    Icons.verified_user_rounded,
                    size: 17,
                    color: Colors.white,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 18),
          Text(
            name,
            textAlign: TextAlign.center,
            style: const TextStyle(
              fontSize: 25,
              fontWeight: FontWeight.w900,
              color: Colors.white,
              letterSpacing: 0.2,
            ),
          ),
          const SizedBox(height: 7),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.14),
              borderRadius: BorderRadius.circular(30),
              border: Border.all(
                color: Colors.white.withOpacity(0.18),
              ),
            ),
            child: Text(
              specialty,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.white70,
                fontSize: 13,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
          if (email.isNotEmpty) ...[
            const SizedBox(height: 10),
            Text(
              email,
              textAlign: TextAlign.center,
              style: const TextStyle(
                color: Colors.white70,
                fontSize: 12.5,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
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

  Widget _buildStatsCard({
    required bool isDark,
    required Color cardColor,
    required Color borderColor,
    required Color subtitleColor,
    required Map<String, String> doc,
  }) {
    final expYears = _readExperience(doc);

    final rating = _readRating(doc);

    final patients =
    doc["patients"]?.trim().isNotEmpty == true ? doc["patients"]! : "—";

    return Container(
      padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 10),
      decoration: _cardDecoration(
        isDark: isDark,
        cardColor: cardColor,
        borderColor: borderColor,
      ),
      child: Row(
        children: [
          Expanded(
            child: _statColumn(
              label: "Experience",
              value: expYears,
              color: Colors.blueAccent,
              subtitleColor: subtitleColor,
            ),
          ),
          _divider(isDark),
          Expanded(
            child: _statColumn(
              label: "Patients",
              value: patients,
              color: Colors.green,
              subtitleColor: subtitleColor,
            ),
          ),
          _divider(isDark),
          Expanded(
            child: _statColumn(
              label: "Rating",
              value: rating,
              color: Colors.orange,
              subtitleColor: subtitleColor,
            ),
          ),
        ],
      ),
    );
  }

  Widget _divider(bool isDark) {
    return Container(
      width: 1,
      height: 34,
      color: isDark ? AppColors.darkBorder : AppColors.lightCardBorder,
    );
  }

  Widget _statColumn({
    required String label,
    required String value,
    required Color color,
    required Color subtitleColor,
  }) {
    return Column(
      children: [
        Text(
          value,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.w900,
            color: color,
          ),
        ),
        const SizedBox(height: 5),
        Text(
          label,
          textAlign: TextAlign.center,
          style: TextStyle(
            fontSize: 12,
            color: subtitleColor,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }

  Widget _buildAboutCard({
    required bool isDark,
    required Color cardColor,
    required Color borderColor,
    required Color titleColor,
    required Color subtitleColor,
    required String name,
    required String about,
  }) {
    final aboutText = about.trim().isNotEmpty
        ? about.trim()
        : "$name is a certified specialist with experience in child care, therapy guidance, and progress tracking.";

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: _cardDecoration(
        isDark: isDark,
        cardColor: cardColor,
        borderColor: borderColor,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            height: 52,
            width: 52,
            decoration: BoxDecoration(
              color: AppColors.medicalTeal.withOpacity(0.12),
              borderRadius: BorderRadius.circular(18),
            ),
            child: const Icon(
              Icons.info_outline_rounded,
              color: AppColors.medicalTeal,
              size: 26,
            ),
          ),
          const SizedBox(width: 15),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "About Specialist",
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                    color: titleColor,
                    letterSpacing: 0.2,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  aboutText,
                  style: TextStyle(
                    color: subtitleColor,
                    height: 1.55,
                    fontSize: 13.5,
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

  Widget _buildContactCard({
    required bool isDark,
    required Color cardColor,
    required Color borderColor,
    required Color titleColor,
    required Color subtitleColor,
    required String email,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(18),
      decoration: _cardDecoration(
        isDark: isDark,
        cardColor: cardColor,
        borderColor: borderColor,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            height: 52,
            width: 52,
            decoration: BoxDecoration(
              color: AppColors.medicalTeal.withOpacity(0.12),
              borderRadius: BorderRadius.circular(18),
            ),
            child: const Icon(
              Icons.email_rounded,
              color: AppColors.medicalTeal,
              size: 25,
            ),
          ),
          const SizedBox(width: 15),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "Doctor Email",
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w900,
                    color: titleColor,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  email,
                  softWrap: true,
                  overflow: TextOverflow.visible,
                  style: TextStyle(
                    color: subtitleColor,
                    height: 1.4,
                    fontSize: 13.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBookingButton({
    required BuildContext context,
    required bool isDark,
    required Map<String, String> doc,
  }) {
    return Container(
      width: double.infinity,
      height: 58,
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [
            AppColors.medicalTeal,
            Color(0xFF004D40),
          ],
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
        ),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: isDark ? AppColors.darkBorder : Colors.transparent,
          width: 1,
        ),
        boxShadow: isDark
            ? []
            : [
          BoxShadow(
            color: AppColors.medicalTeal.withOpacity(0.30),
            blurRadius: 14,
            offset: const Offset(0, 7),
          ),
        ],
      ),
      child: ElevatedButton.icon(
        onPressed: () => context.push('/appointment', extra: doc),
        icon: const Icon(
          Icons.calendar_month_rounded,
          color: Colors.white,
          size: 20,
        ),
        label: const Text(
          "BOOK APPOINTMENT NOW",
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w900,
            letterSpacing: 0.5,
          ),
        ),
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.transparent,
          shadowColor: Colors.transparent,
          elevation: 0,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(18),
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