class ChatMessagePayload {
  final String kind; // text, image, video
  final String value; // text OR media URL
  final String? fileName;
  final String? publicId;

  const ChatMessagePayload({
    required this.kind,
    required this.value,
    this.fileName,
    this.publicId,
  });

  Map<String, dynamic> toJson() => {
    'kind': kind,
    'value': value,
    'fileName': fileName,
    'publicId': publicId,
  };

  factory ChatMessagePayload.fromJson(Map<String, dynamic> json) {
    return ChatMessagePayload(
      kind: (json['kind'] ?? 'text').toString(),
      value: (json['value'] ?? '').toString(),
      fileName: json['fileName']?.toString(),
      publicId: json['publicId']?.toString(),
    );
  }
}