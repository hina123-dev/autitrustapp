class AssessmentResult {
  final String riskLevel;
  final double gaugeValue;
  final String asdLabel;
  final double asdProbYes;

  final String textCategory;
  final List<String> recommendations;
  final bool doctorConsult;
  final List<String> doctorMessage;

  AssessmentResult({
    required this.riskLevel,
    required this.gaugeValue,
    required this.asdLabel,
    required this.asdProbYes,
    required this.textCategory,
    required this.recommendations,
    required this.doctorConsult,
    required this.doctorMessage,
  });

  factory AssessmentResult.fromJson(Map<String, dynamic> json) {
    final String rl = (json['risk_level'] ?? "unknown").toString();

    final rawGauge = json['gauge_value'];
    final double gv = (rawGauge is num)
        ? rawGauge.toDouble()
        : double.tryParse(rawGauge.toString()) ?? 0.0;

    final String asdLabel = (json['asd_label'] ?? "Unknown").toString();

    final rawProb = json['asd_prob_yes'];
    final double pYes = (rawProb is num)
        ? rawProb.toDouble()
        : double.tryParse(rawProb.toString()) ?? 0.0;

    final String cat =
    (json['text_category'] ?? json['category'] ?? "UNKNOWN").toString();

    final recList =
    (json['recommendations'] ?? json['therapy_suggestions'] ?? []) as List?;
    final recs = (recList ?? []).map((e) => e.toString()).toList();

    final doctorMsgList = (json['doctor_message'] ?? []) as List?;
    final doctorMsgs =
    (doctorMsgList ?? []).map((e) => e.toString()).toList();

    final bool doc =
        (json['doctor_consult'] == true) || (json['doctorConsult'] == true);

    return AssessmentResult(
      riskLevel: rl,
      gaugeValue: gv.clamp(0.0, 100.0),
      asdLabel: asdLabel,
      asdProbYes: pYes.clamp(0.0, 1.0),
      textCategory: cat,
      recommendations: recs,
      doctorConsult: doc,
      doctorMessage: doctorMsgs,
    );
  }

  double get confidencePercent => (asdProbYes * 100.0).clamp(0.0, 100.0);

  String get riskLevelUi {
    switch (riskLevel.toLowerCase()) {
      case "low":
        return "Low";
      case "medium":
        return "Medium";
      case "high":
        return "High";
      default:
        return "Unknown";
    }
  }

  String get therapyPlan => recommendations.isEmpty
      ? "No recommendations yet."
      : recommendations.join("\n\n");

  String get doctorWarning => doctorMessage.isEmpty
      ? ""
      : doctorMessage.join("\n");
}