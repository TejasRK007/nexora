import 'package:cloud_firestore/cloud_firestore.dart';

/// Status of a match between two peers
enum MatchStatus {
  active,
  completed,
  cancelled;

  static MatchStatus fromString(String value) {
    return MatchStatus.values.firstWhere(
      (e) => e.name == value,
      orElse: () => MatchStatus.active,
    );
  }
}

/// Represents a confirmed match between two peers.
/// Stored in `matches/{matchId}`.
class MatchModel {
  final String id;
  final List<String> userIds;
  final Map<String, String> matchedSkills; // {userId: skill they teach}
  final int matchScore; // 0–100
  final MatchStatus status;
  final String? chatId; // linked chat session
  final DateTime createdAt;

  const MatchModel({
    required this.id,
    required this.userIds,
    required this.matchedSkills,
    this.matchScore = 0,
    this.status = MatchStatus.active,
    this.chatId,
    required this.createdAt,
  });

  Map<String, dynamic> toMap() => {
        'userIds': userIds,
        'matchedSkills': matchedSkills,
        'matchScore': matchScore,
        'status': status.name,
        'chatId': chatId,
        'createdAt': Timestamp.fromDate(createdAt),
      };

  factory MatchModel.fromMap(Map<String, dynamic> map, String documentId) {
    return MatchModel(
      id: documentId,
      userIds: List<String>.from(map['userIds'] ?? []),
      matchedSkills: Map<String, String>.from(map['matchedSkills'] ?? {}),
      matchScore: map['matchScore']?.toInt() ?? 0,
      status: MatchStatus.fromString(map['status'] ?? 'active'),
      chatId: map['chatId'],
      createdAt: map['createdAt'] != null
          ? (map['createdAt'] as Timestamp).toDate()
          : DateTime.now(),
    );
  }

  MatchModel copyWith({
    String? id,
    List<String>? userIds,
    Map<String, String>? matchedSkills,
    int? matchScore,
    MatchStatus? status,
    String? chatId,
    DateTime? createdAt,
  }) {
    return MatchModel(
      id: id ?? this.id,
      userIds: userIds ?? this.userIds,
      matchedSkills: matchedSkills ?? this.matchedSkills,
      matchScore: matchScore ?? this.matchScore,
      status: status ?? this.status,
      chatId: chatId ?? this.chatId,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  /// Get the other user's ID given the current user
  String otherUserId(String currentUid) =>
      userIds.firstWhere((id) => id != currentUid, orElse: () => '');

  /// Check if a user is part of this match
  bool hasUser(String uid) => userIds.contains(uid);
}

/// Lightweight suggestion returned by the matching engine before
/// a formal match is created in Firestore.
class MatchSuggestion {
  final String peerId;
  final String peerName;
  final String? peerImageUrl;
  final double peerRating;
  final int peerXp;
  final int peerStreak;
  final bool peerIsOnline;
  final List<String> theyTeachYou; // skills they know that you want
  final List<String> youTeachThem; // skills you know that they want
  final int matchScore; // 0–100
  final int availabilityOverlap; // number of shared available days

  const MatchSuggestion({
    required this.peerId,
    required this.peerName,
    this.peerImageUrl,
    this.peerRating = 0.0,
    this.peerXp = 0,
    this.peerStreak = 0,
    this.peerIsOnline = false,
    this.theyTeachYou = const [],
    this.youTeachThem = const [],
    this.matchScore = 0,
    this.availabilityOverlap = 0,
  });
}
