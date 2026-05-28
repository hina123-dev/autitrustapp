import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';

import 'package:autitrustapp/core/themes/app_colors.dart';

class PatientProgressScreen extends StatelessWidget {
  const PatientProgressScreen({super.key});

  String get _doctorUid => FirebaseAuth.instance.currentUser!.uid;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final titleColor = isDark ? Colors.white : AppColors.navyPrimary;
    final cardColor = isDark ? AppColors.darkSurface : Colors.white;

    final stream = FirebaseFirestore.instance
        .collection("doctors")
        .doc(_doctorUid)
        .collection("patients")
        .orderBy("confirmedAt", descending: true)
        .snapshots();

    return Scaffold(
      backgroundColor: theme.scaffoldBackgroundColor,
      appBar: AppBar(
        elevation: 0.5,
        backgroundColor: theme.appBarTheme.backgroundColor,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded,
              color: AppColors.medicalTeal, size: 20),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(
          "Patients Progress History",
          style: TextStyle(
              color: titleColor,
              fontWeight: FontWeight.bold,
              fontSize: 20,
              letterSpacing: 0.3),
        ),
      ),
      body: StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
        stream: stream,
        builder: (context, snap) {
          if (snap.hasError) {
            return Center(child: Text("Error: ${snap.error}"));
          }
          if (!snap.hasData) {
            return const Center(child: CircularProgressIndicator());
          }

          final docs = snap.data!.docs;
          if (docs.isEmpty) {
            return const Center(child: Text("No confirmed patients yet."));
          }

          return ListView.builder(
            physics: const BouncingScrollPhysics(),
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
            itemCount: docs.length,
            itemBuilder: (context, index) {
              final doc = docs[index];
              final patientUid = doc.id;
              final data = doc.data();

              final startAt = (data["startAt"] as Timestamp?)?.toDate();
              final timeText = startAt == null
                  ? "Confirmed"
                  : "Confirmed • ${DateFormat("EEE, d MMM • hh:mm a").format(startAt)}";

              return _buildPatientListItem(
                context: context,
                patientUid: patientUid,
                subtitle: timeText,
                isDark: isDark,
                cardColor: cardColor,
              );
            },
          );
        },
      ),
    );
  }

  Widget _buildPatientListItem({
    required BuildContext context,
    required String patientUid,
    required String subtitle,
    required bool isDark,
    required Color cardColor,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 15),
      decoration: BoxDecoration(
        color: cardColor,
        borderRadius: BorderRadius.circular(22),
        border: Border.all(
          color: isDark ? Colors.blueGrey.withOpacity(0.4) : Colors.black.withOpacity(0.04),
          width: 1.2,
        ),
        boxShadow: isDark
            ? []
            : [
          BoxShadow(
              color: Colors.black.withOpacity(0.03),
              blurRadius: 12,
              offset: const Offset(0, 6))
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          // ✅ Open progress of this patient
          onTap: () {
            context.push('/progress', extra: {"patientUid": patientUid});

            // If you use '/Progress' with capital P, then use:
            // context.push('/Progress?patientUid=$patientUid');
          },
          borderRadius: BorderRadius.circular(22),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                CircleAvatar(
                  radius: 25,
                  backgroundColor: AppColors.medicalTeal.withOpacity(0.12),
                  child: Text(
                    patientUid.isNotEmpty ? patientUid[0].toUpperCase() : "?",
                    style: const TextStyle(
                        color: AppColors.medicalTeal,
                        fontWeight: FontWeight.bold,
                        fontSize: 18),
                  ),
                ),
                const SizedBox(width: 15),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        "Patient: $patientUid",
                        style: TextStyle(
                            fontWeight: FontWeight.bold,
                            fontSize: 14,
                            color: isDark ? Colors.white : AppColors.navyPrimary),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        style: TextStyle(
                            color: isDark ? Colors.white60 : Colors.grey,
                            fontSize: 12),
                      )
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right_rounded,
                    color: AppColors.medicalTeal, size: 20),
              ],
            ),
          ),
        ),
      ),
    );
  }
}