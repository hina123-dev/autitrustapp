import 'dart:convert';

import 'package:cryptography/cryptography.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

class UserKeyBundle {
  final String publicKeyBase64;

  const UserKeyBundle({
    required this.publicKeyBase64,
  });
}

class E2EEKeyService {
  E2EEKeyService();

  static const FlutterSecureStorage _storage = FlutterSecureStorage();
  final X25519 _algorithm = X25519();

  String _privateKeyStorageKey(String uid) => 'e2ee_private_key_x25519_$uid';
  String _publicKeyStorageKey(String uid) => 'e2ee_public_key_x25519_$uid';

  Future<UserKeyBundle> ensureIdentityKeyPair(String uid) async {
    final existingPublicKey =
    await _storage.read(key: _publicKeyStorageKey(uid));
    final existingPrivateKey =
    await _storage.read(key: _privateKeyStorageKey(uid));

    if (existingPublicKey != null && existingPrivateKey != null) {
      return UserKeyBundle(publicKeyBase64: existingPublicKey);
    }

    final keyPair = await _algorithm.newKeyPair();
    final publicKey = await keyPair.extractPublicKey();
    final privateKeyBytes = await keyPair.extractPrivateKeyBytes();

    final publicKeyBase64 = base64Encode(publicKey.bytes);
    final privateKeyBase64 = base64Encode(privateKeyBytes);

    await _storage.write(
      key: _publicKeyStorageKey(uid),
      value: publicKeyBase64,
    );

    await _storage.write(
      key: _privateKeyStorageKey(uid),
      value: privateKeyBase64,
    );

    return UserKeyBundle(publicKeyBase64: publicKeyBase64);
  }

  Future<String?> getMyPublicKeyBase64(String uid) async {
    return _storage.read(key: _publicKeyStorageKey(uid));
  }

  Future<SimpleKeyPair> getMyPrivateKeyPair(String uid) async {
    final privateKeyBase64 =
    await _storage.read(key: _privateKeyStorageKey(uid));
    final publicKeyBase64 =
    await _storage.read(key: _publicKeyStorageKey(uid));

    if (privateKeyBase64 == null || publicKeyBase64 == null) {
      throw Exception('No local key pair found for user: $uid');
    }

    final privateKeyBytes = base64Decode(privateKeyBase64);
    final publicKeyBytes = base64Decode(publicKeyBase64);

    return SimpleKeyPairData(
      privateKeyBytes,
      publicKey: SimplePublicKey(
        publicKeyBytes,
        type: KeyPairType.x25519,
      ),
      type: KeyPairType.x25519,
    );
  }

  SimplePublicKey parseRemotePublicKey(String publicKeyBase64) {
    return SimplePublicKey(
      base64Decode(publicKeyBase64),
      type: KeyPairType.x25519,
    );
  }

  Future<void> clearLocalKeys(String uid) async {
    await _storage.delete(key: _privateKeyStorageKey(uid));
    await _storage.delete(key: _publicKeyStorageKey(uid));
  }
}