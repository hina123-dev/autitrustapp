import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:autitrustapp/dashboards/widgets/top_popup.dart';
import 'package:autitrustapp/auth/auth_cubit.dart';
import 'package:autitrustapp/core/themes/theme_cubit.dart';
import 'package:autitrustapp/core/themes/app_colors.dart';
import 'package:autitrustapp/core/routing/app_router.dart';
import 'core/bloc/assessment_cubit.dart';
import 'storage/risk_history_entry.dart';



Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await Firebase.initializeApp();

  await TopPopup.init();
  final themeCubit = ThemeCubit();
  await themeCubit.loadThemeForCurrentUser();

  runApp(
    MultiBlocProvider(
      providers: [
        BlocProvider(create: (_) => AuthCubit()),
        BlocProvider(create: (_) => themeCubit),
        BlocProvider(create: (_) => AssessmentCubit()),
      ],
      child: const Autitrust(),
    ),
  );
}

class Autitrust extends StatelessWidget {
  const Autitrust({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<ThemeCubit, ThemeMode>(
      builder: (context, mode) {
        return MaterialApp.router(
          title: 'AutiTrust',
          routerConfig: approuter,
          debugShowCheckedModeBanner: false,
          themeMode: mode,
          theme: ThemeData(
            useMaterial3: true,
            brightness: Brightness.light,
            colorSchemeSeed: AppColors.medicalTeal,
            scaffoldBackgroundColor: AppColors.lightScaffoldBg,
            appBarTheme: const AppBarTheme(
              backgroundColor: Colors.white,
              foregroundColor: AppColors.navyPrimary,
              elevation: 0.5,
            ),
            cardTheme: CardTheme(
              color: Colors.white,
              elevation: 2,
              shape: RoundedRectangleBorder(
                side: const BorderSide(
                  color: AppColors.lightCardBorder,
                  width: 1.2,
                ),
                borderRadius: BorderRadius.circular(20),
              ),
            ),
          ),
          darkTheme: ThemeData(
            useMaterial3: true,
            brightness: Brightness.dark,

            scaffoldBackgroundColor: AppColors.darkScaffoldBg,

            colorScheme: const ColorScheme.dark(
              primary: AppColors.medicalTeal,
              surface: AppColors.darkSurface,
              onSurface: AppColors.darkTextPrimary,
            ),

            appBarTheme: const AppBarTheme(
              backgroundColor: Colors.black,
              foregroundColor: Colors.white,
              elevation: 0,
            ),

            cardTheme: CardTheme(
              color: AppColors.darkSurface,
              elevation: 0,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
                side: BorderSide(
                  color: AppColors.darkBorder,
                  width: 1,
                ),
              ),
            ),

            textTheme: const TextTheme(
              bodyLarge: TextStyle(color: Colors.white),
              bodyMedium: TextStyle(color: AppColors.darkTextSecondary),
              titleLarge: TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w700,
              ),
            ),

            dividerColor: AppColors.darkBorder,
          ),
        );
      },
    );
  }
}