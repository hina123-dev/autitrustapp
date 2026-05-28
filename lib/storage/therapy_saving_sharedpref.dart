import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

class TherapySnapshot {
  final String riskLevel;
  final String textCategory;
  final bool doctorConsult;
  final List<String> recommendations;
  final List<String> doctorMessage;
  final String iconKey;

  TherapySnapshot({
    required this.riskLevel,
    required this.textCategory,
    required this.doctorConsult,
    required this.recommendations,
    required this.doctorMessage,
    required this.iconKey,
  });

  Map<String, dynamic> toJson() => {
    'riskLevel': riskLevel,
    'textCategory': textCategory,
    'doctorConsult': doctorConsult,
    'recommendations': recommendations,
    'doctorMessage': doctorMessage,
    'iconKey': iconKey,
  };

  factory TherapySnapshot.fromJson(Map<String, dynamic> json) {
    return TherapySnapshot(
      riskLevel: (json['riskLevel'] ?? 'Unknown').toString(),
      textCategory: (json['textCategory'] ?? 'Unknown').toString(),
      doctorConsult: json['doctorConsult'] == true,
      recommendations: (json['recommendations'] as List?)
          ?.map((e) => e.toString())
          .toList() ??
          [],
      doctorMessage: (json['doctorMessage'] as List?)
          ?.map((e) => e.toString())
          .toList() ??
          [],
      iconKey: (json['iconKey'] ?? 'tips').toString(),
    );
  }
}

class TherapyPrefs {
  static String _key(String uid) => 'therapy_snapshot_$uid';

  static Future<void> save(String uid, TherapySnapshot snapshot) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_key(uid), jsonEncode(snapshot.toJson()));
  }

  static Future<TherapySnapshot?> load(String uid) async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key(uid));
    if (raw == null || raw.isEmpty) return null;

    final decoded = jsonDecode(raw);
    if (decoded is! Map<String, dynamic>) return null;

    return TherapySnapshot.fromJson(decoded);
  }

  static Future<void> clear(String uid) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_key(uid));
  }
}