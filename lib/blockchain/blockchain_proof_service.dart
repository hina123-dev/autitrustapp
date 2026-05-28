import 'dart:convert';

import 'package:http/http.dart' as http;

class BlockchainProofResult {
  final bool success;
  final String? roomId;
  final String? messageId;
  final String? hashSha256;
  final String? submittedBy;
  final String? error;

  const BlockchainProofResult({
    required this.success,
    this.roomId,
    this.messageId,
    this.hashSha256,
    this.submittedBy,
    this.error,
  });

  factory BlockchainProofResult.fromJson(Map<String, dynamic> json) {
    final success = json['success'] == true;

    final proof = json['proof'] is Map<String, dynamic>
        ? json['proof'] as Map<String, dynamic>
        : null;

    return BlockchainProofResult(
      success: success,
      roomId: proof?['roomId']?.toString(),
      messageId: proof?['messageId']?.toString(),
      hashSha256: proof?['hashSha256']?.toString(),
      submittedBy: proof?['submittedBy']?.toString(),
      error: json['message']?.toString(),
    );
  }
}

class BlockchainProofService {
  /*
    Android Emulator:
      http://10.0.2.2:5000

    Physical Phone:
      Replace 10.0.2.2 with your laptop IP.
      Example:
      http://192.168.1.10:5000
  */
  static const String baseUrl = "http://192.168.100.9:5000";

  Future<BlockchainProofResult> fetchProof(String messageId) async {
    try {
      final cleanMessageId = messageId.trim();

      if (cleanMessageId.isEmpty) {
        return const BlockchainProofResult(
          success: false,
          error: 'Message ID is empty.',
        );
      }

      final uri = Uri.parse('$baseUrl/proof/$cleanMessageId');

      final response = await http.get(uri);

      Map<String, dynamic> data;

      try {
        data = jsonDecode(response.body) as Map<String, dynamic>;
      } catch (_) {
        return BlockchainProofResult(
          success: false,
          error: 'Invalid backend response.',
        );
      }

      return BlockchainProofResult.fromJson(data);
    } catch (e) {
      return BlockchainProofResult(
        success: false,
        error: e.toString(),
      );
    }
  }
}