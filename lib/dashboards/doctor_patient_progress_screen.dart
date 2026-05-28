import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'package:autitrustapp/core/themes/app_colors.dart';
import 'package:autitrustapp/storage/risk_history_entry.dart';
import 'package:autitrustapp/storage/risk_history_firestore.dart';

class DoctorPatientProgressScreen extends StatelessWidget {
  final void Function(int)? onTabChange;

  const DoctorPatientProgressScreen({
    super.key,
    this.onTabChange,
  });

  String get _doctorId => FirebaseAuth.instance.currentUser!.uid;

  Stream<QuerySnapshot<Map<String, dynamic>>> _confirmedAppointmentsStream() {
    return FirebaseFirestore.instance
        .collection("appointments")
        .where("doctorId", isEqualTo: _doctorId)
        .where("status", isEqualTo: "confirmed")
        .orderBy("startAt", descending: true)
        .snapshots();
  }

  Stream<DocumentSnapshot<Map<String, dynamic>>> _parentStream(
      String parentId,
      ) {
    return FirebaseFirestore.instance
        .collection("users")
        .doc(parentId)
        .snapshots();
  }

  Future<RiskHistoryEntry?> _latestRisk(String parentId) async {
    final list = await RiskHistoryFirestore.allNewestFirst(parentId);
    if (list.isEmpty) return null;
    return list.first;
  }

  void _handleBack(BuildContext context) {
    if (onTabChange != null) {
      onTabChange!(0);
    } else {
      if (context.canPop()) {
        context.pop();
      } else {
        context.go('/doctor-shell');
      }
    }
  }

  Color _riskColor(String level) {
    switch (level.toLowerCase()) {
      case "low":
        return Colors.green;
      case "medium":
        return Colors.orange;
      case "high":
        return Colors.redAccent;
      default:
        return Colors.blueGrey;
    }
  }

  String _riskLabel(String level) {
    switch (level.toLowerCase()) {
      case "low":
        return "Low";
      case "medium":
        return "Medium";
      case "high":
        return "High";
      default:
        return "Unknown";
    }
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
            size: 20,
            color: AppColors.medicalTeal,
          ),
          onPressed: () => _handleBack(context),
        ),
        title: Text(
          "Confirmed Patients",
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: TextStyle(
            color: titleColor,
            fontWeight: FontWeight.w800,
            fontSize: 20,
            letterSpacing: 0.1,
          ),
        ),
      ),
      body: SafeArea(
        child: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
          stream: _confirmedAppointmentsStream(),
          builder: (context, snap) {
            if (snap.connectionState == ConnectionState.waiting) {
              return const Center(
                child: CircularProgressIndicator(
                  color: AppColors.medicalTeal,
                ),
              );
            }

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

            final docs = snap.data?.docs ?? [];

            final seen = <String>{};
            final patients = <_ConfirmedPatientItem>[];

            for (final doc in docs) {
              final data = doc.data();

              final parentId = (data["parentId"] ?? "").toString();
              if (parentId.isEmpty) continue;

              if (seen.add(parentId)) {
                patients.add(
                  _ConfirmedPatientItem(
                    parentId: parentId,
                  ),
                );
              }
            }

            if (patients.isEmpty) {
              return _buildEmptyState(
                isDark: isDark,
                cardColor: cardColor,
                borderColor: borderColor,
                titleColor: titleColor,
                subtitleColor: subtitleColor,
              );
            }

            return SingleChildScrollView(
              physics: const BouncingScrollPhysics(),
              padding: const EdgeInsets.fromLTRB(20, 16, 20, 110),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  _buildHeaderCard(
                    isDark: isDark,
                    patientCount: patients.length,
                  ),
                  const SizedBox(height: 24),
                  _buildSectionTitle(
                    title: "Patient Progress",
                    subtitle: "Review parent records and child progress",
                    icon: Icons.analytics_rounded,
                    titleColor: titleColor,
                    subtitleColor: subtitleColor,
                  ),
                  const SizedBox(height: 14),
                  Column(
                    children: List.generate(patients.length, (index) {
                      final item = patients[index];

                      return StreamBuilder<
                          DocumentSnapshot<Map<String, dynamic>>>(
                        stream: _parentStream(item.parentId),
                        builder: (context, parentSnap) {
                          String parentName = "Parent";
                          String childName = "";

                          if (parentSnap.hasData && parentSnap.data!.exists) {
                            final parentData = parentSnap.data!.data();

                            parentName =
                                (parentData?["name"] ?? "Parent").toString();

                            childName =
                                (parentData?["childName"] ?? "").toString();
                          }

                          final subtitle = childName.trim().isNotEmpty
                              ? "Patient: ${childName.trim()}"
                              : "Patient record";

                          return Padding(
                            padding: const EdgeInsets.only(bottom: 14),
                            child: _PatientProgressCard(
                              isDark: isDark,
                              cardColor: cardColor,
                              borderColor: borderColor,
                              titleColor: titleColor,
                              subtitleColor: subtitleColor,
                              parentName: parentName,
                              subtitle: subtitle,
                              latestRiskFuture: _latestRisk(item.parentId),
                              riskColorBuilder: _riskColor,
                              riskLabelBuilder: _riskLabel,
                              onTap: () {
                                context.push(
                                  '/Progress',
                                  extra: {
                                    "patientUid": item.parentId,
                                  },
                                );
                              },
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
        ),
      ),
    );
  }

  Widget _buildHeaderCard({
    required bool isDark,
    required int patientCount,
  }) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(22),
      decoration: BoxDecoration(
        color: isDark ? AppColors.darkSurface : null,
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
        borderRadius: BorderRadius.circular(28),
        border: Border.all(
          color: isDark ? AppColors.darkBorder : Colors.transparent,
          width: 1.2,
        ),
        boxShadow: isDark
            ? []
            : [
          BoxShadow(
            color: AppColors.medicalTeal.withOpacity(0.20),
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
            child: const Icon(
              Icons.groups_rounded,
              color: Colors.white,
              size: 31,
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  "Confirmed Patients",
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: Colors.white,
                    fontSize: 20,
                    fontWeight: FontWeight.w900,
                    height: 1.15,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  "$patientCount active patient records",
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                    height: 1.25,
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
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: titleColor,
                  fontSize: 18,
                  fontWeight: FontWeight.w900,
                  height: 1.15,
                ),
              ),
              const SizedBox(height: 3),
              Text(
                subtitle,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: subtitleColor,
                  fontSize: 12.5,
                  fontWeight: FontWeight.w500,
                  height: 1.2,
                ),
              ),
            ],
          ),
        ),
      ],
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
      child: Padding(
        padding: const EdgeInsets.all(22),
        child: Container(
          width: double.infinity,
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
                height: 70,
                width: 70,
                decoration: BoxDecoration(
                  color: AppColors.medicalTeal.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(24),
                ),
                child: const Icon(
                  Icons.person_search_rounded,
                  color: AppColors.medicalTeal,
                  size: 36,
                ),
              ),
              const SizedBox(height: 18),
              Text(
                "No confirmed patients yet",
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: titleColor,
                  fontSize: 17,
                  fontWeight: FontWeight.w900,
                ),
              ),
              const SizedBox(height: 7),
              Text(
                "Patients will appear here after appointment confirmation.",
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
        ),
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
        padding: const EdgeInsets.all(22),
        child: Container(
          width: double.infinity,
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
                height: 66,
                width: 66,
                decoration: BoxDecoration(
                  color: Colors.redAccent.withOpacity(0.12),
                  borderRadius: BorderRadius.circular(24),
                ),
                child: const Icon(
                  Icons.error_outline_rounded,
                  color: Colors.redAccent,
                  size: 34,
                ),
              ),
              const SizedBox(height: 18),
              Text(
                "Unable to load patients",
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

class _PatientProgressCard extends StatefulWidget {
  final bool isDark;
  final Color cardColor;
  final Color borderColor;
  final Color titleColor;
  final Color subtitleColor;
  final String parentName;
  final String subtitle;
  final Future<RiskHistoryEntry?> latestRiskFuture;
  final Color Function(String level) riskColorBuilder;
  final String Function(String level) riskLabelBuilder;
  final VoidCallback onTap;

  const _PatientProgressCard({
    required this.isDark,
    required this.cardColor,
    required this.borderColor,
    required this.titleColor,
    required this.subtitleColor,
    required this.parentName,
    required this.subtitle,
    required this.latestRiskFuture,
    required this.riskColorBuilder,
    required this.riskLabelBuilder,
    required this.onTap,
  });

  @override
  State<_PatientProgressCard> createState() => _PatientProgressCardState();
}

class _PatientProgressCardState extends State<_PatientProgressCard> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    final initial = widget.parentName.isNotEmpty
        ? widget.parentName[0].toUpperCase()
        : "P";

    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      curve: Curves.easeOutCubic,
      transform: Matrix4.translationValues(0, _pressed ? -4 : 0, 0),
      decoration: BoxDecoration(
        color: widget.cardColor,
        borderRadius: BorderRadius.circular(_pressed ? 26 : 22),
        border: Border.all(
          color: _pressed
              ? AppColors.medicalTeal.withOpacity(0.58)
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
            padding: const EdgeInsets.all(15),
            child: Row(
              children: [
                Container(
                  height: 54,
                  width: 54,
                  decoration: BoxDecoration(
                    color: AppColors.medicalTeal.withOpacity(
                      widget.isDark ? 0.16 : 0.11,
                    ),
                    borderRadius: BorderRadius.circular(19),
                    border: Border.all(
                      color: AppColors.medicalTeal.withOpacity(0.20),
                    ),
                  ),
                  child: Center(
                    child: Text(
                      initial,
                      style: const TextStyle(
                        color: AppColors.medicalTeal,
                        fontSize: 19,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        widget.parentName,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: widget.titleColor,
                          fontSize: 16,
                          fontWeight: FontWeight.w900,
                          height: 1.15,
                        ),
                      ),
                      const SizedBox(height: 5),
                      Text(
                        widget.subtitle,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          color: widget.subtitleColor,
                          fontSize: 12.5,
                          fontWeight: FontWeight.w600,
                          height: 1.2,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 10),
                Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    FutureBuilder<RiskHistoryEntry?>(
                      future: widget.latestRiskFuture,
                      builder: (context, latestSnap) {
                        if (latestSnap.connectionState ==
                            ConnectionState.waiting) {
                          return Container(
                            height: 30,
                            width: 72,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              color: AppColors.medicalTeal.withOpacity(0.10),
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: const SizedBox(
                              height: 13,
                              width: 13,
                              child: CircularProgressIndicator(
                                strokeWidth: 2,
                                color: AppColors.medicalTeal,
                              ),
                            ),
                          );
                        }

                        final latest = latestSnap.data;

                        if (latest == null) {
                          return _RiskBadge(
                            text: "No data",
                            color: Colors.blueGrey,
                            isDark: widget.isDark,
                          );
                        }

                        final color =
                        widget.riskColorBuilder(latest.riskLevel);

                        return _RiskBadge(
                          text: widget.riskLabelBuilder(latest.riskLevel),
                          color: color,
                          isDark: widget.isDark,
                        );
                      },
                    ),
                    const SizedBox(height: 10),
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
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _RiskBadge extends StatelessWidget {
  final String text;
  final Color color;
  final bool isDark;

  const _RiskBadge({
    required this.text,
    required this.color,
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: const BoxConstraints(
        minWidth: 72,
      ),
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 6),
      decoration: BoxDecoration(
        color: color.withOpacity(isDark ? 0.18 : 0.11),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(
          color: color.withOpacity(0.22),
        ),
      ),
      child: Text(
        text,
        maxLines: 1,
        overflow: TextOverflow.ellipsis,
        textAlign: TextAlign.center,
        style: TextStyle(
          color: color,
          fontWeight: FontWeight.w900,
          fontSize: 10.5,
          height: 1.05,
        ),
      ),
    );
  }
}

class _ConfirmedPatientItem {
  final String parentId;

  const _ConfirmedPatientItem({
    required this.parentId,
  });
}