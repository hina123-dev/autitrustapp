import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ThemeCubit extends Cubit<ThemeMode> {
  ThemeCubit() : super(ThemeMode.light);

  String? get _uid => FirebaseAuth.instance.currentUser?.uid;

  String _themeKey(String uid) => 'theme_mode_$uid';

  Future<void> loadThemeForCurrentUser() async {
    final uid = _uid;

    if (uid == null) {
      emit(ThemeMode.light);
      return;
    }

    final prefs = await SharedPreferences.getInstance();
    final saved = prefs.getString(_themeKey(uid));

    switch (saved) {
      case 'light':
        emit(ThemeMode.light);
        break;
      case 'dark':
        emit(ThemeMode.dark);
        break;
      case 'system':
        emit(ThemeMode.system);
        break;
      default:
        emit(ThemeMode.light);
    }
  }

  Future<void> updateTheme(ThemeMode mode) async {
    emit(mode);

    final uid = _uid;
    if (uid == null) return;

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_themeKey(uid), mode.name);
  }

  Future<void> resetTheme() async {
    emit(ThemeMode.light);

    final uid = _uid;
    if (uid == null) return;

    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_themeKey(uid), ThemeMode.light.name);
  }
}