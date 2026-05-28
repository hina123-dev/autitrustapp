import 'package:another_flushbar/flushbar.dart';
import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';

class TopPopup {
  static final AudioPlayer _player = AudioPlayer();

  /// 🔥 Call this ONCE when app starts (VERY IMPORTANT)
  static Future<void> init() async {
    await _player.setSource(AssetSource('notification.mp3'));
    await _player.setReleaseMode(ReleaseMode.stop);
  }

  /// 🔔 Show popup with instant sound
  static Future<void> showSuccess(
      BuildContext context, {
        required String title,
        required String message,
      }) async {
    try {
      // 🔥 Instant play (no delay)
      _player.resume();
    } catch (e) {
      print("Audio error: $e");
    }

    // 🚀 Show popup immediately
    Flushbar(
      title: title,
      message: message,
      flushbarPosition: FlushbarPosition.TOP,
      margin: const EdgeInsets.all(12),
      borderRadius: BorderRadius.circular(16),
      duration: const Duration(seconds: 5),
      animationDuration: const Duration(milliseconds: 50),
      backgroundColor: const Color(0xFF1F6F43),
      icon: const Icon(
        Icons.check_circle_rounded,
        color: Colors.white,
        size: 30,
      ),
      boxShadows: const [
        BoxShadow(
          color: Colors.black26,
          blurRadius: 10,
          offset: Offset(0, 4),
        ),
      ],
    ).show(context);
  }
}