import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:autitrustapp/core/models/model.dart';

class AutismApiService {
  static const String baseUrl = "http://10.0.2.2:5000";

  Future<AssessmentResult> getPrediction(List<int> scores, String behaviorText) async {
    final url = Uri.parse("$baseUrl/predict");

    // Convert List<int> => {"A1_Score":0,...,"A10_Score":1}
    final Map<String, int> answers = {};
    for (int i = 0; i < 10; i++) {
      answers["A${i + 1}_Score"] = (i < scores.length) ? scores[i] : 0;
    }

    final body = {
      "answers": answers,
      "behavior_text": behaviorText,
    };

    try {
      final response = await http.post(
        url,
        headers: {"Content-Type": "application/json"},
        body: jsonEncode(body),
      );

      if (response.statusCode == 200) {
        return AssessmentResult.fromJson(jsonDecode(response.body));
      } else {
        throw Exception("Server Error ${response.statusCode}: ${response.body}");
      }
    } catch (e) {
      throw Exception("Connection Failed. Is your Flask server running? \n$e");
    }
  }
}
