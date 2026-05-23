import 'dart:async';
import 'package:flutter/material.dart';
import '../models/colearn_chat_message_model.dart';
import '../services/colearn_firestore_service.dart';

/// Manages realtime chat state for Colearn peer sessions.
class ColearnChatProvider extends ChangeNotifier {
  final ColearnFirestoreService _service;

  List<ColearnChatMessageModel> _messages = [];
  List<ColearnChatSession> _chatSessions = [];
  String? _activeChatId;
  final bool _isLoading = false;
  bool _isTyping = false;
  StreamSubscription? _messagesSub;
  StreamSubscription? _sessionsSub;

  ColearnChatProvider(this._service);

  List<ColearnChatMessageModel> get messages => _messages;
  List<ColearnChatSession> get chatSessions => _chatSessions;
  String? get activeChatId => _activeChatId;
  bool get isLoading => _isLoading;
  bool get isTyping => _isTyping;

  /// Listen to all chat sessions for this user.
  void listenToChatSessions(String uid) {
    _sessionsSub?.cancel();
    _sessionsSub = _service.streamUserChats(uid).listen((sessions) {
      _chatSessions = sessions;
      notifyListeners();
    });
  }

  /// Open a specific chat and start streaming messages.
  void openChat(String chatId, String currentUid) {
    _activeChatId = chatId;
    _messagesSub?.cancel();
    _messagesSub = _service.streamMessages(chatId).listen((msgs) {
      _messages = msgs;
      notifyListeners();
    });
    // Mark messages as read
    _service.markMessagesAsRead(chatId, currentUid);
  }

  /// Send a text message.
  Future<void> sendMessage({
    required String chatId,
    required String senderId,
    required String senderName,
    required String content,
  }) async {
    final message = ColearnChatMessageModel(
      id: '',
      senderId: senderId,
      senderName: senderName,
      content: content,
      type: ColearnMessageType.text,
      timestamp: DateTime.now(),
    );
    await _service.sendMessage(chatId, message);
  }

  /// Toggle typing indicator (local only for now).
  void setTyping(bool typing) {
    _isTyping = typing;
    notifyListeners();
  }

  /// Close the active chat.
  void closeChat() {
    _activeChatId = null;
    _messagesSub?.cancel();
    _messages = [];
    notifyListeners();
  }

  @override
  void dispose() {
    _messagesSub?.cancel();
    _sessionsSub?.cancel();
    super.dispose();
  }
}
