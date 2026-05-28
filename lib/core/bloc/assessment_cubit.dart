import 'dart:convert';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:http/http.dart' as http;

import '../models/model.dart';
import '../../storage/risk_history_entry.dart';
import '../../storage/risk_history_firestore.dart';
import '../../storage/prediction_saving_sharedpref.dart';
import '../../storage/therapy_saving_sharedpref.dart';
import 'AssessmentState.dart';

class AssessmentCubit extends Cubit<AssessmentState> {
  AssessmentCubit() : super(const AssessmentState());
// this is for emulator
  //static const String _baseUrl = "http://10.0.2.2:8000";
  static const String _baseUrl = "http://192.168.100.9:8000";
  //this is other net ip
  //static const String _baseUrl = "http://172.20.10.12:8000";
  static const String _predictPath = "/api/predict";

  String? get _uid => FirebaseAuth.instance.currentUser?.uid;

  void reset() {
    emit(const AssessmentState());
  }

  Future<List<RiskHistoryEntry>> loadHistory({String? patientUid}) async {
    final uid = patientUid ?? _uid;
    if (uid == null) {
      throw Exception("User not logged in");
    }
    return RiskHistoryFirestore.allNewestFirst(uid);
  }
  String _therapyIconKeyFromCategory(String category, bool doctorConsult) {
    if (doctorConsult) return "doctor";

    switch (category.trim()) {
      case "Change Reaction-":
        return "routine";

      case "Finger Movements-":
        return "hand";

      case "Emotional Empathy+":
        return "emotion";

      case "Focused Attention+":
        return "focus";

      case "Attention Attention+":
        return "attention";

      case "Word Repetition-":
        return "speech";

      case "Follow Pointing+":
        return "pointing";

      case "Eye Contact+":
        return "eye";

      case "Repetitive Behavior-":
        return "repeat";

      case "Toy Arranging-":
        return "toy";

      default:
        return "tips";
    }
  }

  Future<void> runAssessment(List<int> aScores, String description) async {
    try {
      emit(state.copyWith(loading: true, error: null));

      final uid = _uid;
      if (uid == null) {
        throw Exception("User not logged in");
      }

      final Map<String, dynamic> data = await _predict(
        aScores: aScores,
        description: description,
      );

      final result = AssessmentResult.fromJson(data);

      await TherapyPrefs.save(
        uid,
        TherapySnapshot(
          riskLevel: result.riskLevel,
          textCategory: result.textCategory,
          doctorConsult: result.doctorConsult,
          recommendations: result.recommendations,
          doctorMessage: result.doctorMessage,
          iconKey: _therapyIconKeyFromCategory(
            result.textCategory,
            result.doctorConsult,
          ),
        ),
      );

      final entry = RiskHistoryEntry(
        createdAt: DateTime.now(),
        riskLevel: result.riskLevel.toLowerCase(),
        confidencePercent: result.confidencePercent,
        gaugeValue: result.gaugeValue,
        note: description,
      );

      await RiskHistoryFirestore.add(uid, entry);

      await PredictionPrefs.save(
        uid: uid,
        gaugeValue: result.gaugeValue,
        riskLevel: result.riskLevel.toLowerCase(),
        confidencePercent: result.confidencePercent,
      );

      emit(state.copyWith(loading: false, result: result, error: null));
    } catch (e) {
      emit(state.copyWith(loading: false, error: e.toString()));
    }
  }

  Future<Map<String, dynamic>> _predict({
    required List<int> aScores,
    required String description,
  }) async {
    final uri = Uri.parse("$_baseUrl$_predictPath");

    final body = <String, dynamic>{
      "A1": aScores.length > 0 ? aScores[0] : 0,
      "A2": aScores.length > 1 ? aScores[1] : 0,
      "A3": aScores.length > 2 ? aScores[2] : 0,
      "A4": aScores.length > 3 ? aScores[3] : 0,
      "A5": aScores.length > 4 ? aScores[4] : 0,
      "A6": aScores.length > 5 ? aScores[5] : 0,
      "A7": aScores.length > 6 ? aScores[6] : 0,
      "A8": aScores.length > 7 ? aScores[7] : 0,
      "A9": aScores.length > 8 ? aScores[8] : 0,
      "A10": aScores.length > 9 ? aScores[9] : 0,
      "description": description,
    };

    final res = await http.post(
      uri,
      headers: const {"Content-Type": "application/json"},
      body: jsonEncode(body),
    );

    if (res.statusCode < 200 || res.statusCode >= 300) {
      throw Exception("Predict failed: ${res.statusCode} at $uri\n${res.body}");
    }

    final decoded = jsonDecode(res.body);
    if (decoded is! Map<String, dynamic>) {
      throw Exception("Invalid response format: expected JSON object");
    }

    return decoded;
  }
}