import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

class CloudinaryUploadResult {
  final String secureUrl;
  final String publicId;
  final String resourceType;

  const CloudinaryUploadResult({
    required this.secureUrl,
    required this.publicId,
    required this.resourceType,
  });
}

class CloudinaryService {
  static const String cloudName = 'df9xlxme6';
  static const String uploadPreset = 'chat_media_preset';

  Future<CloudinaryUploadResult> uploadFile({
    required File file,
    required bool isVideo,
  }) async {
    final resourceType = isVideo ? 'video' : 'image';

    final uri = Uri.parse(
      'https://api.cloudinary.com/v1_1/$cloudName/$resourceType/upload',
    );

    final request = http.MultipartRequest('POST', uri)
      ..fields['upload_preset'] = uploadPreset
      ..fields['folder'] = 'chat_media'
      ..files.add(await http.MultipartFile.fromPath('file', file.path));

    final response = await request.send();
    final body = await response.stream.bytesToString();

    if (response.statusCode < 200 || response.statusCode >= 300) {
      throw Exception('Cloudinary upload failed: $body');
    }

    final data = jsonDecode(body) as Map<String, dynamic>;

    return CloudinaryUploadResult(
      secureUrl: (data['secure_url'] ?? '').toString(),
      publicId: (data['public_id'] ?? '').toString(),
      resourceType: (data['resource_type'] ?? resourceType).toString(),
    );
  }
}