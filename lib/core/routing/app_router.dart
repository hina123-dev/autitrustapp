import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';

import 'package:autitrustapp/splash_page/splash_screen.dart';
import 'package:autitrustapp/auth/login_page.dart';
import 'package:autitrustapp/auth/Signupscreen.dart';

import '../../appointment/appointment_cubit.dart';
import '../../appointment/appointment_screen.dart';
import '../../dashboards/autibuddy_therapy_games_screen.dart';
import '../../dashboards/chat_Screen.dart';
import '../../dashboards/doctor_chatlistscreen.dart';
import '../../dashboards/doctor_notification_screen.dart';
import '../../dashboards/doctor_patient_progress_screen.dart';
import '../../dashboards/doctor_screenprogress.dart';
import '../../dashboards/doctors_Appoinement.dart';
import '../../dashboards/doctors_detailscreen.dart';
import '../../dashboards/inputdata.dart';
import '../../dashboards/list_of_doctors.dart';
import '../../dashboards/notifications.dart';

import '../../dashboards/progress_tracking.dart';
import '../../dashboards/theropy_Screen.dart';
import '../../dashboards/doctor_Dashboard.dart';

import 'package:autitrustapp/dashboards/parent_nav_shell.dart';
import 'package:autitrustapp/dashboards/doctor_nav_shell.dart';
import 'package:autitrustapp/dashboards/profile_setup_success_screen.dart';
import 'package:autitrustapp/dashboards/about_me.dart';
import 'package:autitrustapp/dashboards/video_links.dart';



final GoRouter approuter = GoRouter(
  initialLocation: '/',
  routes: [
    GoRoute(
      path: '/',
      name: 'splash',
      builder: (context, state) => const SplashScreen(),
    ),
    GoRoute(
      path: '/login',
      name: 'login',
      builder: (context, state) => const LoginScreen(),
    ),
    GoRoute(
      path: '/signup',
      name: 'signup',
      builder: (context, state) => const SignupScreen(),
    ),
    GoRoute(
      path: '/therapy-videos',
      builder: (context, state) => const TherapyVideosScreen(),
    ),
    GoRoute(
      path: '/profile-success',
      name: 'profile-success',
      builder: (context, state) => const ProfileSetupSuccessScreen(),
    ),
    // Main shells
    GoRoute(
      path: '/parent-shell',
      name: 'parent-shell',
      builder: (context, state) => const ParentNavShell(),
    ),
    GoRoute(
      path: '/doctor-shell',
      name: 'doctor-shell',
      builder: (context, state) => const DoctorNavShell(),
    ),
    GoRoute(
      path: '/therapy-games',
      name: 'therapy-games',
      builder: (context, state) => const AutiBuddyTherapyGamesScreen(),
    ),




    GoRoute(
      path: '/Progress',
      builder: (context, state) {
        final extra = state.extra as Map<String, dynamic>?;
        final patientUid = extra?["patientUid"] as String?;
        return ProgressScreen(patientUid: patientUid);
      },
    ),
    GoRoute(
      path: '/doctor_patient_progress',
      builder: (context, state) => const DoctorPatientProgressScreen(),
    ),
    GoRoute(
      path: '/appointment',
      name: 'appointment',
      builder: (context, state) => BlocProvider(
        create: (_) => AppointmentCubit(),
        child: const AppointmentScreen(),
      ),
    ),

    GoRoute(
      path: '/chat',
      name: 'chat',
      builder: (context, state) {
        final extra = state.extra as Map<String, dynamic>;
        return ChatScreen(
          roomId: extra['roomId'] as String,
          title: (extra['title'] ?? 'Chat').toString(),
          subtitle: (extra['subtitle'] ?? '').toString(),
        );
      },
    ),
    GoRoute(
      path: '/theropy',
      name: 'theropy',
      builder: (context, state) => const TherapyScreen(),
    ),
    GoRoute(
      path: '/doctoruicharts',
      name: 'doctoruicharts',
      builder: (context, state) => const PatientProgressScreen(),
    ),
    GoRoute(
      path: '/aboutme',
      name: 'aboutme',
      builder: (context, state) => const AboutYouScreen(),
    ),
    GoRoute(
      path: '/doctorsappointment',
      name: 'doctorsappointment',
      builder: (context, state) => const DoctorAppointmentsScreen(),
    ),
    GoRoute(
      path: '/inputdata',
      name: 'inputdata',
      builder: (context, state) => const InputDataScreen(),
    ),
    GoRoute(
      path: '/notifications',
      name: 'notification',
      builder: (context, state) => const NotificationScreen(),
    ),
    GoRoute(
      path: '/notifications_parent',
      name: 'notifications',
      builder: (context, state) => const DoctorNotificationScreen(),
    ),
    GoRoute(
      path: '/doctordetails',
      name: 'doctordetails',
      builder: (context, state) => const DoctorDetailsScreen(),
    ),
    GoRoute(
      path: '/listofchats',
      name: 'listofchats',
      builder: (context, state) => const DoctorChatListScreen(),
    ),
    GoRoute(
      path: '/listofdoctor',
      name: 'listofdoctor',
      builder: (context, state) => const DoctorSelectionScreen(),
    ),
  ],
);
