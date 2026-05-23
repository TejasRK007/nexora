import 'package:cloud_firestore/cloud_firestore.dart';

/// Type of chat message
enum ColearnMessageType {
  text,
  image,
  system;

  static ColearnMessageType fromString(String value) {
    return ColearnMessageType.values.firstWhere(
      (e) => e.name == value,
      orElse: () => ColearnMessageType.text,
    );
  }
}

/// A single message in a Colearn chat session.
/// Stored in `colearn_chats/{chatId}/messages/{messageId}`.
class ColearnChatMessageModel {
  final String id;
  final String senderId;
  final String senderName;
  final String content;
  final ColearnMessageType type;
  final DateTime timestamp;
  final bool isRead;

  const ColearnChatMessageModel({
    required this.id,
    required this.senderId,
    required this.senderName,
    required this.content,
    this.type = ColearnMessageType.text,
    required this.timestamp,
    this.isRead = false,
  });

  Map<String, dynamic> toMap() => {
        'senderId': senderId,
        'senderName': senderName,
        'content': content,
        'type': type.name,
        'timestamp': Timestamp.fromDate(timestamp),
        'isRead': isRead,
      };

  factory ColearnChatMessageModel.fromMap(Map<String, dynamic> map, String documentId) {
    return ColearnChatMessageModel(
      id: documentId,
      senderId: map['senderId'] ?? '',
      senderName: map['senderName'] ?? '',
      content: map['content'] ?? '',
      type: ColearnMessageType.fromString(map['type'] ?? 'text'),
      timestamp: map['timestamp'] != null
          ? (map['timestamp'] as Timestamp).toDate()
          : DateTime.now(),
      isRead: map['isRead'] ?? false,
    );
  }

  ColearnChatMessageModel copyWith({
    String? id,
    String? senderId,
    String? senderName,
    String? content,
    ColearnMessageType? type,
    DateTime? timestamp,
    bool? isRead,
  }) {
    return ColearnChatMessageModel(
      id: id ?? this.id,
      senderId: senderId ?? this.senderId,
      senderName: senderName ?? this.senderName,
      content: content ?? this.content,
      type: type ?? this.type,
      timestamp: timestamp ?? this.timestamp,
      isRead: isRead ?? this.isRead,
    );
  }

  /// Whether this message was sent by the given user
  bool isMine(String uid) => senderId == uid;
}

/// Metadata for a chat session between two peers.
/// Stored in `colearn_chats/{chatId}`.
class ColearnChatSession {
  final String id;
  final List<String> participants;
  final String? lastMessage;
  final DateTime? lastMessageAt;
  final Map<String, int> unreadCount; // {uid: count}

  const ColearnChatSession({
    required this.id,
    required this.participants,
    this.lastMessage,
    this.lastMessageAt,
    this.unreadCount = const {},
  });

  Map<String, dynamic> toMap() => {
        'participants': participants,
        'lastMessage': lastMessage,
        'lastMessageAt':
            lastMessageAt != null ? Timestamp.fromDate(lastMessageAt!) : null,
        'unreadCount': unreadCount,
      };

  factory ColearnChatSession.fromMap(Map<String, dynamic> map, String documentId) {
    return ColearnChatSession(
      id: documentId,
      participants: List<String>.from(map['participants'] ?? []),
      lastMessage: map['lastMessage'],
      lastMessageAt: map['lastMessageAt'] != null
          ? (map['lastMessageAt'] as Timestamp).toDate()
          : null,
      unreadCount: Map<String, int>.from(map['unreadCount'] ?? {}),
    );
  }

  /// Get unread count for a specific user
  int unreadFor(String uid) => unreadCount[uid] ?? 0;

  /// Get the other participant's ID
  String otherParticipant(String currentUid) =>
      participants.firstWhere((id) => id != currentUid, orElse: () => '');
}
