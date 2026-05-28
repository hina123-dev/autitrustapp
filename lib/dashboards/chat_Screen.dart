import 'dart:io';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:image_picker/image_picker.dart';
import 'package:video_player/video_player.dart';

import 'package:autitrustapp/chat/chat_message_payload.dart';
import 'package:autitrustapp/chat/chat_repository.dart';
import 'package:autitrustapp/core/themes/app_colors.dart';

class ChatScreen extends StatefulWidget {
  final String roomId;
  final String title;
  final String subtitle;

  const ChatScreen({
    super.key,
    required this.roomId,
    required this.title,
    required this.subtitle,
  });

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final ChatRepository _repo = ChatRepository();
  final TextEditingController _controller = TextEditingController();
  final ScrollController _scrollController = ScrollController();
  final ImagePicker _picker = ImagePicker();

  final Map<String, Future<ChatMessagePayload>> _messageFutureCache = {};

  late Future<String> _resolvedRoomIdFuture;
  String? _resolvedRoomId;

  String get _myUid => FirebaseAuth.instance.currentUser!.uid;

  @override
  void initState() {
    super.initState();

    _resolvedRoomIdFuture = _repo.resolveRoomId(widget.roomId).then((roomId) {
      _resolvedRoomId = roomId;
      return roomId;
    });
  }

  Future<String> _getActiveRoomId() async {
    return _resolvedRoomId ?? await _resolvedRoomIdFuture;
  }

  Future<void> _sendMessage() async {
    final text = _controller.text.trim();
    if (text.isEmpty) return;

    _controller.clear();
    setState(() {});

    try {
      final roomId = await _getActiveRoomId();

      await _repo.sendMessage(
        roomId: roomId,
        text: text,
      );

      _scrollToBottom();
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            e.toString().replaceAll("Exception:", "").trim(),
          ),
        ),
      );
    }
  }

  Future<void> _pickAndSendImage(ImageSource source) async {
    try {
      final XFile? file = await _picker.pickImage(
        source: source,
        imageQuality: 85,
      );

      if (file == null) return;

      final roomId = await _getActiveRoomId();

      await _repo.sendMediaMessage(
        roomId: roomId,
        file: File(file.path),
        isVideo: false,
      );

      _scrollToBottom();
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            e.toString().replaceAll("Exception:", "").trim(),
          ),
        ),
      );
    }
  }

  Future<void> _pickAndSendVideo(ImageSource source) async {
    try {
      final XFile? file = await _picker.pickVideo(
        source: source,
        maxDuration: const Duration(minutes: 2),
      );

      if (file == null) return;

      final roomId = await _getActiveRoomId();

      await _repo.sendMediaMessage(
        roomId: roomId,
        file: File(file.path),
        isVideo: true,
      );

      _scrollToBottom();
    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            e.toString().replaceAll("Exception:", "").trim(),
          ),
        ),
      );
    }
  }

  void _scrollToBottom() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent + 120,
          duration: const Duration(milliseconds: 280),
          curve: Curves.easeOutCubic,
        );
      }
    });
  }

  void _showAttachmentOptions() {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    showModalBottomSheet(
      context: context,
      backgroundColor:
      isDark ? AppColors.darkSurface : Theme.of(context).cardColor,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(28)),
      ),
      builder: (context) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Container(
                  width: 46,
                  height: 5,
                  decoration: BoxDecoration(
                    color: Colors.grey.withOpacity(0.35),
                    borderRadius: BorderRadius.circular(30),
                  ),
                ),
                const SizedBox(height: 18),
                Text(
                  'Share attachment',
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: isDark ? Colors.white : Colors.black87,
                  ),
                ),
                const SizedBox(height: 18),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _buildAttachmentOption(
                      icon: Icons.camera_alt_rounded,
                      label: 'Camera Photo',
                      color: Colors.pink,
                      onTap: () {
                        Navigator.pop(context);
                        _pickAndSendImage(ImageSource.camera);
                      },
                    ),
                    _buildAttachmentOption(
                      icon: Icons.videocam_rounded,
                      label: 'Camera Video',
                      color: Colors.red,
                      onTap: () {
                        Navigator.pop(context);
                        _pickAndSendVideo(ImageSource.camera);
                      },
                    ),
                  ],
                ),
                const SizedBox(height: 24),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceAround,
                  children: [
                    _buildAttachmentOption(
                      icon: Icons.photo_rounded,
                      label: 'Gallery Photo',
                      color: Colors.purple,
                      onTap: () {
                        Navigator.pop(context);
                        _pickAndSendImage(ImageSource.gallery);
                      },
                    ),
                    _buildAttachmentOption(
                      icon: Icons.video_library_rounded,
                      label: 'Gallery Video',
                      color: Colors.blue,
                      onTap: () {
                        Navigator.pop(context);
                        _pickAndSendVideo(ImageSource.gallery);
                      },
                    ),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildAttachmentOption({
    required IconData icon,
    required String label,
    required Color color,
    required VoidCallback onTap,
  }) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return GestureDetector(
      onTap: onTap,
      child: SizedBox(
        width: 112,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              curve: Curves.easeOut,
              width: 64,
              height: 64,
              decoration: BoxDecoration(
                color: color.withOpacity(0.14),
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: color.withOpacity(0.15),
                    blurRadius: 12,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: Icon(icon, color: color, size: 30),
            ),
            const SizedBox(height: 10),
            Text(
              label,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 12,
                color: isDark ? Colors.white : Colors.black87,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _openImagePreview(String imageUrl) {
    showDialog(
      context: context,
      barrierColor: Colors.black.withOpacity(0.92),
      builder: (context) {
        return Dialog(
          backgroundColor: Colors.transparent,
          insetPadding: const EdgeInsets.all(12),
          child: Stack(
            children: [
              Center(
                child: InteractiveViewer(
                  minScale: 0.8,
                  maxScale: 4,
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(18),
                    child: Image.network(
                      imageUrl,
                      fit: BoxFit.contain,
                    ),
                  ),
                ),
              ),
              Positioned(
                top: 8,
                right: 8,
                child: Material(
                  color: Colors.black45,
                  shape: const CircleBorder(),
                  child: IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close, color: Colors.white),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  void dispose() {
    _messageFutureCache.clear();
    _controller.dispose();
    _scrollController.dispose();
    super.dispose();
  }

  bool _shouldShowMessage(Map<String, dynamic> msg) {
    final senderId = (msg['senderId'] ?? '').toString();
    final isMe = senderId == _myUid;
    final sendStatus = (msg['sendStatus'] ?? 'pending').toString();

    if (isMe) return true;
    return sendStatus == 'sent';
  }

  Future<ChatMessagePayload> _getCachedMessageFuture({
    required String messageId,
    required Map<String, dynamic> msg,
    required String activeRoomId,
  }) {
    final blockchainStatus = (msg['blockchainStatus'] ?? 'pending').toString();
    final verificationStatus =
    (msg['verificationStatus'] ?? 'pending').toString();
    final verified = (msg['verified'] ?? false).toString();
    final readStatus = (msg['readStatus'] ?? 'unread').toString();
    final deliveryStatus = (msg['deliveryStatus'] ?? 'sent').toString();

    final cacheKey =
        '$messageId|$blockchainStatus|$verificationStatus|$verified|$readStatus|$deliveryStatus';

    return _messageFutureCache.putIfAbsent(
      cacheKey,
          () => _repo.decodeMessageAsync({
        ...msg,
        'roomId': activeRoomId,
        'messageId': messageId,
      }),
    );
  }

  void _cleanMessageCache(
      List<QueryDocumentSnapshot<Map<String, dynamic>>> docs,
      ) {
    final activeIds = docs.map((doc) => doc.id).toSet();

    _messageFutureCache.removeWhere((cacheKey, _) {
      final messageId = cacheKey.split('|').first;
      return !activeIds.contains(messageId);
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;
    final appBarTextColor = isDark ? Colors.white : AppColors.navyPrimary;
    final otherBubbleColor =
    isDark ? AppColors.darkSurface : const Color(0xFFF2F5F9);

    return Scaffold(
      backgroundColor:
      isDark ? AppColors.darkScaffoldBg : const Color(0xFFF8FAFC),
      resizeToAvoidBottomInset: true,
      appBar: AppBar(
        backgroundColor: theme.appBarTheme.backgroundColor,
        surfaceTintColor: Colors.transparent,
        elevation: 0.4,
        leading: IconButton(
          icon: const Icon(
            Icons.arrow_back_ios_new_rounded,
            color: AppColors.medicalTeal,
            size: 20,
          ),
          onPressed: () {
            if (context.canPop()) {
              context.pop();
            } else {
              context.go('/parent-shell');
            }
          },
        ),
        titleSpacing: 2,
        title: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: LinearGradient(
                  colors: [
                    AppColors.medicalTeal.withOpacity(0.18),
                    AppColors.medicalTeal.withOpacity(0.08),
                  ],
                ),
              ),
              child: const Icon(
                Icons.chat_bubble_outline_rounded,
                color: AppColors.medicalTeal,
                size: 20,
              ),
            ),
            const SizedBox(width: 10),
            Flexible(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    widget.title,
                    style: TextStyle(
                      color: appBarTextColor,
                      fontSize: 15,
                      fontWeight: FontWeight.w700,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                  const SizedBox(height: 1),
                  Text(
                    widget.subtitle,
                    style: const TextStyle(
                      color: AppColors.medicalTeal,
                      fontSize: 11,
                      fontWeight: FontWeight.w500,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
              decoration: BoxDecoration(
                color: isDark
                    ? Colors.white.withOpacity(0.03)
                    : AppColors.medicalTeal.withOpacity(0.06),
                border: Border(
                  bottom: BorderSide(
                    color: isDark
                        ? Colors.white.withOpacity(0.04)
                        : Colors.black.withOpacity(0.03),
                  ),
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Icon(
                    Icons.lock_outline_rounded,
                    size: 13,
                    color: isDark ? Colors.white70 : Colors.blueGrey,
                  ),
                  const SizedBox(width: 6),
                  Flexible(
                    child: Text(
                      'Secure encrypted chat with blockchain verification',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 11,
                        color: isDark ? Colors.white70 : Colors.blueGrey,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ),
                ],
              ),
            ),
            Expanded(
              child: FutureBuilder<String>(
                future: _resolvedRoomIdFuture,
                builder: (context, roomSnap) {
                  if (roomSnap.connectionState == ConnectionState.waiting) {
                    return const Center(
                      child: CircularProgressIndicator(
                        color: AppColors.medicalTeal,
                      ),
                    );
                  }

                  if (roomSnap.hasError || !roomSnap.hasData) {
                    return Center(
                      child: Padding(
                        padding: const EdgeInsets.all(24),
                        child: Text(
                          roomSnap.error
                              ?.toString()
                              .replaceAll("Exception:", "")
                              .trim() ??
                              "Unable to open chat.",
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            color: isDark ? Colors.white : Colors.black87,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    );
                  }

                  final activeRoomId = roomSnap.data!;

                  return StreamBuilder<QuerySnapshot<Map<String, dynamic>>>(
                    stream: _repo.messagesStream(activeRoomId),
                    builder: (context, snap) {
                      if (snap.hasError) {
                        return Center(
                          child: Text(
                            "Error: ${snap.error}",
                            style: TextStyle(
                              color: isDark ? Colors.white : Colors.black87,
                            ),
                          ),
                        );
                      }

                      if (!snap.hasData) {
                        return const Center(
                          child: CircularProgressIndicator(
                            color: AppColors.medicalTeal,
                          ),
                        );
                      }

                      final docs = snap.data!.docs
                          .where((doc) => _shouldShowMessage(doc.data()))
                          .toList();

                      _cleanMessageCache(docs);

                      if (docs.isEmpty) {
                        return _EmptyChatState(isDark: isDark);
                      }

                      WidgetsBinding.instance.addPostFrameCallback((_) {
                        if (_scrollController.hasClients) {
                          _scrollController.jumpTo(
                            _scrollController.position.maxScrollExtent,
                          );
                        }
                      });

                      return ListView.builder(
                        controller: _scrollController,
                        padding: const EdgeInsets.fromLTRB(14, 14, 14, 10),
                        itemCount: docs.length,
                        itemBuilder: (context, index) {
                          final msgDoc = docs[index];
                          final msg = msgDoc.data();

                          final senderId = (msg['senderId'] ?? '').toString();
                          final isMe = senderId == _myUid;

                          final sendStatus =
                          (msg['sendStatus'] ?? 'pending').toString();

                          if (isMe && sendStatus == 'failed') {
                            return _AnimatedMessageBubble(
                              delay: index * 35,
                              child: _buildFailedMessageBubble(
                                msg,
                                otherBubbleColor,
                                isDark,
                              ),
                            );
                          }

                          if (isMe && sendStatus == 'pending') {
                            return _AnimatedMessageBubble(
                              delay: index * 35,
                              child: _buildPendingMessageBubble(
                                msg,
                                otherBubbleColor,
                                isDark,
                              ),
                            );
                          }

                          final messageFuture = _getCachedMessageFuture(
                            messageId: msgDoc.id,
                            msg: msg,
                            activeRoomId: activeRoomId,
                          );

                          return FutureBuilder<ChatMessagePayload>(
                            future: messageFuture,
                            builder: (context, payloadSnap) {
                              if (payloadSnap.connectionState ==
                                  ConnectionState.waiting) {
                                return _AnimatedMessageBubble(
                                  delay: index * 35,
                                  child: _MessageLoadingBubble(
                                    isMe: isMe,
                                    isDark: isDark,
                                  ),
                                );
                              }

                              if (payloadSnap.hasError) {
                                return _AnimatedMessageBubble(
                                  delay: index * 35,
                                  child: _buildMessageBubble(
                                    const ChatMessagePayload(
                                      kind: 'text',
                                      value: '[Unable to verify message]',
                                    ),
                                    isMe,
                                    otherBubbleColor,
                                    isDark,
                                    messageData: msg,
                                  ),
                                );
                              }

                              if (!payloadSnap.hasData) {
                                return _AnimatedMessageBubble(
                                  delay: index * 35,
                                  child: _MessageLoadingBubble(
                                    isMe: isMe,
                                    isDark: isDark,
                                  ),
                                );
                              }

                              final payload = payloadSnap.data!;

                              return _AnimatedMessageBubble(
                                delay: index * 35,
                                child: _buildMessageBubble(
                                  payload,
                                  isMe,
                                  otherBubbleColor,
                                  isDark,
                                  messageData: msg,
                                ),
                              );
                            },
                          );
                        },
                      );
                    },
                  );
                },
              ),
            ),
            _buildInputArea(isDark, theme),
          ],
        ),
      ),
    );
  }

  Widget _buildPendingMessageBubble(
      Map<String, dynamic> msg,
      Color bubbleColor,
      bool isDark,
      ) {
    final preview = (msg['messageType'] ?? 'message').toString() == 'text'
        ? 'Sending message...'
        : 'Sending media...';

    return Align(
      alignment: Alignment.centerRight,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 5),
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.76,
        ),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: AppColors.medicalTeal.withOpacity(0.65),
          borderRadius: BorderRadius.circular(18).copyWith(
            bottomRight: const Radius.circular(4),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(
              width: 14,
              height: 14,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                color: Colors.white,
              ),
            ),
            const SizedBox(width: 10),
            Flexible(
              child: Text(
                preview,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ),
            const SizedBox(width: 6),
            const _MessageTickStatus(
              deliveryStatus: 'sent',
              verificationStatus: 'pending',
              readStatus: 'unread',
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildFailedMessageBubble(
      Map<String, dynamic> msg,
      Color bubbleColor,
      bool isDark,
      ) {
    final errorMessage = (msg['errorMessage'] ?? '').toString().trim();
    final displayError = errorMessage.isNotEmpty
        ? errorMessage
        : 'Failed to send message. Please try again.';

    return Align(
      alignment: Alignment.centerRight,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 5),
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.78,
        ),
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: isDark ? const Color(0xFF3A1F1F) : const Color(0xFFFFF1F1),
          borderRadius: BorderRadius.circular(18).copyWith(
            bottomRight: const Radius.circular(4),
          ),
          border: Border.all(
            color: Colors.red.withOpacity(0.35),
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Padding(
              padding: EdgeInsets.only(top: 1),
              child: Icon(
                Icons.error_outline_rounded,
                color: Colors.red,
                size: 18,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                displayError,
                style: TextStyle(
                  color: isDark ? Colors.white : Colors.red.shade700,
                  fontSize: 14,
                  height: 1.35,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildMessageBubble(
      ChatMessagePayload payload,
      bool isMe,
      Color bubbleColor,
      bool isDark, {
        Map<String, dynamic>? messageData,
      }) {
    final isMedia = payload.kind == 'image' || payload.kind == 'video';

    final isWarningMessage = payload.value.startsWith('🔒') ||
        payload.value.startsWith('⚠') ||
        payload.value.startsWith('[Blockchain') ||
        payload.value.startsWith('[Message changed') ||
        payload.value.startsWith('[Message not verified') ||
        payload.value.startsWith('[Unable to decrypt') ||
        payload.value.startsWith('[Unable to verify') ||
        payload.value.startsWith('[Message hash') ||
        payload.value.startsWith('[Encrypted message') ||
        payload.value.startsWith('[Other user key') ||
        payload.value.startsWith('[Blockchain message') ||
        payload.value.startsWith('[Blockchain room') ||
        payload.value.startsWith('[Message ID missing');

    return Align(
      alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 220),
        curve: Curves.easeOut,
        margin: const EdgeInsets.symmetric(vertical: 5),
        constraints: BoxConstraints(
          maxWidth: MediaQuery.of(context).size.width * 0.76,
        ),
        padding: EdgeInsets.all(isMedia ? 6 : 12),
        decoration: BoxDecoration(
          gradient: isMedia || isWarningMessage
              ? null
              : isMe
              ? const LinearGradient(
            colors: [
              AppColors.medicalTeal,
              Color(0xFF0C9FB4),
            ],
          )
              : null,
          color: isWarningMessage
              ? (isDark ? const Color(0xFF3A1F1F) : const Color(0xFFFFF1F1))
              : isMedia
              ? (isDark ? AppColors.darkSurface : Colors.white)
              : (isMe ? null : bubbleColor),
          borderRadius: BorderRadius.circular(18).copyWith(
            bottomLeft:
            isMe ? const Radius.circular(18) : const Radius.circular(4),
            bottomRight:
            isMe ? const Radius.circular(4) : const Radius.circular(18),
          ),
          border: isWarningMessage
              ? Border.all(color: Colors.red.withOpacity(0.35))
              : isMe
              ? null
              : Border.all(
            color: isDark
                ? Colors.white.withOpacity(0.06)
                : Colors.black.withOpacity(0.04),
          ),
          boxShadow: [
            BoxShadow(
              color: isWarningMessage
                  ? Colors.red.withOpacity(0.08)
                  : isMe
                  ? AppColors.medicalTeal.withOpacity(0.18)
                  : Colors.black.withOpacity(isDark ? 0.12 : 0.05),
              blurRadius: 14,
              offset: const Offset(0, 6),
            ),
          ],
        ),
        child: _buildMessageContent(
          payload,
          isMe,
          isDark,
          isWarningMessage,
          messageData: messageData,
        ),
      ),
    );
  }

  Widget _buildMessageContent(
      ChatMessagePayload payload,
      bool isMe,
      bool isDark,
      bool isWarningMessage, {
        Map<String, dynamic>? messageData,
      }) {
    final textColor = isWarningMessage
        ? (isDark ? Colors.white : Colors.red.shade700)
        : isMe
        ? Colors.white
        : (isDark ? Colors.white : Colors.black87);

    if (payload.kind == 'image') {
      return Stack(
        children: [
          GestureDetector(
            onTap: () => _openImagePreview(payload.value),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Hero(
                    tag: payload.value,
                    child: Image.network(
                      payload.value,
                      fit: BoxFit.cover,
                      loadingBuilder: (context, child, progress) {
                        if (progress == null) return child;

                        return Container(
                          height: 190,
                          width: double.infinity,
                          color: Colors.black12,
                          child: const Center(
                            child: CircularProgressIndicator(),
                          ),
                        );
                      },
                      errorBuilder: (_, __, ___) => const Padding(
                        padding: EdgeInsets.all(14),
                        child: Text('Failed to load image'),
                      ),
                    ),
                  ),
                  if ((payload.fileName ?? '').isNotEmpty) ...[
                    const SizedBox(height: 8),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      child: Text(
                        payload.fileName!,
                        style: TextStyle(
                          color: isDark ? Colors.white70 : Colors.black87,
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                  ],
                ],
              ),
            ),
          ),
          if (isMe && messageData != null)
            Positioned(
              right: 8,
              bottom: 8,
              child: _MediaTickChip(
                deliveryStatus:
                (messageData['deliveryStatus'] ?? 'sent').toString(),
                verificationStatus:
                (messageData['verificationStatus'] ?? 'pending')
                    .toString(),
                readStatus: (messageData['readStatus'] ?? 'unread').toString(),
              ),
            ),
        ],
      );
    }

    if (payload.kind == 'video') {
      return Stack(
        children: [
          _VideoMessageWidget(
            videoUrl: payload.value,
            fileName: payload.fileName,
            textColor: textColor,
          ),
          if (isMe && messageData != null)
            Positioned(
              right: 8,
              bottom: 8,
              child: _MediaTickChip(
                deliveryStatus:
                (messageData['deliveryStatus'] ?? 'sent').toString(),
                verificationStatus:
                (messageData['verificationStatus'] ?? 'pending')
                    .toString(),
                readStatus: (messageData['readStatus'] ?? 'unread').toString(),
              ),
            ),
        ],
      );
    }

    if (isWarningMessage) {
      return Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.only(top: 1),
            child: Icon(
              Icons.verified_user_outlined,
              color: Colors.red,
              size: 18,
            ),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              payload.value,
              style: TextStyle(
                color: textColor,
                fontSize: 14,
                height: 1.35,
                fontWeight: FontWeight.w700,
              ),
            ),
          ),
          if (isMe && messageData != null) ...[
            const SizedBox(width: 6),
            _MessageTickStatus(
              deliveryStatus:
              (messageData['deliveryStatus'] ?? 'sent').toString(),
              verificationStatus:
              (messageData['verificationStatus'] ?? 'pending').toString(),
              readStatus: (messageData['readStatus'] ?? 'unread').toString(),
            ),
          ],
        ],
      );
    }

    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        Flexible(
          child: Text(
            payload.value,
            style: TextStyle(
              color: textColor,
              fontSize: 14.5,
              height: 1.35,
              fontWeight: FontWeight.w500,
            ),
          ),
        ),
        if (isMe && messageData != null) ...[
          const SizedBox(width: 6),
          _MessageTickStatus(
            deliveryStatus:
            (messageData['deliveryStatus'] ?? 'sent').toString(),
            verificationStatus:
            (messageData['verificationStatus'] ?? 'pending').toString(),
            readStatus: (messageData['readStatus'] ?? 'unread').toString(),
          ),
        ],
      ],
    );
  }

  Widget _buildInputArea(bool isDark, ThemeData theme) {
    final canSend = _controller.text.trim().isNotEmpty;

    return SafeArea(
      top: false,
      child: Container(
        padding: const EdgeInsets.fromLTRB(10, 10, 10, 12),
        decoration: BoxDecoration(
          color: isDark
              ? AppColors.darkScaffoldBg
              : theme.appBarTheme.backgroundColor,
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.04),
              blurRadius: 12,
              offset: const Offset(0, -2),
            ),
          ],
          border: Border(
            top: BorderSide(
              color: isDark
                  ? Colors.white.withOpacity(0.05)
                  : Colors.black.withOpacity(0.04),
            ),
          ),
        ),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Container(
              margin: const EdgeInsets.only(bottom: 2),
              decoration: BoxDecoration(
                color: AppColors.medicalTeal.withOpacity(0.10),
                shape: BoxShape.circle,
              ),
              child: IconButton(
                onPressed: _showAttachmentOptions,
                icon: const Icon(
                  Icons.add_rounded,
                  color: AppColors.medicalTeal,
                  size: 24,
                ),
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                curve: Curves.easeOut,
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 2,
                ),
                decoration: BoxDecoration(
                  color:
                  isDark ? AppColors.darkSurface : const Color(0xFFF1F5F9),
                  borderRadius: BorderRadius.circular(28),
                  border: Border.all(
                    color: canSend
                        ? AppColors.medicalTeal.withOpacity(0.28)
                        : (isDark
                        ? Colors.white.withOpacity(0.08)
                        : Colors.black.withOpacity(0.05)),
                    width: 1,
                  ),
                ),
                child: TextField(
                  controller: _controller,
                  minLines: 1,
                  maxLines: 5,
                  style: TextStyle(
                    color: isDark ? Colors.white : Colors.black87,
                    fontSize: 14.5,
                    fontWeight: FontWeight.w500,
                  ),
                  onChanged: (_) => setState(() {}),
                  textCapitalization: TextCapitalization.sentences,
                  decoration: InputDecoration(
                    hintText: "Type a message...",
                    hintStyle: TextStyle(
                      fontSize: 14,
                      color: isDark ? Colors.grey : Colors.blueGrey,
                    ),
                    border: InputBorder.none,
                  ),
                ),
              ),
            ),
            const SizedBox(width: 8),
            AnimatedScale(
              scale: canSend ? 1 : 0.94,
              duration: const Duration(milliseconds: 150),
              child: GestureDetector(
                onTap: canSend ? _sendMessage : null,
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 180),
                  width: 44,
                  height: 44,
                  decoration: BoxDecoration(
                    shape: BoxShape.circle,
                    gradient: canSend
                        ? const LinearGradient(
                      colors: [
                        AppColors.medicalTeal,
                        Color(0xFF0C9FB4),
                      ],
                    )
                        : null,
                    color: canSend
                        ? null
                        : (isDark ? Colors.white12 : Colors.grey.shade300),
                    boxShadow: canSend
                        ? [
                      BoxShadow(
                        color: AppColors.medicalTeal.withOpacity(0.28),
                        blurRadius: 14,
                        offset: const Offset(0, 6),
                      ),
                    ]
                        : null,
                  ),
                  child: const Icon(
                    Icons.send_rounded,
                    color: Colors.white,
                    size: 19,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _MediaTickChip extends StatelessWidget {
  final String deliveryStatus;
  final String verificationStatus;
  final String readStatus;

  const _MediaTickChip({
    required this.deliveryStatus,
    required this.verificationStatus,
    required this.readStatus,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 5, vertical: 2),
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.42),
        borderRadius: BorderRadius.circular(12),
      ),
      child: _MessageTickStatus(
        deliveryStatus: deliveryStatus,
        verificationStatus: verificationStatus,
        readStatus: readStatus,
      ),
    );
  }
}

class _MessageTickStatus extends StatelessWidget {
  final String deliveryStatus;
  final String verificationStatus;
  final String readStatus;

  const _MessageTickStatus({
    required this.deliveryStatus,
    required this.verificationStatus,
    required this.readStatus,
  });

  @override
  Widget build(BuildContext context) {
    final isFailed =
        deliveryStatus == 'failed_verification' || verificationStatus == 'failed';

    if (isFailed) {
      return const Icon(
        Icons.error_outline_rounded,
        size: 15,
        color: Colors.redAccent,
      );
    }

    final isRead = readStatus == 'read';
    final isDeliveredAndVerified =
        deliveryStatus == 'delivered' && verificationStatus == 'verified';

    if (isRead) {
      return const Icon(
        Icons.done_all_rounded,
        size: 17,
        color: Color(0xFF53BDEB),
      );
    }

    if (isDeliveredAndVerified) {
      return const Icon(
        Icons.done_all_rounded,
        size: 17,
        color: Colors.white,
      );
    }

    return const Icon(
      Icons.done_rounded,
      size: 17,
      color: Colors.white,
    );
  }
}

class _AnimatedMessageBubble extends StatefulWidget {
  final Widget child;
  final int delay;

  const _AnimatedMessageBubble({
    required this.child,
    required this.delay,
  });

  @override
  State<_AnimatedMessageBubble> createState() => _AnimatedMessageBubbleState();
}

class _AnimatedMessageBubbleState extends State<_AnimatedMessageBubble>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _fadeAnimation;
  late final Animation<Offset> _slideAnimation;

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 320),
    );

    _fadeAnimation = CurvedAnimation(
      parent: _controller,
      curve: Curves.easeOut,
    );

    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.05),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _controller,
        curve: Curves.easeOutCubic,
      ),
    );

    Future.delayed(Duration(milliseconds: widget.delay), () {
      if (mounted) _controller.forward();
    });
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return FadeTransition(
      opacity: _fadeAnimation,
      child: SlideTransition(
        position: _slideAnimation,
        child: widget.child,
      ),
    );
  }
}

class _MessageLoadingBubble extends StatefulWidget {
  final bool isMe;
  final bool isDark;

  const _MessageLoadingBubble({
    required this.isMe,
    required this.isDark,
  });

  @override
  State<_MessageLoadingBubble> createState() => _MessageLoadingBubbleState();
}

class _MessageLoadingBubbleState extends State<_MessageLoadingBubble>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller;
  late final Animation<double> _dotOne;
  late final Animation<double> _dotTwo;
  late final Animation<double> _dotThree;

  @override
  void initState() {
    super.initState();

    _controller = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 900),
    )..repeat();

    _dotOne = Tween<double>(begin: 0.35, end: 1).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.0, 0.45, curve: Curves.easeInOut),
      ),
    );

    _dotTwo = Tween<double>(begin: 0.35, end: 1).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.25, 0.70, curve: Curves.easeInOut),
      ),
    );

    _dotThree = Tween<double>(begin: 0.35, end: 1).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.50, 1.0, curve: Curves.easeInOut),
      ),
    );
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Widget _dot(Animation<double> animation) {
    return FadeTransition(
      opacity: animation,
      child: ScaleTransition(
        scale: animation,
        child: Container(
          width: 7,
          height: 7,
          decoration: BoxDecoration(
            color: widget.isMe
                ? Colors.white
                : widget.isDark
                ? Colors.white70
                : AppColors.medicalTeal,
            shape: BoxShape.circle,
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bubbleColor = widget.isMe
        ? AppColors.medicalTeal.withOpacity(0.75)
        : widget.isDark
        ? AppColors.darkSurface
        : const Color(0xFFF2F5F9);

    return Align(
      alignment: widget.isMe ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 5),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        decoration: BoxDecoration(
          color: bubbleColor,
          borderRadius: BorderRadius.circular(18).copyWith(
            bottomLeft:
            widget.isMe ? const Radius.circular(18) : const Radius.circular(4),
            bottomRight:
            widget.isMe ? const Radius.circular(4) : const Radius.circular(18),
          ),
          border: widget.isMe
              ? null
              : Border.all(
            color: widget.isDark
                ? Colors.white.withOpacity(0.06)
                : Colors.black.withOpacity(0.04),
          ),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            _dot(_dotOne),
            const SizedBox(width: 5),
            _dot(_dotTwo),
            const SizedBox(width: 5),
            _dot(_dotThree),
          ],
        ),
      ),
    );
  }
}

class _EmptyChatState extends StatelessWidget {
  final bool isDark;

  const _EmptyChatState({
    required this.isDark,
  });

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 28),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 82,
              height: 82,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.medicalTeal.withOpacity(0.10),
              ),
              child: const Icon(
                Icons.lock_outline_rounded,
                size: 36,
                color: AppColors.medicalTeal,
              ),
            ),
            const SizedBox(height: 18),
            Text(
              'No messages yet',
              style: TextStyle(
                fontSize: 18,
                fontWeight: FontWeight.w700,
                color: isDark ? Colors.white : Colors.black87,
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Start the conversation. Verified messages will appear here.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 13,
                height: 1.45,
                color: isDark ? Colors.white70 : Colors.blueGrey,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _VideoMessageWidget extends StatefulWidget {
  final String videoUrl;
  final String? fileName;
  final Color textColor;

  const _VideoMessageWidget({
    required this.videoUrl,
    required this.fileName,
    required this.textColor,
  });

  @override
  State<_VideoMessageWidget> createState() => _VideoMessageWidgetState();
}

class _VideoMessageWidgetState extends State<_VideoMessageWidget> {
  VideoPlayerController? _controller;
  bool _loading = true;
  bool _error = false;

  @override
  void initState() {
    super.initState();
    _init();
  }

  Future<void> _init() async {
    try {
      _controller = VideoPlayerController.networkUrl(
        Uri.parse(widget.videoUrl),
      );

      await _controller!.initialize();

      if (!mounted) return;

      setState(() {
        _loading = false;
      });
    } catch (_) {
      if (!mounted) return;

      setState(() {
        _loading = false;
        _error = true;
      });
    }
  }

  @override
  void dispose() {
    _controller?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_loading) {
      return const SizedBox(
        height: 190,
        width: double.infinity,
        child: Center(
          child: CircularProgressIndicator(
            color: AppColors.medicalTeal,
          ),
        ),
      );
    }

    if (_error || _controller == null) {
      return const Padding(
        padding: EdgeInsets.all(12),
        child: Text('Failed to load video'),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(14),
          child: AspectRatio(
            aspectRatio: _controller!.value.aspectRatio == 0
                ? 16 / 9
                : _controller!.value.aspectRatio,
            child: Stack(
              alignment: Alignment.center,
              children: [
                VideoPlayer(_controller!),
                Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.black.withOpacity(0.08),
                        Colors.black.withOpacity(0.18),
                      ],
                    ),
                  ),
                ),
                GestureDetector(
                  onTap: () {
                    setState(() {
                      if (_controller!.value.isPlaying) {
                        _controller!.pause();
                      } else {
                        _controller!.play();
                      }
                    });
                  },
                  child: Container(
                    width: 58,
                    height: 58,
                    decoration: BoxDecoration(
                      color: Colors.black38,
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white24),
                    ),
                    child: Icon(
                      _controller!.value.isPlaying
                          ? Icons.pause_rounded
                          : Icons.play_arrow_rounded,
                      size: 34,
                      color: Colors.white,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
        if ((widget.fileName ?? '').isNotEmpty) ...[
          const SizedBox(height: 8),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Text(
              widget.fileName!,
              style: TextStyle(
                color: widget.textColor,
                fontSize: 12,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ],
    );
  }
}