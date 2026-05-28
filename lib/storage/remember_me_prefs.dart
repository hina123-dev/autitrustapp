import 'package:shared_preferences/shared_preferences.dart';

class RememberMePrefs {
  static const String _kRemember = "remember_me";
  static const String _kEmail = "remember_email";

  /// Save remember flag + email
  static Future<void> save({
    required bool remember,
    required String email,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_kRemember, remember);

    if (remember) {
      await prefs.setString(_kEmail, email.trim());
    } else {
      await prefs.remove(_kEmail);
    }
  }

  /// Load remember flag + email
  static Future<RememberMeData> load() async {
    final prefs = await SharedPreferences.getInstance();
    final remember = prefs.getBool(_kRemember) ?? false;
    final email = prefs.getString(_kEmail) ?? "";
    return RememberMeData(remember: remember, email: email);
  }

  /// Clear all remember-me stored values
  static Future<void> clear() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_kRemember);
    await prefs.remove(_kEmail);
  }
}

class RememberMeData {
  final bool remember;
  final String email;

  const RememberMeData({
    required this.remember,
    required this.email,
  });
}
