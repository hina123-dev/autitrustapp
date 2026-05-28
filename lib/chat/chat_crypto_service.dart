import 'dart:convert';

import 'package:crypto/crypto.dart' as crypto;
import 'package:cryptography/cryptography.dart';

class EncryptedPayload {
  final String cipherTextBase64;
  final String nonceBase64;
  final String macBase64;
  final String hashSha256;

  const EncryptedPayload({
    required this.cipherTextBase64,
    required this.nonceBase64,
    required this.macBase64,
    required this.hashSha256,
  });

  Map<String, dynamic> toMap() {
    return {
      'cipherTextBase64': cipherTextBase64,
      'nonceBase64': nonceBase64,
      'macBase64': macBase64,
      'hashSha256': hashSha256,
    };
  }

  factory EncryptedPayload.fromMap(Map<String, dynamic> map) {
    return EncryptedPayload(
      cipherTextBase64: (map['cipherTextBase64'] ?? '').toString(),
      nonceBase64: (map['nonceBase64'] ?? '').toString(),
      macBase64: (map['macBase64'] ?? '').toString(),
      hashSha256: (map['hashSha256'] ?? '').toString(),
    );
  }
}

class ChatCryptoService {
  ChatCryptoService();

  final X25519 _x25519 = X25519();
  final Hkdf _hkdf = Hkdf(
    hmac: Hmac.sha256(),
    outputLength: 32,
  );
  final AesGcm _aesGcm = AesGcm.with256bits();

  Future<SecretKey> _deriveChatKey({
    required KeyPair myKeyPair,
    required PublicKey remotePublicKey,
    required String roomId,
  }) async {
    final sharedSecret = await _x25519.sharedSecretKey(
      keyPair: myKeyPair,
      remotePublicKey: remotePublicKey,
    );

    final salt = utf8.encode('chat-room:$roomId');

    return _hkdf.deriveKey(
      secretKey: sharedSecret,
      nonce: salt,
      info: utf8.encode('aes-gcm-chat-key'),
    );
  }

  Future<EncryptedPayload> encryptMessage({
    required String roomId,
    required String text,
    required KeyPair myKeyPair,
    required PublicKey remotePublicKey,
  }) async {
    final secretKey = await _deriveChatKey(
      myKeyPair: myKeyPair,
      remotePublicKey: remotePublicKey,
      roomId: roomId,
    );

    final nonce = _aesGcm.newNonce();

    final secretBox = await _aesGcm.encrypt(
      utf8.encode(text),
      secretKey: secretKey,
      nonce: nonce,
    );

    final hashSha256 = crypto.sha256.convert(utf8.encode(text)).toString();

    return EncryptedPayload(
      cipherTextBase64: base64Encode(secretBox.cipherText),
      nonceBase64: base64Encode(secretBox.nonce),
      macBase64: base64Encode(secretBox.mac.bytes),
      hashSha256: hashSha256,
    );
  }

  Future<String> decryptMessage({
    required String roomId,
    required String cipherTextBase64,
    required String nonceBase64,
    required String macBase64,
    required KeyPair myKeyPair,
    required PublicKey remotePublicKey,
  }) async {
    final secretKey = await _deriveChatKey(
      myKeyPair: myKeyPair,
      remotePublicKey: remotePublicKey,
      roomId: roomId,
    );

    final secretBox = SecretBox(
      base64Decode(cipherTextBase64),
      nonce: base64Decode(nonceBase64),
      mac: Mac(base64Decode(macBase64)),
    );

    final clearBytes = await _aesGcm.decrypt(
      secretBox,
      secretKey: secretKey,
    );

    return utf8.decode(clearBytes);
  }

  String hashPlainText(String text) {
    return crypto.sha256.convert(utf8.encode(text)).toString();
  }

  bool verifyPlainTextHash({
    required String text,
    required String expectedHashSha256,
  }) {
    return hashPlainText(text) == expectedHashSha256;
  }
}