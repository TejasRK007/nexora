import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../services/ai_service.dart';
import '../core/config/api_config.dart';
import '../shared/models/chat_message_model.dart';

/// Nexora — AI Chat Provider
/// Manages conversation state, Firestore persistence,
/// and communication with the OpenRouter API.
///
/// Architecture: UI → Provider → AiService → OpenRouter API
///                             → Firestore (persistence)
class AiChatProvider extends ChangeNotifier {
  final AiService _aiService;
  final FirebaseFirestore _firestore;

  // ── State ──
  final List<ChatMessageModel> _messages = [];
  bool _isLoading = false;
  String? _errorMessage;
  late String _sessionId;
  String? _uid;

  AiChatProvider(this._aiService, {FirebaseFirestore? firestore})
      : _firestore = firestore ?? FirebaseFirestore.instance {
    _sessionId = DateTime.now().millisecondsSinceEpoch.toString();
  }

  // ── Getters ──
  List<ChatMessageModel> get messages => List.unmodifiable(_messages);
  bool get isLoading => _isLoading;
  String? get errorMessage => _errorMessage;
  String get sessionId => _sessionId;

  // ── Initialisation ──

  /// Call once when the screen opens to set user context and add
  /// the welcome message.
  void initialise(String uid) {
    _uid = uid;
    _sessionId = '${uid}_${DateTime.now().millisecondsSinceEpoch}';

    if (_messages.isEmpty) {
      _messages.add(ChatMessageModel(
        id: 'welcome',
        content:
            'Hi! I\'m your **Nexora AI Tutor** 🤖\n\n'
            'I can help you understand any topic — just ask me anything!',
        role: MessageRole.assistant,
        timestamp: DateTime.now(),
        suggestions: const [
          'Explain quadratic equations',
          'Help with trigonometry',
          'What is photosynthesis?',
          'Tips for essay writing',
        ],
      ));
      notifyListeners();
    }
  }

  // ── Send Message ──

  Future<void> sendMessage(String text) async {
    if (text.trim().isEmpty) return;

    _errorMessage = null;

    // 1. Add user message locally
    final userMsg = ChatMessageModel(
      id: 'u_${DateTime.now().millisecondsSinceEpoch}',
      content: text.trim(),
      role: MessageRole.user,
      timestamp: DateTime.now(),
    );
    _messages.add(userMsg);
    _isLoading = true;
    notifyListeners();

    // 2. Save user message to Firestore
    _saveMessageToFirestore(userMsg);

    // 3. Build conversation history for context
    final conversationHistory = _buildConversationHistory();

    try {
      // 4. Call OpenRouter API
      final aiReply = await _aiService.sendMessage(conversationHistory);

      // 5. Add AI response locally
      final aiMsg = ChatMessageModel(
        id: 'a_${DateTime.now().millisecondsSinceEpoch}',
        content: aiReply,
        role: MessageRole.assistant,
        timestamp: DateTime.now(),
        suggestions: const [
          'Explain more',
          'Give me an example',
          'Quiz me on this',
          'Simplify this',
        ],
      );
      _messages.add(aiMsg);

      // 6. Save AI message to Firestore
      _saveMessageToFirestore(aiMsg);
    } on AiServiceException catch (e) {
      _errorMessage = e.message;
      // Add error message as system feedback
      _messages.add(ChatMessageModel(
        id: 'err_${DateTime.now().millisecondsSinceEpoch}',
        content:
            'Sorry, I couldn\'t process that request. Please try again.',
        role: MessageRole.assistant,
        timestamp: DateTime.now(),
      ));
    } catch (e) {
      _errorMessage = 'Something went wrong. Please try again.';
      _messages.add(ChatMessageModel(
        id: 'err_${DateTime.now().millisecondsSinceEpoch}',
        content:
            'Sorry, something went wrong. Please check your connection and try again.',
        role: MessageRole.assistant,
        timestamp: DateTime.now(),
      ));
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // ── Conversation History ──

  /// Builds the message list sent to OpenRouter.
  /// Includes the system prompt + the last N messages for context.
  List<Map<String, String>> _buildConversationHistory() {
    final history = <Map<String, String>>[
      {'role': 'system', 'content': ApiConfig.systemPrompt},
    ];

    // Keep last 20 messages for context (skip welcome & error msgs)
    final contextMessages = _messages
        .where((m) =>
            m.id != 'welcome' &&
            !m.id.startsWith('err_') &&
            m.role != MessageRole.system)
        .toList();

    // Take last 20 to avoid token overflow
    final recent = contextMessages.length > 20
        ? contextMessages.sublist(contextMessages.length - 20)
        : contextMessages;

    for (final m in recent) {
      history.add({
        'role': m.role == MessageRole.user ? 'user' : 'assistant',
        'content': m.content,
      });
    }

    return history;
  }

  // ── Firestore Persistence ──

  /// Saves a single message to the Firestore chat session.
  Future<void> _saveMessageToFirestore(ChatMessageModel msg) async {
    if (_uid == null) return;

    try {
      // Ensure session document exists
      await _firestore
          .collection('chat_sessions')
          .doc(_sessionId)
          .set({
        'uid': _uid,
        'lastUpdated': FieldValue.serverTimestamp(),
      }, SetOptions(merge: true));

      // Save message in sub-collection
      await _firestore
          .collection('chat_sessions')
          .doc(_sessionId)
          .collection('messages')
          .doc(msg.id)
          .set(msg.toMap());
    } catch (_) {
      // Firestore write failed — chat continues in-memory
    }
  }

  /// Real-time stream of messages for the current session.
  Stream<QuerySnapshot> getMessagesStream() {
    return _firestore
        .collection('chat_sessions')
        .doc(_sessionId)
        .collection('messages')
        .orderBy('timestamp')
        .snapshots();
  }

  // ── Lifecycle ──

  /// Start a fresh conversation.
  void clearChat() {
    _messages.clear();
    _errorMessage = null;
    _sessionId =
        '${_uid ?? 'anon'}_${DateTime.now().millisecondsSinceEpoch}';
    initialise(_uid ?? 'anonymous');
  }

  @override
  void dispose() {
    _aiService.dispose();
    super.dispose();
  }
}
