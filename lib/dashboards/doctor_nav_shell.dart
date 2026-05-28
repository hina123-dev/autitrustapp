import 'package:flutter/material.dart';
import 'package:google_nav_bar/google_nav_bar.dart';

import 'package:autitrustapp/core/themes/app_colors.dart';
import 'package:autitrustapp/dashboards/doctor_Dashboard.dart';
import 'package:autitrustapp/dashboards/doctor_patient_progress_screen.dart';
import 'package:autitrustapp/dashboards/doctors_Appoinement.dart';
import 'package:autitrustapp/dashboards/doctor_chatlistscreen.dart';
import 'package:autitrustapp/dashboards/doctor_notification_screen.dart';

class DoctorNavShell extends StatefulWidget {
  const DoctorNavShell({super.key});

  @override
  State<DoctorNavShell> createState() => _DoctorNavShellState();
}

class _DoctorNavShellState extends State<DoctorNavShell> {
  int _selectedIndex = 0;

  void _changeTab(int index) {
    if (!mounted) return;

    setState(() {
      _selectedIndex = index;
    });
  }

  late final List<Widget> _screens = [
    DoctorDashboard(
      onTabChange: _changeTab,
    ),
    DoctorPatientProgressScreen(
      onTabChange: _changeTab,
    ),
    DoctorAppointmentsScreen(
      onTabChange: _changeTab,
    ),

    DoctorChatListScreen(
      onTabChange: _changeTab,
    ),

    DoctorNotificationScreen(
      onTabChange: _changeTab,
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Scaffold(
      extendBody: true,
      backgroundColor: theme.scaffoldBackgroundColor,
      body: IndexedStack(
        index: _selectedIndex,
        children: _screens,
      ),
      bottomNavigationBar: SafeArea(
        minimum: const EdgeInsets.fromLTRB(14, 0, 14, 14),
        child: Container(
          decoration: BoxDecoration(
            color: isDark ? AppColors.darkSurface : Colors.white,
            borderRadius: BorderRadius.circular(28),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.08),
                blurRadius: 24,
                offset: const Offset(0, 10),
              ),
            ],
            border: Border.all(
              color: isDark
                  ? AppColors.darkBorder
                  : AppColors.lightCardBorder,
            ),
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(
              horizontal: 8,
              vertical: 10,
            ),
            child: GNav(
              selectedIndex: _selectedIndex,
              onTabChange: _changeTab,
              rippleColor: AppColors.medicalTeal.withOpacity(0.12),
              hoverColor: AppColors.medicalTeal.withOpacity(0.06),
              haptic: true,
              tabBorderRadius: 18,
              curve: Curves.easeInOut,
              duration: const Duration(milliseconds: 350),
              gap: 0,
              color: isDark ? Colors.white70 : Colors.blueGrey,
              activeColor: AppColors.medicalTeal,
              iconSize: 24,
              tabBackgroundColor: AppColors.medicalTeal.withOpacity(0.12),
              padding: const EdgeInsets.symmetric(
                horizontal: 18,
                vertical: 12,
              ),
              tabs: const [
                GButton(
                  icon: Icons.dashboard_rounded,
                ),
                GButton(
                  icon: Icons.analytics_rounded,
                ),
                GButton(
                  icon: Icons.event_available_rounded,
                ),
                GButton(
                  icon: Icons.chat_rounded,
                ),
                GButton(
                  icon: Icons.notifications_rounded,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}