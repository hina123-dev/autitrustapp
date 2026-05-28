import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

class MessageVerificationCache {
  static const String _prefix = 'verified_message_';

  Future<void> markMessageVerified({
    required String messageId,
    String? verifiedHash,
  }) async {
    final prefs = await SharedPreferences.getInstance();

    final data = {
      'messageId': messageId,
      'isVerified': true,
      'verifiedHash': verifiedHash,
      'verifiedAt': DateTime.now().toIso8601String(),
    };

    await prefs.setString(
      '$_prefix$messageId',
      jsonEncode(data),
    );
  }

  Future<bool> isMessageVerified(String messageId) async {
    final prefs = await SharedPreferences.getInstance();

    final raw = prefs.getString('$_prefix$messageId');

    if (raw == null || raw.trim().isEmpty) {
      return false;
    }

    try {
      final data = jsonDecode(raw) as Map<String, dynamic>;
      return data['isVerified'] == true;
    } catch (_) {
      return false;
    }
  }

  Future<String?> getVerifiedHash(String messageId) async {
    final prefs = await SharedPreferences.getInstance();

    final raw = prefs.getString('$_prefix$messageId');

    if (raw == null || raw.trim().isEmpty) {
      return null;
    }

    try {
      final data = jsonDecode(raw) as Map<String, dynamic>;
      return data['verifiedHash']?.toString();
    } catch (_) {
      return null;
    }
  }

  Future<void> removeVerifiedMessage(String messageId) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('$_prefix$messageId');
  }
}