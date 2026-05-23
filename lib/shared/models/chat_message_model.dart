// Nexora — Chat Message Model
// Represents a message in the AI Tutor conversation.
// Supports Firestore serialisation via fromMap / toMap.

enum MessageRole { user, assistant, system }

class ChatMessageModel {
  final String id;
  final String content;
  final MessageRole role;
  final DateTime timestamp;
  final bool isTyping;
  final List<String>? suggestions;

  const ChatMessageModel({
    required this.id,
    required this.content,
    required this.role,
    required this.timestamp,
    this.isTyping = false,
    this.suggestions,
  });

  /// Whether this message was sent by the user.
  bool get isUser => role == MessageRole.user;

  // ── Firestore Serialisation ──────────────────────────────

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'text': content,
      'isUser': role == MessageRole.user,
      'role': role.name,
      'timestamp': timestamp.toIso8601String(),
    };
  }

  factory ChatMessageModel.fromMap(Map<String, dynamic> map, [String? docId]) {
    // Determine role — supports both legacy `isUser` field and new `role` field.
    MessageRole resolvedRole;
    if (map['role'] != null) {
      resolvedRole = MessageRole.values.firstWhere(
        (r) => r.name == map['role'],
        orElse: () => MessageRole.assistant,
      );
    } else {
      resolvedRole =
          (map['isUser'] == true) ? MessageRole.user : MessageRole.assistant;
    }

    return ChatMessageModel(
      id: docId ?? map['id'] ?? '',
      content: map['text'] ?? map['content'] ?? '',
      role: resolvedRole,
      timestamp: map['timestamp'] != null
          ? DateTime.tryParse(map['timestamp'].toString()) ?? DateTime.now()
          : DateTime.now(),
    );
  }
}
