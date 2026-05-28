import 'package:cloud_firestore/cloud_firestore.dart';

class GameHistoryEntry {
  final DateTime createdAt;
  final String gameName;
  final String skillType;
  final double scorePercent;
  final int stars;
  final int correctAnswers;
  final int totalQuestions;
  final String note;

  GameHistoryEntry({
    required this.createdAt,
    required this.gameName,
    required this.skillType,
    required this.scorePercent,
    required this.stars,
    required this.correctAnswers,
    required this.totalQuestions,
    required this.note,
  });

  Map<String, dynamic> toMap() => {
    "createdAt": Timestamp.fromDate(createdAt),
    "gameName": gameName,
    "skillType": skillType,
    "scorePercent": scorePercent,
    "stars": stars,
    "correctAnswers": correctAnswers,
    "totalQuestions": totalQuestions,
    "note": note,
  };

  factory GameHistoryEntry.fromMap(Map<String, dynamic> map) {
    final createdAtRaw = map["createdAt"];

    final DateTime createdAt = createdAtRaw is Timestamp
        ? createdAtRaw.toDate()
        : DateTime.tryParse(createdAtRaw?.toString() ?? "") ?? DateTime.now();

    return GameHistoryEntry(
      createdAt: createdAt,
      gameName: (map["gameName"] as String?) ?? "Unknown Game",
      skillType: (map["skillType"] as String?) ?? "Unknown Skill",
      scorePercent: (map["scorePercent"] as num?)?.toDouble() ?? 0.0,
      stars: (map["stars"] as num?)?.toInt() ?? 0,
      correctAnswers: (map["correctAnswers"] as num?)?.toInt() ?? 0,
      totalQuestions: (map["totalQuestions"] as num?)?.toInt() ?? 0,
      note: (map["note"] as String?) ?? "",
    );
  }
}