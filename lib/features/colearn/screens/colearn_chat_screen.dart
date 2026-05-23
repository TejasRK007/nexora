import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_typography.dart';
import '../../../providers/auth_provider.dart';
import '../../../navigation/app_router.dart';
import '../providers/colearn_chat_provider.dart';
import '../widgets/chat_bubble.dart';

/// Realtime peer chat screen with message input and call button.
class ColearnChatScreen extends StatefulWidget {
  const ColearnChatScreen({super.key});

  @override
  State<ColearnChatScreen> createState() => _ColearnChatScreenState();
}

class _ColearnChatScreenState extends State<ColearnChatScreen> {
  final _msgController = TextEditingController();
  final _scrollController = ScrollController();
  String? _chatId;
  String? _peerId;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final args = ModalRoute.of(context)?.settings.arguments as Map<String, dynamic>?;
      _chatId = args?['chatId'] as String?;
      _peerId = args?['peerId'] as String?;
      if (_chatId != null) {
        final uid = context.read<AuthProvider>().firebaseUser?.uid ?? '';
        context.read<ColearnChatProvider>().openChat(_chatId!, uid);
      }
    });
  }

  @override
  void dispose() {
    _msgController.dispose();
    _scrollController.dispose();
    context.read<ColearnChatProvider>().closeChat();
    super.dispose();
  }

  void _sendMessage() {
    final text = _msgController.text.trim();
    if (text.isEmpty || _chatId == null) return;

    final user = context.read<AuthProvider>().currentUserData;
    if (user == null) return;

    context.read<ColearnChatProvider>().sendMessage(
      chatId: _chatId!,
      senderId: user.uid,
      senderName: user.name,
      content: text,
    );
    _msgController.clear();

    // Scroll to bottom
    Future.delayed(const Duration(milliseconds: 100), () {
      if (_scrollController.hasClients) {
        _scrollController.animateTo(
          _scrollController.position.maxScrollExtent,
          duration: const Duration(milliseconds: 200),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final chatProvider = context.watch<ColearnChatProvider>();
    final uid = context.read<AuthProvider>().firebaseUser?.uid ?? '';
    final timeFormat = DateFormat('HH:mm');

    return Scaffold(
      backgroundColor: AppColors.scaffold,
      appBar: AppBar(
        backgroundColor: AppColors.surface,
        elevation: 0,
        title: Row(
          children: [
            CircleAvatar(
              radius: 18,
              backgroundColor: AppColors.primary.withValues(alpha: 0.15),
              child: Icon(Icons.person, size: 18, color: AppColors.primary),
            ),
            const SizedBox(width: 10),
            Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Peer Chat', style: AppTypography.labelLarge),
                Text(chatProvider.isTyping ? 'typing...' : 'online',
                    style: AppTypography.caption.copyWith(
                      color: chatProvider.isTyping ? AppColors.success : AppColors.onSurfaceVariant,
                      fontSize: 11,
                    )),
              ],
            ),
          ],
        ),
        actions: [
          IconButton(
            icon: const Icon(Icons.call_rounded),
            onPressed: () => Navigator.pushNamed(context, AppRouter.videoCall, arguments: {
              'channelName': _chatId ?? 'default',
              'peerId': _peerId,
              'callType': 'voice',
            }),
          ),
          IconButton(
            icon: const Icon(Icons.videocam_rounded),
            onPressed: () => Navigator.pushNamed(context, AppRouter.videoCall, arguments: {
              'channelName': _chatId ?? 'default',
              'peerId': _peerId,
              'callType': 'video',
            }),
          ),
        ],
      ),
      body: Column(
        children: [
          // Messages list
          Expanded(
            child: chatProvider.messages.isEmpty
                ? Center(
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(Icons.chat_bubble_outline_rounded, size: 48, color: AppColors.onSurfaceDim),
                        const SizedBox(height: 8),
                        Text('Start the conversation!', style: AppTypography.bodyMedium),
                      ],
                    ),
                  )
                : ListView.builder(
                    controller: _scrollController,
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                    physics: const BouncingScrollPhysics(),
                    itemCount: chatProvider.messages.length,
                    itemBuilder: (ctx, i) {
                      final msg = chatProvider.messages[i];
                      return ChatBubble(
                        message: msg.content,
                        time: timeFormat.format(msg.timestamp),
                        isMine: msg.isMine(uid),
                        isRead: msg.isRead,
                      );
                    },
                  ),
          ),
          // Input bar
          Container(
            padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
            decoration: BoxDecoration(
              color: AppColors.surface,
              border: Border(top: BorderSide(color: AppColors.border)),
            ),
            child: SafeArea(
              top: false,
              child: Row(
                children: [
                  IconButton(
                    icon: Icon(Icons.attach_file_rounded, color: AppColors.onSurfaceVariant),
                    onPressed: () {}, // Placeholder for media sharing
                  ),
                  Expanded(
                    child: TextField(
                      controller: _msgController,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: InputDecoration(
                        hintText: 'Type a message...',
                        filled: true,
                        fillColor: AppColors.scaffold,
                        border: OutlineInputBorder(
                          borderRadius: BorderRadius.circular(24),
                          borderSide: BorderSide.none,
                        ),
                        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
                      ),
                      onSubmitted: (_) => _sendMessage(),
                    ),
                  ),
                  const SizedBox(width: 8),
                  GestureDetector(
                    onTap: _sendMessage,
                    child: Container(
                      width: 44,
                      height: 44,
                      decoration: const BoxDecoration(
                        color: AppColors.primary,
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(Icons.send_rounded, color: Colors.white, size: 20),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
