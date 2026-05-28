import 'dart:convert';
import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';

import 'package:autitrustapp/blockchain/blockchain_proof_service.dart';
import 'package:autitrustapp/chat/chat_crypto_service.dart';
import 'package:autitrustapp/chat/chat_message_payload.dart';
import 'package:autitrustapp/chat/cloudinary_service.dart';
import 'package:autitrustapp/chat/e2ee_key_service.dart';
import 'package:autitrustapp/chat/message_verification_cache.dart';

class ChatRepository {
  ChatRepository();

  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  final ChatCryptoService _cryptoService = ChatCryptoService();
  final E2EEKeyService _keyService = E2EEKeyService();
  final CloudinaryService _cloudinaryService = CloudinaryService();
  final BlockchainProofService _blockchainProofService =
  BlockchainProofService();
  final MessageVerificationCache _verificationCache =
  MessageVerificationCache();

  CollectionReference<Map<String, dynamic>> get _roomsRef =>
      _db.collection('chatRooms');

  String get _currentUid {
    final user = _auth.currentUser;

    if (user == null) {
      throw Exception('User is not logged in.');
    }

    return user.uid;
  }

  Future<String> resolveRoomId(String roomId) async {
    final cleanRoomId = roomId.trim();

    if (cleanRoomId.isEmpty) {
      throw Exception('Chat room ID is empty.');
    }

    final roomDoc = await _roomsRef.doc(cleanRoomId).get();

    if (roomDoc.exists) {
      return cleanRoomId;
    }

    return cleanRoomId;
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> messagesStream(String roomId) {
    return _roomsRef
        .doc(roomId)
        .collection('messages')
        .orderBy('createdAt', descending: false)
        .snapshots();
  }

  Stream<QuerySnapshot<Map<String, dynamic>>> myChatRooms() {
    final uid = _currentUid;

    return _roomsRef
        .where('participants', arrayContains: uid)
        .orderBy('updatedAt', descending: true)
        .snapshots();
  }

  Stream<DocumentSnapshot<Map<String, dynamic>>> userStream(String uid) {
    return _db.collection('users').doc(uid).snapshots();
  }

  Future<void> sendMessage({
    required String roomId,
    required String text,
  }) async {
    final cleanText = text.trim();

    if (cleanText.isEmpty) return;

    final uid = _currentUid;
    final cleanRoomId = await resolveRoomId(roomId);

    final roomDoc = await _roomsRef.doc(cleanRoomId).get();

    if (!roomDoc.exists) {
      throw Exception('Chat room not found.');
    }

    final roomData = roomDoc.data() ?? <String, dynamic>{};
    final otherUid = _getOtherUserId(roomData, uid);

    await _ensureMyPublicKeySaved(uid);

    final myKeyPair = await _keyService.getMyPrivateKeyPair(uid);

    final remotePublicKeyBase64 = await _getUserPublicKey(otherUid);
    final remotePublicKey = _keyService.parseRemotePublicKey(
      remotePublicKeyBase64,
    );

    final payload = ChatMessagePayload(
      kind: 'text',
      value: cleanText,
    );

    final plainPayloadJson = jsonEncode(payload.toJson());

    final encryptedPayload = await _cryptoService.encryptMessage(
      roomId: cleanRoomId,
      text: plainPayloadJson,
      myKeyPair: myKeyPair,
      remotePublicKey: remotePublicKey,
    );

    final messageRef = _roomsRef.doc(cleanRoomId).collection('messages').doc();

    await messageRef.set(
      _buildMessageCreateData(
        roomId: cleanRoomId,
        messageId: messageRef.id,
        senderId: uid,
        receiverId: otherUid,
        messageType: 'text',
        encryptedPayload: encryptedPayload,
      ),
    );

    await _roomsRef.doc(cleanRoomId).set({
      'lastMessage': 'Encrypted message',
      'lastMessageType': 'text',
      'lastMessageSenderId': uid,
      'lastMessageAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<void> sendMediaMessage({
    required String roomId,
    required File file,
    required bool isVideo,
  }) async {
    final uid = _currentUid;
    final cleanRoomId = await resolveRoomId(roomId);

    final roomDoc = await _roomsRef.doc(cleanRoomId).get();

    if (!roomDoc.exists) {
      throw Exception('Chat room not found.');
    }

    final roomData = roomDoc.data() ?? <String, dynamic>{};
    final otherUid = _getOtherUserId(roomData, uid);

    await _ensureMyPublicKeySaved(uid);

    final uploadResult = await _cloudinaryService.uploadFile(
      file: file,
      isVideo: isVideo,
    );

    final myKeyPair = await _keyService.getMyPrivateKeyPair(uid);

    final remotePublicKeyBase64 = await _getUserPublicKey(otherUid);
    final remotePublicKey = _keyService.parseRemotePublicKey(
      remotePublicKeyBase64,
    );

    final fileName = file.path.split(Platform.pathSeparator).last;

    final payload = ChatMessagePayload(
      kind: isVideo ? 'video' : 'image',
      value: uploadResult.secureUrl,
      fileName: fileName,
      publicId: uploadResult.publicId,
    );

    final plainPayloadJson = jsonEncode(payload.toJson());

    final encryptedPayload = await _cryptoService.encryptMessage(
      roomId: cleanRoomId,
      text: plainPayloadJson,
      myKeyPair: myKeyPair,
      remotePublicKey: remotePublicKey,
    );

    final messageRef = _roomsRef.doc(cleanRoomId).collection('messages').doc();

    await messageRef.set(
      _buildMessageCreateData(
        roomId: cleanRoomId,
        messageId: messageRef.id,
        senderId: uid,
        receiverId: otherUid,
        messageType: isVideo ? 'video' : 'image',
        encryptedPayload: encryptedPayload,
      ),
    );

    await _roomsRef.doc(cleanRoomId).set({
      'lastMessage': isVideo ? 'Video' : 'Image',
      'lastMessageType': isVideo ? 'video' : 'image',
      'lastMessageSenderId': uid,
      'lastMessageAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Map<String, dynamic> _buildMessageCreateData({
    required String roomId,
    required String messageId,
    required String senderId,
    required String receiverId,
    required String messageType,
    required EncryptedPayload encryptedPayload,
  }) {
    return {
      'roomId': roomId,
      'messageId': messageId,
      'senderId': senderId,
      'receiverId': receiverId,
      'messageType': messageType,

      'isEncrypted': true,
      'cipherTextBase64': encryptedPayload.cipherTextBase64,
      'nonceBase64': encryptedPayload.nonceBase64,
      'macBase64': encryptedPayload.macBase64,
      'hashSha256': encryptedPayload.hashSha256,

      'sendStatus': 'sent',
      'isVisibleToReceiver': true,

      'deliveryStatus': 'sent',
      'verificationStatus': 'pending',
      'readStatus': 'unread',

      'blockchainStatus': 'pending',
      'txHash': null,
      'blockNumber': null,
      'proofStoredAt': null,
      'proofSubmittedAt': null,
      'blockchainError': null,

      'deliveredAt': null,
      'verifiedAt': null,
      'readAt': null,
      'verificationFailedAt': null,

      'verified': false,
      'errorMessage': null,

      'createdAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    };
  }

  Future<ChatMessagePayload> decodeMessageAsync(
      Map<String, dynamic> messageData,
      ) async {
    try {
      final uid = _currentUid;

      final roomId = (messageData['roomId'] ?? '').toString();
      final messageId = (messageData['messageId'] ?? '').toString();
      final senderId = (messageData['senderId'] ?? '').toString();
      final isMe = senderId == uid;

      if (roomId.trim().isEmpty) {
        return const ChatMessagePayload(
          kind: 'text',
          value: '[Blockchain room missing]',
        );
      }

      if (messageId.trim().isEmpty) {
        return const ChatMessagePayload(
          kind: 'text',
          value: '[Message ID missing]',
        );
      }

      final cipherTextBase64 =
      (messageData['cipherTextBase64'] ?? '').toString();
      final nonceBase64 = (messageData['nonceBase64'] ?? '').toString();
      final macBase64 = (messageData['macBase64'] ?? '').toString();

      if (cipherTextBase64.isEmpty ||
          nonceBase64.isEmpty ||
          macBase64.isEmpty) {
        return const ChatMessagePayload(
          kind: 'text',
          value: '[Encrypted message data missing]',
        );
      }

      await _ensureMyPublicKeySaved(uid);

      final myKeyPair = await _keyService.getMyPrivateKeyPair(uid);

      final otherUid = isMe
          ? (messageData['receiverId'] ?? '').toString()
          : senderId;

      if (otherUid.trim().isEmpty) {
        return const ChatMessagePayload(
          kind: 'text',
          value: '[Other user key missing]',
        );
      }

      final remotePublicKeyBase64 = await _getUserPublicKey(otherUid);
      final remotePublicKey = _keyService.parseRemotePublicKey(
        remotePublicKeyBase64,
      );

      final decryptedText = await _cryptoService.decryptMessage(
        roomId: roomId,
        cipherTextBase64: cipherTextBase64,
        nonceBase64: nonceBase64,
        macBase64: macBase64,
        myKeyPair: myKeyPair,
        remotePublicKey: remotePublicKey,
      );

      final payload = _payloadFromDecryptedText(decryptedText);

      // Sender sees own message immediately.
      if (isMe) {
        return payload;
      }

      final blockchainStatus =
      (messageData['blockchainStatus'] ?? 'pending').toString();

      // Receiver does NOT see original message before blockchain confirmation.
      if (blockchainStatus == 'pending' || blockchainStatus == 'submitting') {
        return const ChatMessagePayload(
          kind: 'text',
          value: '🔒 Verifying secure message...',
        );
      }

      if (blockchainStatus == 'failed') {
        await _markMessageVerificationFailed(
          roomId: roomId,
          messageId: messageId,
          errorMessage: 'Blockchain proof could not be confirmed.',
        );

        return const ChatMessagePayload(
          kind: 'text',
          value:
          '⚠ Message is not verified yet.\nBlockchain proof could not be confirmed.',
        );
      }

      final alreadyVerified =
      await _verificationCache.isMessageVerified(messageId);

      if (alreadyVerified) {
        await _markMessageRead(
          roomId: roomId,
          messageId: messageId,
        );

        return payload;
      }

      if (blockchainStatus == 'confirmed') {
        final proofResult = await _blockchainProofService.fetchProof(messageId);

        if (!proofResult.success) {
          return const ChatMessagePayload(
            kind: 'text',
            value:
            '⚠ Message is not verified yet.\nBlockchain proof could not be fetched.',
          );
        }

        final blockchainHash = proofResult.hashSha256?.trim() ?? '';

        if (blockchainHash.isEmpty) {
          return const ChatMessagePayload(
            kind: 'text',
            value:
            '⚠ Message is not verified yet.\nBlockchain proof is missing.',
          );
        }

        final localHash = _cryptoService.hashPlainText(decryptedText);

        if (localHash == blockchainHash) {
          await _verificationCache.markMessageVerified(
            messageId: messageId,
            verifiedHash: blockchainHash,
          );

          await _markMessageDeliveredVerifiedAndRead(
            roomId: roomId,
            messageId: messageId,
          );

          return payload;
        }

        await _markMessageVerificationFailed(
          roomId: roomId,
          messageId: messageId,
          errorMessage:
          'Local decrypted hash does not match blockchain stored hash.',
        );

        return const ChatMessagePayload(
          kind: 'text',
          value:
          '⚠ Message verification failed.\nThis message may have been changed or is not trusted.',
        );
      }

      return const ChatMessagePayload(
        kind: 'text',
        value: '🔒 Verifying secure message...',
      );
    } catch (_) {
      return const ChatMessagePayload(
        kind: 'text',
        value:
        '⚠ Message verification failed.\nThis message may have been changed or is not trusted.',
      );
    }
  }

  Future<void> _markMessageDeliveredVerifiedAndRead({
    required String roomId,
    required String messageId,
  }) async {
    await _roomsRef.doc(roomId).collection('messages').doc(messageId).set({
      'deliveryStatus': 'delivered',
      'verificationStatus': 'verified',
      'readStatus': 'read',
      'deliveredAt': FieldValue.serverTimestamp(),
      'verified': true,
      'verifiedAt': FieldValue.serverTimestamp(),
      'readAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<void> _markMessageRead({
    required String roomId,
    required String messageId,
  }) async {
    await _roomsRef.doc(roomId).collection('messages').doc(messageId).set({
      'readStatus': 'read',
      'readAt': FieldValue.serverTimestamp(),
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<void> _markMessageVerificationFailed({
    required String roomId,
    required String messageId,
    String? errorMessage,
  }) async {
    await _roomsRef.doc(roomId).collection('messages').doc(messageId).set({
      'deliveryStatus': 'failed_verification',
      'verificationStatus': 'failed',
      'verified': false,
      'verificationFailedAt': FieldValue.serverTimestamp(),
      'errorMessage': errorMessage,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  ChatMessagePayload _payloadFromDecryptedText(String decryptedText) {
    try {
      final decoded = jsonDecode(decryptedText);

      if (decoded is Map<String, dynamic>) {
        return ChatMessagePayload.fromJson(decoded);
      }

      if (decoded is Map) {
        return ChatMessagePayload.fromJson(
          decoded.map(
                (key, value) => MapEntry(key.toString(), value),
          ),
        );
      }

      return ChatMessagePayload(
        kind: 'text',
        value: decryptedText,
      );
    } catch (_) {
      return ChatMessagePayload(
        kind: 'text',
        value: decryptedText,
      );
    }
  }

  String _getOtherUserId(Map<String, dynamic> roomData, String myUid) {
    final participantsRaw = roomData['participants'];

    if (participantsRaw is List) {
      final participants = participantsRaw.map((e) => e.toString()).toList();
      final otherUsers = participants.where((id) => id != myUid).toList();

      if (otherUsers.isNotEmpty) {
        return otherUsers.first;
      }
    }

    final parentId = (roomData['parentId'] ?? '').toString();
    final doctorId = (roomData['doctorId'] ?? '').toString();

    if (parentId.isNotEmpty && parentId != myUid) {
      return parentId;
    }

    if (doctorId.isNotEmpty && doctorId != myUid) {
      return doctorId;
    }

    throw Exception('Unable to find other chat user.');
  }

  Future<void> _ensureMyPublicKeySaved(String uid) async {
    final bundle = await _keyService.ensureIdentityKeyPair(uid);

    await _db.collection('users').doc(uid).set({
      'publicKeyBase64': bundle.publicKeyBase64,
      'e2eePublicKeyBase64': bundle.publicKeyBase64,
      'e2eePublicKey': bundle.publicKeyBase64,
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }

  Future<String> _getUserPublicKey(String uid) async {
    final userDoc = await _db.collection('users').doc(uid).get();

    if (!userDoc.exists) {
      throw Exception('Other user profile not found.');
    }

    final data = userDoc.data() ?? <String, dynamic>{};

    final publicKey = (data['publicKeyBase64'] ??
        data['e2eePublicKeyBase64'] ??
        data['e2eePublicKey'] ??
        '')
        .toString()
        .trim();

    if (publicKey.isEmpty) {
      throw Exception('Other user encryption key not found.');
    }

    return publicKey;
  }
}