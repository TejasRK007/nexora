import 'package:cloud_firestore/cloud_firestore.dart';

/// Status of a learning session
enum SessionStatus {
  scheduled,
  inProgress,
  completed,
  cancelled;

  String get label {
    switch (this) {
      case SessionStatus.scheduled:
        return 'Scheduled';
      case SessionStatus.inProgress:
        return 'In Progress';
      case SessionStatus.completed:
        return 'Completed';
      case SessionStatus.cancelled:
        return 'Cancelled';
    }
  }

  static SessionStatus fromString(String value) {
    return SessionStatus.values.firstWhere(
      (e) => e.name == value,
      orElse: () => SessionStatus.scheduled,
    );
  }
}

/// Type of call for the session
enum CallType {
  voice,
  video;

  static CallType fromString(String value) {
    return CallType.values.firstWhere(
      (e) => e.name == value,
      orElse: () => CallType.video,
    );
  }
}

/// Represents a scheduled or completed learning session.
/// Stored in `learning_sessions/{sessionId}`.
class LearningSessionModel {
  final String id;
  final List<String> participants;
  final List<String> skillsExchanged;
  final DateTime scheduledAt;
  final int durationMinutes;
  final SessionStatus completionStatus;
  final String? feedback;
  final String? sessionNotes;
  final CallType callType;
  final String? matchId;

  const LearningSessionModel({
    required this.id,
    required this.participants,
    this.skillsExchanged = const [],
    required this.scheduledAt,
    this.durationMinutes = 30,
    this.completionStatus = SessionStatus.scheduled,
    this.feedback,
    this.sessionNotes,
    this.callType = CallType.video,
    this.matchId,
  });

  Map<String, dynamic> toMap() => {
        'participants': participants,
        'skillsExchanged': skillsExchanged,
        'scheduledAt': Timestamp.fromDate(scheduledAt),
        'durationMinutes': durationMinutes,
        'completionStatus': completionStatus.name,
        'feedback': feedback,
        'sessionNotes': sessionNotes,
        'callType': callType.name,
        'matchId': matchId,
      };

  factory LearningSessionModel.fromMap(Map<String, dynamic> map, String documentId) {
    return LearningSessionModel(
      id: documentId,
      participants: List<String>.from(map['participants'] ?? []),
      skillsExchanged: List<String>.from(map['skillsExchanged'] ?? []),
      scheduledAt: map['scheduledAt'] != null
          ? (map['scheduledAt'] as Timestamp).toDate()
          : DateTime.now(),
      durationMinutes: map['durationMinutes']?.toInt() ?? 30,
      completionStatus:
          SessionStatus.fromString(map['completionStatus'] ?? 'scheduled'),
      feedback: map['feedback'],
      sessionNotes: map['sessionNotes'],
      callType: CallType.fromString(map['callType'] ?? 'video'),
      matchId: map['matchId'],
    );
  }

  LearningSessionModel copyWith({
    String? id,
    List<String>? participants,
    List<String>? skillsExchanged,
    DateTime? scheduledAt,
    int? durationMinutes,
    SessionStatus? completionStatus,
    String? feedback,
    String? sessionNotes,
    CallType? callType,
    String? matchId,
  }) {
    return LearningSessionModel(
      id: id ?? this.id,
      participants: participants ?? this.participants,
      skillsExchanged: skillsExchanged ?? this.skillsExchanged,
      scheduledAt: scheduledAt ?? this.scheduledAt,
      durationMinutes: durationMinutes ?? this.durationMinutes,
      completionStatus: completionStatus ?? this.completionStatus,
      feedback: feedback ?? this.feedback,
      sessionNotes: sessionNotes ?? this.sessionNotes,
      callType: callType ?? this.callType,
      matchId: matchId ?? this.matchId,
    );
  }

  /// Whether the session is upcoming (not yet started)
  bool get isUpcoming =>
      completionStatus == SessionStatus.scheduled &&
      scheduledAt.isAfter(DateTime.now());

  /// Whether the session involves a specific user
  bool hasParticipant(String uid) => participants.contains(uid);
}
