import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import 'package:autitrustapp/core/bloc/assessment_cubit.dart';
import 'package:autitrustapp/core/themes/app_colors.dart';
import 'package:autitrustapp/storage/therapy_saving_sharedpref.dart';

class TherapyScreen extends StatelessWidget {
  final Function(int)? onTabChange;

  const TherapyScreen({
    super.key,
    this.onTabChange,
  });

  String _cleanCategory(String cat) {
    return cat.replaceAll("+", "").replaceAll("-", "").trim();
  }

  Future<TherapySnapshot?> _loadSavedTherapy() async {
    final uid = FirebaseAuth.instance.currentUser?.uid;
    if (uid == null) return null;
    return TherapyPrefs.load(uid);
  }

  Color _riskColor(String risk) {
    switch (risk.toLowerCase()) {
      case 'low':
        return Colors.green;
      case 'medium':
        return Colors.orange;
      case 'high':
        return Colors.redAccent;
      default:
        return AppColors.medicalTeal;
    }
  }

  String _formatRisk(String risk) {
    final value = risk.trim().toLowerCase();
    if (value.isEmpty || value == 'unknown') return "Unknown";
    return "${value[0].toUpperCase()}${value.substring(1)}";
  }

  void _handleBack(BuildContext context) {
    if (onTabChange != null) {
      onTabChange!(0);
    } else if (context.canPop()) {
      context.pop();
    } else {
      context.go('/parent-shell');
    }
  }

  IconData _iconFromKey(String key) {
    switch (key) {
      case "routine":
        return Icons.event_note_rounded;
      case "hand":
        return Icons.back_hand_rounded;
      case "emotion":
        return Icons.emoji_emotions_rounded;
      case "focus":
        return Icons.center_focus_strong_rounded;
      case "attention":
        return Icons.visibility_rounded;
      case "speech":
        return Icons.record_voice_over_rounded;
      case "pointing":
        return Icons.touch_app_rounded;
      case "eye":
        return Icons.remove_red_eye_rounded;
      case "repeat":
        return Icons.repeat_rounded;
      case "toy":
        return Icons.extension_rounded;
      case "doctor":
        return Icons.medical_services_rounded;
      default:
        return Icons.tips_and_updates_rounded;
    }
  }

  String _iconKeyFromCurrentResult(String category, bool doctorConsult) {
    if (doctorConsult) return "doctor";

    switch (category.trim()) {
      case "Change Reaction-":
        return "routine";
      case "Finger Movements-":
        return "hand";
      case "Emotional Empathy+":
        return "emotion";
      case "Focused Attention+":
        return "focus";
      case "Attention Attention+":
        return "attention";
      case "Word Repetition-":
        return "speech";
      case "Follow Pointing+":
        return "pointing";
      case "Eye Contact+":
        return "eye";
      case "Repetitive Behavior-":
        return "repeat";
      case "Toy Arranging-":
        return "toy";
      default:
        return "tips";
    }
  }

  Widget _buildModernIconBox({
    required IconData icon,
    required Color color,
    double size = 52,
    double iconSize = 26,
    bool shadow = true,
  }) {
    return Container(
      height: size,
      width: size,
      decoration: BoxDecoration(
        color: color.withOpacity(0.11),
        borderRadius: BorderRadius.circular(size * 0.34),
        border: Border.all(
          color: color.withOpacity(0.22),
          width: 1.1,
        ),
        boxShadow: shadow
            ? [
          BoxShadow(
            color: color.withOpacity(0.08),
            blurRadius: 12,
            offset: const Offset(0, 6),
          ),
        ]
            : [],
      ),
      child: Icon(
        icon,
        color: color,
        size: iconSize,
      ),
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

    final state = context.watch<AssessmentCubit>().state;
    final result = state.result;

    return FutureBuilder<TherapySnapshot?>(
      future: _loadSavedTherapy(),
      builder: (context, snap) {
        final saved = snap.data;

        final recs = result?.recommendations ?? saved?.recommendations ?? [];
        final rawCategory =
            result?.textCategory ?? saved?.textCategory ?? "Unknown";

        final risk = result?.riskLevel ?? saved?.riskLevel ?? "Unknown";
        final cat = _cleanCategory(rawCategory);
        final doctor = result?.doctorConsult ?? saved?.doctorConsult ?? false;
        final doctorMsgs = result?.doctorMessage ?? saved?.doctorMessage ?? [];

        final iconKey = saved?.iconKey ??
            _iconKeyFromCurrentResult(
              rawCategory,
              doctor,
            );

        final recommendationIcon = _iconFromKey(iconKey);

        return Scaffold(
          backgroundColor: theme.scaffoldBackgroundColor,
          appBar: AppBar(
            backgroundColor: theme.appBarTheme.backgroundColor,
            elevation: isDark ? 0 : 0.4,
            leading: IconButton(
              icon: const Icon(
                Icons.arrow_back_ios_new_rounded,
                color: AppColors.medicalTeal,
                size: 20,
              ),
              onPressed: () => _handleBack(context),
            ),
            title: Text(
              "AI Therapy Insights",
              style: TextStyle(
                color: titleColor,
                fontWeight: FontWeight.w900,
                fontSize: 20,
              ),
            ),
          ),
          body: SafeArea(
            child: SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(18, 14, 18, 100),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildModernSummaryCard(
                    isDark: isDark,
                    cardColor: cardColor,
                    borderColor: borderColor,
                    titleColor: titleColor,
                    subtitleColor: subtitleColor,
                    risk: risk,
                    cat: cat,
                    doctor: doctor,
                    icon: recommendationIcon,
                  ),
                  const SizedBox(height: 22),
                  _buildSectionTitle(
                    title: "Latest AI Result",
                    subtitle: "Summary based on the latest assessment",
                    icon: Icons.psychology_alt_rounded,
                    titleColor: titleColor,
                    subtitleColor: subtitleColor,
                    isDark: isDark,
                  ),
                  const SizedBox(height: 14),
                  _buildResultCard(
                    isDark: isDark,
                    cardColor: cardColor,
                    borderColor: borderColor,
                    titleColor: titleColor,
                    subtitleColor: subtitleColor,
                    risk: risk,
                    cat: cat,
                    doctor: doctor,
                    stateLoading: state.loading,
                    stateError: state.error,
                  ),
                  const SizedBox(height: 22),
                  if (doctor && doctorMsgs.isNotEmpty) ...[
                    _buildDoctorWarningCard(
                      isDark: isDark,
                      doctorMsgs: doctorMsgs,
                    ),
                    const SizedBox(height: 22),
                  ],
                  _buildSectionTitle(
                    title: "Therapy Recommendations",
                    subtitle: "Personalized activities and care suggestions",
                    icon: Icons.tips_and_updates_rounded,
                    titleColor: titleColor,
                    subtitleColor: subtitleColor,
                    isDark: isDark,
                  ),
                  const SizedBox(height: 14),
                  if (recs.isEmpty)
                    _buildEmptyStateCard(
                      isDark: isDark,
                      cardColor: cardColor,
                      borderColor: borderColor,
                      titleColor: titleColor,
                      subtitleColor: subtitleColor,
                    )
                  else
                    Column(
                      children: List.generate(recs.length, (index) {
                        return _buildRecommendationCard(
                          index: index,
                          text: recs[index],
                          icon: recommendationIcon,
                          isDark: isDark,
                          cardColor: cardColor,
                          borderColor: borderColor,
                          titleColor: titleColor,
                          subtitleColor: subtitleColor,
                        );
                      }),
                    ),
                  const SizedBox(height: 22),
                  if (doctor) _buildBookingCard(context, isDark),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _buildModernSummaryCard({
    required bool isDark,
    required Color cardColor,
    required Color borderColor,
    required Color titleColor,
    required Color subtitleColor,
    required String risk,
    required String cat,
    required bool doctor,
    required IconData icon,
  }) {
    final riskColor = _riskColor(risk);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.fromLTRB(18, 17, 18, 18),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: borderColor,
          width: 1.2,
        ),
        boxShadow: isDark
            ? []
            : [
          BoxShadow(
            color: Colors.black.withOpacity(0.045),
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
              _buildModernIconBox(
                icon: doctor ? Icons.medical_services_rounded : icon,
                color: doctor ? Colors.redAccent : AppColors.medicalTeal,
                size: 50,
                iconSize: 26,
                shadow: !isDark,
              ),
              const SizedBox(width: 13),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      "Smart Therapy Plan",
                      style: TextStyle(
                        color: titleColor,
                        fontSize: 18,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                    const SizedBox(height: 3),
                    Text(
                      "AI-based support for your child",
                      style: TextStyle(
                        color: subtitleColor,
                        fontSize: 12.5,
                        fontWeight: FontWeight.w500,
                        height: 1.25,
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Expanded(
                child: _buildCompactInfoTile(
                  title: "Risk",
                  value: "${_formatRisk(risk)} Risk",
                  icon: Icons.health_and_safety_rounded,
                  color: riskColor,
                  isDark: isDark,
                  titleColor: titleColor,
                  subtitleColor: subtitleColor,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: _buildCompactInfoTile(
                  title: doctor ? "Care Status" : "Plan Status",
                  value: doctor
                      ? "Doctor suggested"
                      : risk.toLowerCase() == "unknown"
                      ? "Unknown"
                      : risk.toLowerCase() == "medium"
                      ? "Medium care plan"
                      : risk.toLowerCase() == "low"
                      ? "Low care plan"
                      : "Home therapy",
                  icon: doctor
                      ? Icons.medical_services_rounded
                      : Icons.check_circle_rounded,
                  color: doctor ? Colors.redAccent : AppColors.medicalTeal,
                  isDark: isDark,
                  titleColor: titleColor,
                  subtitleColor: subtitleColor,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: isDark
                  ? Colors.white.withOpacity(0.04)
                  : AppColors.medicalTeal.withOpacity(0.055),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: isDark
                    ? AppColors.darkBorder
                    : AppColors.medicalTeal.withOpacity(0.12),
                width: 1,
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Icon(
                  Icons.category_rounded,
                  color: AppColors.medicalTeal,
                  size: 21,
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "Detected Category",
                        style: TextStyle(
                          color: subtitleColor,
                          fontSize: 12,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        cat.isEmpty || cat == "Unknown" ? "Unknown" : cat,
                        softWrap: true,
                        overflow: TextOverflow.visible,
                        style: TextStyle(
                          color: titleColor,
                          fontSize: 15,
                          fontWeight: FontWeight.w900,
                          height: 1.25,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCompactInfoTile({
    required String title,
    required String value,
    required IconData icon,
    required Color color,
    required bool isDark,
    required Color titleColor,
    required Color subtitleColor,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 12),
      decoration: BoxDecoration(
        color: color.withOpacity(isDark ? 0.13 : 0.075),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: color.withOpacity(isDark ? 0.28 : 0.18),
          width: 1,
        ),
      ),
      child: Row(
        children: [
          Container(
            height: 34,
            width: 34,
            decoration: BoxDecoration(
              color: color.withOpacity(isDark ? 0.18 : 0.11),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              icon,
              color: color,
              size: 19,
            ),
          ),
          const SizedBox(width: 9),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: subtitleColor,
                    fontSize: 11.5,
                    fontWeight: FontWeight.w600,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  value,
                  maxLines: 2,
                  overflow: TextOverflow.visible,
                  style: TextStyle(
                    color: color,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w900,
                    height: 1.15,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRiskBadge({
    required String risk,
    required Color riskColor,
    required bool isDark,
    bool blueCard = false,
  }) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 9),
      decoration: BoxDecoration(
        color: riskColor.withOpacity(isDark ? 0.16 : 0.10),
        borderRadius: BorderRadius.circular(30),
        border: Border.all(
          color: riskColor.withOpacity(0.35),
          width: 1,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            Icons.health_and_safety_rounded,
            color: riskColor,
            size: 17,
          ),
          const SizedBox(width: 7),
          Text(
            "${_formatRisk(risk)} Risk",
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: riskColor,
              fontSize: 12.5,
              fontWeight: FontWeight.w900,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSmallStatusBadge({
    required String text,
    required IconData icon,
    required Color color,
    required bool isDark,
  }) {
    return Container(
      constraints: const BoxConstraints(maxWidth: 270),
      padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 9),
      decoration: BoxDecoration(
        color: color.withOpacity(isDark ? 0.16 : 0.10),
        borderRadius: BorderRadius.circular(30),
        border: Border.all(
          color: color.withOpacity(0.32),
          width: 1,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(
            icon,
            color: color,
            size: 17,
          ),
          const SizedBox(width: 7),
          Flexible(
            child: Text(
              text,
              maxLines: 2,
              softWrap: true,
              overflow: TextOverflow.visible,
              style: TextStyle(
                color: color,
                fontSize: 12.5,
                height: 1.18,
                fontWeight: FontWeight.w900,
              ),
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
    required bool isDark,
  }) {
    return Row(
      children: [
        _buildModernIconBox(
          icon: icon,
          color: AppColors.medicalTeal,
          size: 42,
          iconSize: 22,
          shadow: !isDark,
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

  Widget _buildResultCard({
    required bool isDark,
    required Color cardColor,
    required Color borderColor,
    required Color titleColor,
    required Color subtitleColor,
    required String risk,
    required String cat,
    required bool doctor,
    required bool stateLoading,
    required String? stateError,
  }) {
    final riskColor = _riskColor(risk);

    return Container(
      padding: const EdgeInsets.all(17),
      decoration: _cardDecoration(
        isDark: isDark,
        cardColor: cardColor,
        borderColor: borderColor,
      ),
      child: Column(
        children: [
          Row(
            children: [
              _buildResultIcon(
                icon: Icons.health_and_safety_rounded,
                color: riskColor,
                isDark: isDark,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: _buildResultText(
                  title: "Risk Level",
                  value: _formatRisk(risk),
                  titleColor: titleColor,
                  subtitleColor: subtitleColor,
                ),
              ),
            ],
          ),
          const SizedBox(height: 14),
          Divider(
            height: 1,
            color: borderColor.withOpacity(isDark ? 0.9 : 0.7),
          ),
          const SizedBox(height: 14),
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _buildResultIcon(
                icon: doctor
                    ? Icons.medical_services_rounded
                    : Icons.psychology_rounded,
                color: doctor ? Colors.redAccent : AppColors.medicalTeal,
                isDark: isDark,
              ),
              const SizedBox(width: 14),
              Expanded(
                child: _buildResultText(
                  title: doctor ? "Consultation Status" : "Therapy Category",
                  value: doctor ? "Doctor consultation recommended" : cat,
                  titleColor: titleColor,
                  subtitleColor: subtitleColor,
                ),
              ),
            ],
          ),
          if (stateLoading) ...[
            const SizedBox(height: 18),
            ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: const LinearProgressIndicator(
                color: AppColors.medicalTeal,
                minHeight: 6,
              ),
            ),
          ],
          if (stateError != null) ...[
            const SizedBox(height: 16),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: Colors.redAccent.withOpacity(0.10),
                borderRadius: BorderRadius.circular(16),
                border: Border.all(
                  color: Colors.redAccent.withOpacity(0.35),
                ),
              ),
              child: Row(
                children: [
                  const Icon(
                    Icons.error_outline_rounded,
                    color: Colors.redAccent,
                    size: 22,
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      "Error: $stateError",
                      style: const TextStyle(
                        color: Colors.redAccent,
                        fontWeight: FontWeight.w600,
                        fontSize: 13,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildResultIcon({
    required IconData icon,
    required Color color,
    required bool isDark,
  }) {
    return _buildModernIconBox(
      icon: icon,
      color: color,
      size: 46,
      iconSize: 24,
      shadow: !isDark,
    );
  }

  Widget _buildResultText({
    required String title,
    required String value,
    required Color titleColor,
    required Color subtitleColor,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          title,
          style: TextStyle(
            color: subtitleColor,
            fontSize: 12.5,
            fontWeight: FontWeight.w600,
          ),
        ),
        const SizedBox(height: 3),
        Text(
          value,
          softWrap: true,
          overflow: TextOverflow.visible,
          style: TextStyle(
            color: titleColor,
            fontSize: 15.5,
            fontWeight: FontWeight.w800,
            height: 1.25,
          ),
        ),
      ],
    );
  }

  Widget _buildDoctorWarningCard({
    required bool isDark,
    required List<String> doctorMsgs,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(17),
      decoration: BoxDecoration(
        color: isDark ? Colors.redAccent.withOpacity(0.09) : Colors.red.shade50,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color:
          isDark ? Colors.redAccent.withOpacity(0.38) : Colors.red.shade200,
          width: 1.2,
        ),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildModernIconBox(
            icon: Icons.warning_amber_rounded,
            color: Colors.redAccent,
            size: 46,
            iconSize: 27,
            shadow: !isDark,
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Text(
              doctorMsgs.join("\n"),
              style: TextStyle(
                color: isDark ? Colors.red.shade100 : Colors.red.shade800,
                fontWeight: FontWeight.w700,
                fontSize: 14,
                height: 1.4,
              ),
            ),
          ),
        ],
      ),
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
      padding: const EdgeInsets.all(22),
      decoration: _cardDecoration(
        isDark: isDark,
        cardColor: cardColor,
        borderColor: borderColor,
      ),
      child: Column(
        children: [
          _buildModernIconBox(
            icon: Icons.assignment_late_outlined,
            color: AppColors.medicalTeal,
            size: 62,
            iconSize: 32,
            shadow: !isDark,
          ),
          const SizedBox(height: 16),
          Text(
            "No therapy suggestions yet",
            textAlign: TextAlign.center,
            style: TextStyle(
              color: titleColor,
              fontSize: 16,
              fontWeight: FontWeight.w900,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            "Please run assessment in Input Data screen to generate personalized therapy suggestions.",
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
    );
  }

  Widget _buildRecommendationCard({
    required int index,
    required String text,
    required IconData icon,
    required bool isDark,
    required Color cardColor,
    required Color borderColor,
    required Color titleColor,
    required Color subtitleColor,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      decoration: _cardDecoration(
        isDark: isDark,
        cardColor: cardColor,
        borderColor: borderColor,
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              height: 52,
              width: 52,
              decoration: BoxDecoration(
                color: AppColors.medicalTeal.withOpacity(isDark ? 0.13 : 0.08),
                borderRadius: BorderRadius.circular(18),
                border: Border.all(
                  color: AppColors.medicalTeal.withOpacity(0.18),
                ),
              ),
              child: Stack(
                alignment: Alignment.center,
                children: [
                  Icon(
                    icon,
                    color: AppColors.medicalTeal,
                    size: 25,
                  ),
                  Positioned(
                    right: 4,
                    top: 4,
                    child: Container(
                      height: 17,
                      width: 17,
                      alignment: Alignment.center,
                      decoration: const BoxDecoration(
                        color: AppColors.medicalTeal,
                        shape: BoxShape.circle,
                      ),
                      child: Text(
                        "${index + 1}",
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 9,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    "Therapy Activity",
                    style: TextStyle(
                      color: titleColor,
                      fontSize: 14.5,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    text,
                    softWrap: true,
                    overflow: TextOverflow.visible,
                    style: TextStyle(
                      fontSize: 13.5,
                      color: subtitleColor,
                      height: 1.45,
                      fontWeight: FontWeight.w500,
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

  Widget _buildBookingCard(BuildContext context, bool isDark) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurface : AppColors.medicalTeal,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(
          color: isDark ? AppColors.darkBorder : Colors.transparent,
          width: 1,
        ),
        boxShadow: isDark
            ? []
            : [
          BoxShadow(
            color: AppColors.medicalTeal.withOpacity(0.22),
            blurRadius: 14,
            offset: const Offset(0, 7),
          ),
        ],
      ),
      child: Row(
        children: [
          Container(
            height: 52,
            width: 52,
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(isDark ? 0.08 : 0.16),
              borderRadius: BorderRadius.circular(18),
              border: Border.all(
                color: Colors.white.withOpacity(isDark ? 0.12 : 0.20),
              ),
            ),
            child: const Icon(
              Icons.medical_services_rounded,
              color: Colors.white,
              size: 27,
            ),
          ),
          const SizedBox(width: 13),
          const Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  "Need more help?",
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 16.5,
                    fontWeight: FontWeight.w900,
                  ),
                ),
                SizedBox(height: 4),
                Text(
                  "Book a specialist consultation for professional support.",
                  style: TextStyle(
                    color: Colors.white70,
                    fontSize: 12.5,
                    fontWeight: FontWeight.w500,
                    height: 1.3,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 10),
          ElevatedButton(
            onPressed: () => context.push('/listofdoctor'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.white,
              foregroundColor: AppColors.medicalTeal,
              elevation: 0,
              padding: const EdgeInsets.symmetric(horizontal: 13, vertical: 12),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
            child: const Text(
              "Book",
              style: TextStyle(
                fontWeight: FontWeight.w900,
              ),
              maxLines: 1,
              softWrap: false,
            ),
          ),
        ],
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