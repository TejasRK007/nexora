import 'package:cloud_firestore/cloud_firestore.dart';

/// Status of an exchange request
enum ExchangeRequestStatus {
  pending,
  accepted,
  rejected,
  completed;

  String get label {
    switch (this) {
      case ExchangeRequestStatus.pending:
        return 'Pending';
      case ExchangeRequestStatus.accepted:
        return 'Accepted';
      case ExchangeRequestStatus.rejected:
        return 'Rejected';
      case ExchangeRequestStatus.completed:
        return 'Completed';
    }
  }

  static ExchangeRequestStatus fromString(String value) {
    return ExchangeRequestStatus.values.firstWhere(
      (e) => e.name == value,
      orElse: () => ExchangeRequestStatus.pending,
    );
  }
}

/// Represents a skill exchange request between two peers.
/// Stored in `exchange_requests/{requestId}`.
class ExchangeRequestModel {
  final String id;
  final String senderId;
  final String receiverId;
  final String senderName;
  final String receiverName;
  final String offeredSkill;
  final String requestedSkill;
  final ExchangeRequestStatus status;
  final String? message;
  final String? chatId; // set when request is accepted
  final DateTime createdAt;

  const ExchangeRequestModel({
    required this.id,
    required this.senderId,
    required this.receiverId,
    required this.senderName,
    required this.receiverName,
    required this.offeredSkill,
    required this.requestedSkill,
    this.status = ExchangeRequestStatus.pending,
    this.message,
    this.chatId,
    required this.createdAt,
  });

  Map<String, dynamic> toMap() => {
        'senderId': senderId,
        'receiverId': receiverId,
        'senderName': senderName,
        'receiverName': receiverName,
        'offeredSkill': offeredSkill,
        'requestedSkill': requestedSkill,
        'status': status.name,
        'message': message,
        'chatId': chatId,
        'createdAt': Timestamp.fromDate(createdAt),
      };

  factory ExchangeRequestModel.fromMap(Map<String, dynamic> map, String documentId) {
    return ExchangeRequestModel(
      id: documentId,
      senderId: map['senderId'] ?? '',
      receiverId: map['receiverId'] ?? '',
      senderName: map['senderName'] ?? '',
      receiverName: map['receiverName'] ?? '',
      offeredSkill: map['offeredSkill'] ?? '',
      requestedSkill: map['requestedSkill'] ?? '',
      status: ExchangeRequestStatus.fromString(map['status'] ?? 'pending'),
      message: map['message'],
      chatId: map['chatId'],
      createdAt: map['createdAt'] != null
          ? (map['createdAt'] as Timestamp).toDate()
          : DateTime.now(),
    );
  }

  ExchangeRequestModel copyWith({
    String? id,
    String? senderId,
    String? receiverId,
    String? senderName,
    String? receiverName,
    String? offeredSkill,
    String? requestedSkill,
    ExchangeRequestStatus? status,
    String? message,
    String? chatId,
    DateTime? createdAt,
  }) {
    return ExchangeRequestModel(
      id: id ?? this.id,
      senderId: senderId ?? this.senderId,
      receiverId: receiverId ?? this.receiverId,
      senderName: senderName ?? this.senderName,
      receiverName: receiverName ?? this.receiverName,
      offeredSkill: offeredSkill ?? this.offeredSkill,
      requestedSkill: requestedSkill ?? this.requestedSkill,
      status: status ?? this.status,
      message: message ?? this.message,
      chatId: chatId ?? this.chatId,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  /// Whether this request involves a particular user
  bool involvesUser(String uid) => senderId == uid || receiverId == uid;

  /// Whether the given user is the sender
  bool isSender(String uid) => senderId == uid;
}
