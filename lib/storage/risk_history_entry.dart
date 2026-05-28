import 'package:cloud_firestore/cloud_firestore.dart';

class RiskHistoryEntry {
  final DateTime createdAt;
  final String riskLevel; // low|medium|high
  final double confidencePercent; // 0..100
  final double gaugeValue; // 0..100
  final String note;

  RiskHistoryEntry({
    required this.createdAt,
    required this.riskLevel,
    required this.confidencePercent,
    required this.gaugeValue,
    required this.note,
  });

  Map<String, dynamic> toMap() => {
    "createdAt": Timestamp.fromDate(createdAt),
    "riskLevel": riskLevel,
    "confidencePercent": confidencePercent,
    "gaugeValue": gaugeValue,
    "note": note,
  };

  factory RiskHistoryEntry.fromMap(Map<String, dynamic> map) {
    final createdAtRaw = map["createdAt"];
    final DateTime createdAt = createdAtRaw is Timestamp
        ? createdAtRaw.toDate()
        : DateTime.tryParse(createdAtRaw?.toString() ?? "") ?? DateTime.now();

    return RiskHistoryEntry(
      createdAt: createdAt,
      riskLevel: (map["riskLevel"] as String?) ?? "unknown",
      confidencePercent: (map["confidencePercent"] as num?)?.toDouble() ?? 0.0,
      gaugeValue: (map["gaugeValue"] as num?)?.toDouble() ?? 0.0,
      note: (map["note"] as String?) ?? "",
    );
  }
}