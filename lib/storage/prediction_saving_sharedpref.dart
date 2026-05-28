import 'package:shared_preferences/shared_preferences.dart';

class PredictionData {
  final double gaugeValue; // 0..100
  final String riskLevel; // low/medium/high/unknown
  final double confidencePercent; // 0..100

  const PredictionData({
    required this.gaugeValue,
    required this.riskLevel,
    required this.confidencePercent,
  });
}

class PredictionPrefs {
  // base keys (we will suffix with uid)
  static const _kGauge = "last_gauge_value";
  static const _kRisk = "last_risk_level";
  static const _kConf = "last_confidence_percent";

  static String _key(String uid, String base) => "${base}_$uid";

  /// ✅ Defaults: gauge=0, risk=unknown, conf=0 (PER USER)
  static Future<PredictionData> load(String uid) async {
    final sp = await SharedPreferences.getInstance();
    return PredictionData(
      gaugeValue: sp.getDouble(_key(uid, _kGauge)) ?? 0.0,
      riskLevel: sp.getString(_key(uid, _kRisk)) ?? "unknown",
      confidencePercent: sp.getDouble(_key(uid, _kConf)) ?? 0.0,
    );
  }

  static Future<void> save({
    required String uid,
    required double gaugeValue,
    required String riskLevel,
    required double confidencePercent,
  }) async {
    final sp = await SharedPreferences.getInstance();
    await sp.setDouble(_key(uid, _kGauge), gaugeValue);
    await sp.setString(_key(uid, _kRisk), riskLevel);
    await sp.setDouble(_key(uid, _kConf), confidencePercent);
  }

  static Future<void> clear(String uid) async {
    final sp = await SharedPreferences.getInstance();
    await sp.remove(_key(uid, _kGauge));
    await sp.remove(_key(uid, _kRisk));
    await sp.remove(_key(uid, _kConf));
  }
}